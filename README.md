# .dotfiles

macOS bootstrap managed by the lean Bash `dot` CLI. Inspired by [Dillon Mulroy's dotfiles](https://github.com/dmmulroy/.dotfiles).

## Quickstart

```bash
git clone https://github.com/tonoizer/.dotfiles.git
cd .dotfiles
cp config.env.example config.env
./dot/bin/dot init
./dot/bin/dot update
./dot/bin/dot doctor
```

## What `dot init` installs

- `homebrew` packages from `packages/bundle`
- `github` CLI authentication check for `github.com`
- `git` identity from ignored `config.env`
- `brew-maintenance` weekly LaunchAgent `com.kevinbeier.mac-bootstrap.brew-maintenance`
- `agent-skills` from `home/.agents/skills/` into `~/.agents/skills`, `~/.claude/skills`, and `~/.cursor/skills`

## Layout

- `dot/` — CLI (`init`, `update`, `doctor`)
- `home/` — files linked into `$HOME`
- `packages/` — Homebrew Brewfile
