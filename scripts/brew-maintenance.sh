#!/usr/bin/env bash
set -euo pipefail

if ! command -v brew >/dev/null 2>&1; then
  echo "Homebrew is not installed; skipping maintenance." >&2
  exit 0
fi

brew update
brew upgrade
brew cleanup

