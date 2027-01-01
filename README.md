# .dotfiles

Bootstrap for macOS and Debian/Ubuntu (including Linux agents), managed by the lean Bash `dot` CLI. Inspired by [Dillon Mulroy's dotfiles](https://github.com/dmmulroy/.dotfiles).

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

macOS:

- `homebrew` packages from `packages/bundle`
- `github` CLI authentication check for `github.com`
- `git` identity from ignored `config.env` and `home/.config/git/` linked into `~/.config/git/`
- `macos-defaults` from `home/.config/macos/defaults.conf`
- `brew-maintenance` weekly LaunchAgent `com.kevinbeier.mac-bootstrap.brew-maintenance`
- `agent-skills` from `home/.agents/skills/` into `~/.agents/skills`, `~/.claude/skills`, and `~/.cursor/skills`

Linux / Debian / Ubuntu agents:

- `apt` packages from `packages/apt`
- `github`, `git`, and `agent-skills`

## Layout

- `dot/` — CLI (`init`, `update`, `doctor`)
- `home/` — files linked into `$HOME`
- `home/.config/git/` — Git config and global ignore
- `home/.config/macos/defaults.conf` — macOS `defaults` settings
- `packages/bundle` — macOS Homebrew packages
- `packages/apt` — Debian/Ubuntu and Linux agent packages
