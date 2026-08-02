#!/bin/bash
set -euo pipefail

CONFIG_FILE="${1:-$HOME/.codex/config.toml}"
CONFIG_DIR="$(/usr/bin/dirname "$CONFIG_FILE")"
/bin/mkdir -p "$CONFIG_DIR"
[ -f "$CONFIG_FILE" ] || /usr/bin/touch "$CONFIG_FILE"
TEMP_FILE="$(/usr/bin/mktemp "$CONFIG_DIR/config.toml.XXXXXX")"
trap '/bin/rm -f "$TEMP_FILE"' EXIT

/usr/bin/awk '
  BEGIN { in_desktop=0; saw_desktop=0; inserted=0 }
  /^[[:space:]]*preventSleepWhileRunning[[:space:]]*=/ { next }
  /^[[:space:]]*\[/ {
    if (in_desktop && !inserted) {
      print "preventSleepWhileRunning = true"
      inserted=1
    }
    if ($0 ~ /^[[:space:]]*\[desktop\][[:space:]]*$/) {
      in_desktop=1
      saw_desktop=1
    } else {
      in_desktop=0
    }
    print
    next
  }
  { print }
  END {
    if (in_desktop && !inserted) {
      print "preventSleepWhileRunning = true"
      inserted=1
    }
    if (!saw_desktop) {
      print ""
      print "[desktop]"
      print "preventSleepWhileRunning = true"
    }
  }
' "$CONFIG_FILE" > "$TEMP_FILE"

MODE="$(/usr/bin/stat -f '%Lp' "$CONFIG_FILE")"
/bin/chmod "$MODE" "$TEMP_FILE"
/bin/mv "$TEMP_FILE" "$CONFIG_FILE"
trap - EXIT
