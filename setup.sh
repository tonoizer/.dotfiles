#!/usr/bin/env bash
set -euo pipefail

# User-facing entry point: install and configure the complete bootstrap in order.
# Keeping this orchestration at the repository root gives first-time users one safe command.
repo_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
config_file="$repo_dir/config.env"

if ! xcode-select -p >/dev/null 2>&1; then
  echo "Installing Xcode Command Line Tools..."
  xcode-select --install
  echo "Finish the macOS installer, then run this script again."
  exit 1
fi

# Never allow Git to invent an address from the host name.
git config --global user.useConfigOnly true

if ! command -v brew >/dev/null 2>&1; then
  echo "Homebrew is not installed. Install it from https://brew.sh, then rerun this script."
  exit 1
fi

brew bundle --file "$repo_dir/Brewfile"

if ! command -v gh >/dev/null 2>&1; then
  echo "GitHub CLI (gh) is not available after Homebrew installation."
  echo "Install it with: brew install gh"
  exit 1
fi

if ! gh auth status --hostname github.com >/dev/null 2>&1; then
  echo "GitHub CLI is not authenticated for github.com."
  echo "Run 'gh auth login --web --git-protocol https' interactively, then rerun ./setup.sh."
  exit 1
fi

if [[ ! -f "$config_file" ]]; then
  cp "$repo_dir/config.env.example" "$config_file"
  echo "Created config.env. Review it, then run this script again."
  exit 1
fi

# shellcheck source=/dev/null
source "$config_file"
: "${GIT_USER_NAME:?GIT_USER_NAME is required in config.env}"
: "${GIT_USER_EMAIL:?GIT_USER_EMAIL is required in config.env}"

git config --global user.name "$GIT_USER_NAME"
git config --global user.email "$GIT_USER_EMAIL"
git config --global user.useConfigOnly true
git config --local --unset-all user.name 2>/dev/null || true
git config --local --unset-all user.email 2>/dev/null || true

"$repo_dir/scripts/install-brew-launch-agent.sh" "$config_file"
"$repo_dir/scripts/check.sh"
