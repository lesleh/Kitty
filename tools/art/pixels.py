"""Grids of palette letters: helpers to build them and write them out as PNG images.

A grid is a list of rows, each a list of one-letter strings. "." is transparent. The colour of
every other letter comes from Kitty/Rendering/Sprite.swift, so the app and these scripts share one palette.
"""
import re
import struct
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def load_palette():
    source = (ROOT / "Kitty" / "Rendering" / "Sprite.swift").read_text()
    colours = {}
    for char, r, g, b in re.findall(r'"(.)": rgb\((\d+), (\d+), (\d+)\)', source):
        colours[char] = (int(r), int(g), int(b), 255)
    for char in re.findall(r'"(.)": \.white', source):
        colours[char] = (255, 255, 255, 255)
    for char, shade, alpha in re.findall(r'"(.)": Color\.(black|white)\.opacity\(([\d.]+)\)', source):
        level = 0 if shade == "black" else 255
        colours[char] = (level, level, level, round(float(alpha) * 255))
    return colours


PALETTE = load_palette()


def grid(text):
    """Parses rows of letters. Every row must be the same width."""
    rows = [list(r) for r in text.strip("\n").split("\n")]
    for i, r in enumerate(rows):
        assert len(r) == len(rows[0]), f"row {i} is {len(r)} wide, expected {len(rows[0])}: {''.join(r)}"
    return rows


def blank(width, height):
    return [["."] * width for _ in range(height)]


def copy(g):
    return [r[:] for r in g]


def stamp(g, sprite, x, y):
    """Draws sprite onto g with its top-left corner at (x, y), skipping transparent pixels."""
    for j, row in enumerate(sprite):
        for i, c in enumerate(row):
            if c != "." and 0 <= y + j < len(g) and 0 <= x + i < len(g[0]):
                g[y + j][x + i] = c
    return g


def outlined(g, ink="X"):
    """Pads by one pixel and rings every filled pixel (8 neighbours) with the outline colour."""
    h, w = len(g), len(g[0])
    out = blank(w + 2, h + 2)
    for y in range(h):
        for x in range(w):
            if g[y][x] != ".":
                for dy in (-1, 0, 1):
                    for dx in (-1, 0, 1):
                        if out[y + 1 + dy][x + 1 + dx] == ".":
                            out[y + 1 + dy][x + 1 + dx] = ink
    for y in range(h):
        for x in range(w):
            if g[y][x] != ".":
                out[y + 1][x + 1] = g[y][x]
    return out


def ground_shadow(g, x0, x1):
    """Fills the empty part of the bottom row between x0 and x1 with ground shadow."""
    for x in range(x0, x1):
        if g[-1][x] == ".":
            g[-1][x] = "_"


def write_png(path, pixels):
    """Writes rows of (r, g, b, a) tuples as an RGBA PNG."""
    height, width = len(pixels), len(pixels[0])
    raw = b"".join(b"\x00" + bytes(v for px in row for v in px) for row in pixels)

    def chunk(kind, data):
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data) & 0xFFFFFFFF)

    header = struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)
    Path(path).write_bytes(
        b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", header) + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b"")
    )


def sheet(frames, scale=6, gap=6, background=None):
    """Lays frames side by side as pixels, `scale` screen pixels per sprite pixel."""
    width = max(len(f[0]) for f in frames)
    height = max(len(f) for f in frames)
    clear = (0, 0, 0, 0) if background is None else background + (255,)
    out = [[clear] * ((len(frames) * (width + gap) - gap) * scale) for _ in range(height * scale)]
    for index, frame in enumerate(frames):
        left = index * (width + gap) * scale
        for y in range(height * scale):
            for x in range(width * scale):
                fy, fx = y // scale, x // scale
                c = frame[fy][fx] if fy < len(frame) and fx < len(frame[0]) else "."
                if c not in PALETTE:
                    continue
                colour = PALETTE[c]
                if background is not None:
                    a = colour[3] / 255
                    colour = tuple(round(background[i] * (1 - a) + colour[i] * a) for i in range(3)) + (255,)
                out[y][left + x] = colour
    return out
