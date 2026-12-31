#!/usr/bin/env python3
"""Say how the posted videos are doing against the account's own normal.

Usage: report.py [--last N]          the last N posts (default 12) against the baseline
       report.py --compare ID ID     2 posts, such as a repost with a new opening against the original

The first table is from Buffer, in data/buffer.csv, and is the one that is kept up to date. The second is
from TikTok Studio, in data/stats.csv and data/retention.csv: it stops on 18 December 2026, but it is the
only source for when viewers leave. The 2 measure average watch time differently, so never mix them.
When a post has several rows, the newest wins. "normal" is the median, not a target. Photo posts and the
promoted post are left out. --compare uses TikTok Studio's numbers.
"""

import argparse
import csv
import datetime as dt
import math
import statistics
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SINCE = "2026-11-30"
PROMOTED = {"7715253407707188502"}
# Fewer views than this say nothing.
ENOUGH = 100
# What a video has to reach to count as better than normal, from the strategy notes.
TARGETS = {"3s": 55, "8s": 35, "end": 20, "shares": 10}


def read():
    posts = {}
    with (ROOT / "data" / "stats.csv").open(newline="") as f:
        for row in csv.DictReader(f):
            old = posts.get(row["video_id"])
            if old is None or row["captured_on"] >= old["captured_on"]:
                posts[row["video_id"]] = row
    curves = {}
    with (ROOT / "data" / "retention.csv").open(newline="") as f:
        for row in csv.DictReader(f):
            key = row["video_id"], row["captured_on"]
            curves.setdefault(key, {})[int(row["second"])] = int(row["pct_watching"])
    for key, post in posts.items():
        post["curve"] = curves.get((key, post["captured_on"]), {})
        post["n"] = int(post["views"])
    return posts


def measures(post):
    """The 4 numbers that matter, as percentages, except shares, which are for each 1,000 views."""
    return {
        "3s": post["curve"].get(3),
        "8s": post["curve"].get(8),
        "end": float(post["pct_full"]) if post["curve"] else None,
        "shares": 1000 * int(post["shares"]) / post["n"] if post["n"] else None,
    }


def show(value):
    return "-" if value is None else f"{value:.0f}"


def noise(a, b, views_a, views_b):
    """How far apart 2 shares, in percent, have to be before chance is an unlikely reason (about 95%)."""
    p, q = a / 100, b / 100
    return 196 * math.sqrt(p * (1 - p) / views_a + q * (1 - q) / views_b)


def compare(posts, ids):
    pair = []
    for key in ids:
        if key not in posts:
            sys.exit(f"No post {key} in data/stats.csv")
        pair.append(posts[key])
        print(f"{'AB'[len(pair) - 1]}: {posts[key]['title'][:80]} ({posts[key]['n']} views)")
    a, b = pair
    if min(a["n"], b["n"]) < ENOUGH:
        sys.exit(f"Not enough views to compare: both need {ENOUGH}.")
    first, second = measures(a), measures(b)
    for name in ("3s", "8s", "end"):
        x, y = first[name], second[name]
        if x is None or y is None:
            print(f"{name:>7}: no curve for one of them")
            continue
        needed = noise(x, y, a["n"], b["n"])
        verdict = "a real difference, probably" if abs(y - x) > needed else "could be chance"
        print(f"{name:>7}: {x:.0f}% to {y:.0f}%, {verdict} (needs more than {needed:.0f} points)")
    print(f" shares: {a['shares']} to {b['shares']} (too few to test one pair: add up a batch)")


def buffer_report(last):
    path = ROOT / "data" / "buffer.csv"
    if not path.exists():
        print("No data/buffer.csv yet. SCRAPING.md says how to fill it.")
        return
    posts = {}
    with path.open(newline="") as f:
        for row in csv.DictReader(f):
            posts[row["buffer_id"]] = row
    newest = max(row["captured_at"] for row in posts.values())
    taken = dt.datetime.fromisoformat(newest.replace("Z", "+00:00"))
    now = dt.datetime.now(dt.timezone.utc)
    print(f"BUFFER, captured {newest[:10]}")
    if (now - taken).days > 2:
        print(f"STALE: {(now - taken).days} days old. SCRAPING.md says how to update it.")
    videos = []
    for row in posts.values():
        if row["service"] != "tiktok" or row["kind"] != "video" or not row["length_s"]:
            continue
        if row["video_id"] in PROMOTED:
            continue
        views, watch = int(row["views"]), float(row["avg_watch_s"])
        age = (taken - dt.datetime.fromisoformat(row["posted_at"].replace("Z", "+00:00"))).days
        videos.append({
            "views": views, "watch": watch, "kept": 100 * watch / float(row["length_s"]),
            "length": float(row["length_s"]), "shares": int(row["shares"]), "comments": int(row["comments"]),
            "title": row["title"], "posted": row["posted_at"], "settled": views >= ENOUGH and age >= 3,
        })
    videos.sort(key=lambda v: v["posted"])
    settled = [v for v in videos if v["settled"]]
    if not settled:
        print("No video is 3 days old with enough views yet.")
        return
    middle = lambda key: statistics.median(v[key] for v in settled)
    rate = 1000 * sum(v["shares"] for v in settled) / sum(v["views"] for v in settled)
    print(f"\n{'':10}  views  watch  length  kept  shares  comments")
    print(
        f"{'normal':10} {middle('views'):6.0f} {middle('watch'):5.1f}s {middle('length'):6.0f}s {middle('kept'):4.0f}%"
        f"  {rate:.1f} for each 1,000 views (target {TARGETS['shares']})\n")
    for v in videos[-last:]:
        print(
            f"{v['posted'][:10]} {v['views']:6} {v['watch']:5.1f}s {v['length']:6.0f}s {v['kept']:4.0f}% {v['shares']:7}"
            f" {v['comments']:9}  {v['title'][:44]}{'' if v['settled'] else '  (too new or too few views)'}")


def report(posts, last):
    organic = [
        p for key, p in posts.items()
        if p["posted_at"] >= SINCE and p["n"] >= ENOUGH and key not in PROMOTED
    ]
    organic.sort(key=lambda p: p["posted_at"])
    if not organic:
        sys.exit("No posts to report on.")
    newest = max(p["captured_on"] for p in posts.values())
    age = (dt.date.today() - dt.date.fromisoformat(newest)).days
    print(f"\n\nTIKTOK STUDIO, captured {newest}, {age} days ago. For when viewers leave.")

    base = {}
    for name in ("3s", "8s", "end"):
        base[name] = statistics.median(m for p in organic if (m := measures(p)[name]) is not None)
    views = sum(p["n"] for p in organic)
    base["shares"] = 1000 * sum(int(p["shares"]) for p in organic) / views
    print(f"\n{'':10}  views   3s   8s  end  shares/1000")
    middle = statistics.median(p["n"] for p in organic)
    print(f"{'normal':10} {middle:6.0f} " + " ".join(f"{show(base[k]):>4}" for k in ("3s", "8s", "end", "shares")))
    print(f"{'target':10} {'':6} " + " ".join(f"{TARGETS[k]:>4}" for k in ("3s", "8s", "end", "shares")))
    print()
    for p in organic[-last:]:
        m = measures(p)
        hit = [k for k in TARGETS if m[k] is not None and m[k] >= TARGETS[k]]
        print(
            f"{p['posted_at'][:10]} {p['n']:6} " + " ".join(f"{show(m[k]):>4}" for k in ("3s", "8s", "end", "shares"))
            + f"  {p['title'][:48]:48}  {'hit: ' + ', '.join(hit) if hit else ''}")
    print("\nOn about 220 views, 2 posts need to be 9 points or more apart at 3 seconds to mean anything.")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--last", type=int, default=12)
    parser.add_argument("--compare", nargs=2, metavar="ID")
    args = parser.parse_args()
    posts = read()
    if args.compare:
        compare(posts, args.compare)
    else:
        buffer_report(args.last)
        report(posts, args.last)


if __name__ == "__main__":
    main()
