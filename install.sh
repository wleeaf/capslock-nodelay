#!/usr/bin/env bash
# capslock-nodelay installer
#
# Makes Caps Lock toggle instantly (no "unlock only on key release" delay)
# by routing it through keyd as an instant press+release macro.
#
# Run as your normal user. The script uses sudo where root is needed.
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
CONF=/etc/keyd/default.conf
XKB_CAPS=/usr/share/X11/xkb/symbols/capslock

msg()  { printf '\033[1;32m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33mwarning:\033[0m %s\n' "$*"; }

if [ "$(id -u)" -eq 0 ]; then
    warn "running as root: the GNOME settings cleanup step will be skipped."
    warn "prefer running this as your normal user (it calls sudo itself)."
fi

build_keyd_from_source() {
    msg "building keyd from source"
    local tmp
    tmp=$(mktemp -d)
    git clone --depth 1 https://github.com/rvaiya/keyd "$tmp/keyd"
    make -C "$tmp/keyd"
    sudo make -C "$tmp/keyd" install
    rm -rf "$tmp"
}

install_keyd() {
    if command -v keyd >/dev/null 2>&1; then
        msg "keyd already installed ($(keyd --version 2>/dev/null || echo unknown))"
        return
    fi
    msg "installing keyd"
    if command -v apt-get >/dev/null 2>&1 && apt-cache show keyd >/dev/null 2>&1; then
        sudo apt-get install -y keyd
    elif command -v dnf >/dev/null 2>&1; then
        sudo dnf install -y keyd || true
    elif command -v pacman >/dev/null 2>&1; then
        sudo pacman -S --noconfirm keyd || true
    fi
    command -v keyd >/dev/null 2>&1 || build_keyd_from_source
}

revert_xkb_hack() {
    # The widely shared fix for the Caps Lock delay edits
    # /usr/share/X11/xkb/symbols/capslock with a LockMods(affect=unlock)
    # trick. It removes the delay but can desync the X server's
    # autorepeat state, leaving keys stuck repeating. Undo it.
    if grep -q 'affect=unlock' "$XKB_CAPS" 2>/dev/null; then
        warn "found a modified $XKB_CAPS (the LockMods delay hack)"
        if command -v dpkg >/dev/null 2>&1 && command -v apt-get >/dev/null 2>&1; then
            msg "restoring the stock file by reinstalling xkb-data"
            sudo apt-get install --reinstall -y xkb-data
        else
            warn "restore $XKB_CAPS from your distro's xkeyboard-config package manually"
        fi
    fi
}

clean_gnome_option() {
    # Remove leftover caps:* xkb options (e.g. caps:ctrl_modifier set from
    # GNOME Tweaks as part of the old hack), keeping everything else.
    [ "$(id -u)" -eq 0 ] && return 0
    command -v gsettings >/dev/null 2>&1 || return 0
    local opts
    opts=$(gsettings get org.gnome.desktop.input-sources xkb-options 2>/dev/null) || return 0
    case "$opts" in
    *caps:*)
        msg "removing caps:* entries from GNOME xkb-options"
        local new
        new=$(python3 -c "
import ast, sys
opts = ast.literal_eval(sys.argv[1].replace('@as ', ''))
print([o for o in opts if not o.startswith('caps:')])
" "$opts")
        gsettings set org.gnome.desktop.input-sources xkb-options "$new"
        ;;
    esac
}

install_config() {
    if [ -f "$CONF" ] && ! cmp -s "$CONF" "$SCRIPT_DIR/keyd/default.conf"; then
        sudo cp "$CONF" "$CONF.bak"
        msg "existing keyd config backed up to $CONF.bak"
    fi
    sudo install -D -m 644 "$SCRIPT_DIR/keyd/default.conf" "$CONF"
    msg "installed $CONF"
}

install_keyd
revert_xkb_hack
clean_gnome_option
install_config

msg "enabling and starting keyd"
sudo systemctl enable --now keyd
sudo keyd reload

msg "done. Test it: type fast and toggle Caps Lock off right before a letter."
msg "The letter should come out lowercase immediately, every time."
