#!/bin/bash
# Install omarchy-cat-lock for the current user. No sudo. Safe to re-run.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
BIN="$HOME/.local/bin"
PLUGIN="$HOME/.config/omarchy/plugins/cat-lock"
STATE="${XDG_STATE_HOME:-$HOME/.local/state}/cat-lock"
SHELLJSON="$HOME/.config/omarchy/shell.json"
STAMP=$(date +%Y%m%d-%H%M%S)

# --- make sure the tools we need are here ---
missing=()
for c in jq python3 systemctl systemd-run notify-send omarchy-shell omarchy-plugin-validate omarchy-plugin-enable; do
  command -v "$c" >/dev/null 2>&1 || missing+=("$c")
done
if (( ${#missing[@]} )); then
  echo "Missing: ${missing[*]}" >&2
  echo "The cat lock needs Omarchy (with the Quickshell top bar) plus jq and python3. Nothing was installed." >&2
  exit 1
fi

mkdir -p "$BIN" "$PLUGIN/icons" "$STATE"

install -m 755 "$HERE/bin/cat-lock" "$BIN/cat-lock"
if [[ $(systemctl --user is-active cat-lock-daemon 2>/dev/null) == active ]]; then
  echo "NOTE: cat lock is ON; keeping the running daemon untouched. New daemon applies after unlock."
  cp "$HERE/bin/cat-lock-daemon" "$BIN/cat-lock-daemon.new"
else
  install -m 755 "$HERE/bin/cat-lock-daemon" "$BIN/cat-lock-daemon"
fi
install -m 755 "$HERE/bin/cat-lock-style" "$BIN/cat-lock-style"
install -m 644 "$HERE/plugin/CatLock.qml" "$PLUGIN/CatLock.qml"
install -m 644 "$HERE/plugin/manifest.json" "$PLUGIN/manifest.json"
install -m 644 "$HERE"/plugin/icons/*.png "$PLUGIN/icons/"

omarchy-plugin-validate "$PLUGIN"
omarchy-shell shell rescanPlugins >/dev/null 2>&1 || true

# Put the cat on the top bar (right after the bell / coffee / night-light group) unless it is already there.
if ! jq -e '.. | objects | select(.id? == "cat-lock")' "$SHELLJSON" >/dev/null 2>&1; then
  if [[ -e $SHELLJSON ]]; then
    cp -a "$SHELLJSON" "$SHELLJSON.bak-catlock-$STAMP" && echo "backed up $SHELLJSON"
  fi
  omarchy-plugin-enable cat-lock centerBegin --after omarchy.indicators
else
  echo "The cat button is already on your top bar."
fi

echo
echo "Installed. If the cat button does not show, run: omarchy-restart-shell"
echo
echo "Checking that the cat lock is allowed to read your built-in keyboard:"
if "$BIN/cat-lock-daemon" --check; then
  echo "All good. Click the cat in the top bar to try it."
else
  grp=$(stat -c %G /dev/input/event* 2>/dev/null | sort | uniq -c | sort -rn | awk 'NR==1{print $2}')
  echo
  echo "One-time step needed: your user can't read the keyboard yet."
  echo "Run this in a terminal (it asks for your password), then log out and back in:"
  echo "    sudo usermod -aG ${grp:-input} $USER"
  echo "To see which keyboards were found (or not), run: cat-lock-daemon --list"
fi
