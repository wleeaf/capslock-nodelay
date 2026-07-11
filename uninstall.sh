#!/usr/bin/env bash
# capslock-nodelay uninstaller
#
# Restores the previous keyd config (if one was backed up) or removes the
# one this project installed, then stops keyd. keyd itself is left
# installed; remove it with your package manager if you no longer want it.
set -euo pipefail

CONF=/etc/keyd/default.conf

msg() { printf '\033[1;32m==>\033[0m %s\n' "$*"; }

if [ -f "$CONF.bak" ]; then
    msg "restoring previous keyd config from $CONF.bak"
    sudo mv "$CONF.bak" "$CONF"
    sudo keyd reload || true
else
    msg "removing $CONF and stopping keyd"
    sudo rm -f "$CONF"
    sudo systemctl disable --now keyd
fi

msg "done. Caps Lock is back to your system's default behavior."
