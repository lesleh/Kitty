#!/usr/bin/env python3
"""Add a snapshot of Buffer's stats to data/buffer.csv.

Usage: buffer.py <list_posts result.json>...

Each file is the saved result of Buffer's list_posts tool, called with includeMetrics true and status sent.
The data file is append-only. A post is skipped when its numbers have not changed since its last row, so
running this twice adds nothing.
"""

import csv
import json
import re
import sys
from pathlib import Path

DATA = Path(__file__).resolve().parents[2] / "data" / "buffer.csv"
COLUMNS = [
    "captured_at", "service", "buffer_id", "video_id", "kind", "length_s", "posted_at", "title",
    "views", "reach", "likes", "comments", "shares", "avg_watch_s", "total_watch_min",
]
METRICS = {
    "views": "views", "reach": "reach", "likes": "reactions", "comments": "comments", "shares": "shares",
    "avg_watch_s": "averageTimeWatched", "total_watch_min": "totalTimeWatched",
}


def pages(path):
    """The pages of posts in a file: the raw page, or the tool's list of text blocks round it."""
    found = json.loads(Path(path).read_text())
    blocks = found if isinstance(found, list) else [found]
    for block in blocks:
        page = json.loads(block["text"]) if isinstance(block, dict) and "text" in block else block
        if isinstance(page, dict) and "edges" in page:
            yield page


def row_of(post):
    asset = post["assets"][0] if post["assets"] else {}
    # Only a post made outside Buffer links to TikTok. One Buffer posted has its upload here instead.
    link = re.search(r"tiktok\.com/@[^/]+/(?:video|photo)/(\d+)", asset.get("source") or "")
    length = (asset.get("video") or {}).get("durationMs")
    metrics = {m["type"]: m["value"] for m in post["metrics"]}
    row = {
        "captured_at": post["metricsUpdatedAt"],
        "service": post["channelService"],
        "buffer_id": post["id"],
        "video_id": link.group(1) if link else "",
        "kind": asset.get("type", ""),
        "length_s": round(length / 1000, 2) if length else "",
        "posted_at": post["sentAt"],
        "title": " ".join((post["text"] or "").split()),
    }
    row.update({column: metrics.get(name, "") for column, name in METRICS.items()})
    return {column: str(value) for column, value in row.items()}


def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    latest = {}
    if DATA.exists():
        with DATA.open(newline="") as f:
            for row in csv.DictReader(f):
                latest[row["buffer_id"]] = row
    new, seen, more = [], 0, False
    for path in sys.argv[1:]:
        for page in pages(path):
            more = page["pageInfo"]["hasNextPage"]
            for edge in page["edges"]:
                post = edge["node"]
                if post["status"] != "sent" or not post.get("metrics"):
                    continue
                seen += 1
                row, old = row_of(post), latest.get(post["id"])
                if old and all(row[column] == old[column] for column in METRICS):
                    continue
                latest[post["id"]] = row
                new.append(row)
    if not seen:
        sys.exit("No sent posts with metrics in there. Was includeMetrics true?")
    fresh = not DATA.exists()
    with DATA.open("a", newline="") as f:
        writer = csv.DictWriter(f, COLUMNS, lineterminator="\n")
        if fresh:
            writer.writeheader()
        writer.writerows(sorted(new, key=lambda row: row["posted_at"]))
    print(f"data/buffer.csv: read {seen} posts, added {len(new)} rows")
    if more:
        print("Buffer has another page: call list_posts again with after set to its endCursor.")


if __name__ == "__main__":
    main()
