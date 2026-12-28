#!/usr/bin/env python3
"""Draws Benjie's new faces: the glossy-eyed style, its moods, the in-betweens and the goofy animations.

    python3 tools/video/faces/faces.py <out-dir>             every face as a 32-pixel sprite
    python3 tools/video/faces/faces.py <out-dir> --videos    and every animation as a looping 1080 by 1920 video

FACES holds every drawing by name. ANIMATIONS lists each animation as (face, seconds) steps, and each one's last
step leads back into its first. The app does not use these yet, so they stay out of its asset catalog. The videos
need ffmpeg.
"""
import subprocess
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "art"))

from cat import sitting  # noqa: E402
from cat.palette import COLOURS  # noqa: E402
from pixels import grid, png_bytes, stamp, to_rgba  # noqa: E402

PALETTE = dict(COLOURS) | {
    "1": (196, 232, 140, 255),  # light at the bottom of the iris
    "4": (244, 150, 120, 255),  # blush
    "5": (176, 100, 84, 255),  # soft mouth line
    "~": (170, 215, 255, 255),  # tear
}
BACKGROUND = (142, 202, 214)
FPS = 60

# Ears between upright and pinned back, and pricked up.
EARS_HALF = [(7.1, 10.1), (5.6, 2.8), (13.2, 6.8)]
EARS_PERKED = [(7.4, 10), (8.0, 0.4), (13.8, 6.2)]
# The tail half puffed up, and puffed like a bottle brush.
TAILS = {
    "half": ([(21, 28.4), (25.7, 28.6), (28, 25.6), (28.4, 21), (27.4, 17.6)], [1.8, 2.0, 2.4, 2.5, 1.8]),
    "puff": ([(21, 28.4), (25.4, 28.4), (27.4, 25), (27.6, 20), (27.2, 15.5)], [1.8, 2.2, 3.0, 3.3, 2.2]),
}


def mirrored(rows):
    return [row[::-1] for row in rows]


# Eyes. The glints stay on the left of both eyes, so most pairs are the same drawing twice and not mirrored.
OPEN = grid("""
.XXXX.
XWWkkX
XWkkkX
XkkkWX
.G11G.
""")
HALF_SHUT = grid("""
......
nnnnnn
XXXXXX
XkkkWX
.G11G.
""")
SHUT = grid("""
......
XXXXXX
.S..S.
""")
HAPPY = grid("""
.XXXX.
X....X
""")
BIG = grid("""
.XXXX.
XWWkkX
XWWkkX
XkkkkX
XkkkWX
.G11G.
""")
TALL = grid("""
.XXXX.
XWWkkX
XWkkkX
XkkkkX
XkkkkX
XkkkWX
.G11G.
""")
SLIT_LEFT = grid("""
.XXXX.
XWGkGX
XGGkGX
XGGkGX
X1GkGX
.XXXX.
""")
SLIT_RIGHT = grid("""
.XXXX.
XWkGGX
XGkGGX
XGkGGX
XGkG1X
.XXXX.
""")
SMALL = grid("""
.XXX.
XWkkX
XkkkX
.G1G.
""")
SLY = grid("""
nnnnnn
XXXXXX
XkkWkX
.G11G.
""")
CROSS_LEFT = grid("""
.XXXX.
XGWkkX
XGkkkX
XGkkkX
.G11G.
""")
CROSS_RIGHT = grid("""
.XXXX.
XWkkGX
XkkkGX
XkkkGX
.G11G.
""")
CROSS_SMALL = grid("""
.XXX.
XWkGX
XkkGX
.G1G.
""")
ANGRY_LEFT = grid("""
XX....
XXXX..
XWkkXX
XkkkkX
.G11G.
""")
ANGRY_RIGHT = grid("""
....XX
..XXXX
XXWkkX
XkkkkX
.G11G.
""")
SAD_LEFT = grid("""
....XX
..XXXX
XXWkkX
XWkkkX
XkkkWX
.~~~~.
""")
SAD_RIGHT = grid("""
XX....
XXXX..
XWkkXX
XWkkkX
XkkkWX
.~~~~.
""")
SQUEEZED = grid("""
XX....
..XXX.
....XX
..XXX.
XX....
""")

# Flat lids, with the pupils over to the right. Mirrored, he looks left.
SIDEWAYS = grid("""
XXXXXX
XGkWkX
XGkkkX
XGkkkX
.1GGG.
""")
CROSS_FROWN_LEFT = grid("""
XXXX..
XWWkXX
XWkkkX
XkkkWX
.G11G.
""")
CROSS_FROWN_RIGHT = grid("""
..XXXX
XXWWkX
XWkkkX
XkkkWX
.G11G.
""")

# Mouths, each with the nose.
SMILE = grid("""
...PP...
.5....5.
..5555..
""")
SMALL_MOUTH = grid("""
...PP...
..5..5..
...55...
""")
LAUGH = grid("""
...PP...
.mmmmmm.
..mPPm..
...mm...
""")
SMIRK = grid("""
...PP..5
......5.
..5555..
""")
FROWN = grid("""
...PP...
..5555..
.5....5.
""")
DASH = grid("""
...PP...
........
...55...
""")
POUT = grid("""
...PP...
...55...
..5..5..
""")
OH = grid("""
...PP...
...mm...
...mm...
""")
WOBBLE = grid("""
...PP...
..5..5..
.5.55.5.
""")
TONGUE_1 = grid("""
...PP...
.5....5.
..5555..
....Pp..
""")
TONGUE_2 = grid("""
...PP...
.5....5.
..5555..
....Pp..
....Pp..
""")
TONGUE_3 = grid("""
...PP...
.5....5.
..5555..
....Pp..
....Pp..
....Pp..
""")
TONGUE_SWUNG = grid("""
...PP...
.5....5.
..5555..
....Pp..
....Pp..
...Pp...
""")
LICK_LOW = grid("""
...PP...
..PPp...
.5PPp.5.
..5555..
""")
LICK_HIGH = grid("""
..PPp...
..PPp...
.5PPp.5.
..5555..
""")
ABOUT_TO_SNEEZE = grid("""
...PP...
...mm...
..mmmm..
""")
SNEEZE = grid("""
...PP...
.mmmmmm.
.mPPPPm.
..mmmm..
""")


def face(left=(OPEN, 10), right=None, mouth=SMILE, ears=None, right_x=18, **pose):
    """The sitting cat with a new face. An eye is (drawing, its top row); right is the same as left if left out.

    ears is "half" or "perked". pose takes what sitting.body does: lean, drop, tail, ears_back and ear_flick.
    """
    right = right or left
    if ears:
        pose["ears_back"] = True
    shape = {"half": EARS_HALF, "perked": EARS_PERKED}.get(ears, sitting.EARS_BACK)
    usual_ears, usual_tails = sitting.EARS_BACK, sitting.TAIL_PATHS
    sitting.EARS_BACK, sitting.TAIL_PATHS = shape, usual_tails | TAILS
    try:
        c, g, drawn_ears = sitting.body(pose.get("tail", "rest"), pose)
        g = sitting.finish(c, g, drawn_ears, pose, None)
    finally:
        sitting.EARS_BACK, sitting.TAIL_PATHS = usual_ears, usual_tails

    dx, dy = pose.get("lean", 0), pose.get("drop", 0)
    # a clean muzzle, then plainer forehead stripes than the app's
    for y in range(15 + dy, 19 + dy):
        for x in range(12 + dx, 20 + dx):
            if g[y][x] not in "XS":
                g[y][x] = "C"
    for x, y in ((15, 6), (16, 6), (13, 7), (18, 7), (15, 8), (16, 8)):
        g[y + dy][x + dx] = "o"
    for x, y in ((15, 6), (16, 6), (15, 7), (16, 7), (12, 6), (12, 7), (19, 6), (19, 7)):
        if g[y + dy][x + dx] not in "XSP":
            g[y + dy][x + dx] = "n"
    stamp(g, left[0], 8 + dx, left[1] + dy)
    stamp(g, right[0], right_x + dx, right[1] + dy)
    stamp(g, mouth, 12 + dx, 15 + dy)
    return g


def puffed(g):
    """Puffs out and blushes the cheeks of a face that sits straight, with no lean or drop."""
    for y in (15, 16):
        for side in (-1, 1):
            x = 16
            while g[y][x] != "X":
                x += side
            g[y][x], g[y][x + side] = "o", "X"
    for x in (8, 9, 22, 23):
        g[15][x] = "4"
    return g


half, shut, tall, big = (HALF_SHUT, 10), (SHUT, 12), (TALL, 8), (BIG, 9)
crossed = dict(left=(CROSS_LEFT, 10), right=(CROSS_RIGHT, 10))
# Head tipped to one side with an ear flopped: the brain cell look.
dazed = dict(left=(OPEN, 9), right=(SMALL, 11), right_x=19, ear_flick=True)
# The same tilt with crossed eyes, the version the user chose on 28 December 2026.
tilted = dict(left=(CROSS_LEFT, 9), right=(CROSS_RIGHT, 11), ear_flick=True, lean=-1)
tilted_small = dict(left=(CROSS_LEFT, 9), right=(CROSS_SMALL, 11), right_x=19, ear_flick=True, lean=-1)
wanting = dict(left=big, mouth=SMALL_MOUTH, ears="perked", drop=2)

FACES = {
    # the moods
    "normal": face(),
    "happy": face((HAPPY, 12), mouth=LAUGH),
    "want-still": face(big, mouth=SMALL_MOUTH),
    "brain-cell": face(**dazed, mouth=TONGUE_2, lean=-1),
    "sly": face((SLY, 10), mouth=SMIRK),
    "startled": face(tall, mouth=OH, ears_back=True, drop=-2, tail="puff"),
    # 2 other scared faces: narrow pupils, and leaning away with a wobbly mouth
    "startled-slits": face((SLIT_LEFT, 9), (SLIT_RIGHT, 9), OH, ears_back=True, drop=-2, tail="puff"),
    "worried": face(tall, mouth=WOBBLE, ears_back=True, drop=-2, lean=-2, tail="puff"),
    "offended": face((ANGRY_LEFT, 10), (ANGRY_RIGHT, 10), FROWN, ears_back=True),
    "heartbroken": face((SAD_LEFT, 9), (SAD_RIGHT, 9), FROWN, ears_back=True, drop=1, tail="down"),
    # a little annoyed, at the cursor or the other cat, to the right or left of him on screen
    "miffed-right": puffed(face((SIDEWAYS, 10), mouth=DASH, ears="half")),
    "miffed-left": puffed(face((mirrored(SIDEWAYS), 10), mouth=DASH, ears="half")),
    "angry": puffed(face((CROSS_FROWN_LEFT, 10), (CROSS_FROWN_RIGHT, 10), POUT, ears="half")),
    # blinking
    "blink-half": face(half),
    "blink": face(shut),
    "blink-tongue": face(shut, mouth=TONGUE_1),
    "blink-tongue-flop": face(shut, mouth=TONGUE_1, ear_flick=True),
    "blink-tongue-long": face(shut, mouth=TONGUE_2),
    "left-half": face(half, (OPEN, 10)),
    "left-shut": face(shut, (OPEN, 10)),
    "right-half": face((OPEN, 10), half),
    "right-shut": face((OPEN, 10), shut),
    "left-half-right-shut": face(half, shut),
    "left-shut-right-half": face(shut, half),
    "tongue-short": face(mouth=TONGUE_1),
    "tongue": face(mouth=TONGUE_2),
    # into and through want
    "want-in": face(mouth=SMALL_MOUTH, ears="perked", drop=1),
    "want": face(**wanting),
    "want-left": face(**wanting, lean=-1, tail="up"),
    "want-right": face(**wanting, lean=1, tail="down"),
    # into and out of startled
    "startled-squash": face(shut, mouth=SMALL_MOUTH, ears="half", drop=3),
    "startled-stretch": face(tall, mouth=OH, ears_back=True, drop=-3, tail="half"),
    "startled-land": face(tall, mouth=OH, ears_back=True, drop=1, tail="puff"),
    "startled-out": face(mouth=SMALL_MOUTH, ears="half", drop=-1, tail="half"),
    # the brain cell logging off
    "ear-flop": face(ear_flick=True),
    "ear-flop-half": face((OPEN, 10), half, ear_flick=True),
    "dazed": face(**dazed, lean=-1),
    "dazed-tongue-short": face(**dazed, mouth=TONGUE_1, lean=-1),
    "dazed-tongue-long": face(**dazed, mouth=TONGUE_3, lean=-1),
    "dazed-tongue-swung": face(**dazed, mouth=TONGUE_SWUNG, lean=-1),
    "dazed-middle": face(**dazed, mouth=TONGUE_2),
    "dazed-right": face(**dazed, mouth=TONGUE_2, lean=1),
    # something on his nose
    "crossed": face(**crossed),
    "crossed-flop": face(**crossed, ear_flick=True),
    "crossed-lick-low": face(**crossed, mouth=LICK_LOW),
    "crossed-lick-high": face(**crossed, mouth=LICK_HIGH, drop=-1),
    "crossed-tongue": face(**crossed, mouth=TONGUE_2),
    "shake-left": face(shut, mouth=TONGUE_2, lean=-2),
    "shake-right": face(shut, mouth=TONGUE_2, lean=2),
    "shake-right-end": face(shut, mouth=TONGUE_1, lean=2),
    # the sneeze
    "sneeze-start": face(half, mouth=SMALL_MOUTH),
    "sneeze-ah": face(half, mouth=ABOUT_TO_SNEEZE, drop=-1),
    "sneeze-aah": face(shut, mouth=ABOUT_TO_SNEEZE, ears="half", drop=-2),
    "sneeze-aaah": face(shut, mouth=ABOUT_TO_SNEEZE, ears="half", drop=-3),
    "sneeze-choo": face((SQUEEZED, 10), (mirrored(SQUEEZED), 10), SNEEZE, ears_back=True, drop=3, tail="puff"),
    "sneeze-after": face(shut, mouth=TONGUE_1, ears="half", drop=2, tail="half"),
    # the blep: tilted and cross-eyed
    "tilted": face(**tilted),
    "tilted-lick-low": face(**tilted, mouth=LICK_LOW),
    "tilted-lick-high": face(**tilted, mouth=LICK_HIGH),
    "tilted-tongue": face(**tilted, mouth=TONGUE_2),
    "tilted-tongue-long": face(**tilted, mouth=TONGUE_3),
    "tilted-tongue-swung": face(**tilted, mouth=TONGUE_SWUNG),
    # the version with one smaller eye, not chosen
    "tilted-small": face(**tilted_small),
    "tilted-small-lick-high": face(**tilted_small, mouth=LICK_HIGH),
    "tilted-small-tongue": face(**tilted_small, mouth=TONGUE_2),
}

BLINK = [("blink-half", .05), ("blink", .08), ("blink-half", .05)]
TILTED_LICK = [("tilted-lick-low", .1), ("tilted-lick-high", .3), ("tilted-lick-low", .1)]
ANIMATIONS = {
    # The user liked the movement of this one best. He starts tilted, so the first lick lands at once.
    "blep": [("tilted", .15), *TILTED_LICK, ("tilted", .2), *TILTED_LICK, ("tilted-tongue", .45),
             ("tilted-tongue-swung", .15), ("tilted-tongue-long", .3), ("blink-tongue-flop", .08),
             ("blink-half", .06), ("normal", .83), ("blink", .08), ("crossed", .35), ("crossed-flop", .1),
             ("tilted", .25)],
    "brain-cell-logging-off": [
        ("normal", .9), ("ear-flop", .35), ("ear-flop-half", .08), ("dazed", .25), ("dazed-tongue-short", .08),
        ("brain-cell", .3), ("dazed-tongue-long", .3), ("dazed-tongue-swung", .18), ("dazed-tongue-long", .18),
        ("dazed-tongue-swung", .18), ("dazed-tongue-long", .4), ("blink-tongue", .08), ("blink-half", .06),
        ("normal", .66)],
    "forgot-how-to-blink": [
        ("normal", .8), ("left-half", .07), ("left-shut", .2), ("left-half", .07), ("normal", .12),
        ("right-half", .07), ("right-shut", .2), ("right-half", .07), ("normal", .4),
        ("left-half-right-shut", .1), ("left-shut-right-half", .1), ("left-half-right-shut", .1),
        ("left-shut-right-half", .1), ("blink", .15), ("tongue-short", .1), ("tongue", 1.0),
        ("blink-tongue", .1), ("normal", .25)],
    "something-on-his-nose": [
        ("normal", .7), ("blink", .08), ("crossed", .6), ("crossed-lick-low", .1), ("crossed-lick-high", .22),
        ("crossed-lick-low", .1), ("crossed", .25), ("crossed-lick-low", .1), ("crossed-lick-high", .22),
        ("crossed-lick-low", .1), ("crossed-tongue", .6), ("shake-left", .07), ("shake-right", .07),
        ("shake-left", .07), ("shake-right-end", .07), ("blink", .08), ("normal", .57)],
    "sneeze": [
        ("normal", .6), ("sneeze-start", .2), ("sneeze-ah", .25), ("sneeze-aah", .2), ("sneeze-ah", .15),
        ("sneeze-aaah", .35), ("sneeze-choo", .3), ("sneeze-after", .12), ("dazed-middle", .35),
        ("brain-cell", .25), ("dazed-right", .25), ("dazed-middle", .3), ("blink-tongue", .1), ("normal", .58)],
    # He also hops during startled-stretch and shivers once he lands: see HOP and SHIVER.
    "want-then-startled": [
        ("normal", .9), *BLINK, ("normal", .42), ("want-in", .08), ("want", .52),
        *[("want-left", .08), ("want", .05), ("want-right", .08), ("want", .05)] * 3,
        ("startled-squash", .1), ("startled-stretch", .25), ("startled-land", .07), ("startled", 1.1),
        ("startled-out", .12), *BLINK, ("normal", .9)],
}


# The scare: how high he hops while a face shows, and how far he shivers for the first moments of another,
# in screen pixels and seconds.
HOP = ("startled-stretch", 150)
SHIVER = ("startled", 6, 0.3)


def pixels(name):
    return to_rgba(FACES[name], PALETTE)


def at(animation, t):
    """The name of the face an animation shows t seconds in."""
    for name, length in animation:
        if t < length:
            return name
        t -= length
    return animation[-1][0]


def frames(animation, fps=FPS):
    length = sum(seconds for _, seconds in animation)
    return [at(animation, i / fps + 1e-4) for i in range(round(length * fps))]


def starts(animation, wanted):
    """When a face first shows in an animation, and for how long, or None."""
    t = 0
    for name, length in animation:
        if name == wanted:
            return t, length
        t += length
    return None


def moves(animation):
    """The x and y of the cat in the video, as ffmpeg expressions, with the hop and the shiver."""
    x, y = "36", "384"
    if hop := starts(animation, HOP[0]):
        u = f"((t-{hop[0]:.4f})/{hop[1]})"
        y += f"-if(between({u},0,1),{HOP[1]}*4*{u}*(1-{u}),0)"
    if shiver := starts(animation, SHIVER[0]):
        x += f"+if(between(t,{shiver[0]:.4f},{shiver[0] + SHIVER[2]:.4f}),{SHIVER[1]}*sin(t*110),0)"
    return x, y


def render(name, out):
    """Writes one animation as a video. The cat is 28 screen pixels to a sprite pixel, clear of TikTok's buttons."""
    colour = "0x%02X%02X%02X" % BACKGROUND
    x, y = moves(ANIMATIONS[name])
    with tempfile.TemporaryDirectory() as folder:
        shown = frames(ANIMATIONS[name])
        for i, face_name in enumerate(shown):
            (Path(folder) / f"{i:04d}.png").write_bytes(png_bytes(pixels(face_name)))
        subprocess.run([
            "ffmpeg", "-v", "error", "-y",
            "-f", "lavfi", "-i", f"color={colour}:s=1080x1920:r={FPS}:d={len(shown) / FPS}",
            "-framerate", str(FPS), "-i", f"{folder}/%04d.png",
            "-filter_complex", f"[1]scale=896:896:flags=neighbor[c];[0][c]overlay=x='{x}':y='{y}',format=yuv420p",
            "-frames:v", str(len(shown)), "-c:v", "libx264", "-crf", "14", "-movflags", "+faststart",
            str(out / f"{name}.mp4")], check=True)


def main():
    if len(sys.argv) < 2 or sys.argv[1].startswith("-"):
        sys.exit(__doc__)
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    for name in FACES:
        (out / f"benjie-{name}.png").write_bytes(png_bytes(pixels(name)))
    if "--videos" in sys.argv[2:]:
        for name in ANIMATIONS:
            render(name, out)


if __name__ == "__main__":
    main()
