# Kitty

A pixel-art cat that lives on your Mac desktop. It watches your cursor, swats at it when it gets close, greets you with a heart when you click it, wanders about, and curls up to sleep when you leave it alone.

![The cat sitting, swatting, meowing with a heart, asleep, and walking](docs/kitty.png)

## Behaviour

The cat sits in the bottom-right corner of the screen, above your other windows, on every desktop.

- Its eyes follow the cursor. When the cursor comes within 150 points, its pupils go wide.
- Move the cursor beside it and it crouches, flattens its ears and swats with the paw on that side, then pauses before the next swat. A cursor that stays still is safe.
- It blinks every 2 to 6 seconds, and flicks its tail every 3 to 8 seconds.
- Click it and it hops, opens its mouth in a silent meow, and shows a heart.
- Drag it to move it. Wherever you drop it becomes its new home, and it starts there next time you open Kitty.
- Every 8 to 20 seconds it may walk to a new spot, up to 150 points either side of home. Walks never take it off the screen.
- After 20 seconds without mouse movement it curls up and sleeps. Move the mouse to wake it.

Kitty has no Dock icon. To quit, right-click the cat or use the cat icon in the menu bar.

## Building and running

Kitty needs macOS 26.7 or later. The project was made with Xcode 27.2, and older versions are untested.

To run it from Xcode:

1. Open `Kitty.xcodeproj`.
2. Under **Signing & Capabilities** for the Kitty target, choose your own team.
3. Select **Run**.

To build it from the command line without an Apple Developer team, sign it ad hoc:

```bash
xcodebuild -project Kitty.xcodeproj -scheme Kitty -configuration Release -derivedDataPath build CODE_SIGN_IDENTITY=- DEVELOPMENT_TEAM= build
```

Then open the app:

```bash
open build/Build/Products/Release/Kitty.app
```

## Changing the art

The art is drawn by Python scripts in `tools/art`. Each pose is blocked out from simple shapes (ellipses, triangles and thick lines), then outlined and shaded automatically, then finished with hand-placed pixels such as eyes, stripes and the muzzle.

| Script | What it draws |
|---|---|
| `sitting.py` | The sitting cat, its tail positions and swats, and the eyes and mouth |
| `walking.py` | The four-frame walk cycle |
| `sleeping.py` | The curled-up sleeping cat, breathing in and out |
| `effects.py` | The heart and the sleep Zs |
| `shapes.py` | Turns shapes into outlined, shaded pixels |
| `pixels.py` | Grid helpers and PNG output |

The colours come from `Kitty/Sprite.swift`, which lists the colour of each letter. A `.` is transparent.

After changing a script, rebuild the art. This rewrites `Kitty/CatArt.swift` and the image at the top of this README:

```bash
python3 tools/art/build.py
```

Do not edit `Kitty/CatArt.swift` by hand, because the next build overwrites it. To check that it matches the scripts, run the build with `--check`. It exits with status 1 if either file is out of date.

To see every sprite on a light and a dark background without building the app:

```bash
python3 tools/art/preview.py sprites.png
```

## Code layout

| File | What it does |
|---|---|
| `Kitty/KittyApp.swift` | Starts the app and adds the menu bar icon |
| `Kitty/PetController.swift` | Owns the floating window, moves it, and feeds the cursor position to the model 30 times a second |
| `Kitty/PetModel.swift` | Decides what the cat does: mood, gaze, blinking, tail, walking and sleeping. All timings are constants at the top. |
| `Kitty/CatView.swift` | Draws the current pose and handles clicks and drags |
| `Kitty/Sprite.swift` | The sprite type, the palette, and pixel drawing |
| `Kitty/CatArt.swift` | The art |

## Licence

MIT. See [LICENSE](LICENSE).
