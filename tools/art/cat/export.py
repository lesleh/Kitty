"""Everything the build needs from the cat: every frame of every coat, the face parts and the effects."""
from cat import coat as coats
from cat import effects
from cat import dangling, sitting, sleeping, walking
from cat.palette import COLOURS
from pixels import blank, stamp

NAME = "cat"
# The Swift species type, which gets the art's names, and the type holding the art.
SPECIES_TYPE = "Cat"
SWIFT_TYPE = "CatArt"
COATS = coats.COATS
COAT_DOCS = {
    "ginger": "The ginger and white tabby: pale ginger, with a white muzzle, chest, belly and legs.",
    "calico": "The calico: white, with orange and black patches.",
    "black": "The black cat: rusty black with a cool sheen, and ghost stripes a deeper black.",
    "brown-tabby": "The brown tabby: tawny fur with bold near-black stripes, and a buff muzzle, chest and paws.",
    "sphynx": "The Sphynx: hairless pink skin with wrinkles, big ears and a thin tail.",
}
# Coats whose mouths need their own colours, because the shared ones have a cream muzzle.
OWN_MOUTHS = set(coats.REPAINTS)
# Coats with a face of their own: their own eye colour, their own mouths, or both.
OWN_FACE = [coat for coat in COATS if coats.EYES.get(coat) or coat in OWN_MOUTHS]
# Animations that reuse another animation's frames, by name.
SAME_FRAMES = {}
# Each effect's sprites and where they go, in window grid pixels (the EFFECTS_ROWS above the cat included).
EFFECTS = {
    "heart": [(effects.HEART, (13, 2))],
    "purr": [(effects.PURR, (22, 5))],
    "sleep": [(effects.SMALL_Z, (15, 13)), (effects.BIG_Z, (20, 5))],
}
# Rows above the cat in its window, for the effects. The app gets it from the art.
EFFECTS_ROWS = 10
# Where the cursor holds the cat when it is picked up, in frame pixels: the scruff the dangling frames hang from.
HOLD_AT = dangling.SCRUFF


def animations(coat):
    """Every animation for one coat, by name, as lists of frames, with the coat's eye colour."""
    frames = {
        "sit": [sitting.sitting(tail=tail, eyes=False, coat=coat) for tail in ("rest", "up", "down")]
        + [sitting.sitting(eyes=False, coat=coat, ear_flick=True)],
        "swat.left": [sitting.swat("left", i, coat) for i in range(5)],
        "swat.right": [sitting.swat("right", i, coat) for i in range(5)],
        "sleep": sleeping.frames(coat),
        "lie-down": [sitting.sink(coat), sleeping.lying_down(coat)],
        "walk": walking.frames(coat),
        "stand-up": [walking.side(spec, coat) for spec in walking.STAND_UP],
        "groom": [sitting.groom(i, coat) for i in range(4)],
        "knead": [sitting.knead(i, coat) for i in range(2)],
        "crouch": [sitting.crouch(i, coat) for i in range(2)],
        "stretch": [walking.side(walking.STRETCH, coat)],
        "pounce": [walking.side(spec, coat) for spec in walking.POUNCE],
        "leap": [walking.side(walking.LEAP, coat)],
        "run": [walking.side(spec, coat) for spec in walking.GALLOP],
        "dangle": dangling.frames(coat),
        "fall": dangling.fall_frames(coat),
    }
    return {name: [coats.eye_colours(g, coat) for g in grids] for name, grids in frames.items()}


def face(coat=None):
    """The eyes and mouths drawn over the sitting frames, by name, in a coat's own colours.
    With no coat, the shared green eyes and cream-muzzled mouths."""
    colours = coats.REPAINTS.get(coat) if coat in OWN_MOUTHS else None

    def own(sprite):
        return [[colours.get(ch, ch) if colours and ch in "Cc" else ch for ch in row] for row in sprite]

    def eyes(sprite):
        return coats.eye_colours([row[:] for row in sprite], coat)

    return {
        "eyes-open": {(gx, gy): eyes(sitting.eye(gx, gy)) for gx in (-1, 0, 1) for gy in (-1, 0, 1)},
        "eyes": {name: eyes(sprite) for name, sprite in (
            ("hunting", sitting.EYE_HUNTING), ("happy", sitting.EYE_HAPPY), ("closed", sitting.EYE_CLOSED),
            ("fed-up", sitting.EYE_FED_UP))},
        "mouths": {"open": own(sitting.MOUTH_OPEN), "yawn": own(sitting.MOUTH_YAWN), "tongue": sitting.TONGUE},
        "eyes-at": sitting.EYES,
        "mouth-at": sitting.MOUTH_AT,
    }


def showcase():
    """The README image: the ginger cat sitting, swatting, meowing, asleep and walking, then the other cats."""
    def framed(g):
        return blank(32, EFFECTS_ROWS) + [row[:] for row in g]

    looking = framed(sitting.sitting(-1, 0))
    swatting = framed(sitting.swat("left", 2))
    happy = framed(sitting.with_face(sitting.sitting(eyes=False), sitting.EYE_HAPPY, mouth_open=True))
    stamp(happy, effects.HEART, 13, 2)
    asleep = framed(sleeping.frames()[0])
    for z, (x, y) in EFFECTS["sleep"]:
        stamp(asleep, z, x, y)
    walk = framed(walking.frames()[0])
    calico = framed(coats.eye_colours(sitting.sitting(1, 0, coat="calico"), "calico"))
    black = framed(coats.eye_colours(sitting.sitting(-1, 0, coat="black"), "black"))
    tabby = framed(coats.eye_colours(sitting.sitting(0, 0, coat="brown-tabby"), "brown-tabby"))
    sphynx = framed(coats.eye_colours(sitting.sitting(1, 0, coat="sphynx"), "sphynx"))
    return [looking, swatting, happy, asleep, walk, calico, black, tabby, sphynx]
