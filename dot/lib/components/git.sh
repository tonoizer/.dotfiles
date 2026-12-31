#!/usr/bin/env bash
# Git component: apply the ignored config.env identity and keep Git from inventing an address.

component_git_require_config() {
  if [[ ! -f "$DOT_CONFIG_FILE" ]]; then
    dot_error "Missing $DOT_CONFIG_FILE. Copy config.env.example to config.env, review it, then retry."
    return 1
  fi

  if ! dot_load_config; then
    dot_error "Unable to read $DOT_CONFIG_FILE."
    return 1
  fi

  : "${GIT_USER_NAME:?GIT_USER_NAME is required in config.env}"
  : "${GIT_USER_EMAIL:?GIT_USER_EMAIL is required in config.env}"
}

component_git_init() {
  if [[ ! -f "$DOT_CONFIG_FILE" ]]; then
    cp "$DOT_CONFIG_EXAMPLE" "$DOT_CONFIG_FILE"
    dot_error "Created config.env. Review it, then run this command again."
    return 1
  fi

  component_git_require_config || return 1

  git config --global user.name "$GIT_USER_NAME"
  git config --global user.email "$GIT_USER_EMAIL"
  git config --global user.useConfigOnly true
  git config --local --unset-all user.name 2>/dev/null || true
  git config --local --unset-all user.email 2>/dev/null || true
  dot_info "Configured global Git identity from config.env."
}

component_git_update() {
  component_git_init
}

component_git_doctor() {
  local actual_name
  local actual_email
  local use_config_only
  local status=0

  if ! component_git_require_config; then
    return 1
  fi

  actual_name="$(git config --global --get user.name || true)"
  actual_email="$(git config --global --get user.email || true)"
  use_config_only="$(git config --global --get user.useConfigOnly || true)"

  if [[ "$actual_name" != "$GIT_USER_NAME" ]]; then
    dot_error "Global git user.name does not match config.env."
    status=1
  fi
  if [[ "$actual_email" != "$GIT_USER_EMAIL" ]]; then
    dot_error "Global git user.email does not match config.env."
    status=1
  fi
  if [[ "$use_config_only" != "true" ]]; then
    dot_error "Global git user.useConfigOnly is not true."
    status=1
  fi

  if [[ "$status" -eq 0 ]]; then
    dot_info "Global Git identity matches config.env."
  fi
  return "$status"
}
