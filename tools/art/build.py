#!/usr/bin/env python3
"""Builds the pets' art: PNG images in the asset catalog, a Swift file per species that says which
image is which, the same for the toys and the mouse scene, the app icon, and the README image
docs/kitty.png.

The scripts in this folder are the source of the art. Change them, then run:

    python3 tools/art/build.py

With --check it writes nothing and exits with status 1 if any output is out of date.
"""
import json
import shutil
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import icon  # noqa: E402
from cat import export as cat  # noqa: E402
from mouse import export as mouse  # noqa: E402
from toys import export as toys  # noqa: E402
from pixels import ROOT, png_bytes, row_of, to_rgba  # noqa: E402

SPECIES = [cat]
ASSETS = ROOT / "Kitty" / "Assets.xcassets"
IMAGE = ROOT / "docs" / "kitty.png"
ICON_DOCUMENT = ROOT / "Kitty" / "AppIcon.icon"
GAZE_NAMES = {-1: "left", 0: "middle", 1: "right"}, {-1: "up", 0: "middle", 1: "down"}


def contents(value):
    """A Contents.json file, laid out as Xcode writes it."""
    return json.dumps(value, indent=2, separators=(",", " : "), sort_keys=True) + "\n"


FOLDER = contents({"info": {"author": "xcode", "version": 1}})


def imageset(name):
    return contents({
        # Single scale: the app scales the pixels itself, and Xcode adds no empty 2x and 3x slots.
        "images": [{"filename": f"{name}.png", "idiom": "universal"}],
        "info": {"author": "xcode", "version": 1},
        "properties": {"compression-type": "lossless"},
    })


class Output:
    """Collects every file the build writes, so --check can compare them all."""

    def __init__(self):
        self.files = {}
        self.image_folders = {}
        # Folders the build writes in full, so any other file in them is out of date.
        self.owned_folders = []

    def image(self, species, name, g):
        folder = ASSETS / species.NAME.capitalize()
        self.image_folders.setdefault(folder, set()).add(f"{name}.imageset")
        self.files[folder / "Contents.json"] = FOLDER.encode()
        self.files[folder / f"{name}.imageset" / "Contents.json"] = imageset(name).encode()
        self.files[folder / f"{name}.imageset" / f"{name}.png"] = png_bytes(to_rgba(g, species.COLOURS))
        return name

    def stale(self):
        """Files that differ from what the build would write, and image sets it no longer writes."""
        changed = [p for p, data in self.files.items() if not p.exists() or p.read_bytes() != data]
        unused = [folder / entry.name for folder, names in self.image_folders.items() if folder.exists()
                  for entry in folder.iterdir() if entry.suffix == ".imageset" and entry.name not in names]
        unused += [path for folder in self.owned_folders if folder.exists() for path in sorted(folder.rglob("*"))
                   if path.is_file() and path not in self.files and path.name != ".DS_Store"]
        return changed, unused


def shadow(g):
    """The span of the bottom row given a ground shadow, as Swift range text, or None."""
    xs = [x for x, c in enumerate(g[-1]) if c == "_"]
    return f"{min(xs)}..<{max(xs) + 1}" if xs else None


def sprite(name, g=None):
    span = shadow(g) if g else None
    return f'Sprite("{name}", shadow: {span})' if span else f'Sprite("{name}")'


def species_source(species, out):
    """The Swift file for one species, writing its images to `out` as it goes."""
    prefix = species.NAME
    pets = []
    for coat in species.COATS:
        frames = species.animations(coat)
        frames.update({name: frames[same] for name, same in species.SAME_FRAMES.items()})
        lines = []
        for animation, grids in frames.items():
            own = species.SAME_FRAMES.get(animation, animation)
            names = [out.image(species, f"{prefix}-{coat}-{own.replace('.', '-')}-{i}", g)
                     for i, g in enumerate(grids)]
            sprites = [sprite(n, g) for n, g in zip(names, grids)]
            if len(sprites) == 1:
                lines.append(f'            "{animation}": [{sprites[0]}],\n')
            else:
                lines.append(f'            "{animation}": [\n'
                             + "".join(f"                {s},\n" for s in sprites) + "            ],\n")
        face = f"{identifier(coat)}Face" if coat in species.OWN_FACE else "face"
        hold = species.HOLD_AT.get(coat)
        effects_name = f"{identifier(coat)}Effects" if coat in species.OWN_EFFECTS else "effects"
        extras = f",\n        holdAt: PetArt.Point(x: {hold[0]}, y: {hold[1]})" if hold else ""
        if coat in species.OWN_EYES:
            extras += ",\n        ownEyes: [" + ", ".join(f'"{name}"' for name in species.OWN_EYES[coat]) + "]"
        if coat in species.HEADROOM:
            extras += f",\n        headroom: {species.HEADROOM[coat]}"
        pets.append(f"    /// {species.COAT_DOCS[coat]}\n"
                    f"    static let {identifier(coat)} = PetArt(\n"
                    "        animations: [\n" + "".join(lines) + "        ],\n"
                    f"        face: {face},\n"
                    f"        effects: {effects_name},\n"
                    f"        effectsRows: {species.EFFECTS_ROWS}" + extras + "\n"
                    "    )\n")

    faces = [("face", None, f"The {prefix}'s green eyes and cream-muzzled mouths, for coats without their own.")]
    faces += [(f"{identifier(coat)}Face", coat, f"The eyes and mouths for the {coat.replace('-', ' ')} coat.")
              for coat in species.OWN_FACE]
    face_sources = []
    shared_face = species.face()
    for swift_name, coat, doc in faces:
        parts = species.face(coat)
        mouth_prefix = f"{prefix}-{coat}" if coat in species.OWN_MOUTHS else prefix

        def eye_image(name, g, shared):
            # A coat's eye gets its own image only where it differs from the shared one, so eyes with
            # no iris showing, such as closed ones, stay shared.
            own = coat and g != shared
            return sprite(out.image(species, f"{prefix}-{coat}-{name}" if own else f"{prefix}-{name}", g))

        eyes_open = "".join(
            f"            Gaze(x: {gx}, y: {gy}): "
            + eye_image(f"eyes-open-{GAZE_NAMES[0][gx]}-{GAZE_NAMES[1][gy]}", g, shared_face["eyes-open"][(gx, gy)])
            + ",\n"
            for (gx, gy), g in parts["eyes-open"].items())
        eyes = "".join(f'            "{name}": {eye_image(f"eyes-{name}", g, shared_face["eyes"][name])},\n'
                       for name, g in parts["eyes"].items())
        mouths = "".join(f'            "{name}": {sprite(out.image(species, f"{mouth_prefix}-mouth-{name}", g))},\n'
                         for name, g in parts["mouths"].items())
        eyes_at = ", ".join(f"PetArt.Point(x: {x}, y: {y})" for x, y in parts["eyes-at"])
        face_sources.append(
            f"    /// {doc}\n"
            f"    static let {swift_name} = PetArt.Face(\n"
            "        eyesOpen: [\n" + eyes_open + "        ],\n"
            "        eyes: [\n" + eyes + "        ],\n"
            "        mouths: [\n" + mouths + "        ],\n"
            f"        eyesAt: [{eyes_at}],\n"
            f"        mouthAt: PetArt.Point(x: {parts['mouth-at'][0]}, y: {parts['mouth-at'][1]})\n"
            "    )\n")

    effects = effects_source(species, out, "effects", species.EFFECTS, "shared by every coat without its own")
    for coat, placed in species.OWN_EFFECTS.items():
        effects += "\n" + effects_source(species, out, f"{identifier(coat)}Effects", placed,
                                         f"where they go around the {coat.replace('-', ' ')} {prefix}")

    face_names = species.face()
    return (
        "// Generated by tools/art/build.py. Do not edit: change the scripts in tools/art and run it again.\n"
        "\n"
        f"/// The {prefix}'s art. The images are in the asset catalog, under {prefix.capitalize()}; this file says\n"
        "/// which image is which. Each coat is a `PetArt`, and they all have the same heart and Zs.\n"
        f"enum {species.SWIFT_TYPE} {{\n"
        + "\n".join(pets) + "\n"
        + "\n".join(face_sources) + "\n"
        + effects
        + "}\n"
        "\n"
        + names_source(species, list(species.animations(species.COATS[0])) + list(species.SAME_FRAMES),
                       face_names["eyes"], face_names["mouths"], species.EFFECTS)
    )


def effects_source(species, out, swift_name, effects, doc):
    """The Swift for one placing of the effects. Every coat uses the same images."""
    lines = []
    for name, placed in effects.items():
        items = [f"PetArt.Placed({sprite(out.image(species, f'{species.NAME}-effect-{name}-{i}', g))}, "
                 f"at: PetArt.Point(x: {x}, y: {y}))" for i, (g, (x, y)) in enumerate(placed)]
        if len(items) == 1:
            lines.append(f'        "{name}": [{items[0]}],\n')
        else:
            lines.append(f'        "{name}": [\n' + "".join(f"            {i},\n" for i in items) + "        ],\n")
    return (f"    /// The heart, Zs and purr, {doc}. Zs sit above the sleeping {species.NAME}'s head.\n"
            f"    static let {swift_name}: [EffectName: [PetArt.Placed]] = [\n" + "".join(lines) + "    ]\n")


def identifier(name):
    """A Swift name for an art name: "swat.left" becomes swatLeft."""
    first, *rest = name.replace("-", ".").split(".")
    return first + "".join(word.capitalize() for word in rest)


def names_source(species, animations, eyes, mouths, effects):
    """The names of everything in the art, as constants on the species, so code can only ask for what exists."""
    def group(doc, enum, swift_type, names):
        lines = "".join(f'        static let {identifier(n)}: {swift_type} = "{n}"\n' for n in names)
        return f"    /// {doc}\n    enum {enum} {{\n{lines}    }}\n"

    prefix = species.NAME
    return (
        f"/// The names of what the {prefix}'s art can draw. Every coat has all of them.\n"
        f"extension {species.SPECIES_TYPE} {{\n"
        + group(f"The {prefix}'s animations.", "Animation", "AnimationName", animations) + "\n"
        + group("Eyes drawn over a frame, besides open eyes.", "Eyes", "FaceName", eyes) + "\n"
        + group("Mouths drawn over a frame's closed mouth.", "Mouth", "FaceName", mouths) + "\n"
        + group("Effects drawn around the pet.", "Effect", "EffectName", effects)
        + "}\n"
    )


def sprites_source(module, out):
    """The Swift file for art that is only lists of frames, such as the toys, writing its images to `out`."""
    lines = []
    for name, grids in module.animations().items():
        sprites = [sprite(out.image(module, f"{module.IMAGE_PREFIX}-{name}-{i}", g)) for i, g in enumerate(grids)]
        body = (f"[{sprites[0]}]\n" if len(sprites) == 1
                else "[\n" + "".join(f"        {s},\n" for s in sprites) + "    ]\n")
        lines.append(f"    /// {module.DOCS[name]}\n    static let {identifier(name)}: [Sprite] = {body}")
    return (
        "// Generated by tools/art/build.py. Do not edit: change the scripts in tools/art and run it again.\n"
        "\n"
        + "".join(f"/// {line}\n" for line in module.SUMMARY)
        + f"enum {module.SWIFT_TYPE} {{\n"
        + "\n".join(lines)
        + "}\n"
    )


def build():
    out = Output()
    for species in SPECIES:
        path = ROOT / "Kitty" / "Pets" / species.NAME.capitalize() / f"{species.SWIFT_TYPE}.swift"
        out.files[path] = species_source(species, out).encode()
    out.files[ROOT / "Kitty" / "Toys" / f"{toys.SWIFT_TYPE}.swift"] = sprites_source(toys, out).encode()
    out.files[ROOT / "Kitty" / "Mouse" / f"{mouse.SWIFT_TYPE}.swift"] = sprites_source(mouse, out).encode()
    # The ground shadow stays in, so the README image shows it.
    showcase = [to_rgba(g, s.COLOURS, transparent=".") for s in SPECIES for g in s.showcase()]
    out.files[IMAGE] = png_bytes(row_of(showcase))
    app_icon(out)
    return out


def app_icon(out):
    """The app icon's Icon Composer document."""
    out.owned_folders.append(ICON_DOCUMENT)
    for name, data in icon.icon_document().items():
        out.files[ICON_DOCUMENT / name] = data


def main():
    out = build()
    changed, unused = out.stale()
    if "--check" in sys.argv[1:]:
        for path in changed + unused:
            print(f"Out of date: {path.relative_to(ROOT)}")
        sys.exit(1 if changed or unused else 0)
    for path in changed:
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(out.files[path])
    for path in unused:
        if path.is_dir():
            shutil.rmtree(path)
        else:
            path.unlink()
    print(f"Wrote {len(changed)} files and removed {len(unused)} unused images.")


if __name__ == "__main__":
    main()
