# 🐱 Omarchy Cat Lock

**A cat button for the Omarchy top bar. Click it and the laptop keyboard goes to sleep, so cats can walk all over it and nothing gets typed.**

Click the cat again (or just type **c-a-t**) and the keyboard comes back. The touchpad, mice and plug-in keyboards keep working the whole time.

Made by [Preston "Redbeardz" Miller](https://github.com/DaddyRedbeardz) in Oklahoma City, for a house with too many cats and not enough keyboard. Read [how it got built](docs/STORY.md) if you like stories.

![All 15 styles (12 cats plus a parrot, a lizard and a baby), locked and unlocked, with and without outlines](docs/images/all-styles.png)

## What it does

- **A cat on your top bar**, right next to the do-not-disturb (bell) button.
- **Click the cat → keyboard locked.** Only the laptop's *built-in* keyboard is locked. The touchpad stays on, so you can always click the cat again.
- **Dim cat = keyboard works. Solid cat = keyboard locked.** Easy to tell at a glance.
- **Type c-a-t to unlock.** The three keys are swallowed, so they never land in whatever you were typing.
- **One notice, not a hundred.** When you lock, a single notice stays on screen: *"Cat mode on: keyboard locked. Type c-a-t or click the cat icon to unlock the keyboard."* It goes away when you unlock.
- **15 styles to pick from: 12 cats and three "button pressin' friends".** Right-click the cat and a menu drops down right under it. Every cat has a little picture next to its name, and a ✓ marks your current choice: Classic, Tabby, Siamese, Persian, Gray, Black, White, Orange, Calico, Tuxedo, Tortoiseshell, Russian Blue. Under the heading **"More button pressin' friends"** you also get a **Parrot**, a **Lizard** and a **Baby** (the classic 👶 emoji). Every style has one version and works with the outline options and the dim / solid states exactly like the cats.
- **Outline: Off, White or Black.** Same menu, bottom row. A black cat on a dark bar is hard to see; the White outline fixes that.
- **Survives sleep.** Close the lid and open it again and the lock is still on (see [how it works](#how-it-works)).

The lock is *not* saved across a reboot or logging out. After a fresh start the keyboard always works.

![Black and white cats with each outline](docs/images/black-white.png)

## Quick install

On an Omarchy laptop, open a terminal (**Super + Enter**) and paste:

~~~bash
git clone https://github.com/DaddyRedbeardz/omarchy-cat-lock && cd omarchy-cat-lock && ./install.sh
~~~

That's the whole thing. Most laptops need a one-time keyboard-access step: the installer handles it for you and asks for your password once. Details are below.

## Step-by-step install (for everyone, no Linux knowledge needed)

You need: a laptop running **Omarchy** (tested on Omarchy 4.6 with Hyprland 0.57) and an internet connection.

1. **Open a terminal.** Hold the **Super** key (the Windows key) and press **Enter**. A black window with a blinking cursor opens.
2. **Copy the line from [Quick install](#quick-install) above, paste it into the terminal** (Ctrl + Shift + V, or Super + Ctrl + V), and press **Enter**.
3. **Wait for it to finish.** It prints a few lines. It makes a safety copy of your top-bar settings first (a file ending in `.bak-catlock-…` in `~/.config/omarchy/`), then adds the cat.
4. **Read the last lines it prints.**
   - If it says **"Ready, click the cat"**, you're done. Skip to step 6.
   - If it asks **"Give your user keyboard access now? [Y/n]"**, go to step 5.
5. **One-time keyboard access (most laptops).** To lock a keyboard, a program has to be allowed to *read* it, and on most laptops a normal user isn't allowed to yet. The installer notices this and offers to fix it:
   - Press **Enter** (or type `y`) to say yes.
   - Type your password when it asks (nothing shows while you type, that's normal).
   - The installer adds you to the right group and, if it can, gives you access right away, so you usually don't need to log out.
   - It ends with **"Ready, click the cat"** (you're done), or **"Log out and back in (or reboot) once to finish."**
   - If you answer `n`, or the password doesn't work, it prints the exact command to run yourself later, for example `sudo usermod -aG input $USER` (the group name can differ).
6. **Find the cat** on the top bar, next to the bell. If it isn't there, run `omarchy-restart-shell` and look again.
7. **Try it:** click the cat. The cat turns solid, a notice appears, and the keyboard stops. Click the cat again (or type **c-a-t**) to get it back.

Prefer not to use git? On this page click **Code → Download ZIP**, unzip it, open a terminal inside the folder and run `./install.sh`.

### Requirements

- Omarchy with the Quickshell top bar (the one with the bell and clock).
- `jq`, `python3`, `systemd` (user services), `notify-send` (all come with Omarchy). The installer checks and tells you if something is missing.
- Permission to read the keyboard device files in `/dev/input/` (see step 5). The installer sets this up for you. No sudo is needed to *use* the cat lock.

### What the installer changes

| Where | What |
|---|---|
| `~/.local/bin/` | `cat-lock`, `cat-lock-daemon`, `cat-lock-style` |
| `~/.config/omarchy/plugins/cat-lock/` | the top-bar button and the cat pictures |
| `~/.config/omarchy/shell.json` | one line adding the button to the bar (backed up first as `shell.json.bak-catlock-<date>`). Only edited if the cat isn't on the bar yet, so re-running the installer is safe |
| `~/.local/state/cat-lock/` | your saved cat, outline, icon visibility and the lock state |
| `~/.config/hypr/bindings.lua` | one marked block adding the **Super + Alt + C** lock shortcut (backed up first as `bindings.lua.bak-catlock-<date>`). Skipped if that key is already taken or the file does not exist |

## Using it

| Do this | What happens |
|---|---|
| **Left-click** the cat | Lock / unlock the built-in keyboard |
| Type **c-a-t** while locked | Unlock |
| **Right-click** the cat | Open the dropdown: pick a style, pick an outline, choose when the icon shows. Click anywhere else (or right-click the cat again) to close it |
| Press **Super + Alt + C** | Lock the keyboard (it only locks, it never unlocks, so it is safe to hit twice). Unlock by clicking the cat or typing c-a-t |

From a terminal (or a Hyprland keybinding):

~~~bash
cat-lock toggle     # lock or unlock (also: cat-lock on / cat-lock off)
cat-lock status     # prints "locked" or "unlocked"
omarchy-shell cat-lock toggle   # same as clicking the cat
omarchy-shell cat-lock menu     # open / close the cat dropdown
~~~

## Customizing

**Pick your cat and outline:** right-click the cat. Or from a terminal:

~~~bash
cat-lock-style tuxedo            # classic tabby siamese persian gray black white orange
                                 # calico tuxedo tortoiseshell russian-blue
                                 # parrot lizard baby   (the "More button pressin' friends")
cat-lock-style outline white     # off | white | black | toggle
cat-lock-style visibility always # always | locked | status
cat-lock-style status
~~~

**Show the icon only when it matters:** the right-click menu has an **Icon** section with two choices. **Always show** (the default) keeps the cat on the bar. **Only when locked** hides it while the keyboard is unlocked, the way Omarchy's own indicators (like do-not-disturb) only appear when they are on. The cat pops back the moment you lock, and stays visible while its menu is open. A hidden icon can't be clicked, so lock with the keyboard shortcut **Super + Alt + C** (the menu reminds you: "Lock: Super + Alt + C"); then click the cat or type c-a-t to unlock. From a terminal:

~~~bash
cat-lock-style visibility locked   # always | locked | status
~~~

The shortcut is one line in `~/.config/hypr/bindings.lua`, between `omarchy-cat-lock shortcut` markers. Change the key there if you like (the menu note will still say Super + Alt + C). Super + Alt + C was checked against Hyprland's live bindings and Omarchy's default keybinding list and is unused.

**Which keyboard gets locked?** By default only the laptop's *built-in* keyboard: one that has letter keys, is not also a mouse or touchpad, and is wired internally (the classic i8042 laptop keyboard, or a USB device the kernel marks as a fixed port, which many laptop keyboards are, including Razer). Bluetooth and plug-in USB keyboards are left alone.

See what it found, and why:

~~~bash
cat-lock-daemon --list
~~~

Override with a small file at `~/.config/omarchy-cat-lock/devices.conf` (a starting point is in [`config/devices.conf.example`](config/devices.conf.example)):

~~~
include ^My Laptop Keyboard$
exclude bluetooth
~~~

Each line is a case-insensitive pattern matched against the device name.

## Uninstall

~~~bash
cd omarchy-cat-lock
./uninstall.sh
~~~

It unlocks the keyboard first, removes the button from the bar, removes the Super + Alt + C shortcut block from `bindings.lua` (with a backup), and deletes the scripts and plugin. It leaves your saved cat choice (`~/.local/state/cat-lock`) and the `shell.json.bak-catlock-*` backups so you can delete them by hand if you want.

## Troubleshooting

**I don't see the cat on the top bar.** Run `omarchy-restart-shell`. Still nothing? Run `omarchy plugin list` and check that `cat-lock` is there, then re-run `./install.sh`.

**"Cat lock can't start" notice, or the keyboard still doesn't lock.** Your user can't read the keyboard device. The easiest fix is to run `./install.sh` again from the `omarchy-cat-lock` folder: it checks access and offers to set it up. To check by hand, run `cat-lock-daemon --check`. If it says "Permission denied", add yourself to the group that owns the device files and log out and in again: `ls -l /dev/input/event*` shows the group, then `sudo usermod -aG <group> $USER` (often `input`; some Razer laptops use `openrazer`).

**"no built-in keyboard found".** Run `cat-lock-daemon --list` to see what it sees. Add an `include` line in `devices.conf` for your keyboard (see [Customizing](#customizing)).

**It locked the wrong keyboard, or my plug-in keyboard.** Use an `exclude` line in `devices.conf`.

**I'm locked and the cat is hidden or won't click.** Type **c-a-t** on the laptop keyboard, or use the touchpad to click the cat. From another terminal, run `cat-lock off`. A reboot or fresh login always unlocks.

**The lock screen won't take my password.** Cat mode stays on at the lock screen. Type **c-a-t** first (those three keys never reach the password box), then your password.

**Old "Cat mode on" notices pile up** (older versions did this). Run `omarchy-shell notifications dismiss "Cat mode on"`.

## How it works

`cat-lock-daemon` opens the built-in keyboard's input devices and takes **exclusive control** of them (the Linux `EVIOCGRAB` call), so key presses never reach the desktop. It still reads the keys itself, so it can notice **c-a-t** typed in order (Shift/Ctrl don't reset it; held-key repeats don't count). When it sees c-a-t it waits for every key to be released, lets go of the keyboard and exits. Because the keyboard is *grabbed* rather than *disabled* in the compositor, pressing keys can't switch it back on.

The daemon runs as a temporary systemd **user** service, so nothing needs root, and the lock never outlives your login session. It is plain Python 3 with no extra packages.

**Sleep, wake and the lock screen.** Suspend doesn't stop user services, so the grab persists while the laptop sleeps. After resume the kernel may drop and re-create the keyboard's `/dev/input/event*` files; the daemon listens to kernel input events and grabs a re-added keyboard again within a fraction of a second (with a 2-second rescan as backup). If it ever crashes, systemd restarts it after one second and the lock stays on. Typing c-a-t, clicking the cat, `cat-lock off` and stopping the service are clean ways out and are never restarted.

**The notice.** Omarchy's notification server keeps a card on screen even after the program that posted it asks it to close, so `cat-lock` removes the card through the shell's own `omarchy-shell notifications dismiss "Cat mode on"`. Before posting, it checks whether the notice is already showing and, if so, posts nothing.

## What's in the box

| Path | Purpose |
|---|---|
| `bin/cat-lock` | `toggle`, `on`, `off`, `status`; starts the daemon and handles the notice |
| `bin/cat-lock-daemon` | grabs the built-in keyboard, watches for c-a-t |
| `bin/cat-lock-style` | choose the cat and outline from a terminal |
| `plugin/` | the Omarchy top-bar plugin: `manifest.json`, `CatLock.qml`, `icons/` |
| `icons/src/`, `tools/` | the source SVGs for the parrot, lizard and baby (see [`icons/src/README.md`](icons/src/README.md)), and the scripts that build their pictures (`python3 tools/make_extra_icons.py`; needs `rsvg-convert` and ImageMagick) |
| `config/devices.conf.example` | example keyboard include/exclude rules |
| `docs/` | the [story](docs/STORY.md) and pictures |
| `install.sh` / `uninstall.sh` | one-step setup and removal |
| `CHANGELOG.md` | what changed in each version |

State files, if you want to peek: `~/.local/state/cat-lock/state.json` (locked or not), `style` (e.g. `gray` or `russian-blue`), `outline` (`off`, `white` or `black`).

## Credits and license

- Code: **MIT License**, see [LICENSE](LICENSE). Use it, change it, share it.
- **Cat silhouette:** "cat sitting" from [Pinhead Map Icons](https://github.com/waysidemapping/pinhead) by Quincy Morgan, **CC0 1.0 (public domain)**, fetched via the Iconify API. The source SVG is in [`icons/`](icons/pinhead-cat-sitting-source.svg). The color styles (Tabby, Siamese, Persian, Gray, Black, White, Orange, Calico, Tuxedo, Tortoiseshell, Russian Blue) are recolors of that silhouette made for this project.
- **Parrot:** silhouette from the "parrot" icon in the same [Pinhead Map Icons](https://github.com/waysidemapping/pinhead) set by Quincy Morgan, **CC0 1.0 (public domain)**. Colors (green body, red head, blue wing, yellow beak) added for this project; see [`tools/make_extra_icons.py`](tools/make_extra_icons.py).
- **Baby:** the 👶 emoji (U+1F476) from [Twemoji](https://github.com/jdecked/twemoji), graphics © Twitter, Inc and other contributors, licensed under [**CC-BY 4.0**](https://creativecommons.org/licenses/by/4.0/). Used as is, only scaled to the icon size and given the same outline rings as the other styles.
- **Lizard:** original artwork drawn for this project and released under **CC0 1.0** (public domain), generated by [`tools/draw_lizard.py`](tools/draw_lizard.py).
- Built with Preston's Linux assistant. See [the story](docs/STORY.md).

Not affiliated with Omarchy. Cats not included.
