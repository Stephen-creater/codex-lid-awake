#!/bin/bash
set -euo pipefail

LABEL="io.github.stephen-creater.codex-lid-awake"
UID_VALUE="$(/usr/bin/id -u)"
SUPPORT_DIR="$HOME/Library/Application Support/Codex Lid Awake"
AGENT_FILE="$HOME/Library/LaunchAgents/$LABEL.plist"
SUDOERS_FILE="/etc/sudoers.d/codex-lid-awake-$UID_VALUE"

owned=0
[ -f "$SUPPORT_DIR/managed-by-codex-lid-awake" ] && owned=1
/bin/launchctl bootout "gui/$UID_VALUE/$LABEL" 2>/dev/null || true
if [ "$owned" -eq 1 ]; then
  /usr/bin/sudo -n /usr/bin/pmset -a disablesleep 0 >/dev/null 2>&1 || true
fi
/bin/rm -f "$AGENT_FILE"
/bin/rm -rf "$SUPPORT_DIR"

root_command="/bin/rm -f '$SUDOERS_FILE'"
escaped="${root_command//\\/\\\\}"
escaped="${escaped//\"/\\\"}"
if [ -e "$SUDOERS_FILE" ]; then
  echo "macOS will request administrator authorization to remove the scoped permission."
  /usr/bin/osascript -e "do shell script \"$escaped\" with administrator privileges" >/dev/null
fi

echo "Uninstalled Codex Lid Awake. Normal lid-close sleep is restored."
