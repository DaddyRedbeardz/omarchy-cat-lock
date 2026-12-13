# How we got here

*Written by DaddyRedbeardz, Oklahoma City. Built together with my Linux assistant.*

## The problem: cats on the keyboard

I run Omarchy on my Razer Blade. I also live in a house with a wife, kids, and cats, and the cats have decided the laptop is the warmest, most interesting spot in the house. Anyone who owns a cat knows how this goes: you step away for a second, come back, and there's a cat sitting on the keyboard. A cat doesn't just sit, either. A cat *types*.

On **December 7, 2026**, I'd had enough. I asked my assistant for one simple thing: **a button on the top bar, right next to the do-not-disturb bell, that locks the keyboard so the cats can't type, but leaves the touchpad on** so I can still click the button to undo it.

## Picking the cat

A button needs an icon, and an icon for a cat lock should obviously be a cat. We went through a few:

- A **sleeping cat**. Rejected.
- A tall cat that looked more like a **monkey** than a cat. Rejected.
- A **sitting cat in profile**. That's the one. It's a public-domain (CC0) silhouette from the [Pinhead](https://github.com/waysidemapping/pinhead) icon set, "cat sitting" by Quincy Morgan.

![Early design preview of the first four colors](images/early-design-preview.png)

The icon also tells you the state without words: **dim** when the keyboard works, **solid** when it's locked.

## v3.1: the first release

The first working version did the trick. Click the cat and the built-in keyboard goes quiet. Under the hood it takes exclusive control of the laptop's keyboard so no key presses reach the desktop, while the touchpad keeps working. Typing **c-a-t** unlocks it, which is handy because that's a very easy thing to remember (and a very unlikely thing for a cat to type by accident, in order, in a row).

## v3.2: the notice that wouldn't quit

On **December 8** I noticed something annoying. Every time the lock came on, it showed a "Cat mode on" notice, and those notices were **never going away**. When we looked, **twelve of them** had piled up on screen.

The cause turned out to be how Omarchy's notification system works: it ignores a "close this notice" request once the program that sent it has finished. So v3.2 changed two things:

1. There is now **exactly one persistent notice** while the lock is on, and it's dismissed when you unlock, using the shell's own dismiss call.
2. The words now say how to get out: **"Cat mode on: keyboard locked. Type c-a-t or click the cat icon to unlock the keyboard."** That way my wife, or a kid, or a guest, can figure it out without asking me.

## v3.3: a menu, with pictures

Next I wanted to choose between different-looking cats. So v3.3 added a **right-click menu** with little pictures of each cat. Then we moved the pictures into a **neat, uniform column to the left of the names**. The menu drops down right under the cat, in the same style as the other Omarchy top-bar menus, with checkmarks on whatever's chosen. No dimming the screen, no popup in the middle of the monitor.

## v3.4: twelve cats

Then came the fun part. I asked for **black and white cats**, and other popular kinds too. (At one point I asked, "A parrot?" We stuck with cats. It's a cat lock.)

We ended up with **12 cats**: Classic, Tabby, Siamese, Persian, Gray, Black, White, Orange, Calico, Tuxedo, Tortoiseshell and Russian Blue.

We first had Light and Dark versions of each cat, but the menu got long and the names confusing, so we dropped those. Now each cat has **one version**, and a separate **Outline** setting: **Off, White, or Black**. The black cat is hard to see on a dark bar, so it needs the white outline.

We also tested that the lock **survives sleep**: close the lid, open it again, and the keyboard is still locked.

## v3.5: the parrot finally made it

Back at v3.4 I asked, "A parrot?" and got told it's a cat lock. Fair. But I kept thinking about it, so at 3.5 the parrot made it in, along with a lizard and a baby. (I tried a whole baby first, then just a baby's head. Neither looked like a baby, so in the end we used the real 👶 emoji, which everybody understands.) They live in the right-click menu under **"More button pressin' friends"**, right below the cats, and they work exactly like the cats: same outline options, same dim and solid states. Still a cat lock. Just with some friends.

The baby came out too small at first, so it got bigger. Then I asked for one more thing: I don't always want the icon sitting on my bar. Now the right-click menu has an **Icon** section: **Always show**, or **Only when locked**, so it disappears until the keyboard is locked, like the other Omarchy indicators. A hidden icon can't be clicked though, so there's now a shortcut to lock: **Super + Alt + C**.

## v3.6: the cat lock grows up

"Only when locked" didn't work the way I meant: the cat just disappeared, and I couldn't get it back without help. What I wanted was for it to hide with Omarchy's other icons and show up when I hover the bar. Now it does that, and while the keyboard is locked it stays out on the bar.

Then I got greedy. I wanted it to notice the cats by itself, so now it can spot a paw on the keys and lock before they type a novel. I wanted it to say something, so it can go "pssst," or say "Oh great, it's the cat again." And I wanted something nice on the screen while it's locked, so there's a little kitten that slowly grows up into a big chonky cat and finally a legendary old cat with a gray beard if the lock stays on long enough. All of that made the menu way too long, so the menu is short again and everything else lives in a Cat Lock Settings window.

Later the screen while locked became my own **Catlock screensaver**, which stays up the whole time the keyboard is locked. While it's showing, the only way to unlock is typing **c-a-t**: the touchpad and clicks do nothing, and the cat icon can't be reached under the screensaver. Since 3.7.4 the screensaver says so itself, with a small line near the bottom: "Keyboard locked · Type c-a-t to unlock".

## Why it's on GitHub

My wife wants to use it, and my family should be able to get it too. The easiest way to hand it to my family, and to anyone else with cats and a laptop, is a GitHub page with an installer and plain-English instructions. So here it is. If you use it, I'd love to hear how your cats take it.

— DaddyRedbeardz
