"""Grids of palette letters: helpers to build them and write them out as PNG images.

A grid is a list of rows, each a list of one-letter strings. "." is transparent. Each species has
its own palette of letters, so the helpers that turn grids into colours take the palette as an argument.
"""
import struct
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]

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


def to_rgba(g, palette, transparent="._"):
    """Rows of (r, g, b, a) for a grid. Letters in `transparent` become clear pixels."""
    return [[(0, 0, 0, 0) if c in transparent or c not in palette else palette[c] for c in row] for row in g]


def write_png(path, pixels):
    """Writes rows of (r, g, b, a) tuples as an RGBA PNG."""
    Path(path).write_bytes(png_bytes(pixels))


def png_bytes(pixels):
    """Rows of (r, g, b, a) tuples as the bytes of an sRGB PNG. The same pixels always give the same bytes."""
    height, width = len(pixels), len(pixels[0])
    raw = b"".join(b"\x00" + bytes(v for px in row for v in px) for row in pixels)

    def chunk(kind, data):
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data) & 0xFFFFFFFF)

    header = struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)
    return b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", header) + chunk(b"sRGB", b"\x00") + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b"")


def row_of(frames, scale=6, gap=6):
    """Like sheet, but each frame takes only its own width, and they all stand on the same ground."""
    height = max(len(f) for f in frames)
    clear = (0, 0, 0, 0)
    out = []
    for y in range(height):
        row = []
        for frame in frames:
            up = y - (height - len(frame))
            row += (list(frame[up]) if up >= 0 else [clear] * len(frame[0])) + [clear] * gap
        out += [[p for p in row[:-gap] for _ in range(scale)]] * scale
    return out


def sheet(frames, scale=6, gap=6):
    """Lays frames of (r, g, b, a) pixels side by side, `scale` screen pixels per sprite pixel."""
    width = max(len(f[0]) for f in frames)
    height = max(len(f) for f in frames)
    out = [[(0, 0, 0, 0)] * ((len(frames) * (width + gap) - gap) * scale) for _ in range(height * scale)]
    for index, frame in enumerate(frames):
        left = index * (width + gap) * scale
        for y in range(min(height, len(frame)) * scale):
            for x in range(min(width, len(frame[0])) * scale):
                out[y][left + x] = frame[y // scale][x // scale]
    return out
