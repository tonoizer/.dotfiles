#!/usr/bin/env bash
# Git component: link home/.config/git into ~/.config/git and apply identity
# from ignored config.env into ~/.gitconfig.

component_git_config_link() {
  printf '%s\n' "$HOME/.config/git/config"
}

component_git_ignore_link() {
  printf '%s\n' "$HOME/.config/git/ignore"
}

component_git_identity_file() {
  printf '%s\n' "$HOME/.gitconfig"
}

component_git_require_sources() {
  if [[ ! -f "$DOT_GIT_CONFIG_SOURCE" ]]; then
    dot_error "Missing Git config: $DOT_GIT_CONFIG_SOURCE"
    return 1
  fi
  if [[ ! -f "$DOT_GIT_IGNORE_SOURCE" ]]; then
    dot_error "Missing Git ignore: $DOT_GIT_IGNORE_SOURCE"
    return 1
  fi
}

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

component_git_link_files() {
  component_git_require_sources || return 1
  dot_link_file "$DOT_GIT_CONFIG_SOURCE" "$(component_git_config_link)" || return 1
  dot_link_file "$DOT_GIT_IGNORE_SOURCE" "$(component_git_ignore_link)" || return 1
}

component_git_write_identity() {
  local identity_file
  identity_file="$(component_git_identity_file)"

  # Write identity to ~/.gitconfig so Git never stores it in the linked
  # ~/.config/git/config file when that XDG file is the only global config.
  mkdir -p "$HOME"
  touch "$identity_file"
  git config --file "$identity_file" user.name "$GIT_USER_NAME"
  git config --file "$identity_file" user.email "$GIT_USER_EMAIL"
  git config --file "$identity_file" user.useConfigOnly true
  git config --local --unset-all user.name 2>/dev/null || true
  git config --local --unset-all user.email 2>/dev/null || true
}

component_git_init() {
  if [[ ! -f "$DOT_CONFIG_FILE" ]]; then
    cp "$DOT_CONFIG_EXAMPLE" "$DOT_CONFIG_FILE"
    dot_error "Created config.env. Review it, then run this command again."
    return 1
  fi

  component_git_require_config || return 1
  component_git_link_files || return 1
  component_git_write_identity
  dot_info "Linked Git config from home/.config/git and applied identity from config.env."
}

component_git_update() {
  component_git_init
}

component_git_doctor() {
  local actual_name
  local actual_email
  local use_config_only
  local identity_file
  local status=0

  if ! component_git_require_config; then
    return 1
  fi
  if ! component_git_require_sources; then
    return 1
  fi

  if ! dot_require_link "$DOT_GIT_CONFIG_SOURCE" "$(component_git_config_link)"; then
    status=1
  fi
  if ! dot_require_link "$DOT_GIT_IGNORE_SOURCE" "$(component_git_ignore_link)"; then
    status=1
  fi

  identity_file="$(component_git_identity_file)"
  actual_name="$(git config --file "$identity_file" --get user.name || true)"
  actual_email="$(git config --file "$identity_file" --get user.email || true)"
  use_config_only="$(git config --file "$identity_file" --get user.useConfigOnly || true)"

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

  if git config --file "$DOT_GIT_CONFIG_SOURCE" --get user.name >/dev/null 2>&1 \
    || git config --file "$DOT_GIT_CONFIG_SOURCE" --get user.email >/dev/null 2>&1; then
    dot_error "home/.config/git/config must not contain user.name or user.email."
    status=1
  fi

  if [[ "$status" -eq 0 ]]; then
    dot_info "Git config is linked and identity matches config.env."
  fi
  return "$status"
}
