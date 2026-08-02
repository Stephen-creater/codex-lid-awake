# Codex Lid Awake

[![CI](https://github.com/Stephen-creater/codex-lid-awake/actions/workflows/ci.yml/badge.svg)](https://github.com/Stephen-creater/codex-lid-awake/actions/workflows/ci.yml)
[![Latest release](https://img.shields.io/github/v/release/Stephen-creater/codex-lid-awake)](https://github.com/Stephen-creater/codex-lid-awake/releases/latest)

Keep a MacBook running with its lid closed **only while Codex Desktop is actively executing a task**. When the task ends, normal macOS lid-close sleep returns automatically.

This repository ships as an agent Skill. It uses only built-in macOS tools, installs no third-party app, downloads no binary, and makes no network request after installation.

## Behavior

| Codex state | Lid-close behavior |
|---|---|
| No task running | Normal macOS sleep |
| Task actively running | Stay awake; task continues |
| Task ends | Restore normal sleep within about 3 seconds |
| Controller crashes | launchd restarts it and reconciles the real state |

The controller does not equate an open Codex window with active work. It watches the task-only power assertion emitted by Codex Desktop when `preventSleepWhileRunning` is enabled.

## Install as a Skill

Download [`codex-lid-awake.skill`](https://github.com/Stephen-creater/codex-lid-awake/releases/latest/download/codex-lid-awake.skill) and add it to Codex, or clone this repository and copy `skills/codex-lid-awake` into a supported Skill directory such as `~/.codex/skills/`.

Then ask Codex:

> Install and verify Codex Lid Awake on this Mac.

Codex will explain the security boundary, run the installer, wait for the native macOS administrator sheet, and verify the result.

## Manual commands

From `skills/codex-lid-awake`:

```bash
bash scripts/doctor.sh
bash scripts/install.sh
bash scripts/doctor.sh --strict
```

Uninstall completely:

```bash
bash scripts/uninstall.sh
```

The installer is idempotent. It supports macOS 13 or later on Apple Silicon and Intel Macs.

## Security

On a fresh Mac, one native macOS authorization installs a root-owned sudoers rule allowing exactly:

```text
/usr/bin/pmset -a disablesleep 0
/usr/bin/pmset -a disablesleep 1
```

There are no wildcards and no general root shell. An existing equivalent permission may be reused without being claimed or removed. The service records whether it enabled the setting and restores only the state it owns, avoiding conflicts with unrelated keep-awake tools. See [the full security model](skills/codex-lid-awake/references/security.md).

`pmset disablesleep` is undocumented by Apple and may change in a future macOS release. This project checks the real state on every transition and fails closed when authorization is unavailable.

## Verification levels

CI validates script syntax, detection fixtures, the complete state table, Skill structure, and packaging inputs. A successful local install additionally validates launchd, scoped sudo access, and the live Codex task signal. A physical lid-close test must still be performed on the target Mac before claiming end-to-end hardware verification.

## License

MIT. See [LICENSE](LICENSE).
