# Camera moves

## Blend between named framings

The camera glides between set framings, easing zoom, x, feet and below together.

![Install at 14.4 s: diving from the Settings window down to the cat](camera-blend.jpg)

- Where: `picture/shot.swift:93` `Camera.blend`; the originals are `2026-12-02-yarn.swift:372` `yarnCamera`, `2026-12-03-install.swift:101` `installBlend`, `2026-12-04-mouse.swift:316` `mouseCamera`, `2026-12-10-lonely.swift:80` `lonelyBlend`, `2026-12-14-typing.swift:102` `typingBlend`, `2026-12-10-band.swift:280` `bandCamera`, `2026-12-11-phase.swift:208` `phaseCamera`
- Used in: yarn at 0.3 to 0.9 s, 5.5 s and 12.6 to 14 s; install at 4 s, 6 to 9.5 s and 14.3 s; mouse at 1 s and 12.8 to 14 s; and through most of lonely, typing, band and phase
- Status: shared in `picture/shot.swift`; the older videos keep their own copies
- To share: already shared; ease `u` before you pass it. Made's `blendCamera`, in 'Dive through a doorway', is better for a big change of zoom

## Dive through a doorway

The camera zooms from 2.3x to 11x into a point at an even speed, so the point stays still as the zoom grows.

![Waves at 3.7 s: diving into a headphone cup](portal-dive.jpg)

- Where: `2026-12-09-made.swift:190` `blendCamera`, `:184` `middleOf`, `:200` `madeCamera`; `2026-12-09-waves.swift:195` `wavesCamera`
- Used in: made at 2.75 s (into the doorway) and 34 to 35.5 s (back out); waves at 3 s and 19 s (into each cup)
- Status: tied to made, borrowed by waves
- To share: needs only `Camera`, `width`, `height` and `screen`; ready to move as it is

## Zoom to one pixel

A push-in from the opening shot until one sprite pixel fills the frame, zooming in log scale while the target pixel slides smoothly to the middle.

![Pixels at 2.5 s: one orange pixel left](log-zoom.jpg)

- Where: `2026-12-18-pixels.swift:99` `PixelsGrid.scale`, `:112` `zoomIn`, `:117` `zoomOut`, `:193` `pixelsCamera`
- Used in: pixels at 0 to 3 s (in), 6 to 8 s (back out to the row) and 18 to 19.5 s (out to the opening)
- Status: tied to pixels
- To share: the centre formula in `pixelsCamera` is the reusable maths for zooming to any point; it also needs the base scale, `1920 / 842`, which is the height of `desktop.webp`

## Hit punch, shake and combo pop

Each hit punches the zoom in and shakes the frame, with an arcade "x1", "x2" popping off the hit and a grey "miss" for a miss.

![Yarn at 4.1 s: the x3 pop](hit-stack.jpg)

- Where: `2026-12-02-yarn.swift:424` to `:439` in `yarnScene`; `2026-12-04-mouse.swift:352` to `:363` in `mouseScene`; `2026-12-08-playfight.swift:394` to `:404` in `playfightOnTheDock`; `2026-12-10-band.swift:280` `bandCamera` (a punch per instrument)
- Used in: yarn at 0, 2, 4, 11, 12.6 and 14 s; mouse on each pounce; playfight on each slap, 4 to 7.5 s; band on each instrument, 0 to 16 s
- Status: tied to each video, built from the shared `punch`, `shake` and `Pop`
- To share: a `hitStack(t, hits:, into:)` helper; only the pop positions belong to each video

## Camera that pulls back with height

The camera widens to the whole screen as the cat goes up, and closes in again as he comes down, keeping clear of the on-screen line.

![Grounded at 12.7 s: pulled back with the cat high on the screen](height-camera.jpg)

- Where: `2026-12-07-grounded.swift:268` `groundedCamera`
- Used in: grounded at 11 to 14 s
- Status: tied to grounded
- To share: no dependencies; ready to move

## Close-up on the eyes

An extreme close-up framed on the face rather than the feet, with a hard punch when the eyes change.

![Sphynx at 8.6 s: aqua eyes open](sphynx-eyes.jpg)

- Where: `2026-12-02-sphynx.swift:129` `eyesClue`, using `Camera(middle: ground - 80)` at zoom 3.7 to 4
- Used in: sphynx at 8 to 10 s
- Status: tied to sphynx
- To share: it is only a `Camera` value, so copy it

## Point of view along the Dock

A low, bobbing camera glides along the Dock through the cat's eyes, with blurred whiskers at the edges of the frame.

![Catman at 10 s: the cat's view along a dark Dock](pov.jpg)

- Where: `2026-12-10-catman.swift:773` `catmanPOVShot`, `:100` `CatmanPOV.dotOut`, `:194` `CatmanDock.drawDots`
- Used in: catman at 8 to 12 s
- Status: tied to catman
- To share: the whiskers are generic; the shot needs catman's night renderer and `CatmanDock`

## Tilt that stops dead

The camera tilts up from a face to claws, speeds up, stops with no ease, and the frame flushes red.

![Catman at 31.2 s: claws over her, red](tilt-red.jpg)

- Where: `2026-12-10-catman.swift:938` `catmanPawUpShot` (tilt `u * u * (1.6 - 0.6 * u)`); the red multiply is in `catmanFilm` at `:609`
- Used in: catman at 30 to 31 s, then silence to 34 s
- Status: tied to catman
- To share: the curve and the red multiply are a few lines each

## Whip pan between cats

A fast pan from one cat to the other with motion blur, between 2 close-ups.

![Timber at 11.1 s: the whip arriving on the calico](whip.jpg)

- Where: `2026-12-14-timber.swift:729` `timberCameraAt` (whip at 11 to 11.3 s)
- Used in: timber at 11 s
- Status: tied to timber
- To share: depends on timber's shot list; copy the pattern

## Stand-off in 2 strips

A western stare-down: 2 close-ups of the same moment, one over the other with a black bar between, each creeping sideways.

![Anvil at 9.55 s: the scissors and Benjie](stand-off.jpg)

- Where: `2026-12-28-anvil.swift:585` `drawStandOff`
- Used in: anvil at 9.28 to 9.7 s, with only the tune playing under it
- Status: tied to anvil
- To share: pass in the 2 cameras. It draws the shot's whole world twice with `drawWorld`, and keeps the lower face above TikTok's caption

## One take, with no cuts

The whole video is one shot of one place. The camera follows what a cat looks at, or drifts off him so something can change where the viewer cannot see it, and ends on the first picture.

![Broccoli at 12.7 s: from her open eye back down to him, and she is gone when the camera pulls out](one-take.jpg)

- Where: `2026-12-30-broccoli.swift:224` `broccoliCamera`, a list of moves, each with its start, end and `Camera`, folded with `Camera.blend`
- Used in: broccoli throughout, with moves of 0.35 to 0.7 s and holds between them
- Status: tied to broccoli
- To share: the fold is 1 line and needs only a list of moves. Give everything one fixed place first, because a cut can hide a prop that moves and one take cannot
