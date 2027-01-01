#!/usr/bin/env bash
# Debian/Ubuntu packages from packages/apt for Linux and coding-agent hosts.

# Debian package names: start with an alphanumeric, then letters, digits, +, -, .
dot_apt_name_valid() {
  [[ "$1" =~ ^[a-z0-9][a-z0-9+.-]+$ ]]
}

# Print package names from an apt list. Blank lines and # comments are ignored.
dot_parse_apt_list() {
  local file="$1"
  local line
  local name
  local count=0

  if [[ ! -f "$file" ]]; then
    dot_error "Missing package list: $file"
    return 1
  fi

  while IFS= read -r line || [[ -n "$line" ]]; do
    name="${line%%#*}"
    name="${name#"${name%%[![:space:]]*}"}"
    name="${name%"${name##*[![:space:]]}"}"
    [[ -n "$name" ]] || continue
    if ! dot_apt_name_valid "$name"; then
      dot_error "Invalid Debian package name in $file: $name"
      return 1
    fi
    printf '%s\n' "$name"
    count=$((count + 1))
  done <"$file"

  if [[ "$count" -eq 0 ]]; then
    dot_error "Package list is empty: $file"
    return 1
  fi
}

component_apt_require() {
  if ! dot_have apt-get; then
    dot_error "apt-get is not available. This component needs Debian/Ubuntu."
    return 1
  fi
  if ! dot_have dpkg-query; then
    dot_error "dpkg-query is not available. This component needs Debian/Ubuntu."
    return 1
  fi
}

component_apt_privilege() {
  if [[ "$(id -u)" -eq 0 ]]; then
    "$@"
  elif dot_have sudo; then
    sudo "$@"
  else
    dot_error "Installing apt packages requires root or sudo."
    return 1
  fi
}

component_apt_installed() {
  local status
  status="$(dpkg-query -W -f='${Status}' "$1" 2>/dev/null || true)"
  [[ "$status" == "install ok installed" ]]
}

component_apt_load_packages() {
  local parsed
  local pkg
  parsed="$(dot_parse_apt_list "$DOT_APT_FILE")" || return 1
  DOT_APT_PACKAGES=()
  while IFS= read -r pkg; do
    [[ -n "$pkg" ]] || continue
    DOT_APT_PACKAGES+=("$pkg")
  done <<<"$parsed"
  if [[ "${#DOT_APT_PACKAGES[@]}" -eq 0 ]]; then
    dot_error "Package list is empty: $DOT_APT_FILE"
    return 1
  fi
}

component_apt_install() {
  component_apt_require || return 1
  component_apt_load_packages || return 1
  component_apt_privilege apt-get update || return 1
  component_apt_privilege env DEBIAN_FRONTEND=noninteractive apt-get install -y "${DOT_APT_PACKAGES[@]}"
}

component_apt_init() {
  component_apt_install
}

component_apt_update() {
  component_apt_install
}

component_apt_doctor() {
  local pkg
  local status=0

  component_apt_require || return 1
  component_apt_load_packages || return 1

  for pkg in "${DOT_APT_PACKAGES[@]}"; do
    if ! component_apt_installed "$pkg"; then
      dot_error "Missing apt package: $pkg"
      status=1
    fi
  done

  if [[ "$status" -eq 0 ]]; then
    dot_info "apt packages from packages/apt are installed."
  fi
  return "$status"
}
