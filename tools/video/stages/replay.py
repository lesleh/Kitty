#!/usr/bin/env python3
"""Draws the sprites for the replay video: the old swat, as tools/art/cat/sitting.py drew it before the
swat was redrawn on 6 December 2026.

    python3 tools/video/stages/replay.py <out-dir>

Reads the old sitting.py from git, at the commit before the redraw, so the old swat is exactly what the app
used to show. Writes cat-oldswat-right-<frame>.png for the ginger cat to out-dir. They are only for the video,
so they stay out of the app's asset catalog.
"""
import subprocess
import sys
import types
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "tools" / "art"))

from cat import coat as coats  # noqa: E402
from cat.palette import COLOURS  # noqa: E402
from pixels import png_bytes, to_rgba  # noqa: E402

# The last commit with the old swat.
BEFORE = "09c9117"

source = subprocess.run(
    ["git", "-C", str(ROOT), "show", f"{BEFORE}:tools/art/cat/sitting.py"],
    capture_output=True, text=True, check=True).stdout
old = types.ModuleType("old_sitting")
exec(compile(source, "old_sitting.py", "exec"), old.__dict__)

out = Path(sys.argv[1])
out.mkdir(parents=True, exist_ok=True)
for frame in range(len(old.SWAT_FRAMES)):
    g = coats.eye_colours(old.swat("right", frame, "ginger"), "ginger")
    (out / f"cat-oldswat-right-{frame}.png").write_bytes(png_bytes(to_rgba(g, COLOURS)))
