#!/usr/bin/env python3
"""Synthetic key-event tests for the paw detector (no devices, never locks).
Run: python3 tests/test_paws.py"""
import importlib.machinery, importlib.util, os, sys, unittest
HERE = os.path.dirname(os.path.abspath(__file__))
loader = importlib.machinery.SourceFileLoader('paws', os.path.join(HERE, '..', 'bin', 'cat-lock-paws'))
spec = importlib.util.spec_from_loader('paws', loader); paws = importlib.util.module_from_spec(spec); loader.exec_module(paws)

K = dict(zip('1234567890', range(2, 12)))
K.update(zip('qwertyuiop', range(16, 26))); K.update(zip('asdfghjkl', range(30, 39))); K.update(zip('zxcvbnm', range(44, 51)))
K.update({' ': 57, 'SHIFT': 42, 'CTRL': 29, 'ALT': 56, 'SUPER': 125, 'UP': 103, 'BKSP': 14})

def run(events, sens='normal', until=None, step=0.01):
    """events: (time, key, 1 down / 0 up). Ticks the detector like the watcher does."""
    d = paws.Detector(sens); events = sorted(events, key=lambda e: e[0])
    end = until if until is not None else (events[-1][0] + 3.0 if events else 1)
    i, t = 0, 0.0
    while t <= end:
        while i < len(events) and events[i][0] <= t:
            r = d.feed(events[i][0], K[events[i][1]], events[i][2]); i += 1
            if r: return r
        r = d.check(t)
        if r: return r
        t = round(t + step, 4)
    return None

def typing(text, start=0.0, gap=0.07, hold=0.09):
    ev, t = [], start
    for ch in text:
        if ch not in K: t += gap; continue
        ev += [(t, ch, 1), (t + hold, ch, 0)]; t += gap
    return ev

def keys_down(keys, t0, spread, hold):
    return [ev for i, k in enumerate(keys) for ev in ((t0 + i * spread, k, 1), (t0 + i * spread + hold, k, 0))]

class NoFalseAlarms(unittest.TestCase):
    def test_fast_typing(self):          # ~170 wpm with overlapping key holds
        for s in paws.SENS:
            self.assertIsNone(run(typing('the quick brown fox jumps over the lazy dog then types this sentence', gap=0.06, hold=0.11), s), s)
    def test_th_rolls(self):
        ev = []
        for n in range(20):
            t = n * 0.4; ev += [(t, 't', 1), (t + 0.03, 'h', 1), (t + 0.10, 't', 0), (t + 0.13, 'h', 0)]
        for s in paws.SENS: self.assertIsNone(run(ev, s), s)
    def test_wasd_shift_gaming(self):    # hold W and Shift for seconds, strafe with A / D
        ev = [(0, 'SHIFT', 1), (0.02, 'w', 1), (0.5, 'a', 1), (1.5, 'a', 0), (2.0, 'd', 1), (3.0, 'd', 0), (4.0, 'w', 0), (4.0, 'SHIFT', 0)]
        for s in paws.SENS: self.assertIsNone(run(ev, s), s)
    def test_wasd_jump(self):            # W + D held, tap space
        ev = [(0, 'w', 1), (0.3, 'd', 1), (1.0, ' ', 1), (1.1, ' ', 0), (2.0, 'd', 0), (2.5, 'w', 0)]
        for s in paws.SENS: self.assertIsNone(run(ev, s), s)
    def test_shortcuts(self):            # Ctrl+Shift+T, Super+Alt+C, Ctrl+C held
        ev = [(0, 'CTRL', 1), (0.05, 'SHIFT', 1), (0.1, 't', 1), (0.5, 't', 0), (0.6, 'SHIFT', 0), (0.6, 'CTRL', 0),
              (1.0, 'SUPER', 1), (1.02, 'ALT', 1), (1.05, 'c', 1), (1.6, 'c', 0), (1.6, 'ALT', 0), (1.6, 'SUPER', 0),
              (2.0, 'CTRL', 1), (2.05, 'c', 1), (3.5, 'c', 0), (3.5, 'CTRL', 0)]
        for s in paws.SENS: self.assertIsNone(run(ev, s), s)
    def test_holding_arrow_and_backspace(self):
        ev = [(0, 'UP', 1), (3, 'UP', 0), (3.5, 'BKSP', 1), (6, 'BKSP', 0)]
        for s in paws.SENS: self.assertIsNone(run(ev, s), s)

class CatsAreCaught(unittest.TestCase):
    def test_paw_press(self):            # a paw lands on F and G together and stays
        self.assertEqual(run([(0, 'f', 1), (0.02, 'g', 1), (1.0, 'f', 0), (1.0, 'g', 0)]), 'press')
    def test_paw_cluster(self):          # a paw rolls onto S D F over 200 ms
        self.assertIn(run([(0, 's', 1), (0.1, 'd', 1), (0.2, 'f', 1), (1.0, 's', 0), (1.0, 'd', 0), (1.0, 'f', 0)]), ('cluster', 'press'))
    def test_palm_chord(self):           # a whole paw / palm: many keys at once
        self.assertIn(run(keys_down(['h', 'j', 'k', 'n', 'm'], 0, 0.03, 1.0)), ('chord', 'press', 'cluster'))
    def test_sitting_cat(self):          # keys far apart, pressed slowly, then pinned
        r = run([(0, 'q', 1), (0.6, 'p', 1), (1.2, 'z', 1), (6, 'q', 0), (6, 'p', 0), (6, 'z', 0)])
        self.assertEqual(r, 'sit')
    def test_walking_cat(self):          # paw after paw across the keyboard
        ev = keys_down(['a', 's'], 0, 0.02, 0.6) + keys_down(['g', 'h'], 0.8, 0.03, 0.6)
        self.assertEqual(run(ev), 'press')
    def test_low_sensitivity_still_catches_a_sit(self):
        r = run([(0, 'q', 1), (0.6, 'p', 1), (1.2, 'z', 1), (1.8, 'm', 1), (9, 'q', 0)], 'low')
        self.assertEqual(r, 'sit')

if __name__ == '__main__':
    unittest.main(verbosity=2)
