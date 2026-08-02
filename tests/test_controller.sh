#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONTROLLER="$ROOT/skills/codex-lid-awake/scripts/controller.sh"
CONFIGURER="$ROOT/skills/codex-lid-awake/scripts/configure-codex.sh"

expect() {
  expected="$1"; shift
  actual="$("$@")"
  if [ "$actual" != "$expected" ]; then
    echo "expected '$expected', got '$actual': $*" >&2
    exit 1
  fi
}

expect active /bin/bash "$CONTROLLER" --detect-file "$ROOT/tests/fixtures/chatgpt-active.txt"
expect active /bin/bash "$CONTROLLER" --detect-file "$ROOT/tests/fixtures/codex-active.txt"
expect idle /bin/bash "$CONTROLLER" --detect-file "$ROOT/tests/fixtures/chatgpt-idle.txt"
expect idle /bin/bash "$CONTROLLER" --detect-file "$ROOT/tests/fixtures/unrelated-electron.txt"

expect enable /bin/bash "$CONTROLLER" --plan active 0 0
expect enable /bin/bash "$CONTROLLER" --plan active 0 1
expect none /bin/bash "$CONTROLLER" --plan active 1 0
expect none /bin/bash "$CONTROLLER" --plan active 1 1
expect none /bin/bash "$CONTROLLER" --plan idle 0 0
expect clear /bin/bash "$CONTROLLER" --plan idle 0 1
expect none /bin/bash "$CONTROLLER" --plan idle 1 0
expect disable /bin/bash "$CONTROLLER" --plan idle 1 1

temp_dir="$(/usr/bin/mktemp -d)"
trap '/bin/rm -rf "$temp_dir"' EXIT
config="$temp_dir/config.toml"
/usr/bin/printf '[model]\nname = "test"\n' > "$config"
/bin/bash "$CONFIGURER" "$config"
/usr/bin/grep -A1 '^\[desktop\]$' "$config" | /usr/bin/grep -qx 'preventSleepWhileRunning = true'

/usr/bin/printf '[desktop]\npreventSleepWhileRunning = false\n[other]\nvalue = 1\n' > "$config"
/bin/bash "$CONFIGURER" "$config"
[ "$(/usr/bin/grep -c '^preventSleepWhileRunning = true$' "$config")" -eq 1 ]
/usr/bin/grep -A1 '^\[desktop\]$' "$config" | /usr/bin/grep -qx 'preventSleepWhileRunning = true'

/usr/bin/printf 'preventSleepWhileRunning = false\n[desktop]\nother = true\n' > "$config"
/bin/bash "$CONFIGURER" "$config"
[ "$(/usr/bin/grep -c '^preventSleepWhileRunning = true$' "$config")" -eq 1 ]
/usr/bin/grep -A2 '^\[desktop\]$' "$config" | /usr/bin/grep -qx 'preventSleepWhileRunning = true'

install_script="$ROOT/skills/codex-lid-awake/scripts/install.sh"
[ "$(/usr/bin/grep -c 'NOPASSWD: /usr/bin/pmset -a disablesleep 0, /usr/bin/pmset -a disablesleep 1' "$install_script")" -eq 1 ]
if /usr/bin/grep -Eq 'NOPASSWD:[[:space:]]+ALL' "$install_script"; then
  echo "installer contains an overbroad sudoers rule" >&2
  exit 1
fi

echo "controller tests passed"
