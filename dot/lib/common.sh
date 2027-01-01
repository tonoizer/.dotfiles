#!/usr/bin/env bash
# Shared paths and helpers for the lean dot CLI.

# These values are read by cli.sh and the component scripts after this file is sourced.
# shellcheck disable=SC2034
DOT_BUNDLE_FILE="$DOT_ROOT/packages/bundle"
# shellcheck disable=SC2034
DOT_APT_FILE="$DOT_ROOT/packages/apt"
DOT_CONFIG_FILE="${DOT_CONFIG_FILE:-$DOT_ROOT/config.env}"
# shellcheck disable=SC2034
DOT_CONFIG_EXAMPLE="$DOT_ROOT/config.env.example"
# shellcheck disable=SC2034
DOT_MAINTENANCE_LABEL="com.kevinbeier.mac-bootstrap.brew-maintenance"
# shellcheck disable=SC2034
DOT_MAINTENANCE_SCRIPT="$DOT_ROOT/dot/lib/brew-maintenance.sh"
# shellcheck disable=SC2034
DOT_MAINTENANCE_LINK="$HOME/.local/bin/mac-bootstrap-brew-maintenance"
# shellcheck disable=SC2034
DOT_AGENT_SKILLS_SOURCE="$DOT_ROOT/home/.agents/skills"
# shellcheck disable=SC2034
DOT_COMPONENT_ORDER="homebrew apt github git brew-maintenance agent-skills"

dot_info() {
  printf '%s\n' "$*"
}

dot_error() {
  printf '%s\n' "$*" >&2
}

dot_have() {
  command -v "$1" >/dev/null 2>&1
}

dot_is_darwin() {
  [[ "$(uname -s)" == "Darwin" ]]
}

dot_is_linux() {
  [[ "$(uname -s)" == "Linux" ]]
}

dot_component_supported() {
  local name="$1"
  case "$name" in
    homebrew|brew-maintenance)
      dot_is_darwin
      ;;
    apt)
      dot_is_linux && dot_have apt-get
      ;;
    github|git|agent-skills)
      return 0
      ;;
    *)
      return 1
      ;;
  esac
}

dot_load_config() {
  if [[ ! -f "$DOT_CONFIG_FILE" ]]; then
    return 1
  fi
  # config.env is machine-local and intentionally untracked.
  # shellcheck source=/dev/null
  source "$DOT_CONFIG_FILE"
}

dot_component_fn() {
  local name="$1"
  local phase="$2"
  local underscored
  underscored="$(printf '%s' "$name" | tr '-' '_')"
  printf 'component_%s_%s' "$underscored" "$phase"
}
