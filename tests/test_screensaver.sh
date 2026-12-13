#!/bin/bash
# Test cat-lock-screensaver watcher in a throwaway HOME with fake lock status and fake launchers.
# Never touches the real display, the real lock or Omarchy's screensaver.
set -u
SRC="${1:?script under test}"
T=$(mktemp -d /tmp/catlock-sstest.XXXXXX)
export HOME="$T/home" XDG_STATE_HOME="$T/home/.local/state"
mkdir -p "$HOME/.local/bin" "$HOME/.config/omarchy/plugins/cat-lock/screensavers/catlock" "$XDG_STATE_HOME/cat-lock" "$T/fakebin"
cp "$SRC" "$HOME/.local/bin/cat-lock-screensaver"; chmod +x "$HOME/.local/bin/cat-lock-screensaver"
touch "$HOME/.config/omarchy/plugins/cat-lock/screensavers/catlock/shell.qml"
echo on > "$XDG_STATE_HOME/cat-lock/screensaver"
echo unlocked > "$T/lock"
LOG="$T/calls.log"; : > "$LOG"; export LOG
cat > "$HOME/.local/bin/cat-lock" <<EOF
#!/bin/bash
cat "$T/lock"
EOF
cat > "$T/fakebin/quickshell" <<'EOF'
#!/bin/bash
echo "$(date +%s.%N) quickshell $* pid=$$" >> "$LOG"
if [[ -f "$T/crash" ]]; then exit 1; fi
exec sleep 100000
EOF
for c in omarchy-launch-screensaver omarchy-screensaver ttfx; do
  cat > "$T/fakebin/$c" <<'EOF'
#!/bin/bash
echo "$(date +%s.%N) FORBIDDEN $c $* pid=$$" >> "$LOG"
exec sleep 100000
EOF
done
chmod +x "$HOME/.local/bin/cat-lock" "$T/fakebin/"*
export PATH="$T/fakebin:$PATH"
export CATLOCK_POLL=0.25 CATLOCK_RELAUNCH_DELAY=2 CATLOCK_MAX_DELAY=8 CATLOCK_MAX_RELAUNCH=4
S="$HOME/.local/bin/cat-lock-screensaver"
fails=0
ok() { echo "PASS: $1"; }
bad() { echo "FAIL: $1"; fails=$((fails+1)); }
launches() { grep -c " quickshell " "$LOG"; }
ourpid() { awk '{print $1}' "$XDG_STATE_HOME/cat-lock/screensaver.pid" 2>/dev/null; }
alive_ours() { local p; p=$(ourpid); [[ -n $p && $p != 0 ]] && kill -0 "$p" 2>/dev/null; }

# a stand-in for the regular Omarchy screensaver, running the whole time
"$T/fakebin/omarchy-screensaver" & REG=$!
sleep 0.2
: > "$LOG"

"$S" watch & W=$!
sleep 4
[[ $(launches) == 0 ]] && ok "unlocked for a while: no launches" || bad "unlocked: $(launches) launches"

echo locked > "$T/lock"
sleep 1.5
[[ $(launches) == 1 ]] && ok "lock: exactly one launch" || bad "lock: $(launches) launches"
grep -q "screensavers/catlock/shell.qml" "$LOG" && ok "launch is the bundled Catlock screensaver" || bad "wrong thing launched"
alive_ours && ok "our screensaver is running" || bad "our screensaver not running"

P=$(ourpid)
kill "$P"
sleep 1.2
[[ $(launches) == 1 ]] && ok "died while locked: not relaunched immediately" || bad "relaunched too soon ($(launches))"
sleep 2.5
n=$(launches)
[[ $n == 2 ]] && ok "died while locked: exactly one relaunch after the delay" || bad "after delay: $n launches"
alive_ours && ok "relaunched screensaver running" || bad "relaunch not running"
sleep 3
[[ $(launches) == 2 ]] && ok "still locked, running: no extra launches" || bad "extra launches: $(launches)"

# repeated crashes
touch "$T/crash"
P=$(ourpid); kill "$P" 2>/dev/null
before=$(launches); tc=$(date +%s.%N)
sleep 75
after=$(launches)
crashes=$(( after - before ))
echo "crash-loop launches in 30 s: $crashes (limit CATLOCK_MAX_RELAUNCH=4 per lock)"
grep " quickshell " "$LOG" | tail -n "$crashes" | awk -v t0="$tc" '{printf "  crash launch +%.1f s\n", $1 - t0}'
(( crashes <= 4 )) && ok "repeated crashes: relaunches capped at 4 per lock" || bad "repeated crashes: $crashes relaunches"
rm -f "$T/crash"

echo unlocked > "$T/lock"
sleep 1.5
alive_ours && bad "unlock: our screensaver still running" || ok "unlock: our screensaver stopped"
kill -0 "$REG" 2>/dev/null && ok "unlock: regular Omarchy screensaver stand-in untouched" || bad "regular screensaver was killed"
n=$(launches)
sleep 4
[[ $(launches) == $n ]] && ok "unlocked afterwards: no launches" || bad "launched while unlocked"
kill -0 "$REG" 2>/dev/null && ok "unlocked with regular screensaver running: untouched" || bad "regular screensaver gone"
grep -q FORBIDDEN "$LOG" && bad "an Omarchy screensaver command was called" || ok "no Omarchy screensaver command ever called"
kill -0 "$W" 2>/dev/null && ok "watcher still running" || bad "watcher died"

kill "$W" 2>/dev/null; wait "$W" 2>/dev/null
kill "$REG" 2>/dev/null
pkill -f -- "$T/" 2>/dev/null
echo "calls:"; cat "$LOG"
rm -rf "$T"
echo "failures: $fails"
exit $(( fails > 0 ))

