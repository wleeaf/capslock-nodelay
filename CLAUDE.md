# capslock-nodelay

Small public utility repo: makes Caps Lock toggle instantly on Linux by routing it through keyd, avoiding both the stock xkb delay and the popular-but-buggy xkb symbols-file hack.

GitHub: https://github.com/wleeaf/capslock-nodelay (public, MIT, account: wleeaf)

## How it works (core invariant, do not break)

- The entire fix is `capslock = macro(capslock)` in `keyd/default.conf`. keyd emits a synthetic press+release the moment the key goes down, so xkb's "caps unlocks only on key release" rule fires instantly.
- `[global] macro_timeout = 600000` is load-bearing: keyd repeats held macros after 600 ms by default, which would make a held Caps Lock key rapidly re-toggle. Keep it large.
- Never "fix" the delay by editing `/usr/share/X11/xkb/symbols/capslock` (the Ask Ubuntu 1396550 / Manjaro forum LockMods hack). It desyncs X autorepeat and leaves keys stuck repeating; `install.sh` exists partly to detect and revert that hack.

## Layout

- `install.sh`: installs keyd (package manager, else source build), reverts the xkb hack if present, cleans `caps:*` GNOME xkb-options, installs the config with backup, enables the service. Must stay idempotent and runnable as a normal user (it calls sudo itself; gsettings must NOT run as root).
- `uninstall.sh`: restores `default.conf.bak` if present, else removes the config and stops keyd. Leaves keyd installed.
- `keyd/default.conf`: the config `install.sh` copies to `/etc/keyd/default.conf`. This is the single source of truth; do not inline the config into the script.

## Conventions

- Bash with `set -euo pipefail`. Run `bash -n` on both scripts after edits; run shellcheck if available.
- Scripts must degrade gracefully on non-Debian distros (warn instead of fail when a step is apt-specific).

## Testing status

Only tested for real on Zorin OS 17 (Ubuntu 24.04 base, GNOME, X11, keyd v2.6.0), which is also the machine this repo was developed on (the fix is live here at `/etc/keyd/default.conf`). Fedora/Arch/source-build paths in `install.sh` are untested. There is no automated test; verifying a change means running `install.sh` and typing.
