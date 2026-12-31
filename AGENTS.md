# AGENTS.md

macOS bootstrap managed by the lean Bash `dot` CLI.

## Commands

```bash
./scripts/check.sh
./dot/bin/dot doctor
./dot/bin/dot init
./dot/bin/dot update
```

`setup.sh` delegates to `./dot/bin/dot init`.

## Layout

- `dot/bin/dot` — CLI entry point
- `dot/lib/` — shared helpers and command dispatch
- `dot/lib/components/` — `homebrew`, `github`, `git`, `brew-maintenance`, `agent-skills`
- `packages/bundle` — Homebrew Brewfile
- `.agents/skills/` — canonical lean skills (`grill-me`, `create-pr`, `split-to-prs`, `manager`, `issue-triage`)
- `.cursor/skills` and `.claude/skills` — directory symlinks to `../.agents/skills`
- `scripts/install-skills.sh` — copy the five skills into `~/.agents/skills` and `~/.claude/skills`
- `config.env` — local Git identity and maintenance schedule; never commit it

## Rules

- Keep `com.kevinbeier.mac-bootstrap.brew-maintenance` and `~/.local/bin/mac-bootstrap-brew-maintenance` unchanged.
- `dot doctor` is read-only and must fail when a required check fails.
- Keep only the five approved skills. Do not add `.claude/commands` wrappers.
- Use Conventional Commits. Do not edit release-please version tags by hand.
