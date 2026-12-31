#!/usr/bin/env bash
set -euo pipefail

# Repository validation helper: share shell, ShellCheck, and Brewfile checks between local use and CI.
# Machine health belongs to `dot doctor`; this script stays runnable on a clean checkout.
repo_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

shell_files=(
  "$repo_dir/setup.sh"
  "$repo_dir/dot/bin/dot"
  "$repo_dir/scripts/"*.sh
  "$repo_dir/dot/lib/"*.sh
  "$repo_dir/dot/lib/components/"*.sh
)

for script in "${shell_files[@]}"; do
  bash -n "$script"
done

if command -v shellcheck >/dev/null 2>&1; then
  shellcheck -x "${shell_files[@]}"
else
  echo "shellcheck is required for repository checks." >&2
  exit 1
fi

if [[ ! -f "$repo_dir/packages/bundle" ]]; then
  echo "Missing packages/bundle." >&2
  exit 1
fi

if command -v ruby >/dev/null 2>&1; then
  ruby -c "$repo_dir/packages/bundle" >/dev/null
fi

if command -v brew >/dev/null 2>&1; then
  brew bundle list --all --file "$repo_dir/packages/bundle" >/dev/null
fi

echo "Bootstrap checks passed."
