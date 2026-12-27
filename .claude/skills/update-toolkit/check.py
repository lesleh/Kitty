#!/usr/bin/env python3
"""Checks the toolkit against its index and the videos' code. Exits with 1 if a reference, a grab or the index is wrong.

  check.py         report entries and index lines that do not match, videos with no mention, references that have
                   drifted, and missing or unused grabs
  check.py --fix   also correct the line numbers of names defined exactly once in their file
"""

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
VIDEO = ROOT / "tools/video"
INDEX = ROOT / ".claude/skills/tiktok-videos/toolkit.md"
# The entries, a file for each topic, beside their grabs.
ENTRIES = INDEX.parent / "toolkit"
# A ranking of entries in the other files, not entries of its own.
NOT_ENTRIES = {"sharing.md"}

# An index line: - **Name** (call): what it is good for. `file.md`
INDEX_LINE = re.compile(r"- \*\*(.+?)\*\* \((?:call|borrow|copy)\): .+ `([\w-]+\.md)`")

# `file.swift:12` `name`, or `:12` `name` for another place in the file named last.
REFERENCE = re.compile(r"`(?P<file>[\w./-]+\.(?:swift|py|sh))?(?::(?P<line>\d+))?`(?: `(?P<name>[^`]+)`)?")


def definitions(lines, name):
    """The line numbers that define a name, such as `drawRewind(age:ctx:)`, `PixelsGrid.scale` or `EYE_SAD`."""
    word = re.escape(re.split(r"[(\s]", name)[0].split(".")[-1])
    pattern = re.compile(rf"\b(?:func|struct|class|enum|let|var|case|def)\s+{word}\b|^{word}\s*(?:=|\(\))")
    return [i for i, line in enumerate(lines, 1) if pattern.search(line)]


def check_index(pages):
    """What is wrong between the index and the entries: each entry has one line, which names its file."""
    problems, listed = [], []
    for number, row in enumerate(INDEX.read_text().split("\n"), 1):
        if not row.startswith("- **") or re.match(r"- \*\*(call|borrow|copy)\*\*: ", row):
            continue
        match = INDEX_LINE.fullmatch(row)
        if match:
            listed.append(match.groups())
        else:
            problems.append(f"toolkit.md:{number}: not in the form of an index line")
    entries = [
        (name, page.name)
        for page, text in pages.items()
        if page.name not in NOT_ENTRIES
        for name in re.findall(r"^## (.+)$", text, re.M)
    ]
    problems += [f"no index line for '{name}' in {page}" for name, page in entries if (name, page) not in listed]
    problems += [f"no entry '{name}' in {page}" for name, page in listed if (name, page) not in entries]
    problems += [f"'{name}' in {page} is listed twice" for name, page in {x for x in listed if listed.count(x) > 1}]
    return problems


def main():
    fix = "--fix" in sys.argv[1:]
    pages = {page: page.read_text() for page in sorted(ENTRIES.glob("*.md"))}
    text = "\n".join(pages.values())
    sources = {}
    broken, moved = [], []

    unnamed = []
    for path in sorted(VIDEO.glob("20*.swift")):
        video = re.sub(r"^\d+-\d+-\d+-", "", path.stem)
        # A mention is its file, or its name where entries name videos: the uses, or a sound's last column. Many names
        # are ordinary words, such as knock and date, so the rest of the text does not count.
        uses = rf"^- (?:Used in|Status):.*\b{video}\b|^\|.*\|[^|]*\b{video}\b[^|]*\|$"
        if path.stem not in text and not re.search(uses, text, re.M | re.I):
            unnamed.append(video)

    def check_row(row, where):
        """The row, with its line numbers corrected if `fix`. Adds what is wrong to `broken` and `moved`."""
        current = None

        def check(match):
            nonlocal current
            whole, file, line, name = match[0], match["file"], match["line"], match["name"]
            if file:
                current = file
                if file not in sources:
                    found = [p for p in (VIDEO / file, ROOT / file) if p.is_file()]
                    sources[file] = found[0].read_text().split("\n") if found else None
                if sources[file] is None and line:
                    broken.append(f"{where}: no file {file}")
            lines = sources.get(current)
            if not line or lines is None:
                return whole
            if int(line) > len(lines):
                broken.append(f"{where}: {current} has no line {line}")
            if not name:
                return whole
            places = definitions(lines, name)
            if not places or int(line) in places:
                return whole
            moved.append(f"{where}: {current}:{line} {name} is at {', '.join(map(str, places))}")
            if fix and len(places) == 1:
                return whole.replace(f":{line}`", f":{places[0]}`", 1)
            return whole

        return REFERENCE.sub(check, row)

    for page, content in pages.items():
        rows = [check_row(row, f"{page.name}:{i}") for i, row in enumerate(content.split("\n"), 1)]
        if fix:
            page.write_text("\n".join(rows))

    used = set(re.findall(r"!\[.*?\]\(([^)]+)\)", text))
    kept = {p.name for p in ENTRIES.glob("*.jpg")}
    index = check_index(pages)
    reports = [
        ("Index problems", index),
        ("Videos the toolkit never names", unnamed),
        ("Broken references", broken),
        ("Names that have moved" + (" (fixed where there is one place)" if fix else ""), moved),
        ("Missing grabs", sorted(used - kept)),
        ("Unused grabs", sorted(kept - used)),
    ]
    for title, items in reports:
        print(f"{title}: {len(items) or 'none'}")
        for item in items:
            print(f"  {item}")
    return 1 if index or broken or used - kept or (moved and not fix) else 0


if __name__ == "__main__":
    sys.exit(main())
