#!/usr/bin/env python3
"""Draws the drum kit, the guitar and the emo fringe for the phase video.

    python3 tools/video/stages/phase.py <out-dir> [preview.png]

Writes to out-dir:

- phase-kick.png, phase-snare.png, phase-hihat.png, phase-tom.png and phase-crash.png: the calico's drum kit, each
  piece standing on the Dock. The kick has a paw print on its front head.
- phase-guitar.png: an electric guitar, body on the left and neck to the right.
- phase-fringe.png: a black side fringe over the sitting cat's left eye, and an eyeliner flick on the right eye's
  fed-up lid. It is laid over the cat's 32-pixel frame, so it fits the sit and knead frames, whose heads match.

They are only for the video, so they stay out of the app's asset catalog. With a second path, it also writes every
sprite side by side, scaled up, for checking by eye.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "art"))

from pixels import blank, grid, png_bytes, sheet, to_rgba  # noqa: E402

PALETTE = {
    "X": (59, 31, 43, 255),  # outline, the cats' plum
    "k": (44, 36, 52, 255),  # drum shell
    "K": (86, 82, 104, 255),  # drum shell highlight
    "w": (250, 246, 236, 255),  # drum head
    "p": (247, 161, 176, 255),  # paw print, the cats' ear pink
    "9": (64, 68, 82, 255),  # iron shadow
    "0": (104, 110, 126, 255),  # iron
    "+": (164, 172, 188, 255),  # iron highlight
    "4": (168, 112, 28, 255),  # brass shadow
    "5": (232, 176, 52, 255),  # brass
    "6": (255, 230, 134, 255),  # brass highlight
    "r": (150, 30, 44, 255),  # guitar red shadow
    "R": (214, 52, 64, 255),  # guitar red
    "1": (92, 50, 38, 255),  # dark wood
    "2": (140, 80, 52, 255),  # wood
    "Z": (44, 40, 54, 255),  # hair
    "z": (28, 24, 36, 255),  # hair shade
    "y": (96, 102, 132, 255),  # hair shine
    "x": (16, 13, 22, 255),  # hair outline
    "e": (20, 14, 22, 255),  # eyeliner
}

KICK = grid("""
....XXXXXX....
..XXkKKKKkXX..
.XkKXwwwwXKkX.
.XKXwwwwwwXKX.
XkXwwpwwpwwXkX
XKXwpwwwwpwXKX
XKXwwwppwwwXKX
XKXwwppppwwXKX
XKXwwppppwwXKX
XkXwwwwwwwwXkX
.XKXwwwwwwXKX.
.XkKXwwwwXKkX.
..XXkKKKKkXX..
....XXXXXX....
""")

SNARE = grid("""
.XXXXXXXXXX.
XwwwwwwwwwwX
XXXXXXXXXXXX
XkK5kK5kK5kX
XXXXXXXXXXXX
.....X0X....
.....X0X....
.....X0X....
.....X0X....
.....X0X....
....X000X...
...X0X.X0X..
..XXX...XXX.
""")

HIHAT = grid("""
.....XX.....
.XXXX55XXXX.
X6655555544X
.XXXXXXXXXX.
.XXXXXXXXXX.
X6655555544X
.XXXXXXXXXX.
.....X0X....
.....X0X....
.....X0X....
.....X0X....
.....X0X....
.....X0X....
.....X0X....
.....X0X....
.....X0X....
.....X0X....
....X000X...
...X0X.X0X..
..XXX...XXX.
""")

TOM = grid("""
.XXXXXXXX.
XwwwwwwwwX
XXXXXXXXXX
XkKKKKKKkX
XkKKKKKKkX
XkKKKKKKkX
XkKKKKKKkX
XXXXXXXXXX
.X0X..X0X.
.X0X..X0X.
XXX....XXX
""")

CRASH = grid("""
.......XX.......
...XXXX66XXXX...
.XX6655555544XX.
X66555555555444X
.XXXXXXXXXXXXXX.
""" + ".......X0X......\n" * 19 + """......X000X.....
.....X0X.X0X....
....X0X...X0X...
...XXX.....XXX..
""")

GUITAR = grid("""
..XXXX......................
.XRRRRX.....................
XRRRRRRX..............XXXX..
XRwwwRRrXXXXXXXXXXXXXX2222X.
XRw00wRr2222222222222222222X
XRw00wRr1111111111111111111X
XRwwwRRrXXXXXXXXXXXXXX1111X.
XRRRRRRrX.............XXXX..
.XrRRRrrX...................
..XXXXXX....................
""")

# The fringe from the mock-ups, from row 4 and column 6 of the cat's frame: flat on top, swept down over the left
# eye, with a shine and pointed strand ends.
STRANDS = grid("""
......xxxxxx....
.....xZZZZZZxx..
.....xZZZZyZZZx.
..xxxZZZZyZZZx..
.xZZZZZZyZZZx...
.xZZZZZyZZzx....
.xZZZZyZZzx.....
.xZZZyZZzx......
.xZZZZzzx.......
..xZZzxZx.......
..xZx.xx........
...x............
""")


def fringe():
    g = blank(32, 32)
    for j, row in enumerate(STRANDS):
        for i, c in enumerate(row):
            if c != ".":
                g[4 + j][6 + i] = c
    # Eyeliner along the right eye's fed-up lid, which is row 12 from column 18, and a flick out past its corner.
    for x in range(18, 23):
        g[12][x] = "e"
    g[12][23] = "e"
    g[11][24] = "e"
    return g


def sprites():
    return {
        "phase-kick": KICK,
        "phase-snare": SNARE,
        "phase-hihat": HIHAT,
        "phase-tom": TOM,
        "phase-crash": CRASH,
        "phase-guitar": GUITAR,
        "phase-fringe": fringe(),
    }


def main():
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    drawn = {name: to_rgba(g, PALETTE) for name, g in sprites().items()}
    for name, pixels in drawn.items():
        (out / f"{name}.png").write_bytes(png_bytes(pixels))
    if len(sys.argv) > 2:
        Path(sys.argv[2]).write_bytes(png_bytes(sheet(list(drawn.values()), scale=12, gap=4)))


if __name__ == "__main__":
    main()
