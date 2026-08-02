# Codex Lid Awake

[![CI](https://github.com/Stephen-creater/codex-lid-awake/actions/workflows/ci.yml/badge.svg)](https://github.com/Stephen-creater/codex-lid-awake/actions/workflows/ci.yml)
[![Latest release](https://img.shields.io/github/v/release/Stephen-creater/codex-lid-awake)](https://github.com/Stephen-creater/codex-lid-awake/releases/latest)

Closing a MacBook's lid normally puts it to sleep. While Codex Desktop is running a task, Codex Lid Awake temporarily prevents lid-close sleep. Normal sleep behavior returns when the task ends.

## Behavior

| Codex state | What happens when the lid is closed |
|---|---|
| No task running | The Mac sleeps normally |
| Task running | The Mac stays awake and the task continues |
| Task finished | Normal sleep is restored within about 3 seconds |
| Controller stops | `launchd` restarts it and restores the correct state |

An open Codex window is not treated as an active task. The service responds only to Codex Desktop's task-running power assertion.

## Install

Requires macOS 13 or later. Supports Apple Silicon and Intel Macs.

Download [`codex-lid-awake.skill`](https://github.com/Stephen-creater/codex-lid-awake/releases/latest/download/codex-lid-awake.skill), add it to Codex, then ask:

> Install and verify Codex Lid Awake on this Mac.

Or run directly from `skills/codex-lid-awake`:

```bash
bash scripts/install.sh
bash scripts/doctor.sh --strict
```

## Security

The service uses only built-in macOS tools. It downloads no executable, makes no network request, and sends no telemetry.

On a fresh Mac, one administrator authorization permits exactly:

```text
/usr/bin/pmset -a disablesleep 0
/usr/bin/pmset -a disablesleep 1
```

There are no wildcards and no general root shell. The service restores only the sleep state it enabled. See the [security model](skills/codex-lid-awake/references/security.md).

`pmset disablesleep` is undocumented by Apple and may change in a future macOS release.

## Uninstall

```bash
bash scripts/uninstall.sh
```

Uninstalling restores normal sleep and removes the background service.

## License

MIT. See [LICENSE](LICENSE).
