---
name: codex-lid-awake
description: Install, verify, diagnose, or remove a macOS background service that keeps a Mac awake with its lid closed only while the Codex desktop app is actively running a task, then restores normal lid-close sleep automatically. Use for Codex tasks interrupted by closing a MacBook lid, conditional clamshell keep-awake setup, SleepDisabled inspection, or cleanup of this service. Supports macOS 13+ on Apple Silicon and Intel Macs.
---

# Codex Lid Awake

Keep normal macOS lid-close sleep as the default. Temporarily set `pmset disablesleep 1` only while Codex Desktop publishes its task-running power assertion, then restore `0` within one polling interval after the task ends.

## Safety boundary

Before installing, read [references/security.md](references/security.md). Explain that installation requests one macOS administrator authorization to add two exact passwordless `pmset` commands. Never broaden the sudoers rule, run an unreviewed binary, or treat “Codex is open” as “a task is running.”

Use only the bundled scripts. Do not install Amphetamine, change global sleep timers, disable FileVault, or modify unrelated power settings.

## Workflow

1. Inspect without changing state:

   ```bash
   bash scripts/doctor.sh
   ```

2. If asked to install, summarize the security boundary and run:

   ```bash
   bash scripts/install.sh
   ```

   Let the user complete the native macOS authorization sheet. Do not request or handle their password in chat or Terminal.

3. Verify all of these:

   ```bash
   bash scripts/doctor.sh --strict
   ```

   Require: LaunchAgent loaded, controller running, scoped sudo permission valid, and Codex setting `preventSleepWhileRunning = true`.

4. Test both state-machine paths without faking completion:

   ```bash
   bash scripts/controller.sh --plan active 0 0
   bash scripts/controller.sh --plan idle 1 1
   ```

   Expect `enable` then `disable`. During a real running Codex task, `doctor.sh` should report an active task signal and `SleepDisabled: 1`. After the task ends, it should report no signal and `SleepDisabled: 0` within about three seconds.

5. If asked to uninstall, run:

   ```bash
   bash scripts/uninstall.sh
   ```

   Verify that normal sleep is restored, the LaunchAgent is gone, and the scoped sudoers file is removed. Keep Codex's own `preventSleepWhileRunning` setting because it is safe and useful for open-lid tasks.

## Diagnosis

Read [references/troubleshooting.md](references/troubleshooting.md) only when installation or verification fails. Report the exact layer that passed: static checks, installation, live active-task transition, live idle transition, and restart recovery are distinct claims.

Never claim a real lid-close test passed unless the user actually closed and reopened the lid and the task continued.
