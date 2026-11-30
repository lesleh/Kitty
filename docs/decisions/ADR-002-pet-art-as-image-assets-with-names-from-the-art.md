# ADR-002: Pet art as image assets, with names supplied by the art

## Status

Accepted. Amends ADR-001: supersedes its last consequence, about `build.py` writing only the cat's art.

## Date

2026-11-30

## Context

The art build wrote every sprite as text in one Swift file of about 3,500 lines, one letter per pixel. The app painted each pixel as its own rectangle, with one palette of 31 letters shared by every pet. To move the pupils, the renderer had to know which letters made up the cat's iris.

The engine also fixed what any pet could look like:

- `Pose` had closed lists of eyes (open, closed, happy, hunting), mouths (open, tongue, yawn) and effects (heart, purr, sleep Zs)
- `AnimationName` listed the cat's animations, such as `swatLeft` and `groom`
- the generic behaviours named the cat's animations, eyes and mouths directly

A second species with its own expressions would have needed changes to the engine, the renderer and the generic behaviours.

## Decision

Pets' art is image assets, described by a generated Swift file:

- Each species has art scripts with their own palette and an `export.py` that gives the build its frames, face parts and effects.
- `tools/art/build.py` writes one lossless sRGB PNG per sprite into `Kitty/Assets.xcassets/<Species>`, and a Swift file per species that says which image is which.
- Open eyes are drawn for each of the 9 directions the pupils can point.
- The ground shadow is data on each frame. The renderer draws it, so it stays on the ground when the pet hops.

Animations, eyes, mouths and effects are names (`AnimationName`, `FaceName` and `EffectName`) that the art supplies:

- The build generates constants for every name in the art, on the species type: `Cat.Animation.walk`, `Cat.Eyes.happy`, `Cat.Mouth.yawn`, `Cat.Effect.heart`. Code can only name what the art has.
- The engine knows one name, `sit`, which every pet has and which stands in for a missing animation.
- Generic behaviours take the names they draw as arguments. The species passes them in when it builds the brain.

## Alternatives considered

### Keep the sprites as text in Swift

- Pros: art changes show as readable diffs, and the app needs no image loading.
- Cons: a large generated source file, drawing one rectangle per pixel, and one palette that every species must share.
- Rejected: the palette and the iris letters tied every species to the cat's colours.

### One sprite sheet per animation

- Pros: fewer files in the asset catalog.
- Cons: the app needs code to cut frames out of each sheet.
- Rejected: about 100 small images are no problem for the asset catalog, and single images need no extra code.

### Name constants written by hand

- Pros: each name can carry its own documentation comment.
- Cons: a constant can name art that does not exist, and nothing catches it until the pet looks wrong.
- Rejected: generated constants cannot drift from the art.

### Keep fixed lists of eyes and mouths in the engine

- Pros: a `switch` over the list is checked for every case by the compiler.
- Cons: every species shares one set of expressions, and adding one means changing the engine.
- Rejected: the main goal is adding species without changing the engine.

## Consequences

- Changes to the art show in review as PNG files. Review the scripts, and the image at the top of the README, which the build redraws.
- A missing image stops the app with an error naming it. The tests load every pet's art, so they catch this first.
- A coat that lacks an animation shows sitting instead. A pose that names eyes, a mouth or an effect the art lacks draws nothing for it.
- `build.py` writes the art for every species listed in its `SPECIES`.
- A pixel test checks that the compiled images keep their exact colours, and that drawing keeps their orientation and square pixels.
