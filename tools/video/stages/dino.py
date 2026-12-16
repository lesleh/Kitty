#!/usr/bin/env python3
"""Draws ginger in a dinosaur onesie for the dino video: green, with a pale belly, a hood with teeth round his face,
and spikes on top.

    python3 tools/video/stages/dino.py <out-dir> [preview.png]

Writes cat-ginger-dino-sit-<n>.png and cat-ginger-dino-knead-<n>.png to out-dir: the app's own sit and knead frames,
repainted. The face inside the hood keeps its fur and stays blank, so the video's eyes and mouths draw over it as on
the plain frames. They are only for the video, so they stay out of the app's asset catalog. With a second path, it
also writes every sprite side by side, scaled up, for checking by eye.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "art"))

from cat import export  # noqa: E402
from cat.palette import COLOURS  # noqa: E402
from pixels import png_bytes, sheet, to_rgba  # noqa: E402

ONESIE = {
    "1": (46, 122, 66, 255),  # green shadow, and the hood's rim
    "2": (88, 172, 84, 255),  # green
    "3": (140, 206, 110, 255),  # green highlight
    "9": (30, 82, 52, 255),  # deepest green, for the fur's soft inner line
    "4": (240, 232, 160, 255),  # pale belly
    "5": (206, 194, 120, 255),  # belly shadow
    "6": (250, 176, 58, 255),  # spike
    "7": (210, 120, 40, 255),  # spike shadow
}

# Fur and skin outside the hood's opening, repainted as the onesie.
REPAINT = {"h": "3", "o": "2", "n": "1", "S": "9", "C": "4", "c": "5", "P": "2", "p": "1"}

# The hood's opening: an oval round the face, in sprite pixels. Inside it the cat keeps its own face.
OPENING = (15.5, 13.6, 7.2, 5.5)

# A spike on top of the hood, with its outline, on rows 2 to 4, so it stands on the head's top outline.
SPIKE = ["..X..", ".X6X.", "X667X"]


def in_opening(x, y):
    cx, cy, rx, ry = OPENING
    return ((x + 0.5 - cx) / rx) ** 2 + ((y + 0.5 - cy) / ry) ** 2 <= 1


def costume(g):
    g = [row[:] for row in g]
    size = len(g)
    inside = [[in_opening(x, y) for x in range(size)] for y in range(size)]
    painted = [row[:] for row in g]
    for y in range(size):
        for x in range(size):
            if not inside[y][x] and g[y][x] in REPAINT:
                painted[y][x] = REPAINT[g[y][x]]
    # The rim: hood pixels touching the opening go dark, with a tooth every other pixel along the top.
    for y in range(size):
        for x in range(size):
            if inside[y][x] or g[y][x] not in REPAINT:
                continue
            touches = any(
                0 <= x + dx < size and 0 <= y + dy < size and inside[y + dy][x + dx] and g[y + dy][x + dx] != "."
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))
            )
            if not touches:
                continue
            top = y < OPENING[1] - 2
            if top and x % 2 == 0:
                painted[y][x] = "W"
                if inside[y + 1][x] and y + 1 < 9:
                    painted[y + 1][x] = "W"
            else:
                painted[y][x] = "1"
    # 2 spikes between the ears, sharing the ears' inner outlines.
    for left in (11, 16):
        for row, line in enumerate(SPIKE):
            for column, pixel in enumerate(line):
                x, y = left + column, 2 + row
                if pixel != "." and painted[y][x] == ".":
                    painted[y][x] = pixel
    return painted


def sprites():
    frames = export.animations("ginger")
    drawn = {}
    for animation in ("sit", "knead"):
        for i, g in enumerate(frames[animation]):
            drawn[f"cat-ginger-dino-{animation}-{i}"] = costume(g)
    return drawn


def main():
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    palette = {**COLOURS, **ONESIE}
    drawn = {name: to_rgba(g, palette) for name, g in sprites().items()}
    for name, pixels in drawn.items():
        (out / f"{name}.png").write_bytes(png_bytes(pixels))
    if len(sys.argv) > 2:
        Path(sys.argv[2]).write_bytes(png_bytes(sheet(list(drawn.values()), scale=12, gap=4)))


if __name__ == "__main__":
    main()
