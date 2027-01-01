# AGENTS.md

macOS and Debian/Ubuntu bootstrap managed by `dot`.

## Commands

```bash
./scripts/check.sh
./dot/bin/dot doctor
```

## Invariants

- Keep `com.kevinbeier.mac-bootstrap.brew-maintenance` and `~/.local/bin/mac-bootstrap-brew-maintenance` unchanged.
- `dot doctor` is read-only and must fail when a required check fails.
- Never commit `config.env` or secrets.
- Keep only the five approved skills under `home/.agents/skills/`: `grill-me`, `create-pr`, `split-to-prs`, `manager`, `issue-triage`.
- macOS packages live in `packages/bundle`; Linux/agent packages live in `packages/apt`.
