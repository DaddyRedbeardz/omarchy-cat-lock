# Changelog

## 3.7.5
- **New Catlock logo.** The logo is now a single shape that is both a padlock and a cat: the lock body is a cat face, with the ears as its top corners, the shackle between them, eyes, and a diamond nose that is the keyhole. It is drawn in the Catlock screensaver's palette (deep teal face, cyan-to-teal shackle, pale gold eyes, cyan keyhole) on the dark badge, so it reads on light and dark themes. It is original artwork for this project (CC0). It replaces the earlier logo in the settings window header, the app icon (hicolor icons and the Cat Lock Settings launcher entry), the settings window's title bar, and the README header. The top-bar cat button is unchanged.

## 3.7.4
- **Clear wording: while the Catlock screensaver is on, the only way to unlock is typing c-a-t.** The touchpad and clicks do nothing, and the cat icon can't be reached under the screensaver. The settings window captions, the bar tooltip while locked, the README, the story and the changelog now say this. No wording suggests the touchpad hides or dismisses the screensaver.
- **Hint on the screensaver.** The bundled Catlock screensaver now always shows a small line near the bottom: "Keyboard locked · Type c-a-t to unlock". It takes no keyboard focus.
- **Lock notice.** When "Screensaver while locked" is on, the lock notice says "Type c-a-t to unlock the keyboard and close the screensaver." Otherwise it is unchanged.

## 3.7.3
- **Screensaver stays up while locked.** The Catlock screensaver no longer disappears when the touchpad moves, is clicked or scrolled. It ignores and swallows pointer input, so nothing underneath gets clicked either. It stays up until the keyboard is unlocked by typing c-a-t, and closes promptly on unlock. It still takes no keyboard focus, so c-a-t keeps working.
- **Keep-alive, Catlock screensaver only.** If the Catlock screensaver closes for any other reason while still locked (a crash, or something killing it), the watcher brings it back after 3 seconds, then with a doubling delay (6, 12, ... up to 60 seconds), and at most 8 times per lock.
- **Omarchy's own screensaver is never touched.** Earlier versions could fall back to `~/.config/omarchy/plugins/cat-lock/screensaver.txt` shown with Omarchy's screensaver binary, or to `omarchy-launch-screensaver`, and looked for any running screensaver with `pgrep`. Those fallbacks and checks are removed: cat lock now only starts and stops the bundled Catlock screensaver process it started itself. While the keyboard is unlocked, your regular screensaver works exactly as Omarchy set it up. Screensaver settings are not changed.
- The settings window caption no longer says "Move the touchpad to hide it"; it says the screensaver stays up until the keyboard is unlocked by typing c-a-t.
- New test: `tests/test_screensaver.sh` (runs in a throwaway HOME with fake launchers).

## 3.7.2
- **Dropdowns for Sounds & voices.** The alert sound, voice, lock phrase and unlock phrase are now picked from theme-styled dropdown boxes instead of rows of chips. Picking an item still plays a short preview; Off plays nothing. The other sections keep their chips.
- **All sounds off on a fresh install.** The alert sound, voice, lock phrase and unlock phrase now all default to Off (the phrases used to default to "Hello kitty" and "Goodbye kitty"). Saved choices are kept when updating.
- **Hiss removed.** The Hiss alert sound is gone (file, option and docs). A saved Hiss becomes Off.
- **"Shoo sound" is now "Alert sound"** in the settings window and the docs.
- **Catlock logo.** A new logo (classic cat in front of a padlock, CC0) appears in the settings window header, as the app icon (hicolor icons plus a "Cat Lock Settings" launcher entry), and in the README header. The title bar of the settings window shows it too, in place of the generic Quickshell gear.

## 3.7.1
- The settings window now says "Shows the Catlock screensaver while the keyboard is locked." with no name in it. Elsewhere in the repo (README, story, changelog), the author is referred to as DaddyRedbeardz.

## 3.7.0
- **DaddyRedbeardz's Catlock screensaver bundled.** "Screensaver while locked" now shows DaddyRedbeardz's own screensaver: a "catlock" wordmark with Omarchy-style effects and a pixel cat that ages through 7 stages with the lock time. It is copied into `plugin/screensavers/catlock/` and installed with the plugin, so one download covers everything. It runs without taking keyboard focus, and starts at the real lock time.
- Order of choice: a personal `~/.config/omarchy/plugins/cat-lock/screensaver.txt` if present, otherwise the bundled Catlock screensaver, otherwise `omarchy-launch-screensaver`.
- New: `cat-lock-screensaver preview [seconds] [minutes]` shows it briefly without locking.

## 3.6.1
- **Auto-detect: single-key hold.** Cats usually step on one key and hold it, so any single key held continuously for 2.0 s (Normal; 1.5 s High, 3.0 s Low) now locks. Arrows, space, backspace, delete, Enter / keypad Enter, Tab, Escape, modifiers, Caps Lock, Num/Scroll Lock, Pause and the function keys don't count. Auto-repeat doesn't restart the timer.
- **Auto-detect pauses while the focused window is fullscreen** (games, videos), checked with `hyprctl activewindow -j` about every 1.5 s.
- **Lock wallpapers removed** (Aging cat, Cat nap, Night sky, Plain, and their previews). Replaced by one on/off toggle, **Screensaver while locked** (default off), in the dropdown and the settings window. It shows Omarchy's screensaver while the keyboard is locked: `~/.config/omarchy/plugins/cat-lock/screensaver.txt` if present, otherwise your normal `omarchy-launch-screensaver`. The keyboard stays locked. New: `cat-lock-screensaver`.
- Tests: 20 detector tests, including the hold rule and the fullscreen pause.

## 3.6.0
- **Hide until hover** (replaces 3.5's "Only when locked", which made the icon vanish completely). The cat now joins Omarchy's own hidden-indicator reveal: while unlocked it tucks away with the hidden indicators and appears (dimmed, clickable, right-clickable) when you hover them; while locked it stays on the bar. A saved "locked" value is read as hover.
- **Short right-click menu:** style (expandable), quick toggles for Auto-detect, Sounds & voice and Lock wallpaper, **Cat Lock Settings…** and the "Lock: Super + Alt + C" hint.
- **Cat Lock Settings window:** a normal floating window in the theme colors with Style + Outline, Sounds & voices (click to preview), Lock wallpaper (with previews), Auto-detect (with sensitivity) and Icon visibility. The installer adds a floating rule for it next to the shortcut in bindings.lua.
- **Auto-detect paws** (off by default): `cat-lock-paws` watches the built-in keyboard while unlocked and runs the normal lock when it sees a paw. Rules modeled on pawsense (MIT); Low / Normal / High sensitivity; `--watch` dry run; unit tests in `tests/test_paws.py`.
- **Shoo sounds** (off by default; called "alert sounds" since 3.7.2): hiss (removed in 3.7.2), pssst, harmonica, tsk tsk, chime, synthesized (CC0), moderate volume.
- **Voices** (off by default): lock and unlock phrases in four Piper voices (Ada and Cori public domain, Robin and Sam CC BY 4.0). "Oh great, it's the ___ again" says the cat / the bird / the reptile / the kid to match your icon.
- **Lock wallpaper** (off by default): Aging cat (kitten → cat → chonky → legendary old cat with a gray beard → ancient), Cat nap, Night sky, Plain. Calm, theme colored; touchpad or click hides it, the keyboard stays locked.
- New: `cat-lock-sound`, `cat-lock-style set|get`, `omarchy-shell cat-lock settings` and `wallpaperPreview`.

## 3.5.0
- Three new styles after the cats, under a new menu heading, "More button pressin' friends": **Parrot** (green with a red head and blue wing), **Lizard** (green, side profile) and **Baby** (the 👶 emoji). One version each, with the same Off / White / Black outline and dim / solid states as the cats. 15 styles in all.
- `cat-lock-style` accepts `parrot`, `lizard` and `baby`.
- The pictures are built by `tools/make_extra_icons.py` from `icons/src/*.svg`. Parrot is based on the CC0 Pinhead "parrot" icon, the lizard is original CC0 artwork, and the baby is the Twemoji 👶 (CC-BY 4.0, credited in the README).
- Right-click menu: new **Icon** section with **Always show** (default, the old behaviour) or **Only when locked**, which hides the bar icon while the keyboard is unlocked, like Omarchy's own indicators. `cat-lock-style visibility [always|locked|status]`.
- New lock shortcut **Super + Alt + C** (locks only, never unlocks) for when the icon is hidden. The installer adds it to ~/.config/hypr/bindings.lua once, in a marked block, after backing the file up, and skips it if the key is taken. The uninstaller removes it. The menu shows "Lock: Super + Alt + C".
- Baby is drawn larger (as tall as the cats) so it reads at bar size.
- New preview image of all 15 styles (`docs/images/all-styles.png`), rendered from the icon files.

## 3.4.1 (installer)
- The installer now handles the one-time keyboard-access step itself. If your user can't read the laptop keyboard, it finds the group that owns the keyboard devices and asks "Give your user keyboard access now? [Y/n]". On yes it runs `sudo usermod -aG <group>` (you type your password once).
- If `setfacl` is available, it also gives your user read access to the current keyboard devices right away, so you usually don't have to log out. That extra access lasts until the next reboot; after that the group membership applies.
- Clear final message: "Ready, click the cat" or "Log out and back in (or reboot) once to finish." If you decline, or sudo fails, it prints the exact command to run later.
- If you are already in the group but it isn't active yet, it skips `usermod` and only sets up the immediate access. Re-running the installer is safe.

## 3.4
- 12 cats: added Orange, Calico, Tuxedo, Tortoiseshell and Russian Blue to Classic, Tabby, Siamese, Persian, Gray, Black and White.
- Replaced the Light/Dark variants with one version per cat plus an Outline setting: Off, White or Black.
- Tested and documented: the lock survives sleep and wake.
- Installer: checks for needed tools, only edits (and backs up) `shell.json` when the cat isn't already on the bar, and prints the exact one-time permission command if the keyboard can't be read.

## 3.3
- Right-click dropdown with a small picture of each cat, in a uniform column to the left of the names. Checkmarks show the current choices.

## 3.2
- One persistent notice while locked (it used to pile up; it is now dismissed on unlock).
- New wording: "Cat mode on: keyboard locked" / "Type c-a-t or click the cat icon to unlock the keyboard."

## 3.1
- First release: top-bar cat button next to do-not-disturb; locks the built-in keyboard, keeps the touchpad on; dim when unlocked, solid when locked; type c-a-t to unlock.
