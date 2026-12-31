#!/usr/bin/env bash
set -euo pipefail

# Repository validation helper: share shell, ShellCheck, and Brewfile checks between local use and CI.
# Machine health belongs to `dot doctor`; this script stays runnable on a clean checkout.
repo_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

required_skills=(
  grill-me
  create-pr
  split-to-prs
  manager
  issue-triage
)

shell_files=(
  "$repo_dir/setup.sh"
  "$repo_dir/dot/bin/dot"
  "$repo_dir/scripts/"*.sh
  "$repo_dir/dot/lib/"*.sh
  "$repo_dir/dot/lib/components/"*.sh
  "$repo_dir/.agents/skills/issue-triage/scripts/github-activity.sh"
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

expected_skills_link="../.agents/skills"
for link in "$repo_dir/.cursor/skills" "$repo_dir/.claude/skills"; do
  if [[ ! -L "$link" ]]; then
    echo "$link must be a directory symlink to $expected_skills_link." >&2
    exit 1
  fi
  actual_link="$(readlink "$link")"
  if [[ "$actual_link" != "$expected_skills_link" ]]; then
    echo "$link points to $actual_link, expected $expected_skills_link." >&2
    exit 1
  fi
done

for skill in "${required_skills[@]}"; do
  if [[ ! -f "$repo_dir/.agents/skills/$skill/SKILL.md" ]]; then
    echo "Missing skill: .agents/skills/$skill/SKILL.md" >&2
    exit 1
  fi
done

extra_skill=""
for skill_dir in "$repo_dir/.agents/skills/"*; do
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
  echo "Unexpected skill in .agents/skills: $extra_skill" >&2
  exit 1
fi

if [[ -d "$repo_dir/.claude/commands" ]]; then
  echo "Do not vendor .claude/commands; skills are the source of truth." >&2
  exit 1
fi

echo "Bootstrap checks passed."
