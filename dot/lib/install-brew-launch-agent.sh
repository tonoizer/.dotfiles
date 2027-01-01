#!/usr/bin/env bash
set -euo pipefail

# Install the weekly Homebrew launchd job. Label and ~/.local/bin path stay stable.
config_file="${1:?config file is required}"
script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo_dir="$(cd "$script_dir/../.." && pwd)"
maintenance_script="$repo_dir/dot/lib/brew-maintenance.sh"
# shellcheck source=/dev/null
source "$config_file"

if [[ "${ENABLE_WEEKLY_BREW_UPDATE:-true}" != "true" ]]; then
  echo "Weekly Homebrew maintenance is disabled in config.env."
  exit 0
fi

: "${BREW_UPDATE_WEEKDAY:?BREW_UPDATE_WEEKDAY is required}"
: "${BREW_UPDATE_HOUR:?BREW_UPDATE_HOUR is required}"
: "${BREW_UPDATE_MINUTE:?BREW_UPDATE_MINUTE is required}"

for value in "$BREW_UPDATE_WEEKDAY" "$BREW_UPDATE_HOUR" "$BREW_UPDATE_MINUTE"; do
  [[ "$value" =~ ^[0-9]+$ ]] || { echo "Schedule values must be numeric." >&2; exit 1; }
done

label="com.kevinbeier.mac-bootstrap.brew-maintenance"
agent_dir="$HOME/Library/LaunchAgents"
log_dir="$HOME/Library/Logs/mac-bootstrap"
plist="$agent_dir/$label.plist"
mkdir -p "$agent_dir" "$log_dir" "$HOME/.local/bin"

ln -sf "$maintenance_script" "$HOME/.local/bin/mac-bootstrap-brew-maintenance"
chmod +x "$maintenance_script"

cat > "$plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>Label</key><string>$label</string>
  <key>ProgramArguments</key><array><string>$maintenance_script</string></array>
  <key>StartCalendarInterval</key><dict>
    <key>Weekday</key><integer>$BREW_UPDATE_WEEKDAY</integer>
    <key>Hour</key><integer>$BREW_UPDATE_HOUR</integer>
    <key>Minute</key><integer>$BREW_UPDATE_MINUTE</integer>
  </dict>
  <key>StandardOutPath</key><string>$log_dir/brew-maintenance.log</string>
  <key>StandardErrorPath</key><string>$log_dir/brew-maintenance.log</string>
  <key>ProcessType</key><string>Background</string>
</dict></plist>
PLIST

launchctl bootout "gui/$(id -u)" "$plist" 2>/dev/null || true
launchctl bootstrap "gui/$(id -u)" "$plist"
echo "Installed weekly Homebrew maintenance."
