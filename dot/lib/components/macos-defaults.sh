#!/usr/bin/env bash
# macOS settings from home/.config/macos/defaults.conf, written with defaults.

# Print "DOMAIN<TAB>KEY<TAB>TYPE<TAB>VALUE" for each active setting.
dot_parse_macos_defaults() {
  local file="${1:-$DOT_MACOS_DEFAULTS_FILE}"
  local line
  local domain
  local key
  local type
  local value
  local lineno=0
  local count=0

  if [[ ! -f "$file" ]]; then
    dot_error "Missing macOS defaults file: $file"
    return 1
  fi

  while IFS= read -r line || [[ -n "$line" ]]; do
    lineno=$((lineno + 1))
    line="${line#"${line%%[![:space:]]*}"}"
    [[ -n "$line" ]] || continue
    [[ "$line" == \#* ]] && continue

    domain=""
    key=""
    type=""
    value=""
    # VALUE is the rest of the line and may contain spaces.
    read -r domain key type value <<<"$line"
    if [[ -z "$domain" || -z "$key" || -z "$type" || -z "$value" ]]; then
      dot_error "Invalid macOS defaults line $lineno in $file: expected DOMAIN KEY TYPE VALUE"
      return 1
    fi
    case "$type" in
      bool|int|float|string) ;;
      *)
        dot_error "Invalid macOS defaults type '$type' on line $lineno in $file"
        return 1
        ;;
    esac
    printf '%s\t%s\t%s\t%s\n' "$domain" "$key" "$type" "$value"
    count=$((count + 1))
  done <"$file"

  if [[ "$count" -eq 0 ]]; then
    dot_error "macOS defaults file has no active settings: $file"
    return 1
  fi
}

# True when `defaults read` output CURRENT already equals VALUE of TYPE.
dot_macos_default_matches() {
  local type="$1"
  local value="$2"
  local current="$3"

  case "$type" in
    bool)
      case "$value" in
        true|yes|1) value="1" ;;
        *) value="0" ;;
      esac
      [[ "$current" == "$value" ]]
      ;;
    float|int)
      [[ -n "$current" ]] && awk -v a="$current" -v b="$value" 'BEGIN { exit !(a + 0 == b + 0) }'
      ;;
    *)
      [[ "$current" == "$value" ]]
      ;;
  esac
}

component_macos_defaults_require() {
  if ! dot_have defaults; then
    dot_error "defaults is not available. This component needs macOS."
    return 1
  fi
  if [[ ! -f "$DOT_MACOS_DEFAULTS_FILE" ]]; then
    dot_error "Missing macOS defaults file: $DOT_MACOS_DEFAULTS_FILE"
    return 1
  fi
}

component_macos_defaults_current() {
  defaults read "$1" "$2" 2>/dev/null || true
}

component_macos_defaults_apply() {
  local parsed
  local domain
  local key
  local type
  local value
  local current
  local changed=0
  local restart_dock=0
  local restart_finder=0

  component_macos_defaults_require || return 1
  parsed="$(dot_parse_macos_defaults "$DOT_MACOS_DEFAULTS_FILE")" || return 1

  while IFS=$'\t' read -r domain key type value; do
    [[ -n "$domain" ]] || continue
    current="$(component_macos_defaults_current "$domain" "$key")"
    if dot_macos_default_matches "$type" "$value" "$current"; then
      continue
    fi

    if ! defaults write "$domain" "$key" "-${type}" "$value"; then
      dot_error "Failed to write ${domain} ${key}"
      return 1
    fi
    changed=$((changed + 1))
    case "$domain" in
      com.apple.dock) restart_dock=1 ;;
      com.apple.finder) restart_finder=1 ;;
    esac
  done <<<"$parsed"

  if [[ "$changed" -eq 0 ]]; then
    dot_info "macOS settings already match home/.config/macos/defaults.conf."
    return 0
  fi

  if [[ "$restart_dock" -eq 1 ]]; then
    killall Dock >/dev/null 2>&1 || true
  fi
  if [[ "$restart_finder" -eq 1 ]]; then
    killall Finder >/dev/null 2>&1 || true
  fi
  dot_info "Wrote ${changed} macOS setting(s) from home/.config/macos/defaults.conf."
}

component_macos_defaults_init() {
  component_macos_defaults_apply
}

component_macos_defaults_update() {
  component_macos_defaults_apply
}

component_macos_defaults_doctor() {
  local parsed
  local domain
  local key
  local type
  local value
  local current
  local status=0

  component_macos_defaults_require || return 1
  parsed="$(dot_parse_macos_defaults "$DOT_MACOS_DEFAULTS_FILE")" || return 1

  while IFS=$'\t' read -r domain key type value; do
    [[ -n "$domain" ]] || continue
    current="$(component_macos_defaults_current "$domain" "$key")"
    if ! dot_macos_default_matches "$type" "$value" "$current"; then
      dot_error "macOS default drift: ${domain} ${key} is '${current}', expected '${value}'"
      status=1
    fi
  done <<<"$parsed"

  if [[ "$status" -eq 0 ]]; then
    dot_info "macOS settings match home/.config/macos/defaults.conf."
  fi
  return "$status"
}
