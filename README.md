# .dotfiles

Reproducible macOS developer tooling for a clean-machine setup. It restores tools and configuration, not a full system image.

## First use

1. Install Xcode Command Line Tools.
2. Install Homebrew through the official instructions at [brew.sh](https://brew.sh).
3. Copy `config.env.example` to `config.env` and verify the Git identity and maintenance schedule.
4. Run `./setup.sh` or `./dot/bin/dot init`. The first run installs the packages in `packages/bundle`; later runs converge the machine to the declared state.
5. Authenticate GitHub CLI with `gh auth login --web --git-protocol https`, then rerun setup if it stopped because authentication was missing. Use HTTPS Git remotes with GitHub CLI authentication; this setup does not create or manage SSH keys.

## Commands

`setup.sh` remains the compatibility entry point and delegates to `./dot/bin/dot init`.

```bash
./dot/bin/dot init
./dot/bin/dot update
./dot/bin/dot doctor
./dot/bin/dot help
```

`init`, `update`, and `doctor` accept `--only <comp1,comp2>` and `--skip <comp1,comp2>`. Components are `homebrew`, `github`, `git`, `brew-maintenance`, and `agent-skills`. `dot doctor` is read-only and exits 1 when a required check fails.

## What it automates

- Homebrew packages and applications from `packages/bundle`
- `mole`, a command-line cleanup utility for reviewing reclaimable macOS space
- A weekly local `launchd` job labeled `com.kevinbeier.mac-bootstrap.brew-maintenance` that runs `brew update`, `brew upgrade`, and `brew cleanup`
- Git identity from ignored `config.env` after package installation
- GitHub CLI authentication checks for `github.com`; credential entry stays interactive through `gh auth login`
- Five lean agent skills copied to `~/.agents/skills` (Cursor, Codex, Copilot) and `~/.claude/skills` (Claude Code)
- CI checks for shell syntax, shell quality, Brewfile syntax, declared package availability, and the skill directory symlinks

## Agent skills

Canonical skills live in `.agents/skills`. `.cursor/skills` and `.claude/skills` are directory symlinks to `../.agents/skills`.

| Skill | Purpose |
| --- | --- |
| `grill-me` | Decision interview, one question at a time |
| `create-pr` | Verify, commit, push, and open a ready-for-review PR |
| `split-to-prs` | Split work with a backup branch and reviewable PRs |
| `manager` | Fresh builder/reviewer/fix sessions, worktree isolation, capped review loops |
| `issue-triage` | Read-only issue and PR triage |

Install or refresh them with `./dot/bin/dot init --only agent-skills` or `./scripts/install-skills.sh`. Preview with `./scripts/install-skills.sh --dry-run`. The installer records `.agent-workflow-pack.manifest` so removed pack skills are pruned without touching unrelated user skills. It also removes only the 26 known legacy Claude command wrappers when those files are still short skill wrappers.

## Security limits

No automation can guarantee that a third-party package is free of vulnerabilities. This repository reduces risk with reviewable declarations, no committed secrets, restricted and pinned CI actions, and dependency-update pull requests. Review `packages/bundle` and automation changes before merging.

`brew upgrade` is an update mechanism, not a rollback system. It may update tools across breaking versions. Keep important project environments reproducible with project-level lockfiles and development containers; use Time Machine or other encrypted backups for data recovery. Before adding destructive cleanup commands, run them interactively and review their proposed changes.

## Run checks locally

```bash
./scripts/check.sh
./scripts/install-skills.sh --help
./dot/bin/dot doctor
```

## Commits and releases

Use [Conventional Commits](https://www.conventionalcommits.org/), such as `feat: add a package` or `fix: correct the maintenance schedule`. A `feat` creates a minor release, a `fix` creates a patch release, and `BREAKING CHANGE:` creates a major release.

Every push to `main` runs Release Please, which creates or updates a release pull request with the changelog and version. Merging that release pull request creates the version tag and publishes the GitHub Release. Do not create release tags manually.
