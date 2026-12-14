#!/usr/bin/env python3
"""Append new rows to data/stats.csv and data/retention.csv.

Usage: append.py <new-stats.csv> <new-retention.csv>

The new files hold data rows only, no header. Both data files are append-only:
this script checks every row has the right number of columns, then adds the
rows to the end. It never changes or removes a row already in a file.
"""

import csv
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
TARGETS = [ROOT / "data" / "stats.csv", ROOT / "data" / "retention.csv"]


def read_rows(path: Path) -> list[list[str]]:
    with path.open(newline="") as f:
        return [r for r in csv.reader(f) if r]


def main() -> None:
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    batches = []
    for target, new_file in zip(TARGETS, map(Path, sys.argv[1:])):
        width = len(read_rows(target)[0])
        rows = read_rows(new_file)
        for r in rows:
            if len(r) != width:
                sys.exit(f"{new_file}: expected {width} columns, got {len(r)}: {r[:3]}")
        batches.append((target, rows))
    for target, rows in batches:
        with target.open("a", newline="") as f:
            csv.writer(f, lineterminator="\n").writerows(rows)
        print(f"{target.relative_to(ROOT)}: appended {len(rows)} rows")


if __name__ == "__main__":
    main()
