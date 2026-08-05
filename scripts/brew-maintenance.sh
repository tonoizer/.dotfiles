#!/usr/bin/env bash
set -euo pipefail

# Internal launchd helper: keep recurring Homebrew maintenance separate from initial setup.
# The dedicated script makes the scheduled command small, reusable, and easy to review.
if ! command -v brew >/dev/null 2>&1; then
  echo "Homebrew is not installed; skipping maintenance." >&2
  exit 0
fi

brew update
brew upgrade
brew cleanup
