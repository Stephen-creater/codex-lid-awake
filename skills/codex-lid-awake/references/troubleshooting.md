# Troubleshooting

## Doctor reports no active task signal

Confirm the request is running in the Codex desktop app, not only a terminal CLI. Confirm `~/.codex/config.toml` contains this setting inside `[desktop]`:

```toml
preventSleepWhileRunning = true
```

Run `pmset -g assertions` during an active task and look for a `ChatGPT` or `Codex` line containing `NoIdleSleepAssertion`.

## Scoped permission is unavailable

Run `scripts/install.sh` again and complete the native administrator sheet. Inspect the rule with:

```bash
sudo visudo -cf /etc/sudoers.d/codex-lid-awake-$(id -u)
```

Never replace the exact rule with `NOPASSWD: ALL`.

## LaunchAgent is not running

Inspect it with:

```bash
launchctl print "gui/$(id -u)/io.github.stephen-creater.codex-lid-awake"
```

Re-run the idempotent installer. The controller logs transitions to the macOS unified log under the tag `codex-lid-awake`.

## SleepDisabled remains 1 after a task

Run `scripts/doctor.sh`. If the ownership marker exists, run the controller once:

```bash
bash scripts/controller.sh --once
```

If another keep-awake tool owns the state, this service intentionally leaves it unchanged. Disable that tool separately.

## Emergency restoration

Run:

```bash
sudo /usr/bin/pmset -a disablesleep 0
```

Then run `scripts/uninstall.sh` for complete cleanup.
