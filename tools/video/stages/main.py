#!/usr/bin/env python3
"""Draws the sitting cat part way to a Sphynx, for the clues in the Sphynx video: ears growing, then the
tail thinning. The video draws these as a silhouette, so only their shape shows.

    python3 tools/video/stages/main.py <out-dir>

Writes cat-stage-<stage>-sit-<frame>.png to out-dir. They are only for the video, so they stay out of the
app's asset catalog.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "art"))

from cat import coat as coats  # noqa: E402
from cat import sitting  # noqa: E402
from cat.palette import COLOURS  # noqa: E402
from pixels import png_bytes, to_rgba  # noqa: E402

SPHYNX = coats.SHAPES["sphynx"]
# Each stage's ears and tail, a step of the way from the ginger's to the Sphynx's.
STAGES = {
    "ears-1": (1 + (SPHYNX["ears"] - 1) / 3, 1),
    "ears-2": (1 + (SPHYNX["ears"] - 1) * 2 / 3, 1),
    "ears-3": (SPHYNX["ears"], 1),
    "tail-1": (SPHYNX["ears"], (1 + SPHYNX["tail"]) / 2),
}

out = Path(sys.argv[1])
out.mkdir(parents=True, exist_ok=True)
for stage, (ears, tail) in STAGES.items():
    coat = f"stage-{stage}"
    coats.SHAPES[coat] = {"ears": ears, "tail": tail}
    coats.REPAINTS[coat] = coats.SPHYNX
    for frame, position in enumerate(("rest", "up", "down")):
        g = sitting.sitting(tail=position, eyes=False, coat=coat)
        (out / f"cat-{coat}-sit-{frame}.png").write_bytes(png_bytes(to_rgba(g, COLOURS)))
