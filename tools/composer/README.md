# Composer

The TikTok videos' picture as TypeScript that draws live on a canvas, for an interactive player on the playground site, lesleh.uk. The Swift code in `tools/video` still makes the videos. The composer is a port of its picture, and is checked frame by frame against it.

Ported so far: the coats video, and a test card for calibration.

## Check a ported video

Run these from the repository root.

1. Install the dependencies with `npm --prefix tools/composer install`.
2. Write the Swift reference output with `tools/composer/reference.sh testcard`. For a 20-second video this takes about 2 minutes and writes about 1 GB to `build/composer-reference/<video>`.
3. Start the dev server with `npm --prefix tools/composer run dev`.
4. Open `http://localhost:5174/verify.html?video=testcard`.

The page draws every frame and runs 2 checks against Swift:

- scene: each frame's shot, the data that says what to draw, must match Swift's within 1e-9
- pixels: each frame must stay within the thresholds in `src/verify/compare.ts`

Byte-identical frames are not possible, because Core Graphics and Chrome draw edges and resample images slightly differently. The thresholds sit just past the difference the two renderers make on the test card, so run the test card first after any change to the drawing code.

The report is on the page, and in `window.verification` as JSON. Select a frame number to see Swift, TypeScript and the difference side by side. Select a point on a frame to see it close up.

## Other checks

```bash
npm --prefix tools/composer test
```

```bash
npm --prefix tools/composer run check
```

The unit tests check the maths helpers against Swift's results in `test/golden.json`. If the Swift helpers change, copy them again from `build/composer-reference/<video>/golden.json`, without its `captionLines`.

## Update the player on the playground site

The Kitty Composer page on lesleh.uk loads a bundle of the composer from the playground repository's `public/kitty-composer` folder. To update it, run this from the repository root, with the path to your copy of the playground repository:

```bash
tools/composer/player.sh ~/projects/lesleh-playground/public/kitty-composer
```

The script builds the bundle with every sprite, writes each ported video's sound as AAC, and replaces the folder. Add a newly ported video to the `videos` list in `player.sh`, so it gets its sound. Then commit the folder in the playground repository.

## What the port has to match

- Core Graphics' `CGColor(gray:)` is gamma 1.8, so `gray()` converts it the same way.
- Core Text's black and semibold system fonts are weights 1000 and 590 on San Francisco's axis, not CSS's usual 900 and 600.
- Core Graphics floors caption text to a whole pixel, and rounds translucent fill colours to 8-bit premultiplied values before blending.
- Swift's structs copy on assignment. The port copies shared values before changing them, and freezes them so a missed copy fails.

The film look, the pixel captions and the stage sprites are not ported yet, so the videos that use them cannot be drawn.
