#!/usr/bin/env python3
"""Draws the sprites for the tuneup video: ginger sitting with his ears flat back, as he hears the old theme.

    python3 tools/video/stages/tuneup.py <out-dir> [preview.png]

Writes to out-dir:
    cat-ginger-flat-sit-<n>.png  the sit frames with the ears pinned back: 0 resting, 1 tail up. No eyes, so the
                                 video draws them as on the plain frames

The headphones and music notes come from waves.py. These are only for the video, so they stay out of the app's
asset catalog. With a second path, it also writes every sprite side by side, scaled up, for checking by eye.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "art"))

from cat import sitting  # noqa: E402
from cat.palette import COLOURS  # noqa: E402
from pixels import png_bytes, sheet, to_rgba  # noqa: E402


def flat(tail):
    """The sitting cat with the ears back, the shape the app's swat uses as it winds up."""
    pose = {"ears_back": True}
    c, g, ears = sitting.body(tail, pose, "ginger")
    return sitting.finish(c, g, ears, pose, None, "ginger")


sprites = {f"cat-ginger-flat-sit-{n}": flat(tail) for n, tail in enumerate(("rest", "up"))}
out = Path(sys.argv[1])
out.mkdir(parents=True, exist_ok=True)
drawn = {name: to_rgba([list(row) for row in g], COLOURS) for name, g in sprites.items()}
for name, pixels in drawn.items():
    (out / f"{name}.png").write_bytes(png_bytes(pixels))
if len(sys.argv) > 2:
    Path(sys.argv[2]).write_bytes(png_bytes(sheet(list(drawn.values()))))
