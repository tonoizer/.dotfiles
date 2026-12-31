#!/usr/bin/env bash
# Weekly Homebrew maintenance: preserve the existing launchd label and ~/.local/bin symlink.

component_brew_maintenance_enabled() {
  if ! dot_load_config; then
    dot_error "Missing $DOT_CONFIG_FILE. Copy config.env.example to config.env, review it, then retry."
    return 1
  fi
  [[ "${ENABLE_WEEKLY_BREW_UPDATE:-true}" == "true" ]]
}

component_brew_maintenance_init() {
  "$DOT_ROOT/scripts/install-brew-launch-agent.sh" "$DOT_CONFIG_FILE"
}

component_brew_maintenance_update() {
  component_brew_maintenance_init
}

component_brew_maintenance_doctor() {
  local plist="$HOME/Library/LaunchAgents/${DOT_MAINTENANCE_LABEL}.plist"
  local status=0

  if ! component_brew_maintenance_enabled; then
    if [[ ! -f "$DOT_CONFIG_FILE" ]]; then
      return 1
    fi
    dot_info "Weekly Homebrew maintenance is disabled in config.env."
    return 0
  fi

  if [[ ! -f "$DOT_MAINTENANCE_SCRIPT" ]]; then
    dot_error "Missing maintenance script: $DOT_MAINTENANCE_SCRIPT"
    status=1
  fi

  if [[ ! -L "$DOT_MAINTENANCE_LINK" ]]; then
    dot_error "Missing maintenance symlink: $DOT_MAINTENANCE_LINK"
    status=1
  elif [[ "$(readlink "$DOT_MAINTENANCE_LINK")" != "$DOT_MAINTENANCE_SCRIPT" ]]; then
    dot_error "Maintenance symlink does not point at $DOT_MAINTENANCE_SCRIPT"
    status=1
  fi

  if [[ ! -f "$plist" ]]; then
    dot_error "Missing launchd plist: $plist"
    status=1
  elif ! grep -q "$DOT_MAINTENANCE_LABEL" "$plist"; then
    dot_error "Launchd plist does not use label $DOT_MAINTENANCE_LABEL"
    status=1
  fi

  if dot_is_darwin; then
    if ! launchctl print "gui/$(id -u)/$DOT_MAINTENANCE_LABEL" >/dev/null 2>&1; then
      dot_error "launchd job $DOT_MAINTENANCE_LABEL is not loaded."
      status=1
    fi
  fi

  if [[ "$status" -eq 0 ]]; then
    dot_info "Weekly Homebrew maintenance job is installed."
  fi
  return "$status"
}
