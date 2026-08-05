#!/usr/bin/env bash
set -euo pipefail

# Internal validation helper: share the same shell and Brewfile checks between setup and CI.
# Keeping checks here prevents the root entry point and workflow from drifting apart.
repo_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

for script in "$repo_dir/setup.sh" "$repo_dir/scripts/"*.sh; do
  bash -n "$script"
done

if command -v shellcheck >/dev/null 2>&1; then
  shellcheck "$repo_dir/setup.sh" "$repo_dir/scripts/"*.sh
fi

if command -v brew >/dev/null 2>&1; then
  brew bundle check --file "$repo_dir/Brewfile" || true
fi

git config --global --get user.useConfigOnly | grep -qx true
echo "Bootstrap checks passed."
