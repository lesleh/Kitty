# Kitty

A pixel-art cat that lives on your Mac desktop. It watches your cursor, swats at it when it gets close, greets you with a heart when you click it, wanders about, and curls up to sleep when you leave it alone.

![The cat sitting, swatting, meowing with a heart, asleep, and walking](docs/kitty.png)

## Behaviour

The cat sits in the bottom-right corner of the screen, above your other windows, on every desktop.

- Its eyes follow the cursor. When the cursor comes within 150 points, its pupils go wide.
- Move the cursor beside it and it swats at it with the paw on that side, at most about once a second. A cursor that stays still is safe.
- It blinks every 2 to 6 seconds, and flicks its tail every 3 to 8 seconds.
- Click it and it hops, opens its mouth in a silent meow, and shows a heart.
- Drag it to move it. Wherever you drop it becomes its new home.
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

The art is plain text in the code, one letter per pixel. You can redraw the cat in a text editor.

- `Kitty/CatArt.swift` holds every sprite: the sitting cat, tail positions, eyes, mouth, sleeping and walking frames, the heart and the Zs.
- `Kitty/Sprite.swift` lists which colour each letter means. A `.` is transparent.

To see your changes without building the app, render every sprite to an image:

```bash
python3 tools/preview_sprites.py sprites.png
```

The image shows each sprite on a light and a dark background, in the order they appear in `CatArt.swift`.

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
