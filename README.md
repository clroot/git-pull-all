# git-pull-all

[![CI](https://github.com/clroot/git-pull-all/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/clroot/git-pull-all/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

Pull every git repository below the current directory, in parallel.

```text
$ cd ~/workspace
$ git-pull-all
= blog  main  up to date
✓ slimg  main  34d93d1..a81c02f (+3)
- sandbox  skipped: main has no upstream
✗ api  main  pull failed
    fatal: Not possible to fast-forward, aborting.

4 repositories: 1 updated, 1 up to date, 1 skipped, 1 failed
```

## Install

With [Homebrew](https://brew.sh) on macOS or Linux:

```bash
brew install clroot/tap/git-pull-all
```

It is a single Bash script that only needs git, so you can also copy `git-pull-all` to any directory in your `PATH`.

## Usage

```bash
git-pull-all                          # repositories directly below the current directory
git-pull-all ~/workspace              # below another directory
git-pull-all -d 3                     # search up to three levels deep
git-pull-all -j 16                    # pull 16 repositories at once (default: 8)
git-pull-all -- --rebase --autostash  # choose the git pull options yourself
```

`git pull-all` works too.

## Behavior

- Pulls use `--no-rebase --ff-only`, even if rebasing is configured: no commits are created or rewritten, and a branch that has diverged is reported as failed. Options after `--` replace this default.
- Uncommitted changes are kept. A pull that would overwrite them fails instead.
- Only the checked-out branch of each repository is pulled.
- Repositories with a detached HEAD or no upstream branch are skipped.
- The search does not continue inside a repository, so submodules and nested repositories are left alone.
- Git and SSH never prompt for credentials. Use a credential helper or `ssh-agent`.
- The exit status is `1` if any pull failed, and `2` for invalid usage.

## Development

```bash
shellcheck git-pull-all tests/run.sh
tests/run.sh
```

To release, update `VERSION` in `git-pull-all` and publish a GitHub release tagged `v<version>`. The publish workflow then updates the Homebrew formula.

## License

[MIT](LICENSE)
