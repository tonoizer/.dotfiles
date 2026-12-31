#!/usr/bin/env bash
# GitHub component: require the gh CLI and an authenticated github.com session.

component_github_require_cli() {
  if ! dot_have gh; then
    dot_error "GitHub CLI (gh) is not available. Install it with Homebrew, then retry."
    return 1
  fi
}

component_github_require_auth() {
  component_github_require_cli || return 1
  if ! gh auth status --hostname github.com >/dev/null 2>&1; then
    dot_error "GitHub CLI is not authenticated for github.com."
    dot_error "Run 'gh auth login --web --git-protocol https' interactively, then retry."
    return 1
  fi
}

component_github_init() {
  component_github_require_auth || return 1
  dot_info "GitHub CLI is authenticated for github.com."
}

component_github_update() {
  component_github_init
}

component_github_doctor() {
  if ! component_github_require_auth; then
    return 1
  fi
  dot_info "GitHub CLI is authenticated for github.com."
}
