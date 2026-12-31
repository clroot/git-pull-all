#!/usr/bin/env bash
# End-to-end tests against throwaway local repositories. Usage: tests/run.sh [bash binary]
set -euo pipefail

shell="${1:-bash}"
script="$(cd "$(dirname "$0")/.." && pwd)/git-pull-all"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

export GIT_CONFIG_GLOBAL="$tmp/gitconfig" GIT_CONFIG_NOSYSTEM=1
git config --global user.name test
git config --global user.email test@example.com
git config --global init.defaultBranch main

fail() {
  printf 'FAIL: %s\n--- output (exit %s)\n%s\n' "$1" "$status" "$output" >&2
  exit 1
}
run() {
  status=0
  output="$("$shell" "$script" "$@" 2>&1)" || status=$?
}
has() { [[ "$output" == *"$1"* ]] || fail "expected: $1"; }
hasnt() { [[ "$output" != *"$1"* ]] || fail "unexpected: $1"; }
exits() { [ "$status" -eq "$1" ] || fail "expected exit $1"; }
commit() { git -C "$1" commit --quiet --allow-empty -m "$2"; }
same_head() { [ "$(git -C "$1" rev-parse HEAD)" = "$(git -C "$2" rev-parse HEAD)" ] || fail "$1 is not at $2"; }

git init --quiet "$tmp/origin"
commit "$tmp/origin" one
work="$tmp/work dir"
mkdir -p "$work/plain" "$work/group/deep"

cd "$work"
run
exits 0
has "No git repositories found"

for repo in "with space" 한글 .hidden diverged detached group/nested group/deep/deepest; do
  git clone --quiet "$tmp/origin" "$repo"
done
git -C detached checkout --quiet --detach
git -C 한글 worktree add --quiet --track -b side "$work/worktree" origin/main
git init --quiet local-only
commit local-only one
commit "$tmp/origin" two
commit "$tmp/origin" three
git clone --quiet "$tmp/origin" fresh
commit diverged mine

run
exits 1
has "✓ with space  main"
has "(+2)"
has "✓ 한글  main"
has "✓ worktree  side"
has "✓ .hidden  main"
has "= fresh  main  up to date"
has "- detached  skipped: detached HEAD"
has "- local-only  skipped: main has no upstream"
has "✗ diverged  main  pull failed"
has "8 repositories: 4 updated, 1 up to date, 2 skipped, 1 failed"
hasnt nested
same_head "with space" "$tmp/origin"
same_head worktree "$tmp/origin"

run --depth 2 --jobs 1
has "✓ group/nested  main"
hasnt deepest
run -d 3
has "✓ group/deep/deepest  main"

run -- --rebase
exits 0
has "✓ diverged  main"

# Uncommitted work that the pull would overwrite is kept.
echo upstream >"$tmp/origin/file"
git -C "$tmp/origin" add file
commit "$tmp/origin" four
echo mine >fresh/file
run
exits 1
has "✗ fresh  main  pull failed"
[ "$(cat fresh/file)" = mine ] || fail "local change was lost"

# Unrelated uncommitted work does not block a pull, even when rebasing is configured.
git clone --quiet "$tmp/origin" configured/dirty
git -C configured/dirty config branch.main.rebase true
echo mine >configured/dirty/file
git -C "$tmp/origin" commit --quiet --allow-empty -m unrelated
run configured
exits 0
has "✓ dirty  main"
[ "$(cat configured/dirty/file)" = mine ] || fail "local change was lost"

# A broken .git must not make git act on the enclosing repository.
git clone --quiet "$tmp/origin" outer
mkdir -p outer/broken/.git
commit "$tmp/origin" five
before="$(git -C outer rev-parse HEAD)"
run outer
exits 1
has "✗ broken  not a usable repository"
[ "$(git -C outer rev-parse HEAD)" = "$before" ] || fail "enclosing repository was pulled"

# Also usable as a git subcommand, with inherited repository variables ignored.
status=0
output="$(PATH="$(dirname "$script"):$PATH" GIT_DIR="$tmp/origin/.git" git pull-all group 2>&1)" || status=$?
exits 0
has "✓ nested  main"

run --version
exits 0
has "git-pull-all "
run --help
exits 0
has "Usage:"
run --jobs 0
exits 2
run --nope
exits 2
run missing-directory
exits 2

echo "All tests passed"
