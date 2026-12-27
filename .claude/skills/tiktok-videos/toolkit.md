# Video toolkit

This file lists every reusable part of the posted videos, grouped by what it does on screen. Use it so a new video builds on an old one instead of drawing the same thing again.

Each entry says where the code lives, which videos use it, whether it is shared, and what sharing it would take. The recipes near the end show how whole sequences fit together, with the timing that made them work. The last section ranks the parts most worth moving into shared code.

The file is long, so search it for the effect you want, or read only the section you need. All paths are under `tools/video`. Line numbers drift as files change, so search for the name if a line has moved.

## How to use it

Read this before you plan or build a video. Look for the effect you want first, then reuse or borrow it.

Every `20*.swift` file is compiled into every video, so a video can call any top-level function, type or `Effects` method from another video's file. That makes borrowing cheap, but it has 3 risks:

- the other video's helper often reads that video's own cue enum or Dock positions, so check what it reads before you call it
- a borrowed sprite only exists if your `.sh` runs the same `draw_sprites` step, such as `stages/lonely.py` or the `ictool` icon export
- names are global, so a new function called `arc`, `thud`, `spot`, `move` or `drawRuler` can clash with one that already exists

The skill says to change an older video's file only when the user asks. If you need a part that is tied to an older video, borrow it as it is, or ask the user before moving it into a shared file.

Each entry has:

- Where: the file, line and name
- Used in: which videos use it, and when, in seconds
- Status: shared, meaning it lives in `shared.swift`, `picture/*.swift`, `sound/*.swift` or `lib.sh`, or tied to the video that defines it
- To share: roughly what a move into shared code would need

### Grab a frame of any video

The frame grabs here are single frames at 270 by 480. To grab another, set `FRAME` (the frame number at 30 fps) on the picture binary that `lib.sh` builds:

```bash
FPS=30 FRAME=420 build/video/picture "$PWD" tools/video/desktop.webp glowup build/video/stages | ffmpeg -v error -y -f rawvideo -pix_fmt rgba -s 1080x1920 -i - -frames:v 1 -vf scale=270:480:flags=area -q:v 4 grab.jpg
```

Run the video's script once first, so the binary and the video's sprites exist. The made, waves and vfx videos also read the sound step's `music.wav` and `stems/` from the folder above the sprites. The morph and playfight videos need footage and a photo that are not in the repo, so their entries have no grab.

## Camera moves

### Blend between named framings

The camera glides between set framings, easing zoom, x, feet and below together.

![Install at 14.4 s: diving from the Settings window down to the cat](toolkit/camera-blend.jpg)

- Where: `2026-12-02-yarn.swift:371` `yarnCamera`, `2026-12-03-install.swift:101` `installBlend`, `2026-12-04-mouse.swift:318` `mouseCamera`, `2026-12-10-lonely.swift:80` `lonelyBlend`, `2026-12-14-typing.swift:102` `typingBlend`, `2026-12-10-band.swift:280` `bandCamera`, `2026-12-11-phase.swift:208` `phaseCamera`
- Used in: yarn at 0.3 to 0.9 s, 5.5 s and 12.6 to 14 s; install at 4 s, 6 to 9.5 s and 14.3 s; mouse at 1 s and 12.8 to 14 s; and through most of lonely, typing, band and phase
- Status: tied to each video, copied 7 times
- To share: no dependencies; one `Camera.blend(_:_:_:)` in `picture/main.swift` replaces every copy

### Dive through a doorway

The camera zooms from 2.3x to 11x into a point at an even speed, so the point stays still as the zoom grows.

![Waves at 3.7 s: diving into a headphone cup](toolkit/portal-dive.jpg)

- Where: `2026-12-09-made.swift:190` `blendCamera`, `:184` `middleOf`, `:200` `madeCamera`; `2026-12-09-waves.swift:195` `wavesCamera`
- Used in: made at 2.75 s (into the doorway) and 34 to 35.5 s (back out); waves at 3 s and 19 s (into each cup)
- Status: tied to made, borrowed by waves
- To share: needs only `Camera`, `width`, `height` and `screen`; ready to move as it is

### Zoom to one pixel

A push-in from the opening shot until one sprite pixel fills the frame, zooming in log scale while the target pixel slides smoothly to the middle.

![Pixels at 2.5 s: one orange pixel left](toolkit/log-zoom.jpg)

- Where: `2026-12-18-pixels.swift:99` `PixelsGrid.scale`, `:112` `zoomIn`, `:117` `zoomOut`, `:193` `pixelsCamera`
- Used in: pixels at 0 to 3 s (in), 6 to 8 s (back out to the row) and 18 to 19.5 s (out to the opening)
- Status: tied to pixels
- To share: the centre formula in `pixelsCamera` is the reusable maths for zooming to any point; it also needs the base scale, `1920 / 842`, which is the height of `desktop.webp`

### Hit punch, shake and combo pop

Each hit punches the zoom in and shakes the frame, with an arcade "x1", "x2" popping off the hit and a grey "miss" for a miss.

![Yarn at 4.1 s: the x3 pop](toolkit/hit-stack.jpg)

- Where: `2026-12-02-yarn.swift:424` to `:439` in `yarnScene`; `2026-12-04-mouse.swift:352` to `:363` in `mouseScene`; `2026-12-08-playfight.swift:394` to `:404` in `playfightOnTheDock`; `2026-12-10-band.swift:280` `bandCamera` (a punch per instrument)
- Used in: yarn at 0, 2, 4, 11, 12.6 and 14 s; mouse on each pounce; playfight on each slap, 4 to 7.5 s; band on each instrument, 0 to 16 s
- Status: tied to each video, built from the shared `punch`, `shake` and `Pop`
- To share: a `hitStack(t, hits:, into:)` helper; only the pop positions belong to each video

### Camera that pulls back with height

The camera widens to the whole screen as the cat goes up, and closes in again as he comes down, keeping clear of the on-screen line.

![Grounded at 12.7 s: pulled back with the cat high on the screen](toolkit/height-camera.jpg)

- Where: `2026-12-07-grounded.swift:268` `groundedCamera`
- Used in: grounded at 11 to 14 s
- Status: tied to grounded
- To share: no dependencies; ready to move

### Close-up on the eyes

An extreme close-up framed on the face rather than the feet, with a hard punch when the eyes change.

![Sphynx at 8.6 s: aqua eyes open](toolkit/sphynx-eyes.jpg)

- Where: `2026-12-02-sphynx.swift:129` `eyesClue`, using `Camera(middle: ground - 80)` at zoom 3.7 to 4
- Used in: sphynx at 8 to 10 s
- Status: tied to sphynx
- To share: it is only a `Camera` value, so copy it

### Point of view along the Dock

A low, bobbing camera glides along the Dock through the cat's eyes, with blurred whiskers at the edges of the frame.

![Catman at 10 s: the cat's view along a dark Dock](toolkit/pov.jpg)

- Where: `2026-12-10-catman.swift:773` `catmanPOVShot`, `:100` `CatmanPOV.dotOut`, `:194` `CatmanDock.drawDots`
- Used in: catman at 8 to 12 s
- Status: tied to catman
- To share: the whiskers are generic; the shot needs catman's night renderer and `CatmanDock`

### Tilt that stops dead

The camera tilts up from a face to claws, speeds up, stops with no ease, and the frame flushes red.

![Catman at 31.2 s: claws over her, red](toolkit/tilt-red.jpg)

- Where: `2026-12-10-catman.swift:938` `catmanPawUpShot` (tilt `u * u * (1.6 - 0.6 * u)`); the red multiply is in `catmanFilm` at `:609`
- Used in: catman at 30 to 31 s, then silence to 34 s
- Status: tied to catman
- To share: the curve and the red multiply are a few lines each

### Whip pan between cats

A fast pan from one cat to the other with motion blur, between 2 close-ups.

![Timber at 11.1 s: the whip arriving on the calico](toolkit/whip.jpg)

- Where: `2026-12-14-timber.swift:715` `timberCameraAt` (whip at 11 to 11.3 s)
- Used in: timber at 11 s
- Status: tied to timber
- To share: depends on timber's shot list; copy the pattern

## Transitions

### Hush before the drop

The lights go down through the breakdown while the zoom eases in and the shake builds, then the drop hits with a white flash and the lights snap back.

![Sphynx at 13.7 s: the silhouette in the dark, pushing in](toolkit/breakdown-dim.jpg)

- Where: inline in about 12 videos, for example `2026-12-02-sphynx.swift:152` `lastChance` and `:171` `reveal`, `2026-12-02-yarn.swift:441`, `2026-12-04-mouse.swift:366`, `2026-12-03-music.swift:353`, and the glowup, dangle, replay, grounded, blowup and playfight scenes
- Used in: nearly every video at `Music.breakdown` (13 s) and `Music.drop` (14 s)
- Status: tied to each video, built from the shared `Shot.night`, `flash`, `shake` and `punch`
- To share: a `breakdown(t, shot:, night:, zoom:, shake:)` helper; the usual numbers are night 0.4 to 0.55 from 13 s, then on 14 s a flash of `0.7 * exp(-8 * since)`, night clearing over 0.15 s, shake 26 and punch 0.2 to 0.25

### Flash-forward cold open

Frame 0 shows the climax, then a flash or a rewind takes the video back to the start of the story.

![Timber at 0.3 s: the tree falling in slow motion before the story starts](toolkit/timber-flash-forward.jpg)

- Where: `2026-12-01-cursor.swift:75` `glimpse` (with `Cue.glimpses` at `:28`); `2026-12-14-timber.swift:761` `timberScene` (story time `15 + 0.4 * t` for the first second); `2026-12-17-glitch.swift:688` `glitchScene` (story time `8 + t` for 1.5 s, then a rewind)
- Used in: cursor at 0.5 to 1.5 s (4 quarter-second glimpses, each with a flash and a whoosh); timber at 0 to 1 s; glitch at 0 to 2 s
- Status: tied to each video
- To share: it works because each scene is a function of story time rather than `t`, so the wrapper is 5 lines; a shared `flashForward(from:speed:)` could sit beside `Cut` and `edit` in `picture/film.swift`

### Rewind with rolling white lines

The last few seconds play backwards fast under white lines rolling up the frame, with a flickering dark and a falling square-wave warble.

![Dangle at 4.3 s: rewinding the swing](toolkit/rewind.jpg)

- Where: `2026-12-04-glowup.swift:222` `drawRewind(age:ctx:)`; the scene is drawn at `cue - since * k` in `2026-12-05-dangle.swift:219` `dangleRewinding` (k = 8) and `2026-12-07-grounded.swift:379` `groundedRewinding` (k = 5); the warble is copied in glowup at `:473`, dangle at `:492` and grounded at `:486`
- Used in: glowup at 19.5 to 20 s (back to the old pose for the loop); dangle at 4 to 4.5 s; grounded at 2.5 to 3 s
- Status: tied to glowup, borrowed by dangle and grounded
- To share: move `drawRewind` to `picture/film.swift` and add an `Effects.rewindWarble(at:length:)`; rename it first, because vfx has a different `drawRewind(_:paused:ctx:)`

### Pause sign, then a VHS rewind

The action freezes under a blinking pause sign and scan lines, then plays backwards under a blinking rewind sign, with a tape-stop sound.

![Vfx at 2 s: the rewind sign over the burst playing backwards](toolkit/pause-rewind.jpg)

- Where: `2026-12-08-vfx.swift:255` `drawRewind(_:paused:ctx:)`, `:300` `vfxOpening`, `:311` `vfxRewinding`; the tape stop is at `:573`
- Used in: vfx at 0.5 to 1 s (pause) and 1 to 3.5 s (rewind)
- Status: tied to vfx
- To share: the overlay needs only `width` and `height`; ready to move once renamed

### VHS rewind with a tracking band

The story runs backwards, speeding up, under a rolling tracking band, noise streaks and a "REW" mark.

![Glitch at 1.7 s: rewinding through the code](toolkit/vhs-rewind.jpg)

- Where: `2026-12-17-glitch.swift:609` `GlitchRewind`; the reversed story time is at `:693` to `:695`
- Used in: glitch at 1.5 to 2 s
- Status: tied to glitch
- To share: self-contained; it uses `fps`, `width`, `height` and the shared `drawPixelText`

### Glitch tear

Green and magenta bars knock the frame sideways for 3 frames.

![Glitch at 3 s: the tear](toolkit/glitch-tear.jpg)

- Where: `2026-12-17-glitch.swift:641` `GlitchTear`
- Used in: glitch at 3 s and 5 s
- Status: tied to glitch
- To share: self-contained; ready to move

### Slow motion by remapping the clock

A stretch of action slows to about a quarter speed while the music keeps time, then snaps back on the drop.

![Mouse at 13.3 s: the last leap in slow motion](toolkit/slow-clock.jpg)

- Where: `picture/film.swift:86` `remap` (shared); `2026-12-02-yarn.swift:138` `yarnSpeed`, `:143` `yarnClock`, `:150` `videoTime`; `2026-12-04-mouse.swift:107` `sceneClock`, `:114` `videoTime(sceneClock:)`; replay builds its own at `2026-12-06-replay.swift:262` `replayOld` and `:291` `newWindUp`
- Used in: yarn at 13 to 14 s (the ball at 0.244x); mouse at 12.8 to 14 s; replay at 2 to 14.5 s (a quarter and an eighth); timber's fall (`2026-12-14-timber.swift:115` `timberFall`); typing at 14 to 14.5 s; glitch's leap
- Status: shared in `picture/film.swift` for the forward map; the inverse, from scene time back to video time, is tied to yarn and mouse
- To share: add the inverse beside `remap`, which lets sound effects follow a slowed scene

### Freeze frame and hit stop

The action holds still on contact for a moment, then carries on.

![Replay at 14.1 s: CONTACT, held](toolkit/hit-stop.jpg)

- Where: `2026-12-06-replay.swift:103` `hitStop` (a 0.25 s hold on the strike frame) and `:338` (the freeze in the hush); `2026-12-10-catman.swift:971` `catmanTackleShot` (`min(t, freeze)`)
- Used in: replay at 13 to 14.25 s; catman at 35.35 to 38 s
- Status: tied to replay and catman
- To share: a hold is one `min` or one `remap` key; copy the idea

### Juice ladder

A burst gets 0 to 3 of these, by level: a white flash, a zoom wind-up then punch, and a shake wind-up then shake.

![Vfx at 28.6 s: a level 3 burst](toolkit/juice.jpg)

- Where: `2026-12-08-vfx.swift:92` `withJuice(_:_:boom:level:)`
- Used in: vfx at 0, 14, 22.5, 24.5, 26.5, 28.5, 34 and 40 s
- Status: tied to vfx
- To share: no dependencies; ready to move to `picture/main.swift` as it is

### Colour grade that changes mood

The colour moves between grades, for example from cold and drained to warm and saturated in a third of a second on the drop.

![Lonely at 14.1 s: colour coming back as the calico bursts out](toolkit/burst-out.jpg)

- Where: `picture/film.swift:15` `Grade` with the presets `.dawn`, `.day`, `.dusk` and `.drained`, and `:33` `Grade.mix`; `2026-12-10-lonely.swift:89` to `:96` `lonelySadness` with `lonelySadGrade` and `lonelyHappyGrade`
- Used in: lonely at 14 to 14.35 s, and back to sad at 19.5 to 20 s; typing (lonely's grades); timber (dusk to drained in the slow motion)
- Status: shared in `picture/film.swift`; lonely's 2 grades are tied to lonely and borrowed by typing
- To share: move the 2 lonely grades into `Grade` as presets

### Letterbox bars

Black bars slide in for a sad close-up or a slow-motion stretch, and snap away on the drop.

![Timber at 15.5 s: bars in and the colour drained](toolkit/letterbox-drain.jpg)

- Where: `2026-12-10-lonely.swift:160` `LonelyBars`; `2026-12-14-timber.swift:688` `TimberLetterbox` (with the grade change at `:806` to `:810`); `2026-12-14-typing.swift:134` `typingBars`; `2026-12-10-catman.swift:362` `catmanBars` (fixed, 300 px)
- Used in: lonely at 9 to 14 s; timber at 13 to 16 s; typing at 10.5 to 14 s; catman throughout
- Status: tied to lonely, timber and catman (4 versions)
- To share: one bars layer with an amount, in `picture/film.swift`

### Fast cuts on a heartbeat

Nine cuts, each shorter and tighter than the last, each punching in 6% as it arrives.

![Catman at 27.2 s: claws sliding out](toolkit/fast-cuts.jpg)

- Where: `2026-12-10-catman.swift:886` `catmanCutsShot`, `:53` `CatmanCue.cutTimes`, `:931` `catmanClawFrame`
- Used in: catman at 26 to 30 s
- Status: tied to catman
- To share: a cut list plus a punch is about 10 lines; `Cut` and `edit` in `picture/film.swift` already do the cutting and no video uses them yet

## Effects on the cat

### Coat swap on the beat

The cat changes coat on a beat or a click, with a flash, a hop or punch, and sometimes confetti.

![Cursor at 16.3 s: mid-roulette, a new coat each quarter-beat](toolkit/coat-roulette.jpg)

- Where: `2026-12-01-cursor.swift:203` `roulette` and `:206` `coats`; `2026-12-03-install.swift:605` `installPicks`; `2026-12-04-glowup.swift:331` `verdict` with `glowupCoats` at `:66`
- Used in: cursor at 16 to 18 s; install at 14.5 to 16.5 s (one coat per Settings click); glowup at 15.5 to 17.5 s
- Status: tied to each video, using the shared `Shot.coat`
- To share: a `coatOnBeat(t, times:, coats:, into:)` helper of about 5 lines

### Shiver

The cat jitters one sprite pixel side to side, for purring, cold or a nervous mouse.

![Sphynx at 7.5 s: shivering in falling frost](toolkit/shiver-frost.jpg)

- Where: `Pose.offsetX` alternating each frame, in `2026-12-01-cursor.swift:116` `purr`, `2026-12-02-sphynx.swift:118` `coldClue` and `:151` `lastChance`, and `2026-12-04-mouse.swift:216` `frozen(tremble:)`; the frost is `2026-12-02-sphynx.swift:53` `Frost` and `:60` `drawFrost`
- Used in: cursor at 5 to 6 s; sphynx at 6 to 8 s and 10.6 to 13 s; mouse at 3 to 11 s
- Status: tied to each video
- To share: one line, so copy it; `Frost` is self-contained and ready to move

### Leap arc

A leap that rises fast, hangs at the top and comes down fast, or a plain sine arc in sprite pixels.

![Cursor at 8.1 s: the top of the slow pounce](toolkit/leap-arc.jpg)

- Where: `2026-12-04-mouse.swift:126` `arc`; the slow-middle curve is inline in `2026-12-01-cursor.swift:141` and `2026-12-03-install.swift:520`
- Used in: cursor at 7.6 to 8.5 s; install at 7.5 to 8 s; mouse at 1.6, 7.15, 9.4 and 12.9 s; `arc` is also called by panic, band, phase, christmas and timber
- Status: tied to mouse, borrowed by 5 videos
- To share: no dependencies; move `arc` and a `leapProgress(u)` for the slow-middle curve to `picture/main.swift`

### Fall under gravity with a growing shadow

The cat drops in the fall pose under real gravity, a shadow grows under him, a slide whistle falls, and he hits the Dock crouched in dust.

![Grounded at 13.6 s: falling from the top of the screen](toolkit/gravity-fall.jpg)

- Where: `2026-12-07-grounded.swift:250` `GroundedFall`, `:278` `fallShadow`, `:312` `groundedOnTheDock`, `:469` `Effects.fallWhistle`
- Used in: grounded at 0 to 0.25 s, 8 to 8.5 s, 13.25 to 14 s and 19.75 to 20 s
- Status: tied to grounded
- To share: `GroundedFall` and `fallWhistle` are self-contained; the whistle is split across the loop point

### Balloon inflate in steps

The cat swells wider than tall in 8 hard steps, floats off the Dock and rattles in whole pixels while his shadow shrinks.

![Blowup at 13.9 s: swollen with heart eyes](toolkit/inflate.jpg)

- Where: `2026-12-07-blowup.swift:136` `blowupScale`, `:142` `blowupLift`, `:431` `inflating`
- Used in: blowup at 13.5 to 14 s; vfx calls the same functions
- Status: tied to blowup
- To share: it draws the cat's pixel list scaled about the feet; the cue times must become parameters, and vfx depends on the current names

### Burst into pixels

The cat explodes into oversized pixels that fly out and rain onto the Dock, some stacking on others.

![Blowup at 14.2 s: the burst on the drop](toolkit/pixel-burst.jpg)

- Where: `2026-12-07-blowup.swift:122` `blowupPixels`, `:158` `blowupLanding`, `:177` `blowupLandings`, `:469` `drawScattered`
- Used in: blowup at 14 to 17 s; vfx throughout
- Status: tied to blowup
- To share: a `PixelBurst(pixels:, catX:, boom:, rebuildAt:)` type; vfx needs the current names kept

### Rows fly back home

The scattered pixels arc back into place a row at a time, from the bottom up, with a click per row.

![Blowup at 17.8 s: rows climbing back](toolkit/row-rebuild.jpg)

- Where: `2026-12-07-blowup.swift:84` `BlowupCue.rowStart`, `:149` `blowupSpot`, inside `drawScattered`
- Used in: blowup at 17 to 19 s (0.055 s a row); vfx at 30 to 33 s and 37 s
- Status: tied to blowup
- To share: comes with the burst above

### Crumble into a heap

The deleted cat falls apart pixel by pixel from the top down, heaps on the Dock and fades.

![Glowup at 5.7 s: mid-crumble](toolkit/crumble.jpg)

- Where: `2026-12-04-glowup.swift:177` `drawCrumble`, `:174` `beforePixels`
- Used in: glowup at 5.5 to 6 s
- Status: tied to glowup
- To share: pass in the pixels and the cat's x instead of `beforePixels` and `home`

### Fade out from the edge in

The shadow goes, then the cat's pixels wink out from the furthest in, leaving one pixel on a dark void.

![Pixels at 1.6 s: the cat fading under the grid](toolkit/fade-edge.jpg)

- Where: `2026-12-18-pixels.swift:250` `pixelsDrawFading`, `:222` `pixelsVoidLevel`, `:165` `pixelsCat`
- Used in: pixels at 0.4 to 3 s
- Status: tied to pixels
- To share: needs `opaquePixels` and the grid constants

### Red, green and blue split

One pixel splits into red, green and blue strips, each flaring on a beat and settling to its share of the colour, then they merge back.

![Pixels at 5.2 s: the 3 lights](toolkit/rgb-split.jpg)

- Where: `2026-12-18-pixels.swift:270` `pixelsDrawSubpixels`, `:177` `pixelsOrange`
- Used in: pixels at 4 to 5.7 s
- Status: tied to pixels
- To share: generic once the cell and the colour are parameters

### Cat turning to code

A dark green tint creeps up from the paws with bright pixels flickering in it.

![Glitch at 10.8 s: paws turning to code](toolkit/cat-to-code.jpg)

- Where: `2026-12-17-glitch.swift:585` `drawGlitchCoded` (a transparency layer with a `sourceAtop` fill)
- Used in: glitch at 10 to 14 s
- Status: tied to glitch
- To share: a "tint the bottom rows" recolour; `drawCat`'s mystery silhouette in `picture/main.swift` uses the same trick

### Afterimage trail

Fading copies of earlier poses stay behind the cat, so a fast or slow move shows its path.

![Glitch at 12.4 s: 3 copies trailing the leap](toolkit/afterimage-trail.jpg)

- Where: `2026-12-06-replay.swift:188` `drawGhosts`; `2026-12-17-glitch.swift:564` `GlitchCoded`; the tackle in `2026-12-10-catman.swift:971` `catmanTackleShot`
- Used in: replay at 6.5 to 10 s; glitch at 12 to 13.1 s; catman at 35.2 s
- Status: tied to each video
- To share: `drawGhosts` hard-codes the ginger coat; add a coat parameter and it is ready

### Dangle from the cursor with the app's physics

The cat hangs by the scruff from the cursor; body and legs swing a beat behind, picking 1 of 35 dangle frames.

![Dangle at 1 s: mid-swing](toolkit/dangle-physics.jpg)

- Where: `2026-12-05-dangle.swift:153` `dangleStates`, `:133` `DangleFrames`, `:143` `DangleState`, `:194` `hangingShot`, `:67` `DangleHand`; `2026-12-07-grounded.swift:223` `groundedSwings`
- Used in: dangle at 0 to 4 s and 8 to 20 s; grounded at 5.5 to 8 s, 11 to 13.25 s and 18.5 to 19.75 s
- Status: tied to dangle, borrowed by grounded; `lib.sh` compiles `Kitty/Engine/Dangle.swift` into every picture build for it
- To share: the state loop is copied in the 2 files; a `dangleStates(hand:)` taking a closure that returns nil when not held would replace both

### Rigid cat carried like furniture

The old sitting sprite is lifted stiff, with its shadow stuck in its window, and swings with a wooden clunk at each end.

![Dangle at 6 s: the old stiff pick-up](toolkit/rigid-carry.jpg)

- Where: `2026-12-05-dangle.swift:232` `dangleFurniture`, `:479` `Effects.clunk`; `2026-12-07-grounded.swift:393` `groundedFloating`
- Used in: dangle at 4.5 to 8 s; grounded at 3 to 5.5 s (floating in mid-air)
- Status: tied to dangle and grounded
- To share: the shadow rectangle is copied in both; `clunk` is generic

### Swat on the beat

The paw's strike frame hits exactly on a beat; the cursor drifts beside the cat, gets swatted and flies away.

![Dangle at 16.5 s: she swats the cursor](toolkit/swat-on-hit.jpg)

- Where: `swatClip` and `swatHitsAfter` in `picture/main.swift:344` (shared); `2026-12-06-replay.swift:103` `replaySwatFrame` (the best version, with a hit stop); inline in `2026-12-04-panic.swift:107`, `2026-12-05-dangle.swift:418` and `2026-12-07-grounded.swift:327`, and in `2026-12-07-blowup.swift:288` `barSwat`; the cursor's path after a swat is at `2026-12-05-dangle.swift:78` `afterPutDown` and `2026-12-07-grounded.swift:299`
- Used in: panic at 8 to 12 s; dangle at 16.5 s; grounded at 16.5 s; replay throughout; blowup at 0 to 1.5 s and 20 s
- Status: shared clip; the timing helper is tied to replay
- To share: move `replaySwatFrame` beside `swatClip`; the cursor path could become `swatCursorKeys(at:catX:)`

### Half-hearted swat

The swat played at 1.6 times its normal length, so it looks unenthusiastic.

![Lonely at 7.5 s: a slow swat at the cursor](toolkit/slow-swat.jpg)

- Where: `2026-12-10-lonely.swift:331` `lonelySlowSwat`
- Used in: lonely at 7.5 s; typing
- Status: tied to lonely, borrowed by typing
- To share: one line; a `slowed(clip, by:)` beside `swatClip`

### Cursor that dodges swats

The cursor hovers between 2 cats and jerks away on each swat.

![Lonely at 17 s: the cursor dodging](toolkit/cursor-dodge.jpg)

- Where: `2026-12-10-lonely.swift:485` to `:497` (dodge `14 * exp(-10 * age)`, alternating sides)
- Used in: lonely at 16.5 to 18.6 s
- Status: tied to lonely
- To share: about 6 lines; pass in the hit times and a centre

### Dive into a Dock icon

The cat hops and vanishes into its Dock icon, which squashes with a damped wobble and puffs dust, then bounces once.

![Install at 19.2 s: the icon squashing as the cat goes in](toolkit/icon-dive.jpg)

- Where: `2026-12-03-install.swift:185` `installBounce`, `:191` `installSquash`, `:139` `drawCrittersIcon(squash:)`
- Used in: install at 19.15 s, and 19.5 to 20 s into the loop
- Status: tied to install
- To share: the squash and bounce maths is generic; the icon comes from the `ictool` step in `2026-12-03-install.sh`

### Falling tear

A pixel bead wells under the eye, grows, falls under gravity and splashes into 4 droplets.

![Lonely at 10.7 s: the tear](toolkit/tear.jpg)

- Where: `2026-12-10-lonely.swift:225` `LonelyTear`, `:265` `lonelyLoopTear` (a tear that starts before the loop point and splashes just after)
- Used in: lonely at 9.75 to 10.9 s and 19.7 to 0.375 s; typing at 10.75 to 11.65 s
- Status: tied to lonely, borrowed by typing
- To share: depends only on `spritePixel` and `ground`; ready to move

### Eye roll

The eyes go up, across and down in gaze steps, 4 frames a step, then settle fed up.

![Dino at 6.3 s: the calico mid eye roll](toolkit/eye-roll.jpg)

- Where: `2026-12-16-dino.swift:169` `dinoEyeRoll`, `:174` `dinoCalico`
- Used in: dino at frames 179 to 195
- Status: tied to dino
- To share: a few lines over the shared `Eyes.gaze`

### Yawn, then doze

The cat yawns for half a second, then sleeps with breathing and Zs; 2 cats do it a beat apart.

![Playfight at 18.3 s: both asleep](toolkit/doze.jpg)

- Where: `2026-12-08-playfight.swift:230` `playfightDozing`
- Used in: playfight at 17.25 to 19 s
- Status: tied to playfight
- To share: pass in the yawn length instead of `PlayfightCue.yawnFor`

### Warm pool of light and a rim light

The cats are dark blue except inside a warm pool of light; lightning lifts everything and catches a bright edge on top of them.

![Catman at 24 s: glowing eyes behind the calico in her warm pool](toolkit/warm-pool.jpg)

- Where: `2026-12-10-catman.swift:374` `warmLight`, `:383` `lightMap`, `:402` `CIImage.lit(by:)`, `:408` `CIImage.rimmed`, `:638` `catmanPool`
- Used in: catman throughout; the pool shrinks at 23.5 to 25.5 s and grows back after 54.3 s
- Status: tied to catman
- To share: `lit` and `rimmed` are general `CIImage` extensions for `picture/film.swift`; `lightMap` needs the pool centre as a parameter

### Glowing eyes in the dark

Only the eyes shine while the body is nearly black.

![Catman at 3.3 s: eyes in the dark](toolkit/glowing-eyes.jpg)

- Where: `stages/catman.py:457` `glow()` and `:467` `eyes_only()`, drawn unlit by `Figure.glow` in `2026-12-10-catman.swift`
- Used in: catman at 3 to 12 s, 16.5 to 20 s and 48 to 56 s
- Status: tied to catman
- To share: `glow()` is a generic sprite filter; `picture/film.swift` has no unlit layer yet, so a video outside catman needs one

### Cartoon getaway

The legs spin on the spot, then the cat shoots off the side of the frame, dust hangs, and a crash off screen shakes the frame.

![Catman at 45.6 s: legs spinning](toolkit/legs-it.jpg)

- Where: `2026-12-10-catman.swift:1102` `catmanLegsItShot`
- Used in: catman at 45.35 to 46.6 s
- Status: tied to catman
- To share: about 20 lines that use catman's camera

### Hero reveal and roll over

Two pure white frames reveal a hero shot from a low angle; the sleeper rolls over with a squash and a flip.

![Catman at 48.1 s: the reveal in the rain](toolkit/hero-reveal.jpg)

- Where: `2026-12-10-catman.swift:1173` `catmanGuardShot`; the lighter `-lit` sprites are `stages/catman.py:854` `LIT_SPRITES`
- Used in: catman at 48 to 56.9 s
- Status: tied to catman
- To share: the white frames and the roll-over squash are small ideas to copy

## Particles

### Shared bursts

Dust puffs, confetti, click ripples, pop text and speed lines are ready-made layers that any scene adds with `shot.add(_:)`.

![Install at 15.1 s: confetti on a coat change](toolkit/install-coats.jpg)

- Where: `picture/main.swift:302` `Pop`, `:313` `Ripple`, `:321` `SpeedLines`, `:327` `Dust`, `:336` `Confetti`, `:349` `clicks`
- Used in: almost every video
- Status: shared in `picture/main.swift`
- To share: already shared

### Dust trail behind a run

A puff of pixel dust at the heels every 0.14 to 0.28 s through a run, with speed lines.

![Cursor at 10 s: zoomies](toolkit/dust-trail.jpg)

- Where: `2026-12-01-cursor.swift:158` `zoomies`; `2026-12-03-install.swift:467` `installZoomies`; `2026-12-08-playfight.swift:275` `playfightDust`
- Used in: cursor at 9 to 11 s; coats at 2 to 4 s; install at 4 to 5.6 s; playfight at 14 to 17 s
- Status: tied to each video, built on the shared `Dust`
- To share: a `dustTrail(t, start:, every:, x:)` helper

### Looping snow

Pixel flakes fall at 2 depths; each flake falls a whole number of times per loop, so the loop has no jump.

![Timber at 14.5 s: snow as the tree tips](toolkit/tree-tip.jpg)

- Where: `2026-12-11-christmas.swift:208` `ChristmasSnow`; `2026-12-14-timber.swift:597` `TimberSnow` and `:592` `timberSnowTime` (slows in slow motion, then a flurry catches up so the loop stays whole)
- Used in: christmas and timber, all 20 s
- Status: tied to christmas and timber (2 near copies)
- To share: parameters for the count, the area and a time map

### Snow burst on impact

A bumpy snow line sits on the Dock, and 70 flakes burst up off it when something heavy hits.

![Timber at 16.2 s: the tree hits the Dock](toolkit/snow-puff.jpg)

- Where: `2026-12-14-timber.swift:621` `TimberSnowCover`
- Used in: timber at 16 s
- Status: tied to timber
- To share: the burst takes an origin span and an age, so it is generic

### Flakes past the lens

Big blurred flakes drift across the lens in the close-ups.

![Timber at 9 s: flakes in the paw close-up](toolkit/lens-flakes.jpg)

- Where: `2026-12-14-timber.swift:659` `timberLens`, passed as `Look.foreground` with `foregroundBlur`
- Used in: timber at 0 to 2 s, 6 to 11 s and 15 to 15.75 s
- Status: tied to timber
- To share: easy; it reads only `timberSnowTime` and `TimberCue.end`

### Rain on the glass

Slanted streaks and big beads slide down the screen with trails, over the graded frame.

![Lonely at 4 s: the empty Dock in the rain](toolkit/rain-glass.jpg)

- Where: `2026-12-10-lonely.swift:113` `LonelyRain`, `:154` `lonelyRainAmount`
- Used in: lonely at 0 to 14 s (frozen in the hush) and 19.5 to 20 s; typing
- Status: tied to lonely, borrowed by typing
- To share: the loop periods divide the global `duration`, so it needs a period parameter for 40 or 70 second videos

### Rain past the lens with depth

160 streaks where the near ones are faster, longer and brighter.

![Catman at 48.2 s: heavy rain at the reveal](toolkit/rain-lens.jpg)

- Where: `2026-12-10-catman.swift:490` `drawCatmanRain`
- Used in: catman throughout
- Status: tied to catman
- To share: a plain function of the amount and `t`; merge it with `LonelyRain` into one rain layer

### Personal rain cloud

A pixel cloud pops in, bobs over the cat's head and drips on him.

![Lonely at 7.2 s: the cloud over him](toolkit/rain-cloud.jpg)

- Where: `2026-12-10-lonely.swift:275` `LonelyCloud`; the sprite comes from `stages/lonely.py:87`
- Used in: lonely at 6 to 14 s; typing from 9.75 s
- Status: tied to lonely, borrowed by typing
- To share: takes a centre, head top and age; the sprite needs `stages/lonely.py`

### Lightning

Double-flicker flashes from a table of strikes, a forked bolt for 0.12 s and drifting storm clouds.

![Catman at 12.1 s: the bolt over the Dock](toolkit/lightning.jpg)

- Where: `2026-12-10-catman.swift:628` `catmanFlash` with `CatmanCue.strikes` at `:86`, `:466` `drawBolt`, `:451` `drawClouds`, `:423` `drawSky`; `2026-12-14-typing.swift:144` `typingLightning`
- Used in: catman at 12, 21.3, 35.2, 38 to 44.5, 48, 50.6, 59.5 and 66.8 s; typing at 0.75 s
- Status: tied to catman and typing
- To share: the flash envelope is a pure function of a strike list; the bolt and clouds need catman's camera

### Limp confetti

Six sad confetti pixels that barely leave the cat before flopping onto the Dock.

![Glowup at 14.2 s: one confetti pixel, which is the joke](toolkit/limp-confetti.jpg)

- Where: `2026-12-04-glowup.swift:208` `drawLimpConfetti`
- Used in: glowup at 14.15 s
- Status: tied to glowup
- To share: the origin `spot(12, 15)` must become a parameter

### Props flung by a blast

A prop is shoved aside, then flung off screen by a burst; a phone falls from the paws and flies off.

![Blowup at 14.3 s: everything flung on the drop](toolkit/props-flung.jpg)

- Where: `2026-12-07-blowup.swift:317` `pumpSpot`, `:418` `phoneSpot`, `:337` `drawPump`
- Used in: blowup at 5.5, 12, 13.5 and 14 s
- Status: tied to blowup
- To share: simple ballistic closures tied to blowup's cues

### Things flung off and bouncing

Ornaments arc off a falling tree, bounce down to set spots (each ringing a note), then fly home in an arc.

![Timber at 16.3 s: baubles on the Dock](toolkit/flung-baubles.jpg)

- Where: `2026-12-14-timber.swift:392` `timberBaublePlace` (a lerp plus a `4u(1 - u)` arc and an `exp * abs(sin)` bounce), `:71` `timberRings`
- Used in: timber at 1.15 to 1.45 s, 14 to 16.9 s and 18 to 18.9 s
- Status: tied to timber
- To share: the arc and bounce maths is generic; the spots are timber's

### Glyph burst

Characters fly out of a point under gravity and fade.

![Glitch at 5.2 s: the black cat shatters into characters](toolkit/glyph-burst.jpg)

- Where: `2026-12-17-glitch.swift:443` `drawGlitchBurst`; `:464` `GlitchFront` (glyphs swatted like flies, and the glowing kanji at `:532`)
- Used in: glitch at 0, 0.5, 5, 8, 8.5 and 9.5 s; the kanji at 13 to 14 s
- Status: tied to glitch
- To share: needs only a glyph set; could take any of `pixelGlyphs`

### Code rain

Columns of green mirrored katakana with bright heads spread in a ring from a hit point until they fill the screen; the rain parts round a symbol and hides words.

![Glitch at 8.5 s: the screen full of code](toolkit/code-rain.jpg)

- Where: `2026-12-17-glitch.swift:364` `GlitchRain`, `:335` `glitchLight`, `:351` `glitchCharacter`, `:75` `glitchKana`, `:125` `glitchRainGlyphs`, `:131` `glitchHiddenWords`
- Used in: glitch at 5 to 14 s
- Status: tied to glitch
- To share: the grid is fixed at 26 by 36 cells for 1080 px; everything else can take parameters

### Floating music notes

Named pixel notes float off alternating sides of the cat for every melody note, with a burst of notes on the drops.

![Waves at 14.2 s: the burst of notes on the drop](toolkit/headphones.jpg)

- Where: `2026-12-09-waves.swift:139` `FloatingNote`, `:149` `floatingNotes`, `:169` `drawNotes`
- Used in: waves at 0 to 3.5 s, 14 to 19.5 s and 34 to 40 s
- Status: tied to waves
- To share: depends on the headphone cup spots and the theme's melody; notes born near the end wrap to the start, which keeps the loop whole

### Falling pixel heart

A 9 by 8 pixel heart pops over the head, beats twice, then drops and shrinks into a gap left for it.

![Pixels at 13.8 s: the heart dropping in as his nose](toolkit/pixel-heart.jpg)

- Where: `2026-12-18-pixels.swift:179` `pixelsHeart`, `:326` `pixelsDrawHeart`
- Used in: pixels at 13 to 14 s
- Status: tied to pixels
- To share: easy; it uses `pixelPlum` from `picture/captions.swift`

## Overlays and props

### Dock with a new app icon

The real Dock opens a gap with the Critters icon, its running dot and a hover label.

![Install at 19.7 s: the icon with its Critters label](toolkit/dock-new-icon.jpg)

- Where: `2026-12-03-install.swift:76` `InstallDock`, `:123` `drawInstallDock`, `:139` `drawCrittersIcon`, `:171` `drawDockLabel`, `:200` `installDesktop`
- Used in: install throughout; lonely, typing and dino borrow it
- Status: tied to install, borrowed by 3 videos
- To share: depends on positions measured in `desktop.webp` and on the `ictool` icon step, which `2026-12-10-lonely.sh` and `2026-12-10-catman.sh` copy; a good start for a shared `picture/dock.swift`

### Dock that shrinks when an app quits

A Dock rebuilt from crops of the screenshot loses its Messages icon and closes up, then grows back.

![Grounded at 9.2 s: Messages gone and the Dock closed up](toolkit/dock-shrink.jpg)

- Where: `2026-12-07-grounded.swift:72` `GroundedDock`
- Used in: grounded at 9 to 9.4 s and 18 to 18.4 s; catman borrows its crops
- Status: tied to grounded, borrowed by catman
- To share: split the crops, which can be shared, from grounded's timing

### Dock icon that bounces

An icon cut from the screenshot, with plain Dock pasted over its spot, hops like macOS asking for attention, or squashes and springs.

![Lonely at 12.2 s: the Critters icon at the top of a hop](toolkit/icon-bounce.jpg)

- Where: `2026-12-10-lonely.swift:301` `lonelyIconLift`, `:308` `lonelyIconSquash`; `2026-12-14-typing.swift:302` `typingMessagesIcon` to `:347` `typingDrawIcon`; `2026-12-16-dino.swift:99` `dinoIconLift`, `:109` `dinoMusicIcon`; `2026-12-07-blowup.swift:214` `messagesBounce`; `2026-12-09-made.swift:345` `drawHammer`
- Used in: lonely at 12 to 14 s; typing at 12 to 14 s and 19.5 s; dino on every stomp; blowup at 12 to 14 s; made at 36 to 38.5 s
- Status: tied to each video (5 versions)
- To share: one `dockIcon(rect)` with a lift and a squash, in the shared Dock file above

### Notification badge

A red badge on a Dock icon counts up 1, 3, 8 and on to 99+.

![Blowup at 13.3 s: Messages at 36](toolkit/icon-badge.jpg)

- Where: `2026-12-07-blowup.swift:222` `drawMessages`, `:202` `messagesFrame`
- Used in: blowup at 12 to 14 s
- Status: tied to blowup
- To share: pass in the counts and the bounce times

### Right-click menu

A light macOS context menu pops at the click, with a blue highlight on the chosen row.

![Install at 13.8 s: Settings highlighted](toolkit/context-menu.jpg)

- Where: `2026-12-03-install.swift:222` `drawInstallMenu`, `:216` `installMenuItems`; text by `:149` `installLine` and `:161` `drawInstallLine`
- Used in: install at 13.5 to 13.95 s
- Status: tied to install
- To share: make the items and the highlight parameters

### Settings window

A macOS window springs open with a grid of cat portraits, the chosen one outlined in blue.

![Install at 14.2 s: the window springing open](toolkit/settings-window.jpg)

- Where: `2026-12-03-install.swift:267` `InstallWindow`, `:294` `drawInstallSettings`, `:371` `installChoicePoint`
- Used in: install at 14 to 14.45 s
- Status: tied to install
- To share: the window frame could become `drawMacWindow(frame:title:)`; the cells are the app's

### Message bubbles and typing dots

An iMessage typing bubble pops in with 3 pulsing dots, blue texts grow from their tails, and "Read" fades in under the last.

![Typing at 8 s: "u up" and "I'm bored"](toolkit/message-bubbles.jpg)

- Where: `2026-12-14-typing.swift:192` `typingBubble`, `:211` `typingText`, `:223` `TypingDots`, `:243` `TypingTexts`, `:271` `TypingBrb`
- Used in: typing at 0 to 9.75 s and 18.75 s
- Status: tied to typing
- To share: easy; it uses install's `installLine`

### Code editor that types itself

A dark macOS window with coloured bars for code, typed in at 24 characters a second, with a caret blinking on the beat.

![Playfight at 7.2 s: the editor over the Dock](toolkit/code-editor.jpg)

- Where: `2026-12-08-playfight.swift:312` `PlayfightWork.draw`
- Used in: playfight at 4 to 19 s
- Status: tied to playfight
- To share: take a start time instead of `PlayfightCue.cut`; for real, readable code use the source panel below

### Real source code on screen

A rounded dark panel with a green border shows the repo's own Swift, read from the source as the video renders, coloured like Xcode.

![Made at 6.7 s: the cue enum over the timeline](toolkit/source-code.jpg)

- Where: `2026-12-09-made.swift:216` `sourceLines`, `:227` `excerpt`, `:254` `swiftRuns`, `:286` `codeLine`, `:300` `drawCodeLine`, `:401` `drawCodePanel`; `2026-12-09-waves.swift:407` `splitLine`
- Used in: made at 6, 8, 16 and 28 s; waves at 8, 10 and 23 s
- Status: tied to made, borrowed by waves
- To share: needs `repo` and nothing else from the video; move it with the colours, `swiftKeywords` and `drawMadeTag` into a `picture/code.swift`. Editing lines near the jokes in made's own source changes what made shows

### Highlighted line of code

An orange outline rings the line of a code panel that is playing right now.

![Waves at 12.5 s: the triangle branch lit](toolkit/lit-code.jpg)

- Where: `2026-12-09-waves.swift:464` `litLine`, `:434` `shapeSwitch`
- Used in: waves at 10 to 14 s
- Status: tied to waves
- To share: it hard-codes the panel's top; have `drawCodePanel` return its line rectangles instead

### Dark room inside the code

An Xcode-dark screen with a faint green grid drifting down, faded in once the camera is through the doorway.

![Waves at 4.7 s: the room behind the first note](toolkit/dark-room.jpg)

- Where: `2026-12-09-made.swift:449` `drawRoom`; `2026-12-09-waves.swift:478` `insideness`
- Used in: made at 3 to 33 s; waves at 3.5 to 14 s and 19.5 to 34 s
- Status: tied to made, borrowed by waves
- To share: move it with the `codeBackground` and `codeGreen` colours

### Timeline with cue markers

A 40-second ruler slides in with beat and bar ticks, named cue markers pop up on the beat, and an orange playhead scrubs along it.

![Made at 7.7 s: the markers up](toolkit/timeline.jpg)

- Where: `2026-12-09-made.swift:494` `drawRuler(_:alpha:ctx:)`, `:491` `rulerX`, `:530` `playhead`, `:550` `drawTimeline`
- Used in: made at 4 to 12.4 s
- Status: tied to made
- To share: the markers are made's cue names and the length is fixed at 40 s; rename it first, because vfx has its own `drawRuler`

### The video inside itself

The video's own frame at the playhead's time is drawn into a bordered thumbnail, on-screen lines and all, which scrubs and then grows to full screen.

![Made at 9 s: the thumbnail scrubbing](toolkit/live-preview.jpg)

- Where: `2026-12-09-made.swift:470` `drawPreview`, `:543` `lerp` for rectangles
- Used in: made at 8 to 12.8 s
- Status: tied to made
- To share: take the scene and the on-screen lines as parameters

### Frame split into its layers

The full frame tilts back into a slab, then splits into 5 stacked, labelled layers: desktop, door, cats, glow and on-screen line.

![Made at 14.5 s: the layers bursting apart](toolkit/layer-stack.jpg)

- Where: `2026-12-09-made.swift:579` `slab`, `:587` `stackParts`, `:592` `drawStack`
- Used in: made at 13 to 16 s
- Status: tied to made; it draws through the shared `drawWorld` with `WorldPart` sets
- To share: `slab` is generic; `drawStack` needs a shot and on-screen lines passed in

### Frame rebuilt from a paste log

On black, each part of the frame drops in with an overshoot on the beat, while a log lists each "paste x.png".

![Made at 18.9 s: everything pasted and the log full](toolkit/paste-rebuild.jpg)

- Where: `2026-12-09-made.swift:656` `drawBuild`, `:645` `withFrozenCamera`, `:632` `pasteLog`
- Used in: made at 16 to 19.5 s
- Status: tied to made
- To share: the paste steps are written for one frame; `withFrozenCamera` is the reusable part

### Film strip that speeds up until it plays

The camera zooms into an eye until a pixel grid shows, then shrinks into a film strip of the video's own frames, which speeds up to 30 fps and runs into an "ffmpeg" box.

![Made at 25.5 s: the strip running into ffmpeg](toolkit/film-strip.jpg)

- Where: `2026-12-09-made.swift:757` `drawShownFrame`, `:783` `drawStrip`, `:87` `stripFrame`, `:738` `stripImage`, `:707` `drawMadeFrame`, `:717` `videoContext`
- Used in: made at 20 to 26 s
- Status: tied to made
- To share: take a scene closure; keep the frame cache, because drawing frames within a frame is slow

### Waveform of the real soundtrack

The last 2 seconds of the rendered music scroll past as a waveform, then stop and zoom until each sample is a dot on a stem.

![Made at 31 s: samples as dots](toolkit/waveform-samples.jpg)

- Where: `2026-12-09-made.swift:868` `musicSamples`, `:908` `drawSound`
- Used in: made at 26 to 33 s
- Status: tied to made
- To share: needs the sound step to write `music.wav` first; waves has a near copy of the reader in `stemSamples`

### Standing wave for each note

10 milliseconds of a part's real audio, drawn as a green line that holds still, with the note's name and frequency under it.

![Waves at 32 s: 3 parts added into one wave](toolkit/standing-wave.jpg)

- Where: `2026-12-09-waves.swift:228` `stemSamples`, `:264` `waveStart`, `:275` `waveWindow`, `:280` `drawWave`, `:313` `drawOneWave`, `:324` `drawStacked`, `:333` `drawSum`; `:54` `noteHz`, `:57` `noteName`
- Used in: waves at 4 to 14 s and 20 to 34 s
- Status: tied to waves
- To share: `drawWave` is generic and needs the `stems/` from the sound step; `noteHz` and `noteName` belong in `shared.swift`. Without the stems the waves draw as flat lines, with no error

### Lane of notes

Note blocks scroll past a playhead with pitch as height, each one named and the playing one orange.

![Waves at 4.5 s: the melody's lane](toolkit/note-lane.jpg)

- Where: `2026-12-09-waves.swift:369` `drawLane(_:_:ctx:)`, `:348` `LaneNote`
- Used in: waves at 4 to 14 s and 20 to 26 s
- Status: tied to waves
- To share: rename it first, because music has a different `drawLane`

### Piano roll

A dark panel with a lane per part; notes wait dim, flash white as the playhead hits them and stay lit, with the chord name popping each bar.

![Music at 36 s: all 4 lanes lit](toolkit/piano-roll.jpg)

- Where: `2026-12-03-music.swift:80` `RollLane`, `:133` `notes`, `:172` `drawLane`, `:204` `drawBeats`, `:221` `drawRoll`
- Used in: music throughout, and the numbered beat squares at 2 to 6 s
- Status: tied to music
- To share: it reads `Score` directly; pass the lanes in to show other music

### Row of keys lit by the notes

A row of pixel piano keys, each flashing and pressing down as its note plays, with a pixel crown hopping between keys.

![Panic at 5.5 s: the red C# squeezed in](toolkit/key-row.jpg)

- Where: `2026-12-04-panic.swift:191` `drawKeys`, `:168` `panicNoteNow`, `:165` `crownPixels`, `:156` `panicKeys`
- Used in: panic at 2 to 8 s
- Status: tied to panic
- To share: take a closure that returns the playing note and its age

### Tempo counter

A pixel box reads the tempo, kicking bigger on each beat, then a big red "0 bpm" on the stop.

![Panic at 14 s: 0 bpm](toolkit/bpm-counter.jpg)

- Where: `2026-12-04-panic.swift:261` `drawCounter`, `:252` `panicTempo`
- Used in: panic at 8 to 16 s
- Status: tied to panic
- To share: take the text, the last beat time and a stopped flag

### Heart bar

A pixel progress bar topped by a heart, stuck at one pixel, wobbling when patted, filling on the drop, then draining.

![Blowup at 0.1 s: the first pat](toolkit/heart-bar.jpg)

- Where: `2026-12-07-blowup.swift:181` `drawHeartBar`, `:93` `blowupFill`, `:266` `barWobble`, `:274` `withBar`
- Used in: blowup throughout
- Status: tied to blowup
- To share: `drawHeartBar` is nearly generic; the fill curve is blowup's

### Grid over the sprite

A white grid snaps over the 32 by 32 sprite, each row flashes as it is counted, and the squares spring apart and back.

![Vfx at 5.5 s: rows being counted](toolkit/sprite-grid.jpg)

- Where: `2026-12-08-vfx.swift:146` `drawGrid`, `:104` `drawWhole(apart:lit:)`, `:326` `countGlow`, `:334` `vfxCutOut`
- Used in: vfx at 4 to 8 s and 33 to 35 s
- Status: tied to vfx
- To share: `drawGrid` needs only `home` and `ground`; `drawWhole` walks blowup's pixel list

### Bounding boxes and a pixel ruler

Dashed boxes show the normal and the swollen frame, and a ruler with a plumb line makes each rattle read as one pixel.

![Vfx at 11 s: an inflate step over a ghost, with both boxes](toolkit/bounding-boxes.jpg)

- Where: `2026-12-08-vfx.swift:159` `drawOutline`, `:169` `drawFrames(_:alpha:ctx:)`, `:186` `drawRuler(jitter:alpha:ctx:)`, `:374` `rattleJitter`
- Used in: vfx at 8 to 14 s
- Status: tied to vfx
- To share: `drawOutline` is ready; rename the other 2 first, because made has its own `drawRuler` and `drawFrames`

### Flight arcs and target marks

Each flying square leaves a dotted trail, and squares mark where they will come down before they get there.

![Vfx at 21.7 s: arcs and blinking target marks](toolkit/arcs.jpg)

- Where: `2026-12-08-vfx.swift:201` `drawArcs`, `:221` `drawLandingMarks`, `:397` `vfxArcs` (real speed, then a quarter, then 0.3)
- Used in: vfx at 14 to 22 s and 34 to 37 s
- Status: tied to vfx
- To share: take a list of flights instead of `blowupLandings`

### Scan line for a rebuild

An orange line sweeps up the rows as the pixels fly home.

![Vfx at 32 s: the scan line](toolkit/scan-line.jpg)

- Where: `2026-12-08-vfx.swift:244` `drawScanLine`, `:439` `vfxRebuilding`
- Used in: vfx at 30 to 33 s and 37 s
- Status: tied to vfx
- To share: depends on blowup's row timing

### Physics rods

Dashed rods run from the cursor to the hips to the feet, with orange weights and a fading trail behind the feet.

![Dangle at 9.5 s: the rods](toolkit/physics-rods.jpg)

- Where: `2026-12-05-dangle.swift:279` `drawRods`, `:268` `rodWeights`
- Used in: dangle at 8.25 to 13.3 s
- Status: tied to dangle
- To share: pass in a closure that looks up the physics state

### Grid of sprite frames

Every frame of an animation in a grid, fanning out from the middle, with the frame in use lit orange.

![Dangle at 12 s: 35 ways to dangle](toolkit/frame-grid.jpg)

- Where: `2026-12-05-dangle.swift:320` `drawFrameGrid`
- Used in: dangle at 10.5 to 13 s
- Status: tied to dangle
- To share: make the sprite name and the grid size parameters

### Red marker circle and arrows

A hurried, wobbly red marker loop slams round the cat, then arrows draw on.

![Glowup at 1.6 s: the circle and 3 arrows](toolkit/marker-circle.jpg)

- Where: `2026-12-04-glowup.swift:129` `drawMarkerCircle`, `:107` `drawMarkerArrow`, `:104` `marker`
- Used in: glowup at 0 to 2 s
- Status: tied to glowup
- To share: the arrow is generic; the circle needs a centre and size

### Telestrator lines

Sports-broadcast yellow pen lines draw themselves on: a curved paw path, a wobbly ring, a dashed prediction and a measuring line.

![Replay at 9 s: the paw path and ring](toolkit/telestrator.jpg)

- Where: `2026-12-06-replay.swift:153` `drawTelestrator`, `:170` `drawTelestratorRing`, `:180` `drawMeasure`, `:128` `curve`, `:136` `partOf`
- Used in: replay at 3.1, 7.3, 8.3 and 11.5 s
- Status: tied to replay
- To share: no dependencies; ready to move

### Selection box

The cursor drags a blue editor marquee with marching dashed edges round the cat.

![Glowup at 4.8 s: the box mid-drag](toolkit/selection-box.jpg)

- Where: `2026-12-04-glowup.swift:193` `drawSelection`
- Used in: glowup at 4.5 to 5.5 s
- Status: tied to glowup
- To share: ready to move

### Broadcast replay look

A cool blue tint, faint scan lines and a "REPLAY" badge whose red light blinks on the beat.

![Replay at 2.5 s: the replay look](toolkit/broadcast.jpg)

- Where: `2026-12-06-replay.swift:231` `drawBroadcast`, `:204` `drawReplayBadge`
- Used in: replay at 2 to 14 s
- Status: tied to replay
- To share: pass in a start time and a blink rate

### Film look

The desktop is filmed like a real camera, with each plane blurred on its own, a colour grade, bloom, grain and a vignette.

![Lonely at 11 s: close on the face with the background blurred](toolkit/film-look.jpg)

- Where: `picture/film.swift:45` `Look`, `:186` `film`, `:114` `filmLayer`, `:146` `graded`, `:165` `grained`, `:96` `handheld`; a scene turns it on by setting `shot.look`
- Used in: lonely, band, christmas, phase, timber, typing, dino and glitch; catman reuses its pieces in its own renderer
- Status: shared in `picture/film.swift`
- To share: already shared; `Look.foreground` adds a blurred layer in front of the lens, as timber does

### Night renderer

A dark film with a sky, a far plane on its own camera, the Dock, near cats, glowing eyes, rain, heavy bloom, bars and flashes.

![Catman at 12 s: the whole Dock in a lightning flash](toolkit/night-wide.jpg)

- Where: `2026-12-10-catman.swift:311` `NightShot`, `:512` `catmanFilm`, `:213` `NightCam`, `:241` `Figure`, `:277` `Art`
- Used in: catman throughout; it hides the normal world and draws everything in one `.screen` layer
- Status: tied to catman
- To share: a medium job; the light pool and the Dock are hard-coded, so make them fields, then move it to a `picture/night.swift`

### One thing in colour

The world grades grey and cold while one icon and its bubbles stay in colour with a glow.

![Typing at 6.3 s: Messages in colour, the rest grey](toolkit/one-in-colour.jpg)

- Where: `2026-12-14-typing.swift:359` `TypingLit` (draws a layer again after the grade), `:371` `TypingGlow`, `:121` `typingLook`
- Used in: typing at 0 to 14 s
- Status: tied to typing
- To share: `TypingLit` wraps any layer, so it is ready to move to `picture/film.swift`

### Stage lights

Two coloured beams shine down from the top of the frame and pulse on every kick.

![Phase at 12 s: the lights on the emo drop](toolkit/stage-lights.jpg)

- Where: `2026-12-11-phase.swift:181` `PhaseLights`
- Used in: phase from 10.67 s
- Status: tied to phase
- To share: needs a list of kicks

### Tree lights and a glowing star

Strings of coloured lights twinkle, chase on the beat after the drop and dim for a held chord, and the star swells with a halo.

![Christmas at 9 s: the lights chasing](toolkit/tree-lights.jpg)

- Where: `2026-12-11-christmas.swift:137` `ChristmasTree.drawLights`, `:170` `drawStar`; `2026-12-14-timber.swift:480` `drawTimberLights`, `:458` `drawTimberStar`, `:471` `timberStarGlow`
- Used in: christmas and timber, with the chase from 8 s and the dim at 15 to 16 s
- Status: tied to christmas and timber (copied)
- To share: both hard-code the rows of their tree sprite; take the rows as input

### Bauble that swings on its note

An ornament swings on its hook, with a sparkle, each time its note rings.

![Christmas at 0.1 s: the frame 0 swat](toolkit/bauble-swing.jpg)

- Where: `2026-12-11-christmas.swift:107` `christmasSwing`, `:117` `christmasSparkle`, `:186` `drawBauble`; `2026-12-14-timber.swift:380` `timberSwing`
- Used in: christmas throughout; timber at 0 to 14 s
- Status: tied to christmas, with a copy in timber
- To share: a `swing(hits:t:)` taking times and notes

### Drum kit that reacts

Drums squash and cymbals rock on each hit of the score.

![Phase at 5 s: the kit under her paws](toolkit/drum-kit.jpg)

- Where: `2026-12-11-phase.swift:64` `PhaseDrum`, `:88` `PhaseKit`, `:115` `phaseDrumHits`; sprites in `stages/phase.py`
- Used in: phase throughout
- Status: tied to phase
- To share: the hits come from the shared `RockScore.drums`; otherwise generic

### Prop that tips about a pivot

A tree leans more with each climb, rocks, falls flat and springs back with an overshoot, carrying the cat and its ornaments with it.

![Timber at 14.5 s: the tree tipping](toolkit/tree-tip.jpg)

- Where: `2026-12-14-timber.swift:97` `onTree`, `:124` `timberAngle`, `:106` `timberKeys`, `:115` `timberFall`
- Used in: timber throughout
- Status: tied to timber
- To share: `onTree` needs a pivot parameter; `timberKeys` repeats the shared `path` and `Key`

### Instruments falling into a pile

Each prop drops in with a growing shadow, squashes as it hits, then twitches on its own beats; at the end everything flies off upwards.

![Band at 16.7 s: the full pile](toolkit/instrument-pile.jpg)

- Where: `2026-12-10-band.swift:81` `BandProp`, `:105` `bandProps`, `:145` `bandHeight`, `:160` `BandPile`, `:171` `drawBandProp`, `:201` `BandShadows`; 13 instrument sprites in `stages/band.py`
- Used in: band at 0 to 19.85 s
- Status: tied to band
- To share: make it a layer that takes a list of props and a lift-off time

### Ball of yarn with physics

A pixel yarn ball is lobbed, bounces off the screen edge, rolls with turning threads, and can be dangled by the cursor; its bounces set off the sounds.

![Yarn at 0.8 s: the ball after the first lob](toolkit/yarn-ball.jpg)

- Where: `2026-12-02-yarn.swift:51` `YarnPhysics`, `:63` `YarnBall`, `:160` `flyYarn`, `:232` `drawYarn`, `:268` `eyes(onBall:)`
- Used in: yarn throughout
- Status: tied to yarn
- To share: `flyYarn` needs its controls and length passed in

### Mouse and its hole

A pixel mouse runs, sits up, trembles and runs over the cat, clipped as it enters a hole that irises shut.

![Mouse at 12.1 s: the mouse running over the cat](toolkit/mouse-hole.jpg)

- Where: `2026-12-04-mouse.swift:202` `MouseDrawing`, `:211` `running`, `:216` `frozen`, `:283` `holeFrame`, `:291` `drawMouse`, `:304` `drawHole`
- Used in: mouse throughout; panic borrows the mouse
- Status: tied to mouse, borrowed by panic
- To share: `drawMouse` and `running` are generic; the hole reads mouse's cues

### Door that swings and slams

A pixel wooden door stands on the Dock with code in the doorway and green light spilling out; it swings, slams and creaks.

![Made at 1.2 s: the door open on the code](toolkit/door.jpg)

- Where: `stages/door.py:35` `door`; `2026-12-09-made.swift:123` `madeDoorKeys`, `:132` `madeDoorOpening`, `:332` `drawSpill`, `:314` `drawDoorwayCode`, `:367` `madeDoorShot`
- Used in: made at 0.5, 1.5, 2.5, 34 and 38.5 s
- Status: tied to made
- To share: `door.py` is standalone; the spill and doorway use made's spots

### Giant eye close-up

One huge eye fills the frame, blinks and narrows, with the sleeping calico reflected in the pupil.

![Catman at 1 s: the eye](toolkit/eye-closeup.jpg)

- Where: `2026-12-10-catman.swift:689` `catmanEyeShot`, `:717` `catmanReflection`; `stages/catman.py:618` `draw_eye`, `:593` `fur`
- Used in: catman at 0 to 3 s and 26 to 30 s
- Status: tied to catman
- To share: the eye generator takes openness and pupil, but only for ginger and calico

### Fight behind a sleeping cat

The sleeper stays sharp in front while behind her, out of focus, a cartoon dust cloud with limbs jolts at random.

![Catman at 41.8 s: the fight behind her](toolkit/fight-behind.jpg)

- Where: `2026-12-10-catman.swift:1056` `catmanFightShot`; `stages/catman.py:517` `fight`
- Used in: catman at 38 to 45 s
- Status: tied to catman
- To share: the cloud sprite could take any 2 cats; the shot needs the night renderer

### Signal in the sky and a big title

A beam throws a glowing circle with a silhouette onto the clouds, then a huge outlined pixel title slams in with an overshoot.

![Catman at 64.2 s: the title](toolkit/cat-signal.jpg)

- Where: `2026-12-10-catman.swift:1283` `catmanSignalShot`, `:1322` `catmanDrawSignal`, `:1357` `catmanTitle`, `:1383` `catmanNapLine`; `stages/catman.py:788` `signal`
- Used in: catman at 57 to 70 s
- Status: tied to catman
- To share: `catmanTitle` is a reusable big outlined title given text and a position

### Exclamation pop

A pixel "!" pops over a cat that wakes with a start.

![Typing at 14.6 s: the "!" as she drops onto him](toolkit/surprise-pop.jpg)

- Where: `2026-12-14-typing.swift:283` `TypingSurprise`
- Used in: typing at 14.5 s
- Status: tied to typing
- To share: the position is fixed; make it a parameter

### Real photo with pixel Zs

A photo of the real cats fills the frame with a slow push-in, and the app's pixel Zs rise from each real head. No grab: the photo is not in the repo.

- Where: `2026-12-08-playfight.swift:72` `PlayfightPhoto`, with `drawZs` at `:113`
- Used in: playfight at 0 to 4 s and 19 to 20 s
- Status: tied to playfight
- To share: `drawZs` is generic apart from 2 sprite names; the photo, its focus point and the wall stretch must become parameters

### Phone footage that flattens into the render

Phone footage of the real Mac warps to straight-on while it cross-fades into the same take, rendered. No grab: the footage is not in the repo.

- Where: `2026-12-05-morph.swift:392` `drawMorphFootage`, `:133` to `:187` the homography maths, `:192` `Pixels`; `morph/track.swift`
- Used in: morph at 2 to 2.5 s and 18.5 to 19 s
- Status: tied to morph
- To share: a large job tied to one filmed take; the homography maths is generic

### Cat on a real keyboard

The cat stands on the keys of a real MacBook in a photo or phone video, lit by the room and leaning like the screen, as if he hopped out of it. It finds the keyboard by reading its key labels, so it works from any camera position, and it follows a moving camera frame by frame. No grab: the photos are not in the repo.

- Where: `keyboard.sh` and `keyboard/`: `calibrate.swift` reads the labels, `track.swift` follows the camera, `geometry.swift` holds the camera and the card the cat is drawn on, `render.swift` the light and shadows, `act.swift` the app's pat, jump and pounce on the beat; `sound/keyboard.swift` scores a clip with the theme and the act's `pounce` and `pop` effects, from the cues the render writes
- Used in: no posted video yet
- Status: shared, a standalone tool; a video's script can run it on its footage and use the output as a background
- To share: already shared; it draws one cat, so a video with several needs `draw` called once for each

## On-screen lines

### Title captions

No box: the plain words small and bold, the highlighted word big in pixel bands from near white to the highlight colour, with a plum outline and a hard drop shadow. The big word's letters drop in one by one, and after the drop alternate letters hop on each beat. A sparkle off the last big word flares on the beat.

![Date test at 14.6 s: catfished in the title look](toolkit/title-captions.jpg)

- Where: `picture/title-captions.swift` `TitleRow` (rows and sizes), `PixelCaptions.drawTitle`, and the bold font `titleGlyphs`
- Used in: no posted video yet; opt in with `PixelCaptions(..., style: .title)`
- Status: shared in `picture/title-captions.swift`
- To share: already shared; the bold font covers both cases, digits and `! ' + , . = ?`, and other characters fall back to the thin regular font

### Impact captions and hits

Pixel captions jolt on each hit, slam in oversized for an impact, and pulse on the kicks once the music is back.

![Yarn at 14 s: AIR SWAT](toolkit/impact-caption.jpg)

- Where: `picture/captions.swift:164` `PixelCaptions` (hits from `:235`, the kick pulse at `:242`, the 1.45x impact at `:261`)
- Used in: every video since yarn
- Status: shared in `picture/captions.swift`
- To share: already shared; the pulse assumes 120 bpm, so phase and dino set `pulseFrom` past the end to turn it off

### Word colours and the heart glyph

Chosen words take their own colour, and a pixel heart glyph can sit in an on-screen line.

![Pixels at 5.3 s: red, green and blue, each in its colour](toolkit/caption-colours.jpg)

- Where: `picture/captions.swift:295` (the `colours` lookup) and `:87` (the heart in `pixelGlyphs`)
- Used in: pixels at 4 s and 8 s
- Status: shared in `picture/captions.swift`
- To share: already shared

### Empty on-screen line to clear the screen

An empty on-screen line takes the box away for a big moment or a busy overlay.

![Grounded at 13.6 s: no on-screen line during the fall](toolkit/gravity-fall.jpg)

- Where: `2026-12-07-grounded.swift:440`, `2026-12-07-blowup.swift:543`, `2026-12-03-install.swift:695` and `:701`
- Used in: grounded at 13 and 18.5 s; blowup at 12 s; install at 13.5 s
- Status: shared in `picture/captions.swift`
- To share: already shared

### On-screen lines built a syllable at a time

The on-screen line builds "DI", "DINO", "DINOSAUR" on each syllable of a sound, every line an impact.

![Dino at 0.8 s: DINOSAUR](toolkit/syllable-caption.jpg)

- Where: `2026-12-16-dino.swift:229` `dinoCaptionLines`, `:244`
- Used in: dino throughout
- Status: tied to dino
- To share: the pattern is generic; the frame cues are dino's

### Serif subtitles

White Georgia subtitles with a shadow fade in and out, like a documentary, before the pixel captions take over.

![Lonely at 0 s: "my desktop cat slept all day"](toolkit/subtitles.jpg)

- Where: `picture/film.swift:265` `georgiaLine`, `:281` `drawLine`, `:292` `drawSubtitle`, `:308` `drawLowerThird`; `2026-12-10-lonely.swift:179` `LonelySubtitle`; `2026-12-14-typing.swift:154` `typingSubtitles`, `:160` `TypingSubtitle`
- Used in: lonely at 0 to 14 s; typing at 0 to 12.75 s
- Status: shared in `picture/film.swift`, but no video calls `drawSubtitle` or `drawLowerThird`; lonely and typing each have their own copy
- To share: give `drawSubtitle` size, italic and fade parameters, then both copies can use it

### Pixel tags

A small cream pixel box with plum pixel text, for labels such as "before", "after", a tempo or a view count.

![Glowup at 18.5 s: before and after](toolkit/pixel-tags.jpg)

- Where: `2026-12-04-glowup.swift:84` `drawTag`; `2026-12-04-panic.swift:177` `drawPixelBox`; `2026-12-06-replay.swift:204` `drawReplayBadge`; `2026-12-09-made.swift:431` `drawMadeTag`
- Used in: glowup at 18 s; panic at 2 to 16 s; blowup at 5.75 to 14 s; replay at 2 to 14 s; made and waves throughout
- Status: tied to each video (4 versions)
- To share: they use only `pixelBoxPath` and `drawPixelText`, so merge them into one `drawPixelTag` in `picture/captions.swift`

### Label slammed across the bars

A one-line pixel caption slams in at 1.5x across the edge of the top bar.

![Catman at 36.2 s: PLOT TWIST!](toolkit/plot-twist.jpg)

- Where: `2026-12-10-catman.swift:1039` `catmanPlotTwistLabel`, `:1043` `catmanPlotTwist`
- Used in: catman at 36 to 37.85 s
- Status: tied to catman
- To share: a `PixelCaptions` used as a label; copy it

### System font text

Plain SF text for macOS mock-ups such as menus, labels and windows.

![Install at 13.8 s: menu text](toolkit/context-menu.jpg)

- Where: `2026-12-03-install.swift:149` `installLine`, `:161` `drawInstallLine`; `2026-12-03-music.swift:154` `drawRollText`
- Used in: install; music; typing borrows `installLine`
- Status: tied to install and music
- To share: merge them into `picture/film.swift`, next to the serif `georgiaLine`

## Sprite tricks

Sprites only a video needs come from a Python script that its `.sh` runs in `draw_sprites`, as the skill says. These are the tricks those scripts and the scenes use.

### Sprite to a list of pixels

Reads a sprite's opaque pixels with their colours, so each pixel can move on its own. It is what the crumble, the burst and the pixels video are built on.

![Glowup at 5.7 s: the crumble, built on it](toolkit/crumble.jpg)

- Where: `2026-12-04-glowup.swift:151` `opaquePixels`
- Used in: glowup at 5.5 s; blowup (`blowupPixels` at `2026-12-07-blowup.swift:122`); pixels (`2026-12-18-pixels.swift:168`); timber repeats the read in `timberHead` at `2026-12-14-timber.swift:163`
- Status: tied to glowup, borrowed by 2 videos
- To share: trivial; move it next to `sprite()` in `picture/main.swift`

### Build a pose shape by shape

The new pose appears one body part a beat, each with a dust puff, then the face, then the full coat.

![Glowup at 8.1 s: half built](toolkit/shape-build.jpg)

- Where: `stages/glowup.py:64` `Partial`, `:80` `STAGES`, `:83` `build`; `2026-12-04-glowup.swift:293` `rebuilding`, `:68` `buildSpots`
- Used in: glowup at 6 to 11 s
- Status: tied to glowup
- To share: `Partial` works with any pose module in `tools/art` that draws through `Canvas`; `build` patches names in the sleeping pose only

### Rebuild a sprite row by row

The first row pops in cell by cell, then the other rows fill alternately up and down, slow then racing, each cell popping with a white flash.

![Pixels at 10.5 s: half the rows filled](toolkit/row-fill.jpg)

- Where: `2026-12-18-pixels.swift:132` `fillTimes`, `:76` `rowOrder`, `:89` `rowStart`, `:94` `rowLength`, `:302` `pixelsDrawFilling`, `:232` `pixelsDrawGrid`
- Used in: pixels at 6 to 13 s
- Status: tied to pixels
- To share: generic for any 32-pixel sprite; the start cell and the gap kept for the nose become parameters

### Old version of a sprite from git

The cat exactly as the app drew it before a redesign, read from an old commit of the art script.

![Replay at 3.8 s: the old swat, short of the cursor](toolkit/old-sprite.jpg)

- Where: `stages/replay.py:26` (runs `git show` on an old `tools/art/cat/sitting.py` and executes it); `stages/glowup.py:39` `before` (the old pose typed in as constants)
- Used in: replay at 2 to 6 s; glowup at 0 to 6 s and 18 to 20 s
- Status: tied to replay and glowup
- To share: the git approach in `replay.py` is the reusable one; a `stages/old.py <commit> <module> <function>` helper would cover both

### Props stamped onto a pose

A prop such as a bike pump or a phone is stamped into the cat's paws, and the cat ducks as he pushes; heart eyes replace the eyes.

![Blowup at 8.3 s: the pump in his paws](toolkit/props-stamped.jpg)

- Where: `stages/blowup.py:81` `stamp`, `:97` `pumping`, `:89` `phone`, `:24` `EYE_HEARTS`, `:62` `PUMP`
- Used in: blowup at 6 to 12 s, 13 to 13.5 s and 19 s
- Status: tied to blowup
- To share: `stamp` is 6 lines; move it to `tools/art/pixels.py`

### Silhouette that changes shape

A black silhouette with glowing eyes grows bigger ears a step per beat, then a thinner tail, until it is another breed.

![Sphynx at 3.5 s: the third ear step](toolkit/mystery-shape.jpg)

- Where: `stages/main.py` (shapes part way between 2 coats); `2026-12-02-sphynx.swift:73` `clueSprite`, `:99` `shapeClues`; the shared `Shot.mystery` draws the silhouette
- Used in: sphynx at 2.5 to 5 s and 19.55 s
- Status: tied to sphynx; the silhouette is shared in `picture/main.swift`
- To share: `stages/main.py` could take any 2 coats as arguments

### Costume by repainting outside the face

Every frame of an animation is repainted as a costume, such as a dinosaur onesie, leaving an oval for the face.

![Dino at 1 s: the onesie](toolkit/dino-costume.jpg)

- Where: `stages/dino.py:47` `costume`, used through `Pose.sprite` at `2026-12-16-dino.swift:151`
- Used in: dino throughout
- Status: tied to dino
- To share: generic for any animation

### Hair over the head

An emo side fringe and eyeliner sit over the sit and knead frames, with a flick on some beats.

![Phase at 13.4 s: the fringe](toolkit/emo-fringe.jpg)

- Where: `stages/phase.py:160` `fringe`, drawn at `2026-12-11-phase.swift:239` to `:245`
- Used in: phase from 10.67 s, with flicks at 13.33 and 15 s
- Status: tied to phase
- To share: fits only the sit and knead heads

### Hats that stay on the head

A Santa hat and antlers stay on the cats' heads through every pose and rotation, and the hat can fly from one cat to the other.

![Timber at 17 s: the hat on the calico's antlers](toolkit/headwear.jpg)

- Where: `2026-12-14-timber.swift:163` `timberHead` (finds the top of the head in the sprite's pixels), `:195` `Headwear`, `:203` `timberHeadPoint`, `:212` `drawHeadwear`, `:562` `TimberHeadwear`; `stages/timber.py:186` `shaded`, `:219` `HAT`, `:260` `ANTLERS`
- Used in: timber throughout, with the toss at 14 to 16.6 s and 19 to 19.6 s
- Status: tied to timber
- To share: a strong candidate for `picture/main.swift`, since it needs only `sprite()` and `Pose`; the sprites would move to a shared stage

### Masks and capes

A mask with tall ears and a 4-frame billowing cape, drawn as filled shapes for any pose.

![Catman at 48.1 s: the mask and cape](toolkit/hero-reveal.jpg)

- Where: `stages/catman.py:65` `shape`, `:136` to `:185` masks, `:188` to `:246` capes, `:88` `padded`
- Used in: catman throughout
- Status: tied to catman
- To share: `shape` and the cape generators are general costume tools for `tools/art`

### Sad eyes and a frown

Drooping lids, brimming eyes and a downturned mouth, and the sleeping pose with its eyes open.

![Lonely at 8.5 s: teary eyes under the cloud](toolkit/sad-eyes.jpg)

- Where: `stages/lonely.py:31` `EYE_SAD`, `:40` `EYE_TEARY`, `:49` `MOUTH_FROWN`, `:99` `lying`; `2026-12-10-lonely.swift:210` `LonelySadEyes`
- Used in: lonely at 3.75 to 14 s; typing
- Status: tied to lonely, borrowed by typing through `2026-12-14-typing.sh`
- To share: ginger only; move the sprites to the app's art or `stages/main.py`

### New poses from old ones

A sprite turned a quarter so the cat dives head first, and a flat sploot made from the walking frames.

![Typing at 19.4 s: the calico diving back into Messages](toolkit/dive-back.jpg)

- Where: `stages/typing.py:54` `turned_down`, `:39` `SPLOOT`
- Used in: typing at 2.25 to 3.5 s and 19.25 to 19.5 s
- Status: tied to typing
- To share: `turned_down` is 3 lines for `stages/main.py`

### Carried by the scruff

The cat hangs limp from the cursor and swings; the back legs and tail lag the swing, and the eyes are flat and fed up.

![Install at 2.3 s: at full sway](toolkit/scruff-carry.jpg)

- Where: `stages/install.py` (`SWINGS`, `EYE_FED_UP`); `2026-12-03-install.swift:424` `installCarry`
- Used in: install at 2 to 3.5 s
- Status: tied to install
- To share: draws only the ginger coat

### Headphones and an outline

Headphones over the cheeks, with any sprite ringed in the outline colour.

![Waves at 14.2 s: bopping in headphones](toolkit/headphones.jpg)

- Where: `stages/waves.py:49` `headphones`, `:34` `outline`; `2026-12-09-waves.swift:130` `bop`, `:208` `wavesGinger`
- Used in: waves at 0 to 3.5 s, 14 to 19.5 s and 34 to 40 s
- Status: tied to waves
- To share: `outline` belongs in `tools/art/pixels.py`

## Sound effects

Sounds have no picture, so these entries have no grabs. Every `Effects` method in any video's file can already be called from any other video. Unless a row says shared, a sound is tied to the video that defines it.

| Sound | What it sounds like | Where | Used by |
|---|---|---|---|
| `swipe`, `click`, `pop`, `tick`, `whoosh`, `blip` | a paw swish, a mouse click, a rising bubble, a short tick, a noise sweep, a chiptune note | `sound/main.swift:191` to `:221`, shared | nearly every video |
| `purr`, `pounce`, `zoomies`, `sigh`, `sparkle` | a pulsing rumble; wiggle ticks, a leap and a thud; a whoosh and paw ticks; a sleepy fall; 4 rising blips | `sound/main.swift:227` to `:252`, shared | 3 to 15 videos each |
| `thud` | a body hitting the Dock, 130 to 40 Hz | `2026-12-04-mouse.swift:551`; copies in `glitchThud` and inline in about 8 videos | 12 videos |
| `squeak`, `patter`, `skid`, `hiss`, `growl` | a mouse chirp, tiny feet, a skid, a cat hiss, a low growl | `2026-12-04-mouse.swift:527` to `:565` | mouse, panic, catman |
| `sting` | dun, dun, DUN over timpani | `2026-12-04-mouse.swift:574` | mouse, panic, typing |
| drumroll | ticks speeding up into the drop | inline in `2026-12-02-sphynx.swift:272`, `2026-12-02-yarn.swift:519`, `2026-12-04-glowup.swift:450`, `2026-12-05-dangle.swift:506`, `2026-12-06-replay.swift:477` | 5 videos |
| rewind warble | a falling square wave under a rewind | inline in glowup `:473`, dangle `:492`, grounded `:486` | 3 videos |
| crunch, zip, sad horn | a crunch with pixel patter; a falling zip; a 2-note party horn | `2026-12-04-glowup.swift:435`, `:426`, `:460`; `2026-12-07-blowup.swift:604` | glowup, blowup |
| `slowSwipe`, `bonk`, `clunk`, `fallWhistle` | a slowed swipe, a bonk, a wooden clunk, a falling slide whistle | `2026-12-06-replay.swift:446`, `2026-12-07-blowup.swift:564`, `2026-12-05-dangle.swift:479`, `2026-12-07-grounded.swift:469` | one video each |
| `vfxWhine`, `vfxBoom` | a rising, wobbling whine into a burst, with more parts at higher levels | `2026-12-08-vfx.swift:546`, `:556` | vfx |
| `creak`, `slam` | wooden clicks that speed up and slow; a thud, a knock and a latch | `2026-12-09-made.swift:1058`, `:1063` | made |
| `timberCreak`, `timberCrack`, `timberCrash`, `timberSpring` | creaking wood, a crack, a heavy crash, a cartoon spring | `2026-12-14-timber.swift:858` to `:897` | timber |
| `drip`, `rain`, `rumble` | rising drips, band-passed rain, low thunder | `2026-12-10-lonely.swift:647`, `:652`, `:666`; `catmanRain` and `catmanThunder` at `2026-12-10-catman.swift:1728` and `:1740` | lonely, typing, catman |
| catman's sounds | breathing, snore, claw scrape, growl, sigh, 8-bit chip, ta-da, slap, scrabble, far crash, yawn | `2026-12-10-catman.swift:1755` to `:1861` | catman |
| glitch's sounds | code hum, scatter, rewind squeal, skipping record, stutter, shatter, glass tink, rise, rumble, hush tone, snap back | `2026-12-17-glitch.swift:821` to `:924` | glitch |
| `dinoStomp` | a boom, tick and pop | `2026-12-16-dino.swift:254` | dino |
| projector ticks | a tick for every frame that crosses the middle of the strip | `2026-12-09-made.swift:1107` | made |

### Music tricks

The music can do more than play the theme. These are the ways videos have changed it:

- chase music that speeds up from 120 to 200 bpm and stops dead: `2026-12-04-mouse.swift:39` `MouseCue.beat`, `:399` `ChaseScore`, `:411` `addChase`, `:516` `mouseSoundtrack`; panic builds it a step at a time in `2026-12-04-panic.swift:332` `panicSoundtrack`, with a riser and a crash. `addChase` hard-codes mouse's miss time
- paste part of one track into another with 3 ms fades: `Track.mix` at `2026-12-03-music.swift:411`, called by mouse, panic, vfx, made, waves, band, catman and phase
- one part at a time, then all together: `2026-12-03-music.swift:425` `musicVideoSoundtrack`
- the theme twice for a 40-second video, with parts muted or played on another wave: `2026-12-08-vfx.swift:613`, `2026-12-09-made.swift:1020`, `2026-12-09-waves.swift:569`, `:540` `slowMelody`, `:553` `shapeMelody`
- the theme slowed to 80 bpm in F minor on recorded piano and strings: `2026-12-10-lonely.swift:541` `lonelySoundtrack`, also played by typing
- real silences, a sour music box, a drone, a heartbeat, climbing strings and an orchestral hit: `2026-12-10-catman.swift:1420` `catmanMusicGate`, `:1446` `catmanSour`, `:1489` `catmanDrone`, `:1526` `catmanHeartbeat`, `:1544` `catmanClimb`, `:1565` `catmanHit`
- each band part starts as its instrument arrives: `2026-12-10-band.swift:351` `bandSoundtrack` with `BandLineup` in `sound/band.swift`
- a hush with only the glockenspiel, and extra notes where ornaments hit: `christmasTheme(hush:rings:)` at `sound/christmas.swift:59`, shared
- the theme crunched, reversed, tape-stopped and slowed to match the picture: `2026-12-17-glitch.swift:730` `glitchMusicRead`, `:750` `glitchMusic`
- no music, so a TikTok sound can be added at posting: set `music=false` in the `.sh`, as `2026-12-16-dino.sh` does

## Timing and structure

### Beat grid that speeds up

Swats, hits and notes come closer together as the tempo ramps, from a closed formula for a linear tempo ramp.

![Panic at 8.9 s: swatting on the speeding beat](toolkit/tempo-ramp.jpg)

- Where: `2026-12-04-panic.swift:52` `PanicCue.beat`, `:54` `PanicCue.swats`; `2026-12-04-mouse.swift:39` `MouseCue.beat`
- Used in: panic at 8 to 14 s; mouse at 2 to 14 s
- Status: tied to panic and mouse
- To share: a `TempoRamp(from:to:over:)` type in `shared.swift`

### Hits taken from the score

The cat swats and the props bounce on the exact notes of the music, because the picture reads the same score as the sound.

![Phase at 5 s: her paws on the drum hits](toolkit/drum-kit.jpg)

- Where: `shared.swift` `ChristmasScore.at(bar:step:)` and `RockScore.drums` (shared); `2026-12-11-christmas.swift:94` `christmasNotes`, `:99` `christmasSwats`; `2026-12-11-phase.swift:74` `phaseKit`, `:115` `phaseDrumHits`
- Used in: christmas, phase and timber
- Status: the scores are shared in `shared.swift`; the hit lists are tied to each video
- To share: generic once the hit list is a parameter

### Frame-exact cues for a TikTok sound

Every cue is a frame number measured from a sound added at posting, so the mouth opens on each syllable and stomps hit on the beat.

![Dino at 3.8 s: rawr](toolkit/lip-sync.jpg)

- Where: `2026-12-16-dino.swift:31` `DinoCue`, `:132` `dinoMouth`
- Used in: dino, all 251 frames
- Status: tied to dino
- To share: the frame ranges for the mouth and the on-screen line are a generic pattern

### Loop seams

The last frames wind up the first frame's action, so the replay starts mid-hit with no jump.

![Grounded at 0 s: already falling on frame 0](toolkit/loop-seam.jpg)

- Where: `clipFrame(swatClip, t - duration + swatHitsAfter)` in `2026-12-01-cursor.swift:233`, `2026-12-02-coats.swift:152` and `2026-12-02-sphynx.swift:206`; `2026-12-03-music.swift:374` `loopCrashLead` and `:378` `loopCrash`; bursts at a negative age in `2026-12-03-install.swift:392` to `:418`; `2026-12-05-dangle.swift:153` (the physics run from the last pick-up); grounded's first fall starts at the last let-go minus the length; `2026-12-10-lonely.swift:265` `lonelyLoopTear`; `2026-12-10-band.swift:222` (a leap at 19.75 s that comes down at 0.5 s)
- Used in: nearly every video
- Status: tied to each video
- To share: a `loopSwat(t)` helper for the common swat case

### Borrowing another video's scenes

The coats video plays the cursor video's scenes again with other coats at other times.

![Coats at 9 s: the black cat mid-pounce, from the cursor video](toolkit/reused-shots.jpg)

- Where: `2026-12-02-coats.swift:164` `coatsScene`, calling cursor's `zoomies`, `pounce`, `pat` and `purr`
- Used in: coats at 2 to 13 s
- Status: tied to coats
- To share: it works because every file compiles together; it is the cheapest way to make a new video from an old one

### Chase worked out a tick at a time

Two cats run to each end of the Dock in turn, the second following a set gap behind, a little faster, turning when the first turns.

![Playfight at 15.7 s: the chase](toolkit/chase.jpg)

- Where: `2026-12-08-playfight.swift:146` `PlayfightChase`, `:219` `playfightRunning`
- Used in: playfight at 14 to 17 s
- Status: tied to playfight
- To share: a type that takes the start positions, the waypoints, the speeds and the gap

### Replay of a log from the app

The render plays back a real session of the app tick for tick, from a log of every pose. No grab: it needs the footage.

- Where: `2026-12-05-morph.swift:89` `morphTake`, `:120` `morphTick`, `:62` `MorphCue.takeTime`; `morph/take.jsonl` from `scripts/film.sh`
- Used in: morph throughout
- Status: tied to morph
- To share: the log parser is generic; the positions are the filming Mac's

## Recipes

Each recipe is a sequence that worked, with the parts it uses and its timing. The times are seconds into the video.

### Zoom into one pixel and rebuild (pixels)

![Pixels at 13.8 s: the heart dropping in](toolkit/pixel-heart.jpg)

Parts: zoom to one pixel, fade out from the edge in, red green and blue split, rebuild a sprite row by row, falling pixel heart, word colours.

The real sprite is hidden from 0.4 s and replaced by cells drawn in desktop points, with the eyes baked in, so the camera can zoom into them. The camera zooms in log scale while holding the start pixel still, and a dark void fills over the desktop as the cells fade furthest first. Each cell's fill time is worked out once: the first row fills as the pull-back brings it into 80% of the frame, the other rows alternate up and down, and the 2 nose cells never fill. The heart drops into that gap as the real sprite comes back, with a flash, shake and confetti. The sound reads the same fill times: a tick per first-row cell and a blip per row.

Timing: punch at 0; fade from 0.4; "zoom." at 2 and "enhance." at 2.5; alone at 3; red, green and blue at 4, 4.5 and 5; merge at 5.5; pull-back and the first row at 6; rows from 8; "32 x 32" at 11; heart pops at 13 and beats at 13 and 13.25; heart drops at 13.5; nose at 14 with "464 squares", flash 0.6, shake 24 and punch 0.12; grid gone by 14.5; desktop back at 18, opening framing by 19.5; grid fades back in to match frame 0.

### Delete and rebuild (glowup)

![Glowup at 8.1 s: half built](toolkit/shape-build.jpg)

Parts: red marker circle and arrows, selection box, sprite to a list of pixels, crumble into a heap, build a pose shape by shape, coat swap on the beat, limp confetti, pixel tags, rewind with rolling white lines, drumroll, sad horn.

The old pose is mocked with the marker, then the cursor drags a selection round the cat and deletes it with a shake, flash and crunch, and the pixels crumble. Every beat after that, the next part-built sprite swaps in with a dust puff at that part, a 0.07 punch and a blip one step up F major. The zoom creeps from 2.4 to 2.65, so the long build never looks still.

Timing: sits at 2 and 3, slumps at 2.5 and 3.5; cursor in at 4; drag from 4.5 to 5; delete at 5.5; parts at 6, 6.5, 7, 7.5, 8 and 9 (blips 72, 74, 76, 77, 79 and 84); face at 10; coat at 11; breathing at 12; drumroll at 13; "marginally" at 14 with the horn at 14.25; coats at 15.5 to 17.5; side by side at 18; rewind at 19.5 into the loop.

### Instant replay (replay)

![Replay at 14.1 s: contact](toolkit/hit-stop.jpg)

Parts: swat on the beat, slow motion by remapping the clock, freeze frame and hit stop, broadcast replay look, telestrator lines, afterimage trail, old version of a sprite from git, drumroll.

2 full-speed swats are too fast to read, then a cut to a REPLAY badge. The old swat plays at a quarter speed and pauses on its paw while a measuring line shows the gap. A flash cut goes to the new swat at an eighth speed with ghosts and a traced paw path, then a closer angle. At the breakdown everything freezes and the badge blinks 4 times faster. On the drop the full-speed swat hits with a 0.25 s hold, confetti, flash 0.7 and punch 0.25.

Timing: swats at 0 and 1.5; replay at 2; old paw pauses at 3 with the measure at 3.1; carries on at 4.5; cut at 6; slow wind-up from 6.5; paw path at 7.3; ring at 8.3; second angle at 10; prediction line at 11.5; freeze at 13; contact at 14, held to 14.25; back to the opening at 14.5; the last swat hits at 20, which is frame 0.

### Inflate, burst and rebuild (blowup)

![Blowup at 14.2 s: the burst](toolkit/pixel-burst.jpg)

Parts: props stamped onto a pose, pixel tags, Dock icon that bounces, notification badge, balloon inflate in steps, burst into pixels, rows fly back home, heart bar.

Views climb on each quarter-beat through the hush while he taps the phone and the badge counts up. He inflates in steps, floats, then bursts on the drop. The pixels rain down, the bar drains, and the rows rebuild from the bottom up with a click each.

Timing: climb from 12; double take at 12.5 and 12.75; taps at 13 to 13.375; inflate at 13.5; float at 13.75; burst at 14; drain at 15; rebuild from 17, 0.055 s a row; whole at 19.

### Effects added one at a time (vfx)

![Vfx at 34.5 s: every overlay at once](toolkit/everything-at-once.jpg)

Parts: pause sign then a VHS rewind, juice ladder, grid over the sprite, bounding boxes, flight arcs and target marks, scan line, whine and burst sounds.

It opens 0.1 s after a burst so frame 0 is not white, freezes, and rewinds. The same burst then plays 4 times, a bar each, with one more level of juice and sound each time and an on-screen line naming what was added. On the second drop every overlay plays at once, and the cat swells again so the loop starts on the burst.

Timing: pause at 0.5; rewind at 1; grid at 4; bursts at 22.5, 24.5, 26.5 and 28.5; hush at 33; burst at 34; whole at 37; swells again at 39.5.

### Chase that stops dead (mouse)

![Mouse at 14 s: the last leap at the hole](toolkit/chase-stop.jpg)

Parts: beat grid that speeds up, mouse and its hole, leap arc, slow motion by remapping the clock, critter sounds, sting.

The beats on the tempo ramp set every pounce and swat. The mouse runs over the cat, the last bar goes to slow motion, and the mouse slips into the hole on the drop as the music cuts to silence under the sting. Then the mouse sneaks back out for the loop. Panic tells the same story in 4 captioned steps, adding a key row and a tempo counter.

Timing: chase from 2; climb at 11.5; slow from 12.78; miss at 14; hiss at 15; theme back at 16; eyes in the hole at 19; mouse out at 19.4.

### Sad to happy on the drop (lonely)

![Lonely at 14.1 s: the calico bursting out](toolkit/burst-out.jpg)

Parts: film look, rain on the glass, letterbox bars, serif subtitles, sad eyes, rain cloud, falling tear, Dock icon that bounces, colour grade that changes mood, shared bursts.

The rain freezes in the hush, the icon hops, squashes and bursts, and on the drop the grade snaps from drained to warm in 0.35 s. The bars, rain and subtitles vanish at the same moment and the pixel captions take over. At the end the colour drains again, and a tear that starts at 19.7 s splashes after the loop. Typing reuses all of this with message bubbles, and deepens the grade the longer he waits.

Timing: icon hops from 12; hush at 13 with a heartbeat at 13 and 13.5; squash at 13.75; burst at 14; calico down at 14.5; swats at 15 to 17.75; curl up at 18; push in at 19.5.

### Flash-forward, rewind and snap back (glitch)

![Glitch at 14 s: the snap back to the desktop](toolkit/glitch-snap.jpg)

Parts: flash-forward cold open, VHS rewind with a tracking band, glitch tear, code rain, glyph burst, cat turning to code, afterimage trail, glitch's sounds and music.

Frame 0 is the story at 8 s, deep in the code, rewound back to 5 s, then a hard cut to 2 s. The music follows the same map: crunched, reversed, clean, tape-stopped, silent, crunched, slowed, silent, clean.

Timing: flash-forward 0 to 1.5; rewind 1.5 to 2; walks at 2 and 3 with a tear at 3; swat and shatter at 5; screen full by 7.5; paws turn from 10; a column pours at 11; slow leap at 12 to 13; kanji at 13; snap back at 14.

### Tree falls in slow motion (timber)

![Timber at 15.5 s: the slow fall with bars](toolkit/letterbox-drain.jpg)

Parts: flash-forward cold open, prop that tips about a pivot, things flung off and bouncing, letterbox bars, colour grade that changes mood, hats that stay on the head, snow burst on impact, timber's sounds, a hush in the Christmas theme.

The story is a function of story time, so frame 0 plays it from 15 s at 0.4x. The lean builds with each climb, then the fall is remapped slow through the hero close-up and fast into the crash, while the snow slows and catches up. The hush leaves only the glockenspiel, and the baubles ring Gm7 notes as they hit.

Timing: flash-forward 0 to 1; climbs at 3 and 5; reach at 8; whip at 11; grab at 12; slow, drain and bars at 13; hush at 13.5; crack at 14; hero shot at 15 to 15.75; crash at 16; hat on her at 16.6; swat at 18; upright at 18.9; hat home at 19.6.

### Clue by clue reveal (sphynx)

![Sphynx at 14.2 s: SPHYNX!](toolkit/sphynx-reveal.jpg)

Parts: silhouette that changes shape, shiver, close-up on the eyes, hush before the drop, drumroll, rising chimes.

A silhouette changes one clue every 2 s, each with a chime a step higher. The breakdown darkens with a drumroll, then the drop bursts confetti in full colour. It turns back into a mystery at the end for the loop.

Timing: clues at 2, 4, 6 and 8; ears at 2.5, 3 and 3.5; tail at 4.5 and 5; aqua eyes at 8.55; wiggle at 10.6; drumroll at 13; reveal at 14; lights off at 19.55.

### Air swat in slow motion (yarn)

![Yarn at 14 s: AIR SWAT](toolkit/impact-caption.jpg)

Parts: ball of yarn with physics, hit punch and combo pop, slow motion by remapping the clock, hush before the drop, impact captions, drumroll.

The fifth bat sends the ball straight up. The breakdown runs the ball's clock at 0.244x with the lights down while the camera pushes in. The cat dashes under and hops to meet it on the drop, with the biggest hit of the video.

Timing: bat at 12.625; slow from 13 to 14; air swat at 14; bored at 15.

### Right-click to Settings (install)

![Install at 15.1 s: a new coat with confetti](toolkit/install-coats.jpg)

Parts: right-click menu, Settings window, blend between named framings, coat swap on the beat, impact captions.

The cat wakes in the breakdown, and the cursor right-clicks it and picks Settings. The window springs open on the drop, then the camera dives to the cat as each portrait click swaps its coat with confetti and a rising pop.

Timing: right-click at 13.5; choose at 13.875; window at 14; close-up at 14.3; clicks at 14.5, 15, 15.5, 16 and 16.5; close at 16.75.

### Into the code and back out (made)

![Made at 34.1 s: the big slam](toolkit/big-slam.jpg)

Parts: door that swings and slams, dive through a doorway, dark room inside the code, real source code on screen, timeline with cue markers, the video inside itself, frame split into its layers, frame rebuilt from a paste log, film strip, waveform of the real soundtrack.

The door swings open on code, the cat slams it, then paws it open, and the camera dives through. Inside, each explainer hands on to the next: the timeline's preview grows to full screen, tilts into a slab and bursts into layers on the drop, then is pasted back together. A zoom into an eye leads to the film strip, which runs into ffmpeg. On the second drop the camera pulls back out and every cat slams the door.

Timing: swing at 0.5; slam at 1.5; paw at 2.5; dive at 2.75; timeline from 4; preview grows at 12; slab at 13; layers burst at 14; pastes at 16 to 18.5; zoom into the eye at 20; strip at 22, full speed at 24; sound from 26; out at 33; big slam at 34; creak back to frame 0 at 38.5.

### Notes as waves (waves)

![Waves at 12.5 s: the triangle branch lit](toolkit/lit-code.jpg)

Parts: dive through a doorway, dark room, standing wave for each note, lane of notes, highlighted line of code, floating music notes.

The melody's first bar plays as a square wave, then the same notes as a triangle, over only the drums and the riser. The wave's tag and the lit line of code switch with the sound.

Timing: square at 10; triangle at 12; hush at 13; drop back to ginger at 14.

### Heartbeat to plot twist (catman)

![Catman at 35.4 s: the tackle, frozen](toolkit/tackle-freeze.jpg)

Parts: fast cuts on a heartbeat, tilt that stops dead, freeze frame, label slammed across the bars, catman's music tricks.

Cuts timed to a heartbeat get tighter while the strings climb. The tilt stops dead on the claws with a red flush and total silence. The tackle hits on an orchestral hit and freezes, and the 8-bit ta-da and the label arrive over the frozen frame.

Timing: cuts from 26 to 29.7; tilt at 30; red at 31; silence from 30 to 35.2; paw down at 34; tackle at 35.2; freeze at 35.35; plot twist at 36; fight from 38.

### The pile builds, then flies off (band)

![Band at 19.7 s: everything flying off](toolkit/pile-flies.jpg)

Parts: instruments falling into a pile, hit punch, eye glances (`2026-12-10-band.swift:232` `glance`), air drums, leap that wraps the loop.

An instrument drops in each time a new part starts, and the camera widens as the pile grows. On the last snare fill everything flies off, 0.02 s apart, and the bass drum falls back in for frame 0.

Timing: instruments at 0, 0.5, 1, 2, 4, 4.5, 6, 8, 8.5, 10, 13, 14 and 16; air drums at 8 to 12; lift-off at 19.5; the bass drum falls from 19.7.

### Photo, then pixels, then the photo (playfight)

![Playfight at 4 s: the cut into the slaps](toolkit/slap-hits.jpg)

Parts: real photo with pixel Zs, hit punch, code editor that types itself, chase worked out a tick at a time, yawn then doze.

The real photo carries the hook with a punch and shake on frame 0. A whoosh into a flash cut arrives mid-slap on the pixel cats. After the chase on the drop they doze off, and a flash and shake return to the same photo framing, so the last frame leads into frame 0.

Timing: hook at 0; cut at 4 (flash 0.5, shake 18); pull back to the editor at 6; stare at 13; chase at 14 to 17; yawns at 17.25 and 17.75; photo at 19.

### Epic, then the truth (duel)

![Duel at 6 s: she floats over him, across the moon](toolkit/duel-moon.jpg)

Parts, all in `2026-12-27-duel.swift`:

- `duelBackdrop` puts any part of the wallpaper behind a shot at any zoom, so the mountains stand low behind the Dock
- `DuelCat` darkens a cat to a silhouette, lights it from a point, cuts it off at the Dock's edge or spins it
- `drawDuelMoon`, `drawDuelPetals` and `drawDuelSpark` draw a pixel moon, blossom that can slow down or be blown away, and a hit's starburst
- `drawDuelIcons` lifts and tips the Dock's own icons, with bare glass left in their places
- `duelSnap` snaps the zoom in on a cut

The film look, bars, moon and gong build up a fight, and a hard cut at 16 s drops all of them at once for a locked-off desktop and one tick of sound. The look comes back over the last 0.6 s, so frame 0 is already in the film.

Timing: slaps at 0, 0.5, 1 and 1.5; dark at 2.25; blows at 4, 4.5 and 5; the leap from 5.6 to 6.5; the Trash at 8; cuts at 10, 11, 11.5, 12 and every quarter second to 13; hush at 13; clash at 14; truth at 16; he sits at 18.

### Theme built part by part (music)

![Music at 40.1 s: the drop, every part](toolkit/music-together.jpg)

Parts: piano roll, music tricks (one part at a time), hush before the drop, loop seams.

Each part plays alone on its own lane while the cat moves to it: kneads to the tempo, sways to the chords, swats the drums, sings the tune. Then everything plays from bar 5, the roll dims in the breakdown and pulses on the drop.

Timing: tempo at 2; chords at 6; arpeggio at 14; drums at 18; bass at 22; tune at 26; together at 34; breakdown at 39; drop at 40; outro at 43.

## Worth sharing first

None of these has moved. Changing an older video's file needs the user's agreement, so this is a proposal for the user to pick from. The list is ranked by how many videos would use the part and how little work the move is:

1. `Camera.blend`, into `picture/main.swift`. It is copied in 7 videos and needs nothing from any of them, so one function replaces every copy.
2. Mouse's sound effects (`thud`, `squeak`, `patter`, `hiss`, `growl`, `sting`), into `sound/main.swift`. `thud` has 12 callers and about 8 inline copies, and the shared `pounce` has its own copy of it.
3. `opaquePixels`, into `picture/main.swift`. It is the basis of every pixel effect (crumble, burst, the pixels video), and timber repeats it.
4. `arc` and the slow-middle leap curve, into `picture/main.swift`. Five other videos call `arc` from the mouse video's file.
5. `Track.mix`, into `sound/main.swift`. Eight other videos call it from the music video's file.
6. A drumroll and a rewind warble, as `Effects` methods. They are copied 5 times and 3 times, with no dependencies.
7. The hush before the drop, as a helper over `Shot`. About 12 videos repeat the same lines with slightly different numbers.
8. The code explainer kit from made (source panels, pixel tags, the dark room, the doorway dive), into a `picture/code.swift`. Waves already borrows almost all of it, so the next explainer video would start with it.
9. A Dock kit (`InstallDock`, the Dock crops, an icon with a lift and a squash), into a `picture/dock.swift`. Five videos cut icons from the screenshot their own way.
10. Lonely's film pieces (rain, bars, subtitles, tear), into `picture/film.swift`. Typing borrows them, catman has copies, and `drawSubtitle` there is unused because lonely wrote its own.

Before moving any of these, rename the clashing names: `drawRewind`, `drawRuler`, `drawFrames` and `drawLane` each exist in 2 videos with different meanings.
