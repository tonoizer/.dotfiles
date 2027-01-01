#!/usr/bin/env bash
set -euo pipefail

repo_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
tmpdir="$(mktemp -d)"
trap 'rm -rf "$tmpdir"' EXIT

export HOME="$tmpdir/home"
export AGENT_SKILLS_HOME="$HOME/.agents/skills"
export CLAUDE_SKILLS_HOME="$HOME/.claude/skills"
export CURSOR_SKILLS_HOME="$HOME/.cursor/skills"
export CLAUDE_COMMANDS_HOME="$HOME/.claude/commands"
mkdir -p "$HOME" "$CLAUDE_COMMANDS_HOME"

# Seed a leftover pack skill and a short legacy Claude wrapper.
mkdir -p "$AGENT_SKILLS_HOME/old-pack-skill"
printf 'old-pack-skill\n' >"$AGENT_SKILLS_HOME/.agent-workflow-pack.manifest"
# Literal `$create-pr` is required to match the legacy wrapper detector.
# shellcheck disable=SC2016
printf 'Use `$create-pr` to open a pull request.\n' >"$CLAUDE_COMMANDS_HOME/create-pr.md"
printf 'custom command that must stay\n' >"$CLAUDE_COMMANDS_HOME/custom.md"

"$repo_dir/dot/bin/dot" init --only agent-skills
"$repo_dir/dot/bin/dot" update --only agent-skills
"$repo_dir/dot/bin/dot" doctor --only agent-skills

required_skills=(grill-me create-pr split-to-prs manager issue-triage)
for target in "$AGENT_SKILLS_HOME" "$CLAUDE_SKILLS_HOME" "$CURSOR_SKILLS_HOME"; do
  for skill in "${required_skills[@]}"; do
    dest="$target/$skill"
    expected="$repo_dir/home/.agents/skills/$skill"
    if [[ ! -L "$dest" ]]; then
      echo "Expected symlink: $dest" >&2
      exit 1
    fi
    if [[ "$(readlink "$dest")" != "$expected" ]]; then
      echo "$dest points to $(readlink "$dest"), expected $expected" >&2
      exit 1
    fi
    if [[ ! -f "$dest/SKILL.md" ]]; then
      echo "Missing SKILL.md through $dest" >&2
      exit 1
    fi
  done
done

if [[ -e "$AGENT_SKILLS_HOME/old-pack-skill" ]]; then
  echo "Removed pack skill was not pruned." >&2
  exit 1
fi
if [[ -e "$CLAUDE_COMMANDS_HOME/create-pr.md" ]]; then
  echo "Legacy Claude wrapper was not removed." >&2
  exit 1
fi
if [[ ! -f "$CLAUDE_COMMANDS_HOME/custom.md" ]]; then
  echo "Custom Claude command was removed." >&2
  exit 1
fi

# Doctor must stay read-only: a missing skill should fail without rewriting homes.
rm -f "$CURSOR_SKILLS_HOME/grill-me"
if "$repo_dir/dot/bin/dot" doctor --only agent-skills; then
  echo "dot doctor succeeded with a missing skill." >&2
  exit 1
fi
if [[ -e "$CURSOR_SKILLS_HOME/grill-me" || -L "$CURSOR_SKILLS_HOME/grill-me" ]]; then
  echo "dot doctor rewrote skill homes." >&2
  exit 1
fi

echo "dot tests passed."
