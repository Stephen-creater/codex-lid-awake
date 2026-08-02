#!/bin/bash
set -u

LABEL="io.github.stephen-creater.codex-lid-awake"
UID_VALUE="$(/usr/bin/id -u)"
SUPPORT_DIR="$HOME/Library/Application Support/Codex Lid Awake"
AGENT_FILE="$HOME/Library/LaunchAgents/$LABEL.plist"
STRICT=0
[ "${1:-}" = --strict ] && STRICT=1
failures=0

report() { /usr/bin/printf '%-25s %s\n' "$1" "$2"; }

if /usr/bin/pmset -g assertions 2>/dev/null | /usr/bin/awk '/\((ChatGPT|Codex)\):/ && /NoIdleSleepAssertion/{found=1} END{exit(found?0:1)}'; then active=yes; else active=no; fi
if /usr/bin/pmset -g 2>/dev/null | /usr/bin/awk '/SleepDisabled/{found=1;v=$2} END{exit(found&&v==1?0:1)}'; then disabled=1; else disabled=0; fi
if [ -f "$SUPPORT_DIR/managed-by-codex-lid-awake" ]; then managed=yes; else managed=no; fi
if /bin/launchctl print "gui/$UID_VALUE/$LABEL" >/dev/null 2>&1; then agent=loaded; else agent=missing; fi
if /usr/bin/pgrep -f "Application Support/Codex Lid Awake/controller.sh" >/dev/null 2>&1; then controller=running; else controller=stopped; fi
if /usr/bin/sudo -n -l /usr/bin/pmset -a disablesleep 0 >/dev/null 2>&1 && /usr/bin/sudo -n -l /usr/bin/pmset -a disablesleep 1 >/dev/null 2>&1; then scoped=valid; else scoped=missing; fi
if [ -f "$HOME/.codex/config.toml" ] && /usr/bin/grep -Eq '^[[:space:]]*preventSleepWhileRunning[[:space:]]*=[[:space:]]*true' "$HOME/.codex/config.toml"; then config=enabled; else config=missing; fi

report "Codex task signal:" "$active"
report "SleepDisabled:" "$disabled"
report "Owned by this service:" "$managed"
report "LaunchAgent:" "$agent"
report "Controller:" "$controller"
report "Scoped permission:" "$scoped"
report "Codex task assertion:" "$config"
report "LaunchAgent file:" "$([ -f "$AGENT_FILE" ] && echo present || echo missing)"

if [ "$STRICT" -eq 1 ]; then
  [ "$agent" = loaded ] || failures=$((failures + 1))
  [ "$controller" = running ] || failures=$((failures + 1))
  [ "$scoped" = valid ] || failures=$((failures + 1))
  [ "$config" = enabled ] || failures=$((failures + 1))
fi

[ "$failures" -eq 0 ] || exit 1
