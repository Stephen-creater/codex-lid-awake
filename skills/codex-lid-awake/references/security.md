# Security model

The controller runs as the logged-in user. It may execute only these root commands without another password prompt:

```text
/usr/bin/pmset -a disablesleep 0
/usr/bin/pmset -a disablesleep 1
```

On a fresh Mac, the installer writes one root-owned, mode `0440` temporary file under `/etc/sudoers.d/`, validates it with `visudo`, and only then atomically activates it. It never asks a privileged shell to copy a user-writable sudoers file. The rule contains no wildcard and grants no shell, file-write, package-manager, or arbitrary `pmset` arguments. If another tool already provides both exact commands, the installer reuses that permission without taking ownership; uninstall therefore leaves the external rule untouched.

The background process uses only macOS system tools. It makes no network requests and sends no telemetry. It recognizes a running task only when `pmset -g assertions` contains a `NoIdleSleepAssertion` owned by the `ChatGPT` or `Codex` desktop process. Merely opening Codex is insufficient.

The controller creates an ownership marker only after it successfully enables `SleepDisabled`. It restores sleep only when that marker exists, so it does not turn off a keep-awake state owned by another tool. The marker survives a crash; launchd restarts the controller and reconciles the real state.

`pmset disablesleep` is an undocumented macOS setting. Apple may change it. The service therefore checks the real system state on every transition and fails closed when its scoped authorization is missing.
