#!/usr/bin/env bash
# Homebrew component: require the official brew install, then converge packages/bundle.

component_homebrew_require_brew() {
  if dot_is_darwin && ! xcode-select -p >/dev/null 2>&1; then
    dot_error "Xcode Command Line Tools are missing. Run 'xcode-select --install', finish the installer, then retry."
    return 1
  fi

  if ! dot_have brew; then
    dot_error "Homebrew is not installed. Install it from https://brew.sh, then retry."
    return 1
  fi
}

component_homebrew_init() {
  component_homebrew_require_brew || return 1
  brew bundle --file "$DOT_BUNDLE_FILE"
}

component_homebrew_update() {
  component_homebrew_require_brew || return 1
  brew update
  brew bundle --file "$DOT_BUNDLE_FILE"
}

component_homebrew_doctor() {
  local status=0

  if ! component_homebrew_require_brew; then
    return 1
  fi

  if [[ ! -f "$DOT_BUNDLE_FILE" ]]; then
    dot_error "Missing package list: $DOT_BUNDLE_FILE"
    return 1
  fi

  # Fail closed: missing declared packages are a critical doctor failure.
  if ! brew bundle check --file "$DOT_BUNDLE_FILE"; then
    dot_error "Homebrew packages from packages/bundle are missing or unsatisfied."
    status=1
  else
    dot_info "Homebrew and packages/bundle are satisfied."
  fi

  return "$status"
}
