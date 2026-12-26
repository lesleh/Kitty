#!/usr/bin/env python3
"""Draws the cast of the silent film: Benjie in a bowler and monocle, the calico in a feathered headband with string
round her, the mouse in a top hat, and his tiny runaway train.

    python3 tools/video/stages/silent.py <out-dir>

Writes silent-*.png to out-dir, in colour, as the film's sepia is added when a frame is filmed. The cats are 32 wide and
44 tall: the app's sitting cat with 12 rows above for a hat. They are only for the video, so they stay out of the app's
asset catalog.
"""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "art"))

from cat import sitting  # noqa: E402
from cat.palette import COLOURS  # noqa: E402
from mouse import mouse  # noqa: E402
from pixels import blank, copy, grid, png_bytes, stamp, to_rgba  # noqa: E402

PALETTE = dict(COLOURS) | {
    "1": (22, 14, 16, 255),  # felt: outline and shade
    "2": (52, 38, 40, 255),  # felt
    "3": (104, 78, 70, 255),  # felt sheen
    "4": (158, 124, 104, 255),  # felt glint
    "5": (12, 8, 10, 255),  # hat band
    "z": (222, 178, 84, 255),  # brass
    "Z": (140, 98, 44, 255),  # brass shade
    "W": (255, 255, 255, 255),
    "w": (226, 206, 186, 255),  # feather shade
    "r": (236, 206, 140, 255),  # string
    "R": (134, 96, 62, 255),  # string shade
    "6": (70, 60, 64, 255),  # iron
    "7": (124, 112, 112, 255),  # iron, lit
    "8": (196, 186, 178, 255),  # iron glint
    "9": (255, 250, 214, 255),  # lamp
}
# Rows added above the cat for a hat.
TOP = 12

BOWLER = grid("""
......111111......
....1122222211....
...122344322211...
..12234433222111..
..12223332222111..
..12222222221111..
..55555555555555..
115555555555555511
122233222222222221
111111111111111111
""")
MONOCLE = grid("""
.11111.
1W....1
1W....1
1.....1
1.....1
1.....1
1....z1
.11111.
""")
FEATHER = grid("""
.....XXX.
....XWWWX
...XWWWwX
..XWWWWwX
..XWWWwX.
.XWWWwwX.
.XWWWwX..
.XWWwX...
XWWwX....
XWwX.....
.XwX.....
""")
BAND = grid("""
111111111111111111
1z1z1z1z1z1z1z1z11
111111111111111111
""")
TOP_HAT = grid("""
..111111..
..122341..
..122341..
..122341..
..122341..
..555555..
1122223411
.11111111.
""")


def hatted(cat):
    g = blank(32, TOP)
    return g + copy(cat)


def benjie(eye):
    """The hero. The bowler hides his ears, and the monocle is on the eye at the right of the screen."""
    cat = sitting.sitting(eyes=False)
    for x, y in sitting.EYES:
        stamp(cat, eye, x, y)
    for y in range(8):
        cat[y] = ["."] * 32
    g = hatted(cat)
    stamp(g, BOWLER, 7, TOP - 2)
    stamp(g, MONOCLE, 17, TOP + 9)
    # Its chain, looping down to his chest.
    for x, y in [(23, 17), (23, 18), (22, 20), (21, 21), (20, 22), (18, 22)]:
        g[TOP + y][x] = "1"
    return g


def calico(eye, tied=True):
    """The damsel. The string sits on her in 2 loops, slack enough to walk out of."""
    cat = sitting.sitting(eyes=False, coat="calico")
    for x, y in sitting.EYES:
        stamp(cat, eye, x, y)
    if tied:
        # Each loop has a dark line above and below, so it shows on her white chest.
        for row, x0, x1, sag in [(20, 11, 20, 1.0), (24, 8, 23, 1.6)]:
            for x in range(x0, x1 + 1):
                y = row + round(sag * math.sin(math.pi * (x - x0) / (x1 - x0)))
                for dy, c in enumerate("XrRX"):
                    if cat[y + dy][x] not in ".X":
                        cat[y + dy][x] = c
        # The loose end, trailing along the track.
        for x, y in [(7, 28), (6, 29), (5, 29), (4, 28), (3, 28), (2, 29), (1, 30), (0, 30)]:
            cat[y][x] = "r"
            if y < 30:
                cat[y + 1][x] = "X"
    g = hatted(cat)
    stamp(g, BAND, 7, TOP + 7)
    stamp(g, FEATHER, 15, TOP - 2)
    g[TOP + 8][16] = "z"
    g[TOP + 8][17] = "W"
    return g


def villain():
    """The mouse, sitting up and facing left, with one ear squashed out from under his hat."""
    body = [row[::-1] for row in mouse.ALERT]
    for y in range(3):
        body[y] = ["."] * len(body[y])
    g = blank(18, 5) + [["."] + row + ["."] * 3 for row in body]
    stamp(g, grid("""
.XX.
XPPX
XpPX
.XX.
"""), 9, 8)
    stamp(g, TOP_HAT, 1, 1)
    return g


TRAIN = grid("""
....11111.............
....13331.............
.....121......zz......
.....121.....zzZZ.1111
.....121.....zzZZ.1221
...1111111111111111221
1111777z77777z77711221
1991888z88877z77711zz1
1991666z66666z66611221
1111666Z66666Z66611221
...1222Z22222Z22211221
..z1111111111111111111
.z1.16661..16661.16661
z1z.16z61..16z61.16z61
....11111..11111.11111
""")


# The wind-up key, standing on the boiler where the dome is in the close-ups, as it turns: wide, narrower, edge on and
# back again. Its shaft is the middle column.
KEY = [grid(k) for k in ("""
..111...111..
.1zzz1.1zzz1.
1zz1zz1zz1zz1
1z111zzz111z1
1zz1zz1zz1zZ1
.1ZZZ1z1ZZZ1.
..1111z1111..
.....1z1.....
.....1Z1.....
""", """
...11...11...
..1zz1.1zz1..
.1z1zz1zz1z1.
.1z11zzz11z1.
.1z1zz1zz1Z1.
..1ZZ1z1ZZ1..
...111z111...
.....1z1.....
.....1Z1.....
""", """
.....111.....
.....1z1.....
.....1z1.....
.....1z1.....
.....1z1.....
.....1Z1.....
.....1z1.....
.....1z1.....
.....1Z1.....
""")]
KEY_TURN = [0, 1, 2, 1]
# Rows added above the train for the key.
KEY_ROOM = 4


def train(turned=False, turn=None):
    """The tiny runaway train, facing left, with nobody driving. `turned` is the other frame of its wheels. `turn` swaps
    the dome for the key, which the film must not show before the reveal."""
    g = copy(TRAIN)
    if turned:
        for x in (4, 11, 17):
            stamp(g, grid("16761\n17z71"), x, 12)
    if turn is None:
        return g
    for y in range(2, 5):
        for x in range(12, 18):
            g[y][x] = "."
    g = blank(22, KEY_ROOM) + g
    stamp(g, KEY[KEY_TURN[turn]], 8, 0)
    return g


def main():
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    drawn = {
        "silent-benjie": benjie(sitting.eye()),
        "silent-benjie-happy": benjie(sitting.EYE_HAPPY),
        "silent-calico-tied": calico(sitting.EYE_FED_UP),
        "silent-calico": calico(sitting.EYE_FED_UP, tied=False),
        "silent-mouse": villain(),
        "silent-train-0": train(),
        "silent-train-1": train(turned=True),
    }
    for turn in range(len(KEY_TURN)):
        for wheels in range(2):
            drawn[f"silent-toy-{turn}-{wheels}"] = train(turned=wheels == 1, turn=turn)
    for name, g in drawn.items():
        # The train comes in from the left, so it and the calico are flipped. The mouse watches from the right, facing left.
        if "train" in name or "toy" in name or "calico" in name:
            g = [row[::-1] for row in g]
        (out / f"{name}.png").write_bytes(png_bytes(to_rgba(g, PALETTE)))


if __name__ == "__main__":
    main()
