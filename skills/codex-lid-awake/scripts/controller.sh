#!/bin/bash
set -u

POLL_SECONDS="${CODEX_LID_AWAKE_POLL_SECONDS:-3}"
SUPPORT_DIR="${CODEX_LID_AWAKE_SUPPORT_DIR:-$HOME/Library/Application Support/Codex Lid Awake}"
MANAGED_FILE="$SUPPORT_DIR/managed-by-codex-lid-awake"
PMSET="/usr/bin/pmset"
SUDO="/usr/bin/sudo"

log_message() {
  /usr/bin/logger -t codex-lid-awake -- "$1" 2>/dev/null || true
}

assertions_text() {
  if [ -n "${CODEX_LID_AWAKE_TEST_ASSERTIONS_FILE:-}" ]; then
    /bin/cat "$CODEX_LID_AWAKE_TEST_ASSERTIONS_FILE"
  else
    "$PMSET" -g assertions 2>/dev/null
  fi
}

has_active_codex_task() {
  /usr/bin/awk '
    /\((ChatGPT|Codex)\):/ && /NoIdleSleepAssertion/ { found=1 }
    END { exit(found ? 0 : 1) }
  '
}

sleep_disabled() {
  "$PMSET" -g 2>/dev/null | /usr/bin/awk '
    /SleepDisabled/ { found=1; value=$2 }
    END { exit(found && value == 1 ? 0 : 1) }
  '
}

decide_action() {
  active="$1"; disabled="$2"; managed="$3"
  if [ "$active" = "1" ] && [ "$disabled" = "0" ]; then
    echo enable
  elif [ "$active" = "0" ] && [ "$managed" = "1" ] && [ "$disabled" = "1" ]; then
    echo disable
  elif [ "$active" = "0" ] && [ "$managed" = "1" ] && [ "$disabled" = "0" ]; then
    echo clear
  else
    echo none
  fi
}

set_sleep_disabled() {
  value="$1"
  "$SUDO" -n "$PMSET" -a disablesleep "$value" >/dev/null 2>&1
}

reconcile() {
  active=0; disabled=0; managed=0
  assertions_text | has_active_codex_task && active=1
  sleep_disabled && disabled=1
  [ -f "$MANAGED_FILE" ] && managed=1
  action="$(decide_action "$active" "$disabled" "$managed")"

  case "$action" in
    enable)
      if set_sleep_disabled 1; then
        /bin/mkdir -p "$SUPPORT_DIR"
        /usr/bin/touch "$MANAGED_FILE"
        log_message "Codex task detected; lid-close protection enabled"
      else
        log_message "Could not enable lid-close protection: scoped sudo permission unavailable"
      fi
      ;;
    disable)
      if set_sleep_disabled 0; then
        /bin/rm -f "$MANAGED_FILE"
        log_message "Codex task ended; normal lid-close sleep restored"
      else
        log_message "Could not restore normal sleep: scoped sudo permission unavailable"
      fi
      ;;
    clear)
      /bin/rm -f "$MANAGED_FILE"
      ;;
  esac
}

restore_if_owned() {
  if [ -f "$MANAGED_FILE" ]; then
    if set_sleep_disabled 0; then /bin/rm -f "$MANAGED_FILE"; fi
  fi
}

case "${1:-}" in
  --detect-file)
    [ "$#" -eq 2 ] || { echo "usage: controller.sh --detect-file FILE" >&2; exit 64; }
    if /bin/cat "$2" | has_active_codex_task; then echo active; else echo idle; fi
    exit 0
    ;;
  --plan)
    [ "$#" -eq 4 ] || { echo "usage: controller.sh --plan active|idle 0|1 0|1" >&2; exit 64; }
    case "$2:$3:$4" in active:[01]:[01]|idle:[01]:[01]) ;; *) echo "invalid state" >&2; exit 64 ;; esac
    [ "$2" = active ] && active=1 || active=0
    decide_action "$active" "$3" "$4"
    exit 0
    ;;
  --once)
    reconcile
    exit 0
    ;;
  "") ;;
  *) echo "usage: controller.sh [--once|--detect-file FILE|--plan active|idle 0|1 0|1]" >&2; exit 64 ;;
esac

trap 'restore_if_owned; exit 0' HUP INT TERM
while :; do
  reconcile
  /bin/sleep "$POLL_SECONDS" & wait $!
done
