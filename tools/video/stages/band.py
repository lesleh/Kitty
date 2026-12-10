#!/usr/bin/env python3
"""Draws the instruments for the band video: a snare drum, a double bass, an upright piano, a trumpet, a violin, a
cowbell, a gong on its stand and an anvil.

    python3 tools/video/stages/band.py <out-dir> [preview.png]

Writes the sprites to out-dir. They are only for the video, so they stay out of the app's asset catalog. With a
second path, it also writes every sprite side by side, scaled up, for checking by eye.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "art"))

from pixels import grid, png_bytes, sheet, to_rgba  # noqa: E402

PALETTE = {
    "X": (59, 31, 43, 255),  # outline, the cats' plum
    "1": (92, 50, 38, 255),  # dark wood
    "2": (140, 80, 52, 255),  # wood
    "3": (186, 120, 74, 255),  # wood highlight
    "4": (168, 112, 28, 255),  # brass shadow
    "5": (232, 176, 52, 255),  # brass
    "6": (255, 230, 134, 255),  # brass highlight
    "7": (250, 246, 236, 255),  # white keys
    "8": (44, 36, 44, 255),  # black keys
    "9": (64, 68, 82, 255),  # iron shadow
    "0": (104, 110, 126, 255),  # iron
    "+": (164, 172, 188, 255),  # iron highlight
    "r": (178, 44, 48, 255),  # red leather
    "R": (226, 92, 80, 255),  # red leather highlight
    "v": (150, 70, 30, 255),  # violin varnish shadow
    "V": (204, 112, 48, 255),  # violin varnish
    "w": (240, 166, 92, 255),  # violin varnish highlight
}

PIANO = grid("""
.XXXXXXXXXXXXXXXX.
X3333333333333333X
X2222222222222222X
X2111111111111112X
X2133333333333312X
X2111111111111112X
X2222222222222222X
XXXXXXXXXXXXXXXXXX
X7878778787787877X
X7777777777777777X
XXXXXXXXXXXXXXXXXX
.X22222222222222X.
.X21111111111112X.
.X22222222222222X.
.XX.XXXXXXXXXX.XX.
.XX............XX.
""")

TRUMPET = grid("""
......X.X.X.........
.....X6X6X6X.....XX.
.....X5X5X5X....X65X
XX..XXXXXXXXXXXXX655
X6XX6666666666666655
XX..X5555555555555XX
....X4X......X4X5X..
.....XXXXXXXXXXX....
""")

VIOLIN = grid("""
..XX...
.X11X..
..X1X..
..X1X..
..X1X..
.XX1XX.
XwV1VVX
XwV1VVX
.XV1VX.
.XV1VX.
XwV1VVX
XVV1VvX
XwV1VvX
XVVVVvX
.XvvvX.
..XXX..
""")

COWBELL = grid("""
..XXXX..
..X..X..
.XXXXXX.
.X+000X.
.X+000X.
X+00009X
X+00009X
X+00099X
XXXXXXXX
""")

DRUM = grid("""
.XXXXXXXXXXXX.
X777777777777X
XXXXXXXXXXXXXX
XRRrrRRrrRRrrX
XR5rrR5rrR5rrX
XRRrrRRrrRRrrX
XXXXXXXXXXXXXX
X777777777777X
.XXXXXXXXXXXX.
""")

DOUBLE_BASS = grid("""
....XX.....
...X11X....
....X1X....
....X1X....
....X1X....
....X1X....
....X1X....
....X1X....
....X1X....
....X1X....
...XX1XX...
..XwV1VVX..
.XwVV1VVVX.
XwVVV1VVVvX
XwVVV1VVVvX
XwVVV1VVVvX
.XwVV1VVvX.
..XwV1VvX..
.XwVV1VVvX.
XwVVV1VVVvX
XwVVV1VVVvX
XVVVV1VVVvX
XVVVVVVVVvX
.XVVVVVVvX.
..XvvvvvX..
...XXXXX...
.....X.....
.....X.....
""")

GONG = grid("""
XXXXXXXXXXXXXXXXXX
X3333333333333333X
XXXXXXXXXXXXXXXXXX
X2X....X..X....X2X
X2X....X..X....X2X
X2X...XXXXXX...X2X
X2X..X665555X..X2X
X2X.X66555555X.X2X
X2X.X65554555X.X2X
X2X.X65544554X.X2X
X2X.X55554554X.X2X
X2X.X55555544X.X2X
X2X..X555444X..X2X
X2X...XXXXXX...X2X
X2X............X2X
X2X............X2X
XX2XX........XX2XX
X222X........X222X
XXXXX........XXXXX
""")

ANVIL = grid("""
XXXXXXXXXXXXXXXXXXX
X+++++++++++++++++X
.X000000000000000X.
..XX9000000000009X.
....XX00000000XX...
.....X00000009X....
.....X00000009X....
....X0000000009X...
...X000000000009X..
...XXXXXXXXXXXXXX..
""")


def sprites():
    return {
        "band-piano": PIANO,
        "band-trumpet": TRUMPET,
        "band-violin": VIOLIN,
        "band-cowbell": COWBELL,
        "band-drum": DRUM,
        "band-double-bass": DOUBLE_BASS,
        "band-gong": GONG,
        "band-anvil": ANVIL,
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
