#!/usr/bin/env python3
"""Draws what the wanna see video needs that the app does not have: the old Benjie, for the photo, and the new one with
his biggest, shiniest eyes, for the glamour shot, and with his goofy face, the blep, for the end.

    python3 tools/video/stages/wannasee.py <out-dir>
"""
import shutil
import sys
from pathlib import Path

VIDEO = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(VIDEO.parent / "art"))
sys.path.insert(0, str(VIDEO / "faces"))

from cat.benjie import SMALL_MOUTH, SMILE  # noqa: E402
from cat.palette import COLOURS  # noqa: E402
from faces import FACES, face  # noqa: E402
from pixels import blank, grid, png_bytes, stamp, to_rgba  # noqa: E402

# The glints swap sizes between the 2, so his eyes shimmer.
GLAMOUR = [grid("""
..XXXX..
.XkkkkX.
XWWkkkkX
XWWkkkkX
XkkkkkkX
XkkkkWkX
XGkkkkGX
.1GGGG1.
"""), grid("""
..XXXX..
.XWWkkX.
XWWWkkkX
XWWkkkkX
XkkkkWWX
XkkkkWWX
XGkkkkGX
.1G11G1.
""")]


def glamour(eye, mouth):
    g = face((blank(1, 1), 1), mouth=mouth, ears="perked")
    stamp(g, eye, 7, 7)
    stamp(g, eye, 17, 7)
    return g


def main():
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    drawings = {
        "wannasee-normal": FACES["normal"],
        "wannasee-half": FACES["blink-half"],
        "wannasee-blink": FACES["blink"],
        "wannasee-glamour-0": glamour(GLAMOUR[0], SMILE),
        "wannasee-glamour-1": glamour(GLAMOUR[1], SMILE),
        "wannasee-glamour-in": glamour(GLAMOUR[0], SMALL_MOUTH),
    }
    for name in ("crossed", "tilted", "tilted-lick-low", "tilted-lick-high", "tilted-tongue", "tilted-tongue-long",
                 "tilted-tongue-swung"):
        drawings[f"wannasee-{name}"] = FACES[name]
    for name, g in drawings.items():
        (out / f"{name}.png").write_bytes(png_bytes(to_rgba(g, COLOURS)))
    shutil.copy(VIDEO / "old-cats" / "cat-ginger-sit-0.png", out / "wannasee-old.png")


if __name__ == "__main__":
    main()
