#!/usr/bin/env python3
"""Draws the sprites for the date video: ginger in a suit, a Siamese for the dating profile, a fish that flops, a phone
and heart eyes.

    python3 tools/video/stages/date.py <out-dir> [preview.png]

Writes to out-dir:
    cat-ginger-suit-sit-<n>.png     the sit frames in a black suit, white shirt and red bow tie: 0 resting, 1 tail up,
                                    2 an ear flick. No eyes, so the video draws them as on the plain frames
    cat-ginger-suit-crouch-<n>.png  the pounce crouch in the suit, eyes wide and looking right, at the fish
    cat-ginger-suit-leap-0.png      the leap in the suit
    date-siamese.png                a seal point Siamese, sitting, with blue eyes drawn in
    date-fish-<n>.png               a fish: 0 flat, 1 and 2 bent either way as it flops
    date-phone.png                  a phone standing on its end
    cat-eyes-hearts.png             heart eyes, the same size as the app's other eyes
They are only for the video, so they stay out of the app's asset catalog. With a second path, it also writes every
sprite side by side, scaled up, for checking by eye.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "art"))

import shapes  # noqa: E402
from cat import sitting, walking  # noqa: E402
from cat.palette import COLOURS  # noqa: E402
from pixels import png_bytes, sheet, to_rgba  # noqa: E402

DATE = {
    # The suit.
    "1": (52, 52, 66, 255),  # jacket
    "2": (78, 78, 98, 255),  # jacket highlight
    "3": (34, 34, 46, 255),  # jacket shadow
    "4": (246, 246, 250, 255),  # shirt
    "5": (204, 208, 222, 255),  # shirt shadow
    # The Siamese: cream fur with seal-brown points and blue eyes.
    "6": (250, 240, 220, 255),  # cream highlight
    "7": (236, 220, 190, 255),  # cream
    "8": (208, 186, 152, 255),  # cream shadow
    "9": (138, 100, 76, 255),  # point highlight
    "0": (98, 68, 54, 255),  # point
    "!": (68, 46, 40, 255),  # point shadow
    "@": (120, 176, 238, 255),  # blue iris
    "#": (64, 112, 196, 255),  # blue iris shadow
    # The fish.
    "$": (122, 162, 192, 255),  # scales
    "%": (84, 120, 156, 255),  # scales shadow and fins
    "&": (214, 228, 236, 255),  # belly
    # The phone's screen.
    "+": (86, 132, 230, 255),
    "=": (150, 186, 248, 255),
}


class Capture(shapes.Canvas):
    """A canvas that keeps hold of itself, so the parts of the last pose drawn can be read after it is finished."""

    last = None

    def __init__(self, w, h):
        super().__init__(w, h)
        Capture.last = self


sitting.Canvas = Capture
walking.Canvas = Capture


def with_parts(draw):
    """A pose and the body part of each of its pixels."""
    g = draw()
    return g, Capture.last.part


# MARK: - The suit

FUR = set("hHoOnMTS")
SUIT = {"h": "2", "H": "2", "o": "1", "O": "1", "n": "3", "M": "3", "T": "3", "S": "3"}
SHIRT = {"C": "4", "c": "5"}
SUIT_PARTS = {"body", "legL", "legR", "swatleg", "nearfront", "farfront", "nearback", "farback"}

# A bow tie, with its outline.
BOW_TIE = ["RR.RR", "RRXRR", "Rr.rR"]


def paws(parts):
    """The bottom 3 rows of each leg, which stay as the cat's own paws."""
    bottom = {}
    for y, row in enumerate(parts):
        for part in row:
            if part in SUIT_PARTS - {"body"}:
                bottom[part] = y
    return {part: range(y - 2, y + 1) for part, y in bottom.items()}


def suited(g, parts, shirt, bow_at):
    """Repaints the body and legs as a jacket. `shirt(x, y)` says where the shirt shows between the lapels."""
    g = [row[:] for row in g]
    feet = paws(parts)
    for y, row in enumerate(g):
        for x, ch in enumerate(row):
            part = parts[y][x]
            if part not in SUIT_PARTS or y in feet.get(part, ()):
                continue
            if shirt(x, y) and ch in FUR | set("Cc"):
                g[y][x] = "4" if ch in "hHoOC" else "5"
            elif ch in FUR:
                g[y][x] = SUIT[ch]
            elif ch in "Cc":
                g[y][x] = "1" if ch == "C" else "3"
    bx, by = bow_at
    for dy, line in enumerate(BOW_TIE):
        for dx, ch in enumerate(line):
            if ch != "." and g[by + dy][bx + dx] != ".":
                g[by + dy][bx + dx] = ch
    return g


def front_shirt(lean=0, drop=0):
    """The shirt between the lapels of a cat facing the viewer: wide under the chin, narrowing to a point."""
    return lambda x, y: y >= 20 + drop and abs(x + 0.5 - 16 - lean / 2) <= 3.2 - (y - 20 - drop) * 0.5


# The crouch's eyes: wide pupils, looking right.
EYE_HUNTING_RIGHT = [".XXX.", "XWgkX", "XGkkX", "XGkkX", "XGgkX", ".XXX."]


def suit_sprites():
    drawn = {}
    for i, (tail, flick) in enumerate((("rest", False), ("up", False), ("rest", True))):
        g, parts = with_parts(lambda tail=tail, flick=flick: sitting.sitting(
            tail=tail, eyes=False, coat="ginger", ear_flick=flick))
        drawn[f"cat-ginger-suit-sit-{i}"] = suited(g, parts, front_shirt(), (14, 20))
    for i, lean in enumerate((-1, 1)):
        pose = dict(lean=lean, drop=1, ears_back=True)

        def crouch(pose=pose):
            c, g, ears = sitting.body("rest", pose, "ginger")
            return sitting.finish(c, g, ears, pose, [EYE_HUNTING_RIGHT] * 2, "ginger")

        g, parts = with_parts(crouch)
        drawn[f"cat-ginger-suit-crouch-{i}"] = suited(g, parts, front_shirt(lean, 1), (14 + lean // 2, 21))
    g, parts = with_parts(lambda: walking.side(walking.LEAP, "ginger"))
    drawn["cat-ginger-suit-leap-0"] = suited(
        g, parts, lambda x, y: x >= 19 and y >= 17 and y - 17 >= (21 - x) * 0.8, (19, 16))
    return drawn


# MARK: - The Siamese

POINT = {"H": "9", "O": "0", "M": "!", "T": "!", "S": "!", "C": "9", "c": "0", "P": "0", "p": "!"}
CREAM = {"H": "6", "O": "7", "M": "8", "T": "7", "S": "8", "C": "6", "c": "7"}


def siamese():
    """A seal point: cream all over, with dark ears, a dark mask round the muzzle and eyes, dark legs and a dark tail."""
    g, parts = with_parts(lambda: sitting.sitting(eyes=True, coat="ginger-plain"))
    for y, row in enumerate(g):
        for x, ch in enumerate(row):
            part = parts[y][x]
            mask = part == "head" and ((x + 0.5 - 16) / 5.0) ** 2 + ((y + 0.5 - 15.6) / 4.3) ** 2 <= 1
            ears = part == "head" and y <= 6
            point = mask or ears or part in ("tail", "legL", "legR") or (
                part == "body" and y >= 28 and abs(x + 0.5 - 16) > 3.5)
            if ch == "G":
                g[y][x] = "@"
            elif ch == "g":
                g[y][x] = "#"
            elif ears and ch == "P":
                g[y][x] = "p"
            elif point:
                g[y][x] = POINT.get(ch, ch)
            else:
                g[y][x] = CREAM.get(ch, ch)
    return g


# MARK: - The fish

# A fish facing left, 18 by 9, with its tail on the right.
FISH = [
    "....XXXXX.........",
    "..XX%%%%%XX.....XX",
    ".X$$$$$$$$$X...X%X",
    "X$Wk$$$$$$$$XXX%%X",
    "X$kk$$$$$$$$$$$%%X",
    "Xm&&&&&&&$$$XXX%%X",
    ".X&&&&&&&&&X...X%X",
    "..XX&&&&&XX.....XX",
    "....XXXXX.........",
]


def bent(rows, k):
    """The fish bent into a curve, each column moved up or down by how far it is from the middle."""
    w = len(rows[0])
    pad = 2
    out = [["."] * w for _ in range(len(rows) + pad * 2)]
    for x in range(w):
        shift = round(k * ((x - w / 2 + 0.5) / (w / 2)) ** 2 * pad)
        for y, row in enumerate(rows):
            if row[x] != ".":
                out[y + pad - shift][x] = row[x]
    return out


def fish_sprites():
    return {f"date-fish-{i}": bent(FISH, k) for i, k in enumerate((0, 1, -1))}


# MARK: - Props

PHONE = [
    ".XXXXXXXXX.",
    "XkkkkkkkkkX",
    "Xk+++++++kX",
    "Xk+=+++++kX",
    "Xk+++++++kX",
    "Xk+++++++kX",
    "Xk+++++++kX",
    "Xk+++++++kX",
    "Xk+++++++kX",
    "Xk+++++++kX",
    "Xk+++++++kX",
    "Xk+++++++kX",
    "Xk+++++++kX",
    "XkkkkWkkkkX",
    ".XXXXXXXXX.",
]

# Cartoon hearts in place of the eyes, with a glint, the same size as the app's other eyes.
EYE_HEARTS = ["RR.RR", "RWRRR", "RRRRr", ".RRr.", "..r..", "....."]


def sprites():
    return {
        **suit_sprites(),
        "date-siamese": siamese(),
        **fish_sprites(),
        "date-phone": PHONE,
        "cat-eyes-hearts": EYE_HEARTS,
    }


def main():
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    palette = {**COLOURS, **DATE}
    drawn = {name: to_rgba([list(row) for row in g], palette) for name, g in sprites().items()}
    for name, pixels in drawn.items():
        (out / f"{name}.png").write_bytes(png_bytes(pixels))
    if len(sys.argv) > 2:
        Path(sys.argv[2]).write_bytes(png_bytes(sheet(list(drawn.values()), scale=12, gap=4)))


if __name__ == "__main__":
    main()
