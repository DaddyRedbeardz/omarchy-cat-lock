#!/usr/bin/env python3
"""Builds the three "More friends" icon styles (parrot, lizard, baby) for omarchy-cat-lock.

Pipeline (same shape as the cats):  icons/src/<name>.svg  ->  plugin/icons/<name>.png (192x192)
plus <name>-outline-light.png (white ring) and <name>-outline-dark.png (black ring).

Sources
  parrot  Pinhead Map Icons "parrot"  (CC0 1.0, Quincy Morgan) - outline kept, colours added here
  baby    Twemoji "baby" emoji U+1F476 (CC-BY 4.0, Twitter / jdecked), used unmodified from icons/src/baby.svg
  lizard  original artwork drawn for this project with tools/draw_lizard.py (CC0)

Needs: python3, rsvg-convert (librsvg), ImageMagick (magick).
Run from the repo root:  python3 tools/make_extra_icons.py
"""
import os, subprocess, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "icons", "src")
OUT = os.path.join(ROOT, "plugin", "icons")
os.makedirs(SRC, exist_ok=True); os.makedirs(OUT, exist_ok=True)

# ---- Pinhead paths (CC0) split into their parts ----
PARROT_BODY = "m9.35.06l.58-.02c1.29-.04 1.88-.25 1.9.78c1.27.45 1.13 2.54.58 3.09c-.15-1.03-.75-.69-1.21-.73c-.51.52-.17 1.1.18 1.35c1.25.47.66 5.38-3.02 6.56c.11.11.2.22.26.34c.42 1.01-.56.9-1.38 1.31l.39-.05c.12-.01.27-.01.49 0c.41.02.84.08 1.2.28s.47.69-.03 1.24c-.88-.79-1.16-.88-2.56-.73l-.36.06c-.49.1-.53.06-.36-.24l.17-.31c.35-.66 1.31-.64.76-1.03c-.79.38-1.62.22-2.29.07c-1.35-.16-2.18 2.66-3.02 2.97c-.5-.83.57-2.49.92-4.77l.18-.7c.6-2.39 1.47-5.26 3.58-5.85c-.26-.3-.08-1.02.35-1.97C7.13.69 7.95.11 9.35.06z"
PARROT_EYE = "M10.19.74c-.06 0-.11.01-.17.02c-.34.08-.5.39-.37.69s.5.48.84.4s.5-.39.37-.69c-.1-.25-.38-.42-.67-.42z"
PARROT_WING = "M7.62 4.68c-1.39-.02-1.77.96-2.19 1.62c-.76 1.19-1.32 2.9-1.98 4.53c-.13.31.32.58.7.41l1.69-.82c1.98-.98 4.01-2.18 3.95-4c-.07-1.26-.78-1.73-2.17-1.74z"


PARROT = '''<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256" viewBox="0 0 15 15">
<!-- Parrot: silhouette from Pinhead Map Icons "parrot" (CC0 1.0, Quincy Morgan); colours added for omarchy-cat-lock -->
<defs><mask id="m" maskUnits="userSpaceOnUse" x="0" y="0" width="15" height="15">
  <path d="{b} {e}" fill="#fff" fill-rule="evenodd"/></mask></defs>
<g mask="url(#m)">
  <rect width="15" height="15" fill="#3aa64a"/>
  <path d="M0,0 H15 V3.0 C12.8,3.6 9.8,3.9 7.0,3.4 C6.2,2.4 6.4,1.2 7.0,0 Z" fill="#e3392c"/>
  <path d="M10.7,1.6 C11.4,1.5 12.2,1.8 12.6,2.6 L12.6,3.6 L10.4,3.6 Z" fill="#f6d04d"/>
  <path d="M6.6,8.8 C7.6,10.4 9.0,11.4 10.4,11.6 L10.4,15 L4.5,15 Z" fill="#9bd65a"/>
</g>
<path d="{w}" fill="#2f6fd6"/>
<path d="M4.9,9.0 C6.2,8.2 7.7,7.0 8.5,5.6" fill="none" stroke="#7fb2ff" stroke-width="0.5" stroke-linecap="round"/>
</svg>'''.replace("{b}", PARROT_BODY).replace("{e}", PARROT_EYE).replace("{w}", PARROT_WING)


def run(*cmd):
    subprocess.run(cmd, check=True)

def write(name, text):
    with open(os.path.join(SRC, name + ".svg"), "w") as f: f.write(text)

write("parrot", PARROT)
# baby: icons/src/baby.svg is the unmodified Twemoji "baby" (U+1F476) artwork, vendored as is (CC-BY 4.0)
run(sys.executable, os.path.join(ROOT, "tools", "draw_lizard.py"), os.path.join(SRC, "lizard.svg"))

LIGHT, DARK = "rgb(255,250,235)", "rgb(15,12,8)"     # same ring colours as the cats
FIT = "170x186"                                         # cats' silhouettes are about 162x186 on a 192 canvas

FITS = {"baby": "186x186"}                                # a round face is heavy; keep its weight close to the cats
for name in ("parrot", "lizard", "baby"):
    big = os.path.join("/tmp", "catlock-" + name + "-big.png")
    out = os.path.join(OUT, name + ".png")
    run("rsvg-convert", "-w", "1536", "-h", "1536", os.path.join(SRC, name + ".svg"), "-o", big)
    run("magick", big, "-trim", "+repage", "-resize", FITS.get(name, FIT), "-background", "none", "-gravity", "center", "-extent", "192x192", out)
    for suffix, colour in (("light", LIGHT), ("dark", DARK)):
        run("magick", out, "-alpha", "extract", "-morphology", "Dilate", "Disk:4", "(", out, "-alpha", "extract", "-negate", ")",
            "-compose", "multiply", "-composite", "-negate", "-negate",
            "(", "-size", "192x192", "xc:" + colour, ")", "+swap", "-compose", "copy_opacity", "-composite",
            os.path.join(OUT, name + "-outline-" + suffix + ".png"))
    os.remove(big)
    print("built", name)
