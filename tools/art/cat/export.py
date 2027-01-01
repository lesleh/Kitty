"""Everything the build needs from the cat: every frame of every coat, the face parts and the effects."""
from cat import coat as coats
from cat import effects
from cat import benjie, dangling, hazel, sitting, sleeping, walking
from cat.palette import COLOURS
from pixels import blank, stamp

NAME = "cat"
# The Swift species type, which gets the art's names, and the type holding the art.
SPECIES_TYPE = "Cat"
SWIFT_TYPE = "CatArt"
COATS = coats.COATS
COAT_DOCS = {
    "ginger": "Benjie, the ginger and white tabby kitten: pale ginger, with a white muzzle, chest, belly and paws.",
    "calico": "Hazel, the calico: white, with orange and black patches. She is the biggest of the cats.",
    "black": "The black cat: rusty black with a cool sheen, and ghost stripes a deeper black.",
    "brown-tabby": "The brown tabby: tawny fur with bold near-black stripes, and a buff muzzle, chest and paws.",
    "sphynx": "The Sphynx: hairless pink skin with wrinkles, big ears and a thin tail.",
}
# Coats that are a cat of their own, with their own drawings and not a recoloured one.
OWN_CAT = {"ginger": benjie, "calico": hazel}
# Coats whose mouths need their own colours, because the shared ones have a cream muzzle.
OWN_MOUTHS = set(coats.REPAINTS) | set(OWN_CAT)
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
# Coats whose effects go somewhere else, because the cat is a different size.
OWN_EFFECTS = {coat: {
    "heart": [(effects.HEART, cat.HEART_AT)],
    "purr": [(effects.PURR, cat.PURR_AT)],
    "sleep": [(effects.SMALL_Z, cat.ZS_AT[0]), (effects.BIG_Z, cat.ZS_AT[1])],
} for coat, cat in OWN_CAT.items()}
# Rows above the cat in its window, for the effects. The app gets it from the art.
EFFECTS_ROWS = 10
# Where the cursor holds the cat when it is picked up, in frame pixels: the scruff the dangling frames hang from.
HOLD_AT = {coat: OWN_CAT.get(coat, dangling).SCRUFF for coat in COATS}
# Animations that have the eyes drawn in already, for coats whose head is not where it is when they sit.
OWN_EYES = {"ginger": benjie.OWN_EYES, "calico": hazel.OWN_EYES}
# Empty rows above the sitting cat that a preview leaves out, which only taller poses need.
HEADROOM = {"ginger": benjie.FRAME[1] - 32, "calico": hazel.FRAME[1] - 36}


def animations(coat):
    """Every animation for one coat, by name, as lists of frames, with the coat's eye colour."""
    if coat in OWN_CAT:
        return OWN_CAT[coat].animations()
    return recoloured(coat)


def recoloured(coat):
    """Every animation of the shared cat in one coat. The older videos' ginger and calico cats are drawn this way too."""
    frames = {
        "sit": [sitting.sitting(tail=tail, eyes=False, coat=coat) for tail in ("rest", "up", "down")]
        + [sitting.sitting(eyes=False, coat=coat, ear_flick=True)],
        "swat.left": [sitting.swat("left", i, coat) for i in range(5)],
        "swat.right": [sitting.swat("right", i, coat) for i in range(5)],
        "sleep": sleeping.frames(coat),
        "walk": walking.frames(coat),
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
    if coat in OWN_CAT:
        return OWN_CAT[coat].face_parts()
    colours = coats.REPAINTS.get(coat) if coat in OWN_MOUTHS else None

    def own(sprite):
        return [[colours.get(ch, ch) if colours and ch in "Cc" else ch for ch in row] for row in sprite]

    def eyes(sprite):
        return coats.eye_colours([row[:] for row in sprite], coat)

    return {
        "eyes-open": {(gx, gy): eyes(sitting.eye(gx, gy)) for gx in (-1, 0, 1) for gy in (-1, 0, 1)},
        "eyes": {name: eyes(sprite) for name, sprite in (
            ("hunting", sitting.EYE_HUNTING), ("happy", sitting.EYE_HAPPY), ("closed", sitting.EYE_CLOSED),
            ("fed-up", sitting.EYE_FED_UP), ("scared", sitting.eye(0, 1)))},
        "mouths": {"open": own(sitting.MOUTH_OPEN), "yawn": own(sitting.MOUTH_YAWN), "tongue": sitting.TONGUE,
                   "flat": closed_mouth(coat or "ginger")},
        "eyes-at": sitting.EYES,
        "mouth-at": sitting.MOUTH_AT,
    }


def closed_mouth(coat):
    """The mouth as the sitting frame has it. These coats have no flat mouth, so they keep the one they have."""
    x, y = sitting.MOUTH_AT
    return [row[x:x + 6] for row in sitting.sitting(eyes=False, coat=coat)[y:y + 3]]


def showcase():
    """The README image: Benjie sitting, swatting, meowing, asleep and walking, then Hazel and the other cats."""
    def framed(g):
        return blank(len(g[0]), EFFECTS_ROWS) + [row[:] for row in g]

    def trimmed(g):
        """Without the empty columns that other poses need, and as tall as Hazel."""
        used = [x for x in range(len(g[0])) if any(row[x] != "." for row in g)]
        return [row[max(0, used[0] - 2):used[-1] + 3] for row in g[-hazel.FRAME[1] + HEADROOM["calico"] - EFFECTS_ROWS:]]

    def facing(coat, eyes, mouth=None):
        """The sitting cat with the eyes and mouth the app would draw on it."""
        g, parts = animations(coat)["sit"][0], face(coat)
        for at in parts["eyes-at"]:
            stamp(g, parts["eyes"][eyes] if isinstance(eyes, str) else parts["eyes-open"][eyes], *at)
        if mouth:
            stamp(g, parts["mouths"][mouth], *parts["mouth-at"])
        return framed(g)

    ginger = animations("ginger")
    happy = facing("ginger", "happy", "open")
    stamp(happy, effects.HEART, *benjie.HEART_AT)
    asleep = framed(ginger["sleep"][0])
    for z, (x, y) in OWN_EFFECTS["ginger"]["sleep"]:
        stamp(asleep, z, x, y)
    return [trimmed(g) for g in (
        facing("ginger", (-1, 0)), framed(ginger["swat.left"][2]), happy, asleep, framed(ginger["walk"][0]),
        facing("calico", (1, 0)), facing("black", (-1, 0)), facing("brown-tabby", (0, 0)), facing("sphynx", (1, 0)))]
