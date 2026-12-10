#!/usr/bin/env python3
"""Draws the instruments for the band video, one for each in the band version of the theme: a bass drum, a snare
drum, a tambourine, a crash cymbal on a tall stand, a triangle, a double bass, a marimba, an upright piano, a xylophone, a violin, a
trumpet, a harp and a French horn.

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
    "g": (86, 170, 74, 255),  # xylophone green
    "b": (64, 120, 210, 255),  # xylophone blue
    "p": (150, 84, 190, 255),  # xylophone purple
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

SNARE = grid("""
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


BASS_DRUM = grid("""
....XXXXXX....
..XXrRRRRrXX..
.XrRX7777XRrX.
.XRX777777XRX.
XrX77777777XrX
XRX77755777XRX
XRX77555577XRX
XRX77555577XRX
XRX77755777XRX
XrX77777777XrX
.XRX777777XRX.
.XrRX7777XRrX.
..XXrRRRRrXX..
....XXXXXX....
""")

TAMBOURINE = grid("""
...XXXX...
.XX6336XX.
.X377773X.
X57777775X
X37777773X
X57777775X
.X377773X.
.XX6336XX.
...XXXX...
""")

CYMBAL = grid("""
.......XX.......
...XXXX66XXXX...
.XX6655555544XX.
X66555555555444X
.XXXXXXXXXXXXXX.
.......X0X......
.......X0X......
.......X0X......
.......X0X......
.......X0X......
.......X0X......
.......X0X......
.......X0X......
.......X0X......
.......X0X......
.......X0X......
.......X0X......
.......X0X......
.......X0X......
.......X0X......
.......X0X......
.......X0X......
.......X0X......
.......X0X......
.......X0X......
.......X0X......
.......X0X......
.......X0X......
.......X0X......
.......X0X......
.......X0X......
.......X0X......
.......X0X......
.......X0X......
.......X0X......
.......X0X......
......X000X.....
.....X0X.X0X....
....X0X...X0X...
...XXX.....XXX..
""")

TRIANGLE = grid("""
....X....
...X+X...
...X+X...
..X+X0X..
..X+X0X..
.X+X.X0X.
.X+X.X0X.
X+XXXXX0X
X+000000X
XXXXXXXXX
""")

MARIMBA = grid("""
XXXXXXXXXXXXXXXXXXXXXX
X32X32X32X32X32X32X32X
X32X32X32X32X32X32X32X
XXXXXXXXXXXXXXXXXXXXXX
X09X09X09X09X09X09X09X
X09X09X09X09X09X09X09X
.X9X09X09X09X09X09X9X.
.XXXXXXXXXXXXXXXXXXX..
.X2X..............X2X.
.X2X..............X2X.
XXXX..............XXXX
""")

XYLOPHONE = grid("""
XXXXXXXXXXXXXXXXXXX
XrrXVVX55XggXbbXppX
XrrXVVX55XggXbbXppX
XrrXVVX55XggXbbXppX
XXXXXXXXXXXXXXXXXXX
.X1X...........X1X.
.XXX...........XXX.
""")

HARP = grid("""
.XXXX..........
X333XXX....XX..
X3XXX33XXXX33X.
X2X..XX3333XX3X
X2X.7.7.7XXXVvX
X2X.7.7.7.XVvX.
X2X.7.7.7.XVvX.
X2X.7.7.7XVvX..
X2X.7.7.7XVvX..
X2X.7.7.XVvX...
X2X.7.7.XVvX...
X2X.7.7XVvX....
X2X.7.7XVvX....
X2X.7.XVvX.....
X2X.7.XVvX.....
X2X.7XVvX......
X2X.7XVvX......
X2X.XVvX.......
X2X.XVvX.......
X2XXVvX........
X2XXVvX........
X22Vv22X.......
X222222XX......
.XXXXXX........
""")

HORN = grid("""
.....XXXXX........
...XX55555XX......
XXX555566555X.....
655556XXX6555X....
XX55XX...XX65X....
X556X.....X655X...
X556X.....X655X...
X456X.....X654X...
X466X.....X664X...
.X45XX...XX6544X..
.X4556XXX6655544X.
..X44556564455544X
...XX44444X5551114
.....XXXXX.XXXXXXX
""")


def sprites():
    return {
        "band-bass-drum": BASS_DRUM,
        "band-snare": SNARE,
        "band-tambourine": TAMBOURINE,
        "band-cymbal": CYMBAL,
        "band-triangle": TRIANGLE,
        "band-double-bass": DOUBLE_BASS,
        "band-marimba": MARIMBA,
        "band-piano": PIANO,
        "band-xylophone": XYLOPHONE,
        "band-violin": VIOLIN,
        "band-trumpet": TRUMPET,
        "band-harp": HARP,
        "band-horn": HORN,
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
