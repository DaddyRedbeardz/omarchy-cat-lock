#!/usr/bin/env python3
"""Synthetic key-event tests for the paw detector (no devices, never locks).
Run: python3 tests/test_paws.py"""
import importlib.machinery, importlib.util, os, sys, unittest
HERE = os.path.dirname(os.path.abspath(__file__))
loader = importlib.machinery.SourceFileLoader('paws', os.path.join(HERE, '..', 'bin', 'cat-lock-paws'))
spec = importlib.util.spec_from_loader('paws', loader); paws = importlib.util.module_from_spec(spec); loader.exec_module(paws)

K = dict(zip('1234567890', range(2, 12)))
K.update(zip('qwertyuiop', range(16, 26))); K.update(zip('asdfghjkl', range(30, 39))); K.update(zip('zxcvbnm', range(44, 51)))
K.update({' ': 57, 'SHIFT': 42, 'CTRL': 29, 'ALT': 56, 'SUPER': 125, 'UP': 103, 'LEFT': 105, 'BKSP': 14,
          'DEL': 111, 'ENTER': 28, 'KPENTER': 96, 'TAB': 15, 'ESC': 1, 'CAPS': 58, 'F5': 63})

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
    def test_wasd_shift_gaming(self):    # gaming holds W for seconds; since 3.6.1 that is the "hold" rule.
        # Games are protected by the fullscreen pause instead (see FullscreenPause).
        ev = [(0, 'SHIFT', 1), (0.02, 'w', 1), (0.5, 'a', 1), (1.5, 'a', 0), (2.0, 'd', 1), (3.0, 'd', 0), (4.0, 'w', 0), (4.0, 'SHIFT', 0)]
        for s in paws.SENS: self.assertEqual(run(ev, s), 'hold', s)
    def test_wasd_short_holds(self):     # W + D held briefly (under the hold time), tap space
        ev = [(0, 'w', 1), (0.3, 'd', 1), (0.8, ' ', 1), (0.9, ' ', 0), (1.2, 'd', 0), (1.4, 'w', 0)]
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
        self.assertIn(r, ('sit', 'hold'))     # the first key is held 2 s, so "hold" fires too
    def test_walking_cat(self):          # paw after paw across the keyboard
        ev = keys_down(['a', 's'], 0, 0.02, 0.6) + keys_down(['g', 'h'], 0.8, 0.03, 0.6)
        self.assertEqual(run(ev), 'press')
    def test_low_sensitivity_still_catches_a_sit(self):
        r = run([(0, 'q', 1), (0.6, 'p', 1), (1.2, 'z', 1), (1.8, 'm', 1), (9, 'q', 0)], 'low')
        self.assertIn(r, ('sit', 'hold'))


class SingleKeyHold(unittest.TestCase):
    def held(self, key, secs, sens='normal', repeats=True):
        ev = [(0, key, 1)]
        if repeats:                      # the keyboard auto-repeats while held
            t = 0.25
            while t < secs: ev.append((t, key, 2)); t += 0.03
        ev.append((secs, key, 0))
        return run(ev, sens, until=secs + 0.5)

    def test_f_held_2_5s_triggers_on_normal(self):
        self.assertEqual(self.held('f', 2.5), 'hold')
    def test_f_held_1_0s_does_not(self):
        self.assertIsNone(self.held('f', 1.0))
    def test_sensitivity_times(self):
        self.assertIsNone(self.held('f', 1.3, 'high')); self.assertEqual(self.held('f', 1.7, 'high'), 'hold')
        self.assertIsNone(self.held('f', 2.7, 'low'));  self.assertEqual(self.held('f', 3.2, 'low'), 'hold')
    def test_repeats_do_not_reset_the_timer(self):
        self.assertEqual(self.held('f', 2.5, repeats=True), self.held('f', 2.5, repeats=False))
    def test_excluded_keys_held_5s(self):
        for key in (' ', 'UP', 'LEFT', 'BKSP', 'DEL', 'ENTER', 'KPENTER', 'TAB', 'ESC', 'SHIFT', 'CTRL', 'ALT', 'SUPER', 'CAPS', 'F5'):
            for s in paws.SENS: self.assertIsNone(self.held(key, 5.0, s), (key, s))

class FullscreenPause(unittest.TestCase):
    def fake_hyprctl(self, payload):
        import json, subprocess
        from unittest import mock
        return mock.patch.object(paws.subprocess, 'run', return_value=subprocess.CompletedProcess([], 0, json.dumps(payload), ''))
    def test_fullscreen_is_detected(self):
        with self.fake_hyprctl({'fullscreen': 2, 'fullscreenClient': 2}): self.assertTrue(paws.focused_fullscreen())
        with self.fake_hyprctl({'fullscreen': 1, 'fullscreenClient': 1}): self.assertFalse(paws.focused_fullscreen())   # maximized
        with self.fake_hyprctl({}): self.assertFalse(paws.focused_fullscreen())
    def watch(self, events, fullscreen, sens='normal', until=6.0):
        """The watcher's loop with fake devices and a mocked fullscreen check."""
        import contextlib, io, json, struct, subprocess
        from unittest import mock
        fmt = struct.Struct('llHHi'); data = b''.join(fmt.pack(int(t), int((t % 1) * 1e6), 1, K[k], v) for t, k, v in sorted(events))
        clock = {'t': 0.0}; sent = {'done': False}; locks = []
        class FakeSel:
            def select(self_, r, w, x, timeout):
                clock['t'] += timeout
                if clock['t'] > until: raise KeyboardInterrupt
                return ([7] if not sent['done'] else []), [], []
        def fake_read(fd, n):
            sent['done'] = True; return data
        def fake_run(cmd, **kw):
            if cmd[:2] == ['hyprctl', 'activewindow']:
                return subprocess.CompletedProcess(cmd, 0, json.dumps({'fullscreen': 2 if fullscreen else 0}), '')
            if cmd[-1:] == ['on']: locks.append('lock')
            return subprocess.CompletedProcess(cmd, 0, 'unlocked', '')
        with mock.patch.object(paws, 'setting', lambda n, d: sens if n == 'sensitivity' else d), \
             mock.patch.object(paws, 'keyboards', lambda: ['/dev/null']), \
             mock.patch.object(paws.os, 'open', lambda *a: 7), mock.patch.object(paws.os, 'close', lambda fd: None), \
             mock.patch.object(paws.os, 'read', fake_read), mock.patch.object(paws, 'select', FakeSel()), \
             mock.patch.object(paws, 'time', mock.Mock(time=lambda: clock['t'], sleep=lambda s: clock.__setitem__('t', clock['t'] + s))), \
             mock.patch.object(paws.subprocess, 'run', fake_run), \
             mock.patch.object(paws.subprocess, 'Popen', lambda *a, **k: locks.append('sound')), \
             mock.patch.object(paws.sys, 'argv', ['cat-lock-paws']):
            try:
                with contextlib.redirect_stdout(io.StringIO()), contextlib.redirect_stderr(io.StringIO()):
                    paws.main()
            except KeyboardInterrupt:
                pass
        return locks
    def test_held_key_in_fullscreen_game_does_not_lock(self):
        self.assertEqual(self.watch([(0, 'w', 1)], fullscreen=True), [])
    def test_held_key_outside_fullscreen_locks(self):
        self.assertIn('lock', self.watch([(0, 'f', 1)], fullscreen=False))

if __name__ == '__main__':
    unittest.main(verbosity=2)
