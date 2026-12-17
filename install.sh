#!/usr/bin/env bash
# Run as a normal user: ./install.sh
set -euo pipefail
[[ $EUID -ne 0 ]] || { echo "Do not run with sudo"; exit 1; }
src="$(cd "$(dirname "$0")" && pwd)"
dest="${XDG_DATA_HOME:-$HOME/.local/share}/noctalia/plugins/cn45-security"

sudo install -Dm755 "$src/root/cn45-helper" /usr/lib/cn45/cn45-helper
sudo install -Dm644 "$src/root/org.cn45.security.policy" /usr/share/polkit-1/actions/org.cn45.security.policy

if [[ "$src" != "$dest" ]]; then
    mkdir -p "$dest"
    cp -r "$src"/. "$dest"/
fi
if pgrep -af 'hyprpolkitagent|polkit-gnome-authentication|polkit-kde-authentication|polkit-mate-authentication|lxqt-policykit-agent|lxpolkit'; then
    echo "WARNING: another polkit agent is running (above). Its dialog opens BEHIND the panel."
    echo "Remove it from autostart and set polkit_agent = true under [shell], see README.md"
fi
echo "Installed (needs Noctalia >= 5.4.0, plugin_api 43)."
echo "First install:  noctalia msg plugins enable suparman45/cn45-security"
echo "Upgrade:        noctalia msg plugins disable suparman45/cn45-security && noctalia msg plugins enable suparman45/cn45-security"
