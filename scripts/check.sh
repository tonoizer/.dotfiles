#!/usr/bin/env bash
set -euo pipefail

repo_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

required_skills=(
  grill-me
  create-pr
  split-to-prs
  manager
  issue-triage
)

shell_files=(
  "$repo_dir/dot/bin/dot"
  "$repo_dir/scripts/check.sh"
  "$repo_dir/dot/lib/"*.sh
  "$repo_dir/dot/lib/components/"*.sh
  "$repo_dir/dot/tests/"*.sh
  "$repo_dir/home/.agents/skills/issue-triage/scripts/github-activity.sh"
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

if ! command -v ruby >/dev/null 2>&1; then
  echo "ruby is required to validate packages/bundle." >&2
  exit 1
fi
ruby -c "$repo_dir/packages/bundle" >/dev/null

if command -v brew >/dev/null 2>&1; then
  brew bundle list --all --file "$repo_dir/packages/bundle" >/dev/null
fi

if [[ ! -f "$repo_dir/home/.config/git/config" ]]; then
  echo "Missing home/.config/git/config." >&2
  exit 1
fi
if [[ ! -f "$repo_dir/home/.config/git/ignore" ]]; then
  echo "Missing home/.config/git/ignore." >&2
  exit 1
fi
if ! git config --file "$repo_dir/home/.config/git/config" --list >/dev/null; then
  echo "home/.config/git/config is not valid Git config syntax." >&2
  exit 1
fi
if git config --file "$repo_dir/home/.config/git/config" --get user.name >/dev/null 2>&1 \
  || git config --file "$repo_dir/home/.config/git/config" --get user.email >/dev/null 2>&1; then
  echo "home/.config/git/config must not contain user.name or user.email." >&2
  exit 1
fi

if [[ ! -f "$repo_dir/home/.config/macos/defaults.conf" ]]; then
  echo "Missing home/.config/macos/defaults.conf." >&2
  exit 1
fi

# DOT_ROOT is read by common.sh after this file is sourced.
# shellcheck disable=SC2034
DOT_ROOT="$repo_dir"
# Dynamic library paths are resolved from the repository root.
# shellcheck source=/dev/null
source "$repo_dir/dot/lib/common.sh"
# shellcheck source=/dev/null
source "$repo_dir/dot/lib/components/macos-defaults.sh"
if ! parsed_defaults="$(dot_parse_macos_defaults "$repo_dir/home/.config/macos/defaults.conf")"; then
  echo "home/.config/macos/defaults.conf failed DOMAIN KEY TYPE VALUE validation." >&2
  exit 1
fi
if ! grep -q $'^NSGlobalDomain\tAppleShowAllExtensions\tbool\ttrue$' <<<"$parsed_defaults"; then
  echo "home/.config/macos/defaults.conf must enable AppleShowAllExtensions." >&2
  exit 1
fi
if ! grep -q $'^com.apple.dock\tautohide\tbool\ttrue$' <<<"$parsed_defaults"; then
  echo "home/.config/macos/defaults.conf must enable Dock autohide." >&2
  exit 1
fi

if [[ ! -f "$repo_dir/packages/apt" ]]; then
  echo "Missing packages/apt." >&2
  exit 1
fi

apt_count=0
while IFS= read -r line || [[ -n "$line" ]]; do
  name="${line%%#*}"
  name="${name#"${name%%[![:space:]]*}"}"
  name="${name%"${name##*[![:space:]]}"}"
  [[ -n "$name" ]] || continue
  if [[ ! "$name" =~ ^[a-z0-9][a-z0-9+.-]+$ ]]; then
    echo "Invalid Debian package name in packages/apt: $name" >&2
    exit 1
  fi
  apt_count=$((apt_count + 1))
done <"$repo_dir/packages/apt"

if [[ "$apt_count" -eq 0 ]]; then
  echo "packages/apt must list at least one package." >&2
  exit 1
fi

for leftover in \
  "$repo_dir/.agents" \
  "$repo_dir/.claude" \
  "$repo_dir/.cursor" \
  "$repo_dir/setup.sh" \
  "$repo_dir/scripts/install-skills.sh" \
  "$repo_dir/CHANGELOG.md" \
  "$repo_dir/SECURITY.md" \
  "$repo_dir/THIRD_PARTY_NOTICES.md" \
  "$repo_dir/version.txt" \
  "$repo_dir/release-please-config.json" \
  "$repo_dir/.release-please-manifest.json" \
  "$repo_dir/.github/workflows/release-please.yml" \
  "$repo_dir/Brewfile"
do
  if [[ -e "$leftover" || -L "$leftover" ]]; then
    echo "Obsolete path still present: $leftover" >&2
    exit 1
  fi
done

if grep -R -n -E 'release-please|version\.txt' \
  "$repo_dir/.github" \
  "$repo_dir/dot" \
  "$repo_dir/README.md" \
  "$repo_dir/AGENTS.md" \
  "$repo_dir/config.env.example" \
  >/dev/null 2>&1; then
  echo "Stale release-please or version.txt reference found." >&2
  exit 1
fi

if ! grep -q 'com.kevinbeier.mac-bootstrap.brew-maintenance' "$repo_dir/dot/lib/common.sh"; then
  echo "LaunchAgent label must stay com.kevinbeier.mac-bootstrap.brew-maintenance." >&2
  exit 1
fi
if ! grep -q 'mac-bootstrap-brew-maintenance' "$repo_dir/dot/lib/common.sh"; then
  echo "Maintenance binary path must stay ~/.local/bin/mac-bootstrap-brew-maintenance." >&2
  exit 1
fi

skills_root="$repo_dir/home/.agents/skills"
for skill in "${required_skills[@]}"; do
  if [[ ! -f "$skills_root/$skill/SKILL.md" ]]; then
    echo "Missing skill: home/.agents/skills/$skill/SKILL.md" >&2
    exit 1
  fi
done

extra_skill=""
for skill_dir in "$skills_root/"*; do
  [[ -d "$skill_dir" ]] || continue
  skill_name="$(basename "$skill_dir")"
  keep=0
  for skill in "${required_skills[@]}"; do
    if [[ "$skill_name" == "$skill" ]]; then
      keep=1
      break
    fi
  done
  if [[ "$keep" -eq 0 ]]; then
    extra_skill="$skill_name"
    break
  fi
done
if [[ -n "$extra_skill" ]]; then
  echo "Unexpected skill in home/.agents/skills: $extra_skill" >&2
  exit 1
fi

if [[ -d "$repo_dir/.claude/commands" || -d "$repo_dir/home/.claude/commands" ]]; then
  echo "Do not vendor .claude/commands; skills are the source of truth." >&2
  exit 1
fi

"$repo_dir/dot/tests/run.sh"

echo "Bootstrap checks passed."
