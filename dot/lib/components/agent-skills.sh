#!/usr/bin/env bash
# Agent skills component: copy the five vendored skills into the user skill homes.

DOT_AGENT_SKILLS=(
  grill-me
  create-pr
  split-to-prs
  manager
  issue-triage
)

component_agent_skills_installer() {
  printf '%s\n' "$DOT_ROOT/scripts/install-skills.sh"
}

component_agent_skills_init() {
  local installer
  installer="$(component_agent_skills_installer)"
  if [[ ! -x "$installer" && ! -f "$installer" ]]; then
    dot_error "Missing skills installer: $installer"
    return 1
  fi
  bash "$installer"
}

component_agent_skills_update() {
  component_agent_skills_init
}

component_agent_skills_require_skill() {
  local root="$1"
  local name="$2"
  if [[ ! -f "$root/$name/SKILL.md" ]]; then
    dot_error "Missing skill $name in $root"
    return 1
  fi
}

component_agent_skills_doctor() {
  local status=0
  local name
  local agent_root="$HOME/.agents/skills"
  local claude_root="$HOME/.claude/skills"

  for name in "${DOT_AGENT_SKILLS[@]}"; do
    if ! component_agent_skills_require_skill "$agent_root" "$name"; then
      status=1
    fi
    if ! component_agent_skills_require_skill "$claude_root" "$name"; then
      status=1
    fi
  done

  if [[ "$status" -eq 0 ]]; then
    dot_info "Lean agent skills are installed in $agent_root and $claude_root."
  fi
  return "$status"
}
