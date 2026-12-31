#!/usr/bin/env bash
set -euo pipefail

# Internal configuration helper: install the user's weekly Homebrew launchd job.
# The label and ~/.local/bin symlink stay stable so existing Macs do not grow a second weekly job.
config_file="${1:?config file is required}"
repo_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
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

ln -sf "$repo_dir/scripts/brew-maintenance.sh" "$HOME/.local/bin/mac-bootstrap-brew-maintenance"
chmod +x "$repo_dir/scripts/brew-maintenance.sh"

cat > "$plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>Label</key><string>$label</string>
  <key>ProgramArguments</key><array><string>$repo_dir/scripts/brew-maintenance.sh</string></array>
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
