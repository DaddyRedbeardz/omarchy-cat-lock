#!/bin/bash
# Install omarchy-cat-lock for the current user. Safe to re-run.
# Only uses sudo (asking for your password) if your user can't read the laptop keyboard yet.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
BIN="$HOME/.local/bin"
PLUGIN="$HOME/.config/omarchy/plugins/cat-lock"
STATE="${XDG_STATE_HOME:-$HOME/.local/state}/cat-lock"
SHELLJSON="$HOME/.config/omarchy/shell.json"
STAMP=$(date +%Y%m%d-%H%M%S)
USER="${USER:-$(id -un)}"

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
install -m 755 "$HERE/bin/cat-lock-sound" "$BIN/cat-lock-sound"
install -m 755 "$HERE/bin/cat-lock-paws" "$BIN/cat-lock-paws"
install -m 755 "$HERE/bin/cat-lock-screensaver" "$BIN/cat-lock-screensaver"
install -m 644 "$HERE/plugin/CatLock.qml" "$PLUGIN/CatLock.qml"
install -m 644 "$HERE/plugin/manifest.json" "$PLUGIN/manifest.json"
install -m 644 "$HERE"/plugin/icons/*.png "$PLUGIN/icons/"
install -m 644 "$HERE"/plugin/icons/*.svg "$PLUGIN/icons/"   # 3.7.2: Catlock logo
rm -rf "$PLUGIN/audio" && cp -R "$HERE/plugin/audio" "$PLUGIN/audio"
rm -rf "$PLUGIN/screensavers" && cp -R "$HERE/plugin/screensavers" "$PLUGIN/screensavers"

# 3.7.2: Catlock logo as the app icon (hicolor theme) and a launcher entry for the settings window.
DATA="${XDG_DATA_HOME:-$HOME/.local/share}"
for sz in 16 32 48 128 256; do
  install -Dm 644 "$HERE/icons/logo/catlock-logo-$sz.png" "$DATA/icons/hicolor/${sz}x${sz}/apps/catlock-logo.png"
done
install -Dm 644 "$HERE/icons/logo/catlock-logo.svg" "$DATA/icons/hicolor/scalable/apps/catlock-logo.svg"
install -Dm 644 "$HERE/desktop/cat-lock-settings.desktop" "$DATA/applications/cat-lock-settings.desktop"
# The settings window is a Quickshell window (app id org.quickshell), and the Omarchy title bar
# draws the gear from Quickshell's own desktop entry. A user entry with the same id gives it the logo.
if [[ ! -e $DATA/applications/org.quickshell.desktop ]] || grep -q '^Icon=catlock-logo$' "$DATA/applications/org.quickshell.desktop"; then
  install -Dm 644 "$HERE/desktop/org.quickshell.desktop" "$DATA/applications/org.quickshell.desktop"
else
  echo "Kept your own $DATA/applications/org.quickshell.desktop; the title bar icon was not changed."
fi
command -v gtk-update-icon-cache >/dev/null 2>&1 && gtk-update-icon-cache -q -t "$DATA/icons/hicolor" 2>/dev/null
command -v update-desktop-database >/dev/null 2>&1 && update-desktop-database -q "$DATA/applications" 2>/dev/null
# 3.7.2: a saved "hiss" alert sound (removed in 3.7.2) becomes off.
"$BIN/cat-lock-style" get sound >/dev/null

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

# Keyboard shortcut: Super + Alt + C locks the keyboard. Wired the way Omarchy documents personal
# bindings: a line in ~/.config/hypr/bindings.lua (backed up first, added once, easy to remove).
BINDINGS="$HOME/.config/hypr/bindings.lua"
MARK_START="-- >>> omarchy-cat-lock shortcut >>>"
MARK_END="-- <<< omarchy-cat-lock shortcut <<<"
if [[ ! -f $BINDINGS ]]; then
  echo "No $BINDINGS found, so no Super + Alt + C lock shortcut was added (the cat button still works)."
elif grep -qF -- "$MARK_START" "$BINDINGS"; then
  # Refresh the block (3.6 adds the settings window's float rule), keeping the user's other lines.
  if ! grep -qF 'Cat Lock Settings' "$BINDINGS"; then
    cp -a "$BINDINGS" "$BINDINGS.bak-catlock-$STAMP"
    sed -i "/<<< omarchy-cat-lock shortcut <<</i o.window({ title = \"^Cat Lock Settings\$\" }, { tag = \"+floating-window\" })" "$BINDINGS"
    echo "Added the floating rule for the Cat Lock Settings window."
    hyprctl reload >/dev/null 2>&1 || true
  fi
  echo "The Super + Alt + C lock shortcut is already set up."
else
  used=$(omarchy menu keybindings --print 2>/dev/null | grep '^SUPER ALT + C ' || true)
  if [[ -n $used ]]; then
    echo "Skipped the Super + Alt + C lock shortcut: that key is already used ($used)."
  else
    cp -a "$BINDINGS" "$BINDINGS.bak-catlock-$STAMP" && echo "backed up $BINDINGS"
    {
      echo
      echo "$MARK_START"
      echo "-- Lock the laptop keyboard (cat lock). Unlock by clicking the cat or typing c-a-t."
      echo 'o.bind("SUPER + ALT + C", "Cat lock: lock keyboard", os.getenv("HOME") .. "/.local/bin/cat-lock on")'
      echo '-- The Cat Lock Settings window floats, like other small Omarchy windows.'
      echo 'o.window({ title = "^Cat Lock Settings$" }, { tag = "+floating-window" })'
      echo "$MARK_END"
    } >> "$BINDINGS"
    echo "Added the lock shortcut: Super + Alt + C"
    hyprctl reload >/dev/null 2>&1 || true
  fi
fi

echo
echo "Installed. If the cat button does not show, run: omarchy-restart-shell"
echo "Tip: right-click the cat to pick a style, and to show the icon only while the keyboard is locked (lock with Super + Alt + C)."
echo
echo "Checking that the cat lock is allowed to read your built-in keyboard:"

# ---------------- keyboard access ----------------
# Most laptops give /dev/input/event* to a group (usually "input") that a normal user isn't in.
# The fix is one-time: add the user to that group. Group changes only apply after the next login,
# so we also give read access to the current devices right away with a temporary ACL (setfacl).

# The /dev/input/event* devices of the built-in keyboard (as listed by the daemon), or all of them.
keyboard_devices() {
  local d=() p
  while read -r p _; do [[ $p == /dev/input/event* && -e $p ]] && d+=("$p"); done < <("$BIN/cat-lock-daemon" --check 2>/dev/null || true)
  if (( ${#d[@]} == 0 )); then
    for p in /dev/input/event*; do [[ -e $p ]] && d+=("$p"); done
  fi
  printf '%s\n' "${d[@]}"
}

# The group that owns the keyboard devices (the most common one).
keyboard_group() {
  local p
  while read -r p; do [[ -n $p ]] && stat -c %G "$p" 2>/dev/null; done < <(keyboard_devices) \
    | sort | uniq -c | sort -rn | awk 'NR==1{print $2}'
}

manual_help() {
  local g=$1
  echo
  echo "To finish later, run this in a terminal (it asks for your password), then log out and back in (or reboot):"
  echo "    sudo usermod -aG $g $USER"
  echo "To see which keyboards were found, run: cat-lock-daemon --list"
}

if "$BIN/cat-lock-daemon" --check; then
  echo
  echo "Ready, click the cat in the top bar to try it."
  exit 0
fi

chk=$("$BIN/cat-lock-daemon" --check 2>&1 || true)
if [[ $chk == *"no built-in keyboard found"* ]]; then
  echo
  echo "No built-in keyboard was found, so there is nothing to give access to yet."
  echo "See what was found with: cat-lock-daemon --list   (then see README: 'Which keyboard gets locked?')"
  exit 0
fi

grp=$(keyboard_group); grp=${grp:-input}
in_group=no
groups_now=" $(id -nG "$USER" 2>/dev/null || true) "
[[ $groups_now == *" $grp "* ]] && in_group=yes

echo
if [[ $in_group == yes ]]; then
  echo "Your user is already in the '$grp' group, but that isn't active in this login yet."
else
  echo "One-time step: your user needs to be in the '$grp' group to read the laptop keyboard."
fi

if [[ ! -t 0 ]]; then
  manual_help "$grp"
  exit 0
fi

ans=""
read -r -p "Give your user keyboard access now? [Y/n] " ans || ans=""
case "${ans,,}" in
  n|no) echo "Skipped."; manual_help "$grp"; exit 0 ;;
esac

if ! command -v sudo >/dev/null 2>&1; then
  echo "sudo isn't available here."; manual_help "$grp"; exit 0
fi

sudo_failed=no
if [[ $in_group == no ]]; then
  echo "Adding $USER to the '$grp' group (type your password if asked)..."
  if ! sudo usermod -aG "$grp" "$USER"; then
    sudo_failed=yes
    echo "That didn't work (wrong password, or sudo refused)."
  fi
fi

# Make it work right now, without logging out: temporary read access on the current devices.
if [[ $sudo_failed == no ]] && command -v setfacl >/dev/null 2>&1; then
  mapfile -t devs < <(keyboard_devices)
  if (( ${#devs[@]} )); then
    echo "Giving $USER read access to the keyboard for this session..."
    sudo setfacl -m "u:$USER:r" "${devs[@]}" || echo "(Couldn't set temporary access; that's okay, the group still works after a new login.)"
  fi
fi

echo
if "$BIN/cat-lock-daemon" --check; then
  echo "Ready, click the cat in the top bar to try it."
elif [[ $sudo_failed == no ]] && { [[ $in_group == yes ]] || [[ " $(id -nG "$USER" 2>/dev/null || true) " == *" $grp "* ]]; }; then
  echo "Log out and back in (or reboot) once to finish. After that, click the cat in the top bar."
else
  manual_help "$grp"
fi
