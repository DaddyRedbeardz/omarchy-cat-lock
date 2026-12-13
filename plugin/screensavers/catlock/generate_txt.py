#!/usr/bin/env python3
"""Generate Omarchy screensaver.txt-compatible Unicode art files for Catlock."""
import json
import os
import re

HERE = os.path.dirname(os.path.abspath(__file__))
JS_PATH = os.path.join(HERE, "CatSprites.js")
OUT_DIR = os.path.join(HERE, "txt")


def load_sprites():
    with open(JS_PATH, "r", encoding="utf-8") as f:
        js = f.read()

    wm_match = re.search(r"var WORDMARK = (\[.*?\]);", js, re.S)
    wordmark = json.loads(wm_match.group(1))

    st_match = re.search(r"var STAGES = (\[.*\]);\s*function", js, re.S)
    text = re.sub(r"//.*", "", st_match.group(1))
    text = re.sub(r"(\w+)\s*:", r'"\1":', text)
    text = re.sub(r",\s*([\]}])", r"\1", text)
    stages = json.loads(text)
    return wordmark, stages


def sprite_to_halfblocks(grid):
    w = max(len(r) for r in grid)
    if len(grid) % 2:
        grid = grid + ["." * w]
    lines = []
    for y in range(0, len(grid), 2):
        r0 = grid[y].ljust(w, ".")
        r1 = grid[y + 1].ljust(w, ".")
        row_chars = []
        for x in range(w):
            # Keep background '.' and pupils 'p' empty so eyes read clearly in monochrome Unicode
            t = r0[x] not in (".", " ", "p")
            b = r1[x] not in (".", " ", "p")
            if t and b:
                row_chars.append("█")
            elif t:
                row_chars.append("▀")
            elif b:
                row_chars.append("▄")
            else:
                row_chars.append(" ")
        lines.append("".join(row_chars).rstrip())
    # Trim leading/trailing all-blank lines
    while lines and not lines[0].strip():
        lines.pop(0)
    while lines and not lines[-1].strip():
        lines.pop()
    return lines


def center_block(lines, width):
    out = []
    for line in lines:
        pad = max(0, (width - len(line)) // 2)
        out.append((" " * pad + line).rstrip())
    return out


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    wordmark, stages = load_sprites()
    wm_width = max(len(line) for line in wordmark)

    with open(os.path.join(OUT_DIR, "catlock-wordmark.txt"), "w", encoding="utf-8") as f:
        f.write("\n".join(wordmark) + "\n")

    for st in stages:
        cat_lines = sprite_to_halfblocks(st["frames"][0])
        centered_cat = center_block(cat_lines, wm_width)
        combined = list(wordmark) + ["", ""] + centered_cat
        path = os.path.join(OUT_DIR, f"catlock-{st['id']}.txt")
        with open(path, "w", encoding="utf-8") as f:
            f.write("\n".join(combined) + "\n")

    # Default catlock.txt uses prime adult cat
    adult_path = os.path.join(OUT_DIR, "catlock-adult.txt")
    default_path = os.path.join(OUT_DIR, "catlock.txt")
    with open(adult_path, "r", encoding="utf-8") as src, open(default_path, "w", encoding="utf-8") as dst:
        dst.write(src.read())

    print(f"Generated {len(stages) + 2} screensaver text files in {OUT_DIR}")


if __name__ == "__main__":
    main()
