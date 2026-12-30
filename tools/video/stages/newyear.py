#!/usr/bin/env python3
"""Draws the 2 heads that the New Year video's firework is made of: Benjie laughing, and between laughs.

    python3 tools/video/stages/newyear.py <out-dir>

Each is his head alone, a pixel to a spark, as newyear-laugh.png and newyear-grin.png.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "art"))

from cat.benjie import HAPPY, face, laughing  # noqa: E402
from cat.palette import COLOURS  # noqa: E402
from pixels import blank, to_rgba, write_png  # noqa: E402

out = Path(sys.argv[1])
out.mkdir(parents=True, exist_ok=True)
for name, drawing, chin in (("laugh", laughing(), 20), ("grin", face(HAPPY), 18)):
    g = blank(24, 20)
    for (x, y), ch in drawing.items():
        if 0 <= x < 24 and 0 <= y < chin:
            g[y][x] = ch
    write_png(out / f"newyear-{name}.png", to_rgba(g, COLOURS))
