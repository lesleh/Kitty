#!/usr/bin/env python3
"""Builds the cat's art: writes Kitty/CatArt.swift and the README image docs/kitty.png.

The scripts in this folder are the source of the art. Change them, then run:

    python3 tools/art/build.py

With --check it writes nothing and exits with status 1 if either file is out of date.
"""
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import effects  # noqa: E402
from cat import sitting, sleeping, walking  # noqa: E402
import coat as coats  # noqa: E402
from coat import COATS  # noqa: E402
from pixels import ROOT, blank, sheet, stamp, write_png  # noqa: E402

SWIFT = ROOT / "Kitty" / "Pets" / "Cat" / "CatArt.swift"
IMAGE = ROOT / "docs" / "kitty.png"
# Rows above the cat in the app window, for the heart and the Zs. Matches PetView.effectsRows.
EFFECTS_ROWS = 10


def literal(name, g, doc):
    rows = "\n".join("        " + "".join(r) for r in g)
    return f'    /// {doc}\n    static let {name} = Sprite(\n        """\n{rows}\n        """)\n'


def coat_frames(coat):
    """Every frame for one coat, as (name, grid, doc), names without the coat prefix."""
    frames = []
    for tail, name, doc in (("rest", "SittingTailRest", "Sitting, facing you, without eyes: those are drawn on top."),
                            ("up", "SittingTailUp", "The same, with the tail lifted."),
                            ("down", "SittingTailDown", "The same, with the tail flopped flat.")):
        frames.append((name, sitting.sitting(tail=tail, eyes=False, coat=coat), doc))
    frames.append(("SittingEarFlick", sitting.sitting(eyes=False, coat=coat, ear_flick=True),
                   "Sitting, tail at rest, one ear flicked."))
    groom_docs = ["licking the paw, tongue out", "licking the paw", "wiping the cheek", "wiping over the ear"]
    for i, what in enumerate(groom_docs):
        frames.append((f"Groom{i + 1}", sitting.groom(i, coat), f"Grooming: {what}."))
    for i, which in enumerate(["left", "right"]):
        frames.append((f"Knead{i + 1}", sitting.knead(i, coat), f"Kneading, {which} front paw lifted. The app draws the eyes."))
    for i, which in enumerate(["left", "right"]):
        frames.append((f"Crouch{i + 1}", sitting.crouch(i, coat), f"Crouched to pounce, shifted to the {which}."))
    frames.append(("Stretch", walking.side(walking.STRETCH, coat), "Stretching after a nap, facing right."))
    frames.append(("Leap", walking.side(walking.LEAP, coat), "Mid-leap, facing right."))
    swat_docs = ["crouching, ears back", "paw raised beside the head", "swiping down and out, claws showing",
                 "following through, paw slammed down", "settling back"]
    for side in ("left", "right"):
        for i, what in enumerate(swat_docs):
            doc = f"Swat {i + 1} of {len(swat_docs)} with the paw on the {side} of the screen: {what}."
            frames.append((f"Swat{side.capitalize()}{i + 1}", sitting.swat(side, i, coat=coat), doc))
    for i, frame in enumerate(sleeping.frames(coat)):
        frames.append((f"Sleeping{i + 1}", frame,
                       ["Curled up asleep, breathing in.", "Curled up asleep, breathing out."][i]))
    walk_docs = ["Walking right: near front paw forward.", "Walking right: passing, body raised.",
                 "Walking right: far front paw forward.", "Walking right: passing, body raised."]
    for i, frame in enumerate(walking.frames(coat)):
        frames.append((f"Walking{i + 1}", frame, walk_docs[i]))
    return frames


# Animation names in Swift, by the frame-name prefix the scripts use.
ANIMATIONS = [(".sit", "Sitting"), (".swatLeft", "SwatLeft"), (".swatRight", "SwatRight"),
              (".sleep", "Sleeping"), (".walk", "Walking"), (".run", "Walking"), (".groom", "Groom"),
              (".knead", "Knead"), (".crouch", "Crouch"), (".stretch", "Stretch"), (".leap", "Leap")]


# Coats that need their own mouth sprites, because the shared ones have a cream muzzle.
OWN_FACE = {"black": coats.BLACK_CAT}


def face_name(coat):
    return f"{coat}Face" if coat in OWN_FACE else "face"


def pet_art(coat, frames):
    names = [name for name, _, _ in frames]
    lines = []
    for swift_name, prefix in ANIMATIONS:
        listed = ", ".join(coat + n for n in names if n.startswith(prefix))
        lines.append(f"            {swift_name}: [{listed}],\n")
    return (
        f"    static let {coat} = PetArt(\n"
        "        animations: [\n"
        + "".join(lines)
        + "        ],\n"
        f"        face: {face_name(coat)},\n"
        "        effects: effects\n"
        "    )\n"
    )


COAT_DOCS = {
    "ginger": "The ginger and white tabby: pale ginger, with a white muzzle, chest, belly and legs.",
    "calico": "The calico: white, with orange and black patches.",
    "black": "The black cat: rusty black with a cool sheen, and ghost stripes a deeper black.",
}


def face_source(name, mouth_open, mouth_yawn, doc, eyes, mouth):
    (left_x, left_y), (right_x, right_y) = eyes
    return (
        f"    /// {doc}\n"
        f"    static let {name} = PetArt.Face(\n"
        "        eyeOpen: eyeOpen,\n"
        "        eyeHunting: eyeHunting,\n"
        "        eyeHappy: eyeHappy,\n"
        "        eyeClosed: eyeClosed,\n"
        f"        mouthOpen: {mouth_open},\n"
        f"        mouthYawn: {mouth_yawn},\n"
        "        tongue: tongue,\n"
        f"        eyes: [PetArt.Point(x: {left_x}, y: {left_y}), PetArt.Point(x: {right_x}, y: {right_y})],\n"
        "        pupil: (x: 2, y: 2, width: 1, height: 2),\n"
        f"        mouth: PetArt.Point(x: {mouth[0]}, y: {mouth[1]})\n"
        "    )\n"
    )


def swift_source():
    pets = []
    parts = []
    for coat in COATS:
        frames = coat_frames(coat)
        pets.append(f"    /// {COAT_DOCS[coat]}\n" + pet_art(coat, frames))
        parts += [literal(coat + name, g, doc) for name, g, doc in frames]
    parts.append(literal("eyeOpen", sitting.EYE_OPEN,
                         "An open eye with its glint, without the pupil. The pupil is added at run time."))
    parts.append(literal("eyeHunting", sitting.EYE_HUNTING, "Wide pupils, for when the cursor is close."))
    parts.append(literal("eyeHappy", sitting.EYE_HAPPY, "A happy squint."))
    parts.append(literal("eyeClosed", sitting.EYE_CLOSED, "A closed eye, for blinking."))
    parts.append(literal("mouthOpen", sitting.MOUTH_OPEN, "An open mouth, for the meow."))
    parts.append(literal("mouthYawn", sitting.MOUTH_YAWN, "A big yawn."))
    for coat, colours in OWN_FACE.items():
        def own(sprite):
            return [[colours.get(ch, ch) if ch in "Cc" else ch for ch in row] for row in sprite]
        parts.append(literal(f"{coat}MouthOpen", own(sitting.MOUTH_OPEN), f"The meow, for the {coat} coat."))
        parts.append(literal(f"{coat}MouthYawn", own(sitting.MOUTH_YAWN), f"The yawn, for the {coat} coat."))
    parts.append(literal("tongue", sitting.TONGUE, "The tip of the tongue poking out: a blep."))
    parts.append(literal("purr", effects.PURR, "Drifts up from a purring cat."))
    parts.append(literal("heart", effects.HEART, "Shown above the cat when it is petted."))
    parts.append(literal("bigZ", effects.BIG_Z, "Floats above the sleeping cat."))
    parts.append(literal("smallZ", effects.SMALL_Z, "Floats above the sleeping cat."))

    return (
        "// Generated by tools/art/build.py. Do not edit: change the scripts in tools/art and run it again.\n"
        "\n"
        "/// The cat's pixel art, one letter per pixel. `Palette` lists what each letter means.\n"
        "/// Every cat frame is 32 x 32 pixels, so the window stays the same size whatever the cat is doing.\n"
        "/// Each coat is a `PetArt`; they share the eyes, mouth, heart and Zs.\n"
        "enum CatArt {\n"
        + "\n".join(pets)
        + "\n"
        + "\n".join(parts)
        + "\n"
        + face_source("face", "mouthOpen", "mouthYawn", "The cat's eyes and mouth, shared by most coats.",
                      sitting.EYES, sitting.MOUTH_AT)
        + "".join(
            "\n" + face_source(face_name(coat), f"{coat}MouthOpen", f"{coat}MouthYawn",
                               f"The eyes and mouth for the {coat} coat.", sitting.EYES, sitting.MOUTH_AT)
            for coat in OWN_FACE)
        + "\n"
        "    /// The heart, Zs and purr, shared by every coat. Zs sit above the sleeping cat's head.\n"
        "    static let effects = PetArt.Effects(\n"
        "        heart: heart,\n"
        "        heartTop: 2,\n"
        "        smallZ: smallZ,\n"
        "        smallZAt: PetArt.Point(x: 15, y: 15),\n"
        "        bigZ: bigZ,\n"
        "        bigZAt: PetArt.Point(x: 20, y: 7),\n"
        "        purr: purr,\n"
        "        purrAt: PetArt.Point(x: 22, y: 5)\n"
        "    )\n"
        "}\n"
    )


def showcase():
    """The README image: sitting, swatting, meowing, asleep and walking, as the app shows them, then the other coats."""
    def framed(g):
        return blank(32, EFFECTS_ROWS) + [row[:] for row in g]

    looking = framed(sitting.sitting(-1, 0))
    swatting = framed(sitting.swat("left", 2))
    happy = framed(sitting.with_face(sitting.sitting(eyes=False), sitting.EYE_HAPPY, mouth_open=True))
    stamp(happy, effects.HEART, 13, 2)
    asleep = framed(sleeping.frames()[0])
    stamp(asleep, effects.SMALL_Z, 15, 15)
    stamp(asleep, effects.BIG_Z, 20, 7)
    walk = framed(walking.frames()[0])
    calico = framed(sitting.sitting(1, 0, coat="calico"))
    black = framed(sitting.sitting(-1, 0, coat="black"))
    return sheet([looking, swatting, happy, asleep, walk, calico, black])


def main():
    check = "--check" in sys.argv[1:]
    source = swift_source()
    scratch = Path(tempfile.mkdtemp()) / "kitty.png" if check else IMAGE
    write_png(scratch, showcase())
    stale = []
    if SWIFT.read_text() != source:
        stale.append(SWIFT)
    if check and scratch.read_bytes() != IMAGE.read_bytes():
        stale.append(IMAGE)
    if check:
        for path in stale:
            print(f"Out of date: {path.relative_to(ROOT)}")
        sys.exit(1 if stale else 0)
    SWIFT.write_text(source)
    print(f"Wrote {SWIFT.relative_to(ROOT)} and {IMAGE.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
