#!/bin/bash
set -euo pipefail

LABEL="io.github.stephen-creater.codex-lid-awake"
UID_VALUE="$(/usr/bin/id -u)"
USER_NAME="$(/usr/bin/id -un)"
SUPPORT_DIR="$HOME/Library/Application Support/Codex Lid Awake"
CONTROLLER="$SUPPORT_DIR/controller.sh"
AGENT_FILE="$HOME/Library/LaunchAgents/$LABEL.plist"
SUDOERS_FILE="/etc/sudoers.d/codex-lid-awake-$UID_VALUE"
SOURCE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

fail() { echo "error: $*" >&2; exit 1; }
[ "$(/usr/bin/uname -s)" = Darwin ] || fail "macOS is required"
major="$(/usr/bin/sw_vers -productVersion | /usr/bin/cut -d. -f1)"
[ "$major" -ge 13 ] || fail "macOS 13 or later is required"
case "$USER_NAME" in *[!A-Za-z0-9._-]*|'') fail "unsupported account name: $USER_NAME" ;; esac
[ -f "$SOURCE_DIR/controller.sh" ] || fail "controller.sh is missing"
[ -f "$SOURCE_DIR/configure-codex.sh" ] || fail "configure-codex.sh is missing"

install_scoped_permission() {
  if /usr/bin/sudo -n -l /usr/bin/pmset -a disablesleep 0 >/dev/null 2>&1 \
     && /usr/bin/sudo -n -l /usr/bin/pmset -a disablesleep 1 >/dev/null 2>&1; then
    echo "Reusing an existing exact pmset permission; it remains externally owned."
    return
  fi
  rule="$USER_NAME ALL=(root) NOPASSWD: /usr/bin/pmset -a disablesleep 0, /usr/bin/pmset -a disablesleep 1"
  root_temp="/etc/sudoers.d/.codex-lid-awake-$UID_VALUE.tmp"
  root_command="/bin/mkdir -p /etc/sudoers.d && /usr/bin/printf '%s\\n' '$rule' > '$root_temp' && /usr/sbin/chown root:wheel '$root_temp' && /bin/chmod 0440 '$root_temp' && /usr/sbin/visudo -cf '$root_temp' && /bin/mv -f '$root_temp' '$SUDOERS_FILE' || { /bin/rm -f '$root_temp'; exit 1; }"
  escaped="${root_command//\\/\\\\}"
  escaped="${escaped//\"/\\\"}"
  echo "macOS will request administrator authorization for two exact pmset commands."
  if ! /usr/bin/osascript -e "do shell script \"$escaped\" with administrator privileges" >/dev/null; then
    fail "administrator authorization was cancelled or failed"
  fi
}

/bin/bash "$SOURCE_DIR/configure-codex.sh"
/bin/mkdir -p "$SUPPORT_DIR" "$HOME/Library/LaunchAgents"
/usr/bin/install -m 0755 "$SOURCE_DIR/controller.sh" "$CONTROLLER"

install_scoped_permission
/usr/bin/sudo -n -l /usr/bin/pmset -a disablesleep 0 >/dev/null
/usr/bin/sudo -n -l /usr/bin/pmset -a disablesleep 1 >/dev/null

plist_temp="$(/usr/bin/mktemp /tmp/codex-lid-awake-agent.XXXXXX)"
trap '/bin/rm -f "$plist_temp"' EXIT
controller_xml="$(/usr/bin/printf '%s' "$CONTROLLER" | /usr/bin/sed -e 's/&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g' -e 's/"/\&quot;/g' -e "s/'/\&apos;/g")"
/bin/cat > "$plist_temp" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>Label</key><string>$LABEL</string>
  <key>ProgramArguments</key><array><string>/bin/bash</string><string>$controller_xml</string></array>
  <key>RunAtLoad</key><true/>
  <key>KeepAlive</key><true/>
  <key>ProcessType</key><string>Background</string>
  <key>ThrottleInterval</key><integer>5</integer>
  <key>LimitLoadToSessionType</key><string>Aqua</string>
</dict></plist>
PLIST
/usr/bin/plutil -lint "$plist_temp" >/dev/null
/usr/bin/install -m 0644 "$plist_temp" "$AGENT_FILE"

/bin/launchctl bootout "gui/$UID_VALUE/$LABEL" 2>/dev/null || true
/bin/launchctl bootstrap "gui/$UID_VALUE" "$AGENT_FILE"
/bin/sleep 1
echo "Installed Codex Lid Awake. Run scripts/doctor.sh --strict to verify."
