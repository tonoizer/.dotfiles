#!/usr/bin/env bash
# Command dispatch, help text, and --only/--skip filtering for init, update, and doctor.

# Dynamic component paths are resolved from DOT_LIB at runtime.
# shellcheck source=components/homebrew.sh disable=SC1091
source "$DOT_LIB/components/homebrew.sh"
# shellcheck source=components/apt.sh disable=SC1091
source "$DOT_LIB/components/apt.sh"
# shellcheck source=components/github.sh disable=SC1091
source "$DOT_LIB/components/github.sh"
# shellcheck source=components/git.sh disable=SC1091
source "$DOT_LIB/components/git.sh"
# shellcheck source=components/macos-defaults.sh disable=SC1091
source "$DOT_LIB/components/macos-defaults.sh"
# shellcheck source=components/brew-maintenance.sh disable=SC1091
source "$DOT_LIB/components/brew-maintenance.sh"
# shellcheck source=components/agent-skills.sh disable=SC1091
source "$DOT_LIB/components/agent-skills.sh"

dot_usage() {
  cat <<'EOF'
Usage: dot <command> [options]

Commands:
  init      Install and configure selected components
  update    Refresh selected components toward the declared state
  doctor    Read-only health checks; exits 1 on any critical failure
  help      Show this help

Options for init, update, and doctor:
  --only <comp1,comp2>   Run only the named components
  --skip <comp1,comp2>   Skip the named components

Components: homebrew, apt, github, git, macos-defaults, brew-maintenance, agent-skills
EOF
}

dot_order_contains() {
  local needle="$1"
  local name
  for name in $DOT_COMPONENT_ORDER; do
    if [[ "$name" == "$needle" ]]; then
      return 0
    fi
  done
  return 1
}

dot_csv_contains() {
  local csv="$1"
  local needle="$2"
  local item
  local old_ifs="$IFS"
  IFS=','
  # Intentional word splitting of the comma-separated component list.
  # shellcheck disable=SC2086
  set -- $csv
  IFS="$old_ifs"
  for item in "$@"; do
    if [[ "$item" == "$needle" ]]; then
      return 0
    fi
  done
  return 1
}

dot_validate_component_list() {
  local csv="$1"
  local flag="$2"
  local item
  local old_ifs="$IFS"

  if [[ -z "$csv" ]]; then
    dot_error "$flag requires a comma-separated component list."
    return 1
  fi

  IFS=','
  # shellcheck disable=SC2086
  set -- $csv
  IFS="$old_ifs"
  for item in "$@"; do
    if [[ -z "$item" ]]; then
      dot_error "$flag contains an empty component name."
      return 1
    fi
    if ! dot_order_contains "$item"; then
      dot_error "Unknown component '$item' in $flag."
      return 1
    fi
  done
}

dot_parse_filters() {
  DOT_ONLY=""
  DOT_SKIP=""

  while [[ $# -gt 0 ]]; do
    case "$1" in
      --only)
        [[ $# -ge 2 ]] || { dot_error "--only requires a comma-separated component list."; return 1; }
        DOT_ONLY="$2"
        shift 2
        ;;
      --only=*)
        DOT_ONLY="${1#--only=}"
        shift
        ;;
      --skip)
        [[ $# -ge 2 ]] || { dot_error "--skip requires a comma-separated component list."; return 1; }
        DOT_SKIP="$2"
        shift 2
        ;;
      --skip=*)
        DOT_SKIP="${1#--skip=}"
        shift
        ;;
      --help|-h)
        dot_usage
        exit 0
        ;;
      *)
        dot_error "Unknown option: $1"
        return 1
        ;;
    esac
  done

  if [[ -n "$DOT_ONLY" ]]; then
    dot_validate_component_list "$DOT_ONLY" "--only" || return 1
  fi
  if [[ -n "$DOT_SKIP" ]]; then
    dot_validate_component_list "$DOT_SKIP" "--skip" || return 1
  fi
}

dot_component_selected() {
  local name="$1"
  if [[ -n "$DOT_ONLY" ]] && ! dot_csv_contains "$DOT_ONLY" "$name"; then
    return 1
  fi
  if [[ -n "$DOT_SKIP" ]] && dot_csv_contains "$DOT_SKIP" "$name"; then
    return 1
  fi
  return 0
}

dot_run_phase() {
  local phase="$1"
  local name
  local fn
  local ran=0
  local status=0

  for name in $DOT_COMPONENT_ORDER; do
    if ! dot_component_selected "$name"; then
      continue
    fi
    if ! dot_component_supported "$name"; then
      if [[ -n "$DOT_ONLY" ]]; then
        dot_error "Component '$name' is not available on this platform."
        return 1
      fi
      continue
    fi
    ran=1
    fn="$(dot_component_fn "$name" "$phase")"
    dot_info "==> $name ($phase)"
    if ! "$fn"; then
      status=1
      if [[ "$phase" != "doctor" ]]; then
        return 1
      fi
    fi
  done

  if [[ "$ran" -eq 0 ]]; then
    dot_error "No components selected."
    return 1
  fi

  return "$status"
}

dot_cmd_init() {
  dot_parse_filters "$@" || return 1
  dot_run_phase init
}

dot_cmd_update() {
  dot_parse_filters "$@" || return 1
  dot_run_phase update
}

dot_cmd_doctor() {
  local status=0
  dot_parse_filters "$@" || return 1
  dot_run_phase doctor || status=$?
  if [[ "$status" -ne 0 ]]; then
    dot_error "dot doctor found critical problems."
    return 1
  fi
  dot_info "dot doctor: all selected checks passed."
}

dot_main() {
  local command="${1:-help}"
  if [[ $# -gt 0 ]]; then
    shift
  fi

  case "$command" in
    init)
      dot_cmd_init "$@"
      ;;
    update)
      dot_cmd_update "$@"
      ;;
    doctor)
      dot_cmd_doctor "$@"
      ;;
    help|--help|-h)
      dot_usage
      ;;
    *)
      dot_error "Unknown command: $command"
      dot_usage >&2
      return 1
      ;;
  esac
}
