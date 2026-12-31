# Particles, weather and bursts

## Shared bursts

Dust puffs, confetti, click ripples, pop text and speed lines are ready-made layers that any scene adds with `shot.add(_:)`.

![Install at 15.1 s: confetti on a coat change](install-coats.jpg)

- Where: `picture/layers.swift:9` `Pop`, `:20` `Ripple`, `:28` `SpeedLines`, `:34` `Dust`, `:43` `Confetti`, `:51` `clicks`
- Used in: almost every video
- Status: shared in `picture/layers.swift`
- To share: already shared

## Dust trail behind a run

A puff of pixel dust at the heels every 0.14 to 0.28 s through a run, with speed lines.

![Cursor at 10 s: zoomies](dust-trail.jpg)

- Where: `2026-12-01-cursor.swift:158` `zoomies`; `2026-12-03-install.swift:467` `installZoomies`; `2026-12-08-playfight.swift:275` `playfightDust`
- Used in: cursor at 9 to 11 s; coats at 2 to 4 s; install at 4 to 5.6 s; playfight at 14 to 17 s
- Status: tied to each video, built on the shared `Dust`
- To share: a `dustTrail(t, start:, every:, x:)` helper

## Glint, glow and puffs

A 4-pointed glint on polished brass, a soft light that whites out what is near it, and square puffs drifting off a landing or a quick exit.

![Silent at 9.7 s: the glint on Benjie's monocle](glint.jpg)

- Where: `picture/layers.swift:201` `Glint`, `picture/layers.swift:219` `Glow` and `picture/layers.swift:244` `Puffs`; the originals are `2026-12-26-silent.swift:178` `silentGlint`, `:150` `silentGlow`, `:165` `silentPuffs`
- Used in: silent: glint at 9.6 s and 21 s; glow at 0 to 2 s and 7.5 to 15 s; puffs at 5.8 s, 18.7 s and 20 s
- Status: shared in `picture/layers.swift`; silent keeps its own copies
- To share: already shared; add them to a shot, or call `draw(ctx:)` in a context of your own

## Looping snow

Pixel flakes fall at 2 depths; each flake falls a whole number of times per loop, so the loop has no jump.

![Timber at 14.5 s: snow as the tree tips](tree-tip.jpg)

- Where: `2026-12-11-christmas.swift:208` `ChristmasSnow`; `2026-12-14-timber.swift:611` `TimberSnow` and `:606` `timberSnowTime` (slows in slow motion, then a flurry catches up so the loop stays whole)
- Used in: christmas and timber, all 20 s
- Status: tied to christmas and timber (2 near copies)
- To share: parameters for the count, the area and a time map

## Snow burst on impact

A bumpy snow line sits on the Dock, and 70 flakes burst up off it when something heavy hits.

![Timber at 16.2 s: the tree hits the Dock](snow-puff.jpg)

- Where: `2026-12-14-timber.swift:635` `TimberSnowCover`
- Used in: timber at 16 s
- Status: tied to timber
- To share: the burst takes an origin span and an age, so it is generic

## Flakes past the lens

Big blurred flakes drift across the lens in the close-ups.

![Timber at 9 s: flakes in the paw close-up](lens-flakes.jpg)

- Where: `2026-12-14-timber.swift:673` `timberLens`, passed as `Look.foreground` with `foregroundBlur`
- Used in: timber at 0 to 2 s, 6 to 11 s and 15 to 15.75 s
- Status: tied to timber
- To share: easy; it reads only `timberSnowTime` and `TimberCue.end`

## Rain on the glass

Slanted streaks and big beads slide down the screen with trails, over the graded frame.

![Lonely at 4 s: the empty Dock in the rain](rain-glass.jpg)

- Where: `picture/rain.swift:6` `Rain` with `style: .glass`; the originals are `2026-12-10-lonely.swift:113` `LonelyRain`, `:154` `lonelyRainAmount`
- Used in: lonely at 0 to 14 s (frozen in the hush) and 19.5 to 20 s; typing
- Status: shared in `picture/rain.swift`; the older videos keep their own copies
- To share: already shared; pass `loop` for a video that is not 20 seconds, and a `time` that stands still to freeze the rain

## Rain past the lens with depth

160 streaks where the near ones are faster, longer and brighter.

![Catman at 48.2 s: heavy rain at the reveal](rain-lens.jpg)

- Where: `picture/rain.swift:6` `Rain` with `style: .lens`; the originals are `2026-12-10-catman.swift:490` `drawCatmanRain`
- Used in: catman throughout
- Status: shared in `picture/rain.swift`; catman keeps its own copy
- To share: already shared; its drops' speeds are rounded so it loops with no jump, which catman's does not

## Personal rain cloud

A pixel cloud pops in, bobs over the cat's head and drips on him.

![Lonely at 7.2 s: the cloud over him](rain-cloud.jpg)

- Where: `2026-12-10-lonely.swift:275` `LonelyCloud`; the sprite comes from `stages/lonely.py:87`
- Used in: lonely at 6 to 14 s; typing from 9.75 s
- Status: tied to lonely, borrowed by typing
- To share: takes a centre, head top and age; the sprite needs `stages/lonely.py`

## Lightning

Double-flicker flashes from a table of strikes, a forked bolt for 0.12 s and drifting storm clouds.

![Catman at 12.1 s: the bolt over the Dock](lightning.jpg)

- Where: `2026-12-10-catman.swift:628` `catmanFlash` with `CatmanCue.strikes` at `:86`, `:466` `drawBolt`, `:451` `drawClouds`, `:423` `drawSky`; `2026-12-14-typing.swift:144` `typingLightning`
- Used in: catman at 12, 21.3, 35.2, 38 to 44.5, 48, 50.6, 59.5 and 66.8 s; typing at 0.75 s
- Status: tied to catman and typing
- To share: the flash envelope is a pure function of a strike list; the bolt and clouds need catman's camera

## Limp confetti

Six sad confetti pixels that barely leave the cat before flopping onto the Dock.

![Glowup at 14.2 s: one confetti pixel, which is the joke](limp-confetti.jpg)

- Where: `2026-12-04-glowup.swift:208` `drawLimpConfetti`
- Used in: glowup at 14.15 s
- Status: tied to glowup
- To share: the origin `spot(12, 15)` must become a parameter

## Props flung by a blast

A prop is shoved aside, then flung off screen by a burst; a phone falls from the paws and flies off.

![Blowup at 14.3 s: everything flung on the drop](props-flung.jpg)

- Where: `2026-12-07-blowup.swift:317` `pumpSpot`, `:418` `phoneSpot`, `:337` `drawPump`
- Used in: blowup at 5.5, 12, 13.5 and 14 s
- Status: tied to blowup
- To share: simple ballistic closures tied to blowup's cues

## Things flung off and bouncing

Ornaments arc off a falling tree, bounce down to set spots (each ringing a note), then fly home in an arc.

![Timber at 16.3 s: baubles on the Dock](flung-baubles.jpg)

- Where: `2026-12-14-timber.swift:392` `timberBaublePlace` (a lerp plus a `4u(1 - u)` arc and an `exp * abs(sin)` bounce), `:81` `timberRings`
- Used in: timber at 1.15 to 1.45 s, 14 to 16.9 s and 18 to 18.9 s
- Status: tied to timber
- To share: the arc and bounce maths is generic; the spots are timber's

## Glyph burst

Characters fly out of a point under gravity and fade.

![Glitch at 5.2 s: the black cat shatters into characters](glyph-burst.jpg)

- Where: `2026-12-17-glitch.swift:443` `drawGlitchBurst`; `:464` `GlitchFront` (glyphs swatted like flies, and the glowing kanji at `:532`)
- Used in: glitch at 0, 0.5, 5, 8, 8.5 and 9.5 s; the kanji at 13 to 14 s
- Status: tied to glitch
- To share: needs only a glyph set; could take any of `pixelGlyphs`

## Code rain

Columns of green mirrored katakana with bright heads spread in a ring from a hit point until they fill the screen; the rain parts round a symbol and hides words.

![Glitch at 8.5 s: the screen full of code](code-rain.jpg)

- Where: `2026-12-17-glitch.swift:364` `GlitchRain`, `:335` `glitchLight`, `:351` `glitchCharacter`, `:75` `glitchKana`, `:125` `glitchRainGlyphs`, `:131` `glitchHiddenWords`
- Used in: glitch at 5 to 14 s
- Status: tied to glitch
- To share: the grid is fixed at 26 by 36 cells for 1080 px; everything else can take parameters

## Floating music notes

Named pixel notes float off alternating sides of the cat for every melody note, with a burst of notes on the drops.

![Waves at 14.2 s: the burst of notes on the drop](headphones.jpg)

- Where: `2026-12-09-waves.swift:139` `FloatingNote`, `:149` `floatingNotes`, `:169` `drawNotes`
- Used in: waves at 0 to 3.5 s, 14 to 19.5 s and 34 to 40 s
- Status: tied to waves
- To share: depends on the headphone cup spots and the theme's melody; notes born near the end wrap to the start, which keeps the loop whole

## Falling pixel heart

A 9 by 8 pixel heart pops over the head, beats twice, then drops and shrinks into a gap left for it.

![Pixels at 13.8 s: the heart dropping in as his nose](pixel-heart.jpg)

- Where: `2026-12-18-pixels.swift:179` `pixelsHeart`, `:326` `pixelsDrawHeart`
- Used in: pixels at 13 to 14 s
- Status: tied to pixels
- To share: easy; it uses `pixelPlum` from `picture/captions.swift`

## Thing falls apart into its own pixels

A big pixel object hits the Dock and becomes hundreds of loose pixels, which scatter, bounce with smaller and smaller hops, and go out one by one. The user turned down a first version in big blocks, as they read as bricks.

![Newyear at 2.27 s: the 6 in pixels](number-to-pixels.jpg)

- Where: `2026-12-30-newyear.swift:146` `drawNewYearPixels`
- Used in: newyear at 2 to 3 s
- Status: tied to newyear
- To share: takes its start from `YearNumber`'s blocks and `newYearLean`, and bounces off the side of the number at `newYearLast`; the bounce itself only needs a floor. `opaquePixels` could give it any sprite

## Firework that opens into a face

A burst opens out into a cat's face made of glowing sparks, which laughs, twinkles, then scatters and falls. Small ordinary fireworks go with it.

![Newyear at 8.9 s: his own face in the sky](face-firework.jpg)

- Where: `2026-12-30-newyear.swift:235` `drawNewYearFace`, `:222` `newYearHeads`; `:294` `drawNewYearBurst` for the ordinary ones, which any video can call
- Used in: newyear at 8 to 10.9 s, with small ones at 10.5, 11.5, 12.5 and 13.6 s
- Status: tied to newyear
- To share: reads `NewYearCue` for its times, and needs the 2 heads from `stages/newyear.py`. It draws in video pixels, behind the Dock
