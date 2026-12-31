#!/usr/bin/env bash
set -euo pipefail

# Lean copy-installer for the five vendored agent skills.
# Copies into ~/.agents/skills and ~/.claude/skills, prunes only names recorded
# in .agent-workflow-pack.manifest, and removes known legacy Claude wrappers.

usage() {
  cat <<'EOF'
Install or update this repository's lean agent skills for the current user.

Usage:
  scripts/install-skills.sh [options]

Options:
  --dry-run    Show what would change.
  -h, --help   Show this help.

Targets:
  $HOME/.agents/skills    Read by Cursor, Codex, and Copilot
  $HOME/.claude/skills    Read by Claude Code

The script writes .agent-workflow-pack.manifest in each target so later runs
prune only skills previously installed by this pack. Unrelated user skills stay
untouched. Known legacy wrappers in $HOME/.claude/commands are removed only
when the filename is one of the 26 historical pack commands and the file is a
short skill wrapper.
EOF
}

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source_skills="$repo_root/.agents/skills"
agent_skills_home="${AGENT_SKILLS_HOME:-$HOME/.agents/skills}"
claude_skills_home="${CLAUDE_SKILLS_HOME:-$HOME/.claude/skills}"
claude_commands_home="${CLAUDE_COMMANDS_HOME:-$HOME/.claude/commands}"
manifest_name=".agent-workflow-pack.manifest"
dry_run=0

required_skills=(
  grill-me
  create-pr
  split-to-prs
  manager
  issue-triage
)

legacy_command_files=(
  atomic-commits.md
  babysit.md
  bug.md
  ci-fix.md
  code-review.md
  create-pr.md
  debug.md
  explain.md
  git-finish.md
  grilling.md
  grill-me.md
  humanizer.md
  implement.md
  loop.md
  manager.md
  monitor-ci-and-fix.md
  readout.md
  release-pr.md
  repo-guardrails.md
  resolve-conflicts.md
  review-pr.md
  safe-change.md
  simplify.md
  split-to-prs.md
  teach.md
  triage.md
)

while [[ $# -gt 0 ]]; do
  case "$1" in
    --dry-run)
      dry_run=1
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      printf 'Unknown option: %s\n\n' "$1" >&2
      usage >&2
      exit 2
      ;;
  esac
  shift
done

if [[ ! -d "$source_skills" ]]; then
  printf 'Missing source skills directory: %s\n' "$source_skills" >&2
  exit 1
fi

run() {
  if [[ "$dry_run" -eq 1 ]]; then
    printf '+'
    printf ' %q' "$@"
    printf '\n'
  else
    "$@"
  fi
}

skill_is_required() {
  local needle="$1"
  local name
  for name in "${required_skills[@]}"; do
    if [[ "$name" == "$needle" ]]; then
      return 0
    fi
  done
  return 1
}

write_manifest() {
  local target="$1"
  local manifest="$target/$manifest_name"
  if [[ "$dry_run" -eq 1 ]]; then
    printf '+ write %s\n' "$manifest"
    return 0
  fi
  printf '%s\n' "${required_skills[@]}" >"$manifest"
}

prune_removed_skills() {
  local target="$1"
  local manifest="$target/$manifest_name"
  local old_name

  [[ -f "$manifest" ]] || return 0

  while IFS= read -r old_name || [[ -n "$old_name" ]]; do
    [[ -n "$old_name" ]] || continue
    if skill_is_required "$old_name"; then
      continue
    fi
    if [[ -e "$target/$old_name" ]]; then
      run rm -rf "$target/$old_name"
    fi
  done <"$manifest"
}

install_skills_to() {
  local target="$1"
  local name
  local dest

  printf 'Installing skills to %s\n' "$target"
  run mkdir -p "$target"
  prune_removed_skills "$target"

  for name in "${required_skills[@]}"; do
    if [[ ! -f "$source_skills/$name/SKILL.md" ]]; then
      printf 'Missing skill: %s\n' "$source_skills/$name/SKILL.md" >&2
      exit 1
    fi
    dest="$target/$name"
    run rm -rf "$dest"
    run mkdir -p "$dest"
    run cp -R "$source_skills/$name/." "$dest/"
  done

  write_manifest "$target"
}

is_legacy_wrapper() {
  local file="$1"
  local size

  [[ -f "$file" && ! -L "$file" ]] || return 1
  size="$(wc -c <"$file" | tr -d '[:space:]')"
  [[ "$size" -le 1024 ]] || return 1
  # Wrapper files contain a literal `$skill` invocation; single quotes are required.
  # shellcheck disable=SC2016
  grep -Eq 'Use `\$[A-Za-z0-9-]+`' "$file"
}

cleanup_legacy_commands() {
  local target="$1"
  local filename
  local path

  [[ -d "$target" ]] || return 0

  printf 'Checking legacy Claude command wrappers in %s\n' "$target"
  for filename in "${legacy_command_files[@]}"; do
    path="$target/$filename"
    if [[ ! -e "$path" ]]; then
      continue
    fi
    if is_legacy_wrapper "$path"; then
      run rm -f "$path"
    else
      printf 'Leaving custom command in place: %s\n' "$path"
    fi
  done
}

install_skills_to "$agent_skills_home"
install_skills_to "$claude_skills_home"
cleanup_legacy_commands "$claude_commands_home"

printf 'Done.\n'
