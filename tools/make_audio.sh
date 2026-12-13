#!/bin/bash
# Generates the shipped audio: shoo sounds (synthesized here) and voice clips (Piper TTS).
set -u
OUT=$1; TTS=$2
mkdir -p "$OUT/sounds" "$OUT/voices"
python3 - "$OUT/sounds" <<'PY'
import math, random, struct, sys, wave
out = sys.argv[1]; SR = 22050; random.seed(7)
def save(name, s):
    peak = max(1e-9, max(abs(x) for x in s)); g = 0.35 / peak       # moderate level, never loud
    with wave.open(f"{out}/{name}.wav", "w") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, x * g)) * 32767)) for x in s))
def env(n, a, r):
    return [min(1, i / max(1, a * SR)) * min(1, (n - i) / max(1, r * SR)) for i in range(n)]
def hp(s, k):          # one-pole high-pass
    o, y, px = [], 0.0, 0.0
    for x in s: y = k * (y + x - px); px = x; o.append(y)
    return o
def lp(s, k):
    o, y = [], 0.0
    for x in s: y += k * (x - y); o.append(y)
    return o
def noise(n): return [random.uniform(-1, 1) for _ in range(n)]
# hiss: breathy cat hiss, band-limited noise (no ultrasonics: low-passed well below 9 kHz)
n = int(0.9 * SR); s = lp(hp(noise(n), 0.85), 0.55); e = env(n, 0.06, 0.35)
save("hiss", [a * b for a, b in zip(s, e)])
# pssst: soft "p" then "ssst"
n = int(1.0 * SR); s = lp(hp(noise(n), 0.9), 0.5)
e = [(0.5 if i < 0.03 * SR else 0) + (min(1, max(0, (i - 0.1 * SR) / (0.08 * SR))) * min(1, (n - i) / (0.25 * SR)) if i > 0.1 * SR else 0) for i in range(n)]
save("pssst", [a * b for a, b in zip(s, e)])
# harmonica: reedy two-note whine with gentle vibrato and a falling bend
n = int(1.1 * SR); out_s = []
for i in range(n):
    t = i / SR; f = 660 - 90 * (t / 1.1) ** 2; vib = 1 + 0.012 * math.sin(2 * math.pi * 5.5 * t)
    ph = 2 * math.pi * f * vib * t
    v = sum(math.sin(k * ph) / k ** 1.3 for k in range(1, 8)) + 0.6 * sum(math.sin(k * ph * 1.26) / k ** 1.5 for k in range(1, 6))
    out_s.append(v)
save("harmonica", [a * b for a, b in zip(lp(out_s, 0.35), env(n, 0.08, 0.3))])
# tsk-tsk: two soft tongue clicks
n = int(0.7 * SR); s = hp(noise(n), 0.7)
e = [math.exp(-((i / SR - c) / 0.012) ** 2) for i in range(n) for c in [0]]
e = [max(math.exp(-((i / SR - 0.12) / 0.012) ** 2), math.exp(-((i / SR - 0.42) / 0.012) ** 2)) for i in range(n)]
save("tsk-tsk", [a * b for a, b in zip(s, e)])
# chime: one calm low bell, a polite "hey"
n = int(1.2 * SR)
save("chime", [math.exp(-3 * i / SR) * (math.sin(2 * math.pi * 523 * i / SR) + 0.4 * math.sin(2 * math.pi * 1046 * i / SR) + 0.2 * math.sin(2 * math.pi * 1569 * i / SR)) * min(1, i / (0.01 * SR)) for i in range(n)])
PY
for f in "$OUT"/sounds/*.wav; do ffmpeg -loglevel error -y -i "$f" -ac 1 -c:a libvorbis -q:a 2 "${f%.wav}.ogg" && rm "$f"; done
say() { # voice id, model, speaker, file, text
  mkdir -p "$OUT/voices/$1"; local w; w=$(mktemp --suffix=.wav)
  if [ -n "$3" ]; then echo "$5" | "$TTS/venv/bin/piper" -m "$TTS/$2.onnx" -s "$3" -f "$w" 2>/dev/null; else echo "$5" | "$TTS/venv/bin/piper" -m "$TTS/$2.onnx" -f "$w" 2>/dev/null; fi
  ffmpeg -loglevel error -y -i "$w" -af "silenceremove=start_periods=1:start_threshold=-50dB,loudnorm=I=-20:TP=-4" -ar 22050 -ac 1 -c:a libvorbis -q:a 2 "$OUT/voices/$1/$4.ogg"; rm -f "$w"
}
# shellcheck disable=SC2086  # $v is split on purpose
for v in "ada en_US-ljspeech-high " "cori en_GB-cori-high " "robin en_US-libritts_r-medium 20" "sam en_US-libritts_r-medium 300"; do
  set -- $v; id=$1; model=$2; spk=${3:-}
  say $id $model "$spk" hello-kitty "Hello kitty."
  say $id $model "$spk" cat-alert "Cat alert!"
  say $id $model "$spk" engaged "Cat lock engaged."
  for c in cat bird reptile kid; do say $id $model "$spk" oh-great-$c "Oh great, it's the $c again."; done
  say $id $model "$spk" goodbye-kitty "Goodbye kitty."
  say $id $model "$spk" disengaged "Cat lock disengaged."
  say $id $model "$spk" all-clear "All clear."
done
echo GEN-DONE