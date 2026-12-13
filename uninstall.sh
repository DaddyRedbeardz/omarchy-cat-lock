#!/bin/bash
# Remove omarchy-cat-lock for the current user. Unlocks the keyboard first.
set -uo pipefail
"$HOME/.local/bin/cat-lock" off >/dev/null 2>&1 || true
omarchy-plugin-disable cat-lock >/dev/null 2>&1 || true
systemctl --user stop cat-lock-paws 2>/dev/null || true
pkill -f "cat-lock-screensaver watch" 2>/dev/null || true; "$HOME/.local/bin/cat-lock-screensaver" stop 2>/dev/null || true
rm -rf "$HOME/.config/omarchy/plugins/cat-lock"
rm -f "$HOME/.local/bin/cat-lock" "$HOME/.local/bin/cat-lock-daemon" "$HOME/.local/bin/cat-lock-daemon.new" "$HOME/.local/bin/cat-lock-style" "$HOME/.local/bin/cat-lock-sound" "$HOME/.local/bin/cat-lock-paws" "$HOME/.local/bin/cat-lock-screensaver"
BINDINGS="$HOME/.config/hypr/bindings.lua"
if [[ -f $BINDINGS ]] && grep -qF ">>> omarchy-cat-lock shortcut >>>" "$BINDINGS"; then
  sed -i.bak-catlock-"$(date +%Y%m%d-%H%M%S)" '/>>> omarchy-cat-lock shortcut >>>/,/<<< omarchy-cat-lock shortcut <<</d' "$BINDINGS"
  echo "Removed the Super + Alt + C shortcut from $BINDINGS (a backup was kept)."
  hyprctl reload >/dev/null 2>&1 || true
fi
echo "Removed. Your saved cat choice (~/.local/state/cat-lock) and any ~/.config/omarchy-cat-lock config were kept; delete them by hand if you like."
echo "Backups of shell.json made by the installer are named shell.json.bak-catlock-*"
echo "If the cat is still on the bar, run: omarchy-restart-shell"
DATA="${XDG_DATA_HOME:-$HOME/.local/share}"
for sz in 16 32 48 128 256; do rm -f "$DATA/icons/hicolor/${sz}x${sz}/apps/catlock-logo.png"; done
rm -f "$DATA/icons/hicolor/scalable/apps/catlock-logo.svg" "$DATA/applications/cat-lock-settings.desktop"
grep -q '^Icon=catlock-logo$' "$DATA/applications/org.quickshell.desktop" 2>/dev/null && rm -f "$DATA/applications/org.quickshell.desktop"
