#!/usr/bin/env bash
# Install the five skills from home/.agents/skills into the user skill homes.

DOT_AGENT_SKILLS=(
  grill-me
  create-pr
  split-to-prs
  manager
  issue-triage
)

DOT_AGENT_SKILLS_SOURCE="${DOT_AGENT_SKILLS_SOURCE:-$DOT_ROOT/home/.agents/skills}"
DOT_AGENT_SKILLS_MANIFEST=".agent-workflow-pack.manifest"

DOT_AGENT_SKILLS_LEGACY_COMMANDS=(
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

component_agent_skills_targets() {
  printf '%s\n' \
    "${AGENT_SKILLS_HOME:-$HOME/.agents/skills}" \
    "${CLAUDE_SKILLS_HOME:-$HOME/.claude/skills}" \
    "${CURSOR_SKILLS_HOME:-$HOME/.cursor/skills}"
}

component_agent_skills_is_required() {
  local needle="$1"
  local name
  for name in "${DOT_AGENT_SKILLS[@]}"; do
    if [[ "$name" == "$needle" ]]; then
      return 0
    fi
  done
  return 1
}

component_agent_skills_require_source() {
  local name
  if [[ ! -d "$DOT_AGENT_SKILLS_SOURCE" ]]; then
    dot_error "Missing source skills directory: $DOT_AGENT_SKILLS_SOURCE"
    return 1
  fi
  for name in "${DOT_AGENT_SKILLS[@]}"; do
    if [[ ! -f "$DOT_AGENT_SKILLS_SOURCE/$name/SKILL.md" ]]; then
      dot_error "Missing skill: $DOT_AGENT_SKILLS_SOURCE/$name/SKILL.md"
      return 1
    fi
  done
}

component_agent_skills_prune() {
  local target="$1"
  local manifest="$target/$DOT_AGENT_SKILLS_MANIFEST"
  local old_name

  [[ -f "$manifest" ]] || return 0

  while IFS= read -r old_name || [[ -n "$old_name" ]]; do
    [[ -n "$old_name" ]] || continue
    if component_agent_skills_is_required "$old_name"; then
      continue
    fi
    if [[ -e "$target/$old_name" || -L "$target/$old_name" ]]; then
      rm -rf "${target:?}/${old_name:?}"
    fi
  done <"$manifest"
}

component_agent_skills_link_one() {
  local source_dir="$1"
  local dest="$2"

  if [[ -L "$dest" && "$(readlink "$dest")" == "$source_dir" && -f "$dest/SKILL.md" ]]; then
    return 0
  fi

  rm -rf "$dest"
  ln -s "$source_dir" "$dest"
}

component_agent_skills_install_to() {
  local target="$1"
  local name
  local source_dir

  mkdir -p "$target"
  component_agent_skills_prune "$target"

  for name in "${DOT_AGENT_SKILLS[@]}"; do
    source_dir="$DOT_AGENT_SKILLS_SOURCE/$name"
    component_agent_skills_link_one "$source_dir" "$target/$name"
  done

  printf '%s\n' "${DOT_AGENT_SKILLS[@]}" >"$target/$DOT_AGENT_SKILLS_MANIFEST"
}

component_agent_skills_is_legacy_wrapper() {
  local file="$1"
  local size

  [[ -f "$file" && ! -L "$file" ]] || return 1
  size="$(wc -c <"$file" | tr -d '[:space:]')"
  [[ "$size" -le 1024 ]] || return 1
  # Wrapper files contain a literal `$skill` invocation; single quotes are required.
  # shellcheck disable=SC2016
  grep -Eq 'Use `\$[A-Za-z0-9-]+`' "$file"
}

component_agent_skills_cleanup_legacy_commands() {
  local target="${CLAUDE_COMMANDS_HOME:-$HOME/.claude/commands}"
  local filename
  local path

  [[ -d "$target" ]] || return 0

  for filename in "${DOT_AGENT_SKILLS_LEGACY_COMMANDS[@]}"; do
    path="$target/$filename"
    if [[ ! -e "$path" ]]; then
      continue
    fi
    if component_agent_skills_is_legacy_wrapper "$path"; then
      rm -f "$path"
    fi
  done
}

component_agent_skills_init() {
  local target

  component_agent_skills_require_source || return 1

  while IFS= read -r target; do
    component_agent_skills_install_to "$target"
  done < <(component_agent_skills_targets)

  component_agent_skills_cleanup_legacy_commands
  dot_info "Linked lean agent skills from $DOT_AGENT_SKILLS_SOURCE."
}

component_agent_skills_update() {
  component_agent_skills_init
}

component_agent_skills_require_skill() {
  local root="$1"
  local name="$2"
  local dest="$root/$name"
  local expected="$DOT_AGENT_SKILLS_SOURCE/$name"

  if [[ ! -L "$dest" ]]; then
    dot_error "Missing skill link $name in $root"
    return 1
  fi
  if [[ "$(readlink "$dest")" != "$expected" ]]; then
    dot_error "Skill $name in $root does not link to $expected"
    return 1
  fi
  if [[ ! -f "$dest/SKILL.md" ]]; then
    dot_error "Missing skill $name in $root"
    return 1
  fi
}

component_agent_skills_doctor() {
  local status=0
  local name
  local target

  if ! component_agent_skills_require_source; then
    return 1
  fi

  while IFS= read -r target; do
    for name in "${DOT_AGENT_SKILLS[@]}"; do
      if ! component_agent_skills_require_skill "$target" "$name"; then
        status=1
      fi
    done
  done < <(component_agent_skills_targets)

  if [[ "$status" -eq 0 ]]; then
    dot_info "Lean agent skills are linked into ~/.agents/skills, ~/.claude/skills, and ~/.cursor/skills."
  fi
  return "$status"
}
