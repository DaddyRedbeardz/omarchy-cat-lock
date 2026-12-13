# Catlock Screensaver (Omarchy Style)

An Omarchy-matching standalone screensaver for **Catlock** featuring the `catlock` wordmark in Omarchy's half-block typography (`▄█████▄ ...`) with `ttfx`-inspired animated palette effects, paired with a small pixel-art cat that ages through 7 life stages as time passes.

## Life Stages

| Stage | Name | Default Age | Visuals |
|------:|------|------------:|---------|
| 1 | Tiny Kitten | 0m | Small compact body, oversized ears, stubby tail |
| 2 | Curious Young Cat | 5m | Slender frame, upright perky tail |
| 3 | Prime Cat | 20m | Poised sitting cat, crisp whiskers, curved tail |
| 4 | Chonky Loaf | 1h | Cozy wide loaf belly, happy squint, swaying tail |
| 5 | Elder Whiskers | 2h | Silver-flecked coat, drooping whiskers |
| 6 | Legendary Old Cat | 4h | Grizzled silver sage, bushy brows, flowing wizard beard |
| 7 | Ancient Wise Cat | 8h | Ethereal teal-silver coat, golden halo, orbiting spirit motes |

## Usage

```bash
# Run fullscreen across all Wayland displays (exits on keypress or mouse movement)
./catlock-screensaver

# Watch the entire lifetime aging cycle in a ~34s demo loop (1-7 jumps stages, E cycles effects, Esc quits)
./catlock-screensaver --demo

# Preview in a floating window without taking over the desktop
./catlock-screensaver --windowed --demo

# Pin a specific stage or simulate faster aging (1 cat-minute per real second)
./catlock-screensaver --stage legendary --stay
./catlock-screensaver --speed 60 --stay

# Run with Omarchy's native Rust ttfx screensaver binary on the exported Unicode art
./catlock-screensaver --omarchy-native --stage ancient
```

## Omarchy Theme Integration

`ThemeLoader.qml` reads your active Omarchy theme from `~/.local/state/omarchy/current/theme/colors.toml` (hot-reloading in Quickshell) and adapts the wordmark effects (`beams`, `waves`, `rain`, `decrypt`, `colorshift`), background, and cat highlights automatically.
