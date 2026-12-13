#!/bin/bash
# Remove omarchy-cat-lock for the current user. Unlocks the keyboard first.
set -uo pipefail
"$HOME/.local/bin/cat-lock" off >/dev/null 2>&1 || true
omarchy-plugin-disable cat-lock >/dev/null 2>&1 || true
rm -rf "$HOME/.config/omarchy/plugins/cat-lock"
rm -f "$HOME/.local/bin/cat-lock" "$HOME/.local/bin/cat-lock-daemon" "$HOME/.local/bin/cat-lock-daemon.new" "$HOME/.local/bin/cat-lock-style"
echo "Removed. Your saved cat choice (~/.local/state/cat-lock) and any ~/.config/omarchy-cat-lock config were kept; delete them by hand if you like."
echo "Backups of shell.json made by the installer are named shell.json.bak-catlock-*"
echo "If the cat is still on the bar, run: omarchy-restart-shell"
