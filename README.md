# mac-bootstrap

Reproducible macOS developer tooling for a clean-machine setup. It deliberately restores tools and configuration, not a full system image.

## First use

1. Install Xcode Command Line Tools.
2. Install Homebrew through the official instructions at [brew.sh](https://brew.sh).
3. Copy `config.env.example` to `config.env` and verify the Git identity and maintenance schedule.
4. Run `./setup.sh`. The first run installs the Brewfile packages; subsequent runs converge the machine to the declared state.
5. Authenticate GitHub CLI with `gh auth login --web --git-protocol https`, then rerun `./setup.sh` if setup stopped because authentication was missing. Use HTTPS Git remotes with GitHub CLI authentication; this setup does not create or manage SSH keys.

## Entry point and helpers

`setup.sh` is the single root-level entry point so a new machine has one documented command that performs provisioning in the required order. The scripts under `scripts/` are internal, reusable helpers for scheduled maintenance, launchd installation, and shared validation; they are called by setup or CI rather than serving as separate setup paths.

## What it automates

- Homebrew packages and applications from `Brewfile`
- `mole`, a command-line cleanup utility for reviewing reclaimable macOS space
- A weekly local `launchd` job that runs `brew update`, `brew upgrade`, and `brew cleanup`
- Git identity only after package installation; until then Git cannot infer an identity
- GitHub CLI authentication checks for `github.com`; credential entry remains interactive through `gh auth login`
- CI checks for shell syntax, shell quality, Brewfile syntax, and declared package availability

## Security limits

No automation can guarantee that a third-party package is free of vulnerabilities. This repository reduces risk with reviewable declarations, no committed secrets, restricted and pinned CI actions, and dependency-update pull requests. Review Brewfile and automation changes before merging.

`brew upgrade` is intentionally an update mechanism, not a rollback system. It may update tools across breaking versions. Keep important project environments reproducible with project-level lockfiles and development containers; use Time Machine or other encrypted backups for data recovery. Before adding destructive cleanup commands, run them interactively and review their proposed changes.

## Run checks locally

```bash
./scripts/check.sh
```

## Commits and releases

Use [Conventional Commits](https://www.conventionalcommits.org/), such as `feat: add a package` or `fix: correct the maintenance schedule`. A `feat` creates a minor release, a `fix` creates a patch release, and `BREAKING CHANGE:` creates a major release.

Every push to `main` runs Release Please, which creates or updates a release pull request with the changelog and version. Merging that release pull request creates the version tag and publishes the GitHub Release. Do not create release tags manually.
