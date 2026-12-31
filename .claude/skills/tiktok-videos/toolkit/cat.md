# Effects on the cat

## Coat swap on the beat

The cat changes coat on a beat or a click, with a flash, a hop or punch, and sometimes confetti.

![Cursor at 16.3 s: mid-roulette, a new coat each quarter-beat](coat-roulette.jpg)

- Where: `2026-12-01-cursor.swift:203` `roulette` and `:206` `coats`; `2026-12-03-install.swift:605` `installPicks`; `2026-12-04-glowup.swift:331` `verdict` with `glowupCoats` at `:66`
- Used in: cursor at 16 to 18 s; install at 14.5 to 16.5 s (one coat per Settings click); glowup at 15.5 to 17.5 s
- Status: tied to each video, using the shared `Shot.coat`
- To share: a `coatOnBeat(t, times:, coats:, into:)` helper of about 5 lines

## Shiver

The cat jitters one sprite pixel side to side, for purring, cold or a nervous mouse.

![Sphynx at 7.5 s: shivering in falling frost](shiver-frost.jpg)

- Where: `Pose.offsetX` alternating each frame, in `2026-12-01-cursor.swift:106` `purr`, `2026-12-02-sphynx.swift:118` `coldClue` and `:145` `lastChance`, and `2026-12-04-mouse.swift:214` `frozen(tremble:)`; the frost is `2026-12-02-sphynx.swift:53` `Frost` and `:60` `drawFrost`
- Used in: cursor at 5 to 6 s; sphynx at 6 to 8 s and 10.6 to 13 s; mouse at 3 to 11 s
- Status: tied to each video
- To share: one line, so copy it; `Frost` is self-contained and ready to move

## Leap arc

A leap that rises fast, hangs at the top and comes down fast, or a plain sine arc in sprite pixels.

![Cursor at 8.1 s: the top of the slow pounce](leap-arc.jpg)

- Where: `picture/motion.swift:65` `arc` (shared); the slow-middle curve is inline in `2026-12-01-cursor.swift:141` and `2026-12-03-install.swift:520`
- Used in: cursor at 7.6 to 8.5 s; install at 7.5 to 8 s; mouse at 1.6, 7.15, 9.4 and 12.9 s; `arc` is also called by panic, band, phase, christmas and timber
- Status: `arc` is shared in `picture/motion.swift`; the slow-middle curve is tied to cursor and install
- To share: no dependencies; add a `leapProgress(u)` for the slow-middle curve beside `arc`

## Fall under gravity with a growing shadow

The cat drops in the fall pose under real gravity, a shadow grows under him, a slide whistle falls, and he hits the Dock crouched in dust.

![Grounded at 13.6 s: falling from the top of the screen](gravity-fall.jpg)

- Where: `2026-12-07-grounded.swift:250` `GroundedFall`, `:278` `fallShadow`, `:312` `groundedOnTheDock`, `:469` `Effects.fallWhistle`
- Used in: grounded at 0 to 0.25 s, 8 to 8.5 s, 13.25 to 14 s and 19.75 to 20 s
- Status: tied to grounded
- To share: `GroundedFall` and `fallWhistle` are self-contained; the whistle is split across the loop point

## Balloon inflate in steps

The cat swells wider than tall in 8 hard steps, floats off the Dock and rattles in whole pixels while his shadow shrinks.

![Blowup at 13.9 s: swollen with heart eyes](inflate.jpg)

- Where: `2026-12-07-blowup.swift:136` `blowupScale`, `:142` `blowupLift`, `:431` `inflating`
- Used in: blowup at 13.5 to 14 s; vfx calls the same functions
- Status: tied to blowup
- To share: it draws the cat's pixel list scaled about the feet; the cue times must become parameters, and vfx depends on the current names

## Burst into pixels

The cat explodes into oversized pixels that fly out and rain onto the Dock, some stacking on others.

![Blowup at 14.2 s: the burst on the drop](pixel-burst.jpg)

- Where: `2026-12-07-blowup.swift:122` `blowupPixels`, `:158` `blowupLanding`, `:177` `blowupLandings`, `:469` `drawScattered`
- Used in: blowup at 14 to 17 s; vfx throughout
- Status: tied to blowup
- To share: a `PixelBurst(pixels:, catX:, boom:, rebuildAt:)` type; vfx needs the current names kept

## Rows fly back home

The scattered pixels arc back into place a row at a time, from the bottom up, with a click per row.

![Blowup at 17.8 s: rows climbing back](row-rebuild.jpg)

- Where: `2026-12-07-blowup.swift:84` `BlowupCue.rowStart`, `:149` `blowupSpot`, inside `drawScattered`
- Used in: blowup at 17 to 19 s (0.055 s a row); vfx at 30 to 33 s and 37 s
- Status: tied to blowup
- To share: comes with the burst above

## Crumble into a heap

The deleted cat falls apart pixel by pixel from the top down, heaps on the Dock and fades.

![Glowup at 5.7 s: mid-crumble](crumble.jpg)

- Where: `2026-12-04-glowup.swift:177` `drawCrumble`, `:174` `beforePixels`
- Used in: glowup at 5.5 to 6 s
- Status: tied to glowup
- To share: pass in the pixels and the cat's x instead of `beforePixels` and `home`

## Fade out from the edge in

The shadow goes, then the cat's pixels wink out from the furthest in, leaving one pixel on a dark void.

![Pixels at 1.6 s: the cat fading under the grid](fade-edge.jpg)

- Where: `2026-12-18-pixels.swift:250` `pixelsDrawFading`, `:222` `pixelsVoidLevel`, `:165` `pixelsCat`
- Used in: pixels at 0.4 to 3 s
- Status: tied to pixels
- To share: needs `opaquePixels` and the grid constants

## Red, green and blue split

One pixel splits into red, green and blue strips, each flaring on a beat and settling to its share of the colour, then they merge back.

![Pixels at 5.2 s: the 3 lights](rgb-split.jpg)

- Where: `2026-12-18-pixels.swift:270` `pixelsDrawSubpixels`, `:177` `pixelsOrange`
- Used in: pixels at 4 to 5.7 s
- Status: tied to pixels
- To share: generic once the cell and the colour are parameters

## Cat turning to code

A dark green tint creeps up from the paws with bright pixels flickering in it.

![Glitch at 10.8 s: paws turning to code](cat-to-code.jpg)

- Where: `2026-12-17-glitch.swift:585` `drawGlitchCoded` (a transparency layer with a `sourceAtop` fill)
- Used in: glitch at 10 to 14 s
- Status: tied to glitch
- To share: a "tint the bottom rows" recolour; `drawCat`'s mystery silhouette in `picture/cat.swift` uses the same trick

## Afterimage trail

Fading copies of earlier poses stay behind the cat, so a fast or slow move shows its path.

![Glitch at 12.4 s: 3 copies trailing the leap](afterimage-trail.jpg)

- Where: `2026-12-06-replay.swift:188` `drawGhosts`; `2026-12-17-glitch.swift:564` `GlitchCoded`; the tackle in `2026-12-10-catman.swift:971` `catmanTackleShot`
- Used in: replay at 6.5 to 10 s; glitch at 12 to 13.1 s; catman at 35.2 s
- Status: tied to each video
- To share: `drawGhosts` hard-codes the ginger coat; add a coat parameter and it is ready

## Dangle from the cursor with the app's physics

The cat hangs by the scruff from the cursor; body and legs swing a beat behind, picking 1 of 35 dangle frames.

![Dangle at 1 s: mid-swing](dangle-physics.jpg)

- Where: `2026-12-05-dangle.swift:153` `dangleStates`, `:133` `DangleFrames`, `:143` `DangleState`, `:194` `hangingShot`, `:67` `DangleHand`; `2026-12-07-grounded.swift:223` `groundedSwings`
- Used in: dangle at 0 to 4 s and 8 to 20 s; grounded at 5.5 to 8 s, 11 to 13.25 s and 18.5 to 19.75 s
- Status: tied to dangle, borrowed by grounded; `lib.sh` compiles `Kitty/Engine/Dangle.swift` into every picture build for it
- To share: the state loop is copied in the 2 files; a `dangleStates(hand:)` taking a closure that returns nil when not held would replace both

## Rigid cat carried like furniture

The old sitting sprite is lifted stiff, with its shadow stuck in its window, and swings with a wooden clunk at each end.

![Dangle at 6 s: the old stiff pick-up](rigid-carry.jpg)

- Where: `2026-12-05-dangle.swift:232` `dangleFurniture`, `:479` `Effects.clunk`; `2026-12-07-grounded.swift:393` `groundedFloating`
- Used in: dangle at 4.5 to 8 s; grounded at 3 to 5.5 s (floating in mid-air)
- Status: tied to dangle and grounded
- To share: the shadow rectangle is copied in both; `clunk` is generic

## Tied up with string

The mouse runs rings round the calico, in front of her and then behind, and each lap leaves a loop of string on her.

![Silent at 5.3 s: the mouse in front of her, with the lower loop on](tied-up.jpg)

- Where: `2026-12-26-silent.swift:249` `silentSneak`; the string is drawn by `stages/silent.py:158` `calico`
- Used in: silent at 5 to 5.5 s
- Status: tied to silent
- To share: the lap is a cosine for x and the sign of the sine for in front or behind, which works for anything that circles a cat; the first loop is the tied sprite clipped to its lower rows

## Swat on the beat

The paw's strike frame hits exactly on a beat; the cursor drifts beside the cat, gets swatted and flies away.

![Dangle at 16.5 s: she swats the cursor](swat-on-hit.jpg)

- Where: `picture/cat.swift:142` `swatClip` and `:144` `swatHitsAfter` (shared); `2026-12-06-replay.swift:103` `replaySwatFrame` (the best version, with a hit stop); inline in `2026-12-04-panic.swift:107`, `2026-12-05-dangle.swift:418` and `2026-12-07-grounded.swift:327`, and in `2026-12-07-blowup.swift:288` `barSwat`; the cursor's path after a swat is at `2026-12-05-dangle.swift:78` `afterPutDown` and `2026-12-07-grounded.swift:299`
- Used in: panic at 8 to 12 s; dangle at 16.5 s; grounded at 16.5 s; replay throughout; blowup at 0 to 1.5 s and 20 s
- Status: shared clip; the timing helper is tied to replay
- To share: move `replaySwatFrame` beside `swatClip`; the cursor path could become `swatCursorKeys(at:catX:)`

## Half-hearted swat

The swat played at 1.6 times its normal length, so it looks unenthusiastic.

![Lonely at 7.5 s: a slow swat at the cursor](slow-swat.jpg)

- Where: `2026-12-10-lonely.swift:331` `lonelySlowSwat`
- Used in: lonely at 7.5 s; typing
- Status: tied to lonely, borrowed by typing
- To share: one line; a `slowed(clip, by:)` beside `swatClip`

## Cursor that dodges swats

The cursor hovers between 2 cats and jerks away on each swat.

![Lonely at 17 s: the cursor dodging](cursor-dodge.jpg)

- Where: `2026-12-10-lonely.swift:485` to `:497` (dodge `14 * exp(-10 * age)`, alternating sides)
- Used in: lonely at 16.5 to 18.6 s
- Status: tied to lonely
- To share: about 6 lines; pass in the hit times and a centre

## Dive into a Dock icon

The cat hops and vanishes into its Dock icon, which squashes with a damped wobble and puffs dust, then bounces once.

![Install at 19.2 s: the icon squashing as the cat goes in](icon-dive.jpg)

- Where: `2026-12-03-install.swift:185` `installBounce`, `:191` `installSquash`, `:139` `drawCrittersIcon(squash:)`
- Used in: install at 19.15 s, and 19.5 to 20 s into the loop
- Status: tied to install
- To share: the squash and bounce maths is generic; the icon comes from the `ictool` step in `2026-12-03-install.sh`

## Falling tear

A pixel bead wells under the eye, grows, falls under gravity and splashes into 4 droplets.

![Lonely at 10.7 s: the tear](tear.jpg)

- Where: `2026-12-10-lonely.swift:225` `LonelyTear`, `:265` `lonelyLoopTear` (a tear that starts before the loop point and splashes just after)
- Used in: lonely at 9.75 to 10.9 s and 19.7 to 0.375 s; typing at 10.75 to 11.65 s
- Status: tied to lonely, borrowed by typing
- To share: depends only on `spritePixel` and `ground`; ready to move

## Eye roll

The eyes go up, across and down in gaze steps, 4 frames a step, then settle fed up.

![Dino at 6.3 s: the calico mid eye roll](eye-roll.jpg)

- Where: `2026-12-16-dino.swift:169` `dinoEyeRoll`, `:174` `dinoCalico`
- Used in: dino at frames 179 to 195
- Status: tied to dino
- To share: a few lines over the shared `Eyes.gaze`

## Yawn, then doze

The cat yawns for half a second, then sleeps with breathing and Zs; 2 cats do it a beat apart.

![Playfight at 18.3 s: both asleep](doze.jpg)

- Where: `2026-12-08-playfight.swift:230` `playfightDozing`
- Used in: playfight at 17.25 to 19 s
- Status: tied to playfight
- To share: pass in the yawn length instead of `PlayfightCue.yawnFor`

## Warm pool of light and a rim light

The cats are dark blue except inside a warm pool of light; lightning lifts everything and catches a bright edge on top of them.

![Catman at 24 s: glowing eyes behind the calico in her warm pool](warm-pool.jpg)

- Where: `2026-12-10-catman.swift:374` `warmLight`, `:383` `lightMap`, `:402` `CIImage.lit(by:)`, `:408` `CIImage.rimmed`, `:638` `catmanPool`
- Used in: catman throughout; the pool shrinks at 23.5 to 25.5 s and grows back after 54.3 s
- Status: tied to catman
- To share: `lit` and `rimmed` are general `CIImage` extensions for `picture/film.swift`; `lightMap` needs the pool centre as a parameter

## Glowing eyes in the dark

Only the eyes shine while the body is nearly black.

![Catman at 3.3 s: eyes in the dark](glowing-eyes.jpg)
![Huss at 14.3 s: the Mac is dead](eyes-in-black.jpg)

- Where: `stages/catman.py:457` `glow()` and `:467` `eyes_only()`, drawn unlit by `Figure.glow` in `2026-12-10-catman.swift`
- Also: `2026-12-27-huss.swift:701` `hussDead` draws the app's own eyes on a plain black frame with a green glow, and blinks them, with no sprites of its own
- Used in: catman at 3 to 12 s, 16.5 to 20 s and 48 to 56 s; huss from 14.2 s to the end
- Status: tied to catman; the plain version is tied to huss
- To share: `glow()` is a generic sprite filter; `picture/film.swift` has no unlit layer yet, so a video outside catman needs one

## Cartoon getaway

The legs spin on the spot, then the cat shoots off the side of the frame, dust hangs, and a crash off screen shakes the frame.

![Catman at 45.6 s: legs spinning](legs-it.jpg)

- Where: `2026-12-10-catman.swift:1103` `catmanLegsItShot`
- Used in: catman at 45.35 to 46.6 s
- Status: tied to catman
- To share: about 20 lines that use catman's camera

## Hero reveal and roll over

Two pure white frames reveal a hero shot from a low angle; the sleeper rolls over with a squash and a flip.

![Catman at 48.1 s: the reveal in the rain](hero-reveal.jpg)

- Where: `2026-12-10-catman.swift:1174` `catmanGuardShot`; the lighter `-lit` sprites are `stages/catman.py:854` `LIT_SPRITES`
- Used in: catman at 48 to 56.9 s
- Status: tied to catman
- To share: the white frames and the roll-over squash are small ideas to copy

## Climb and swat on a rope

Side on, he leaps to the edge of the frame, bounces off it onto a rope, climbs it hand over hand and swats from it. His poses are blended, so he is smooth at 60 frames a second. He goes behind and in front of the rope at once.

![Anvil at 7.9 s: halfway up](rope-climb.jpg)

- Where: `stages/anvil.py` `flight`, `climb`, `climbing`; `2026-12-28-anvil.swift:260` `anvilOnRope`, `2026-12-28-anvil.swift:197` `anvilClimbTop`, with the chase camera in `2026-12-28-anvil.swift:219` `anvilRopeLens`
- Also: `fall`, `wash` and `look` in `stages/anvil.py` blend the app's own falling, washing and swatting frames the same way
- Used in: anvil at 6.1 to 10.2 s
- Status: tied to anvil
- To share: the sprites are named for the time in each clip, so a new timing needs new times in `ARM` and `climb`. Ginger only. Mirror them to climb the other side

## Giant shadow that shrinks to the cat

A huge shadow of a cat slides in from the side, the scene dims, and 2 eyes open in it. Then it shrinks to a small, bored cat.

![Broccoli at 13.9 s: Hazel's shadow over Benjie](giant-shadow.jpg)

- Where: `2026-12-30-broccoli.swift:159` `drawBroccoliShadow`, moved by `2026-12-30-broccoli.swift:360` `broccoliHazel`; `stages/broccoli.py` `shadow` fills the holes in a sprite and smooths it to 4 times the detail, so it has no huge pixels
- Used in: broccoli at 13.2 to 14.24 s
- Status: tied to broccoli
- To share: `drawBroccoliShadow` needs the `broccoli-hazel-shadow` and `broccoli-hazel-eyes` sprites, and its eyes are 12 rows down. Pass it the sprite names and the row

## Jump into a container, and out again

Benjie crouches, leaps over the top side on, tips over and goes in head first, with his back legs and tail sticking out. He comes out the same way, sitting.

![Broccoli at 5.6 s: over the top of the bag](jump-in-bag.jpg)

- Where: `goIn` and `comeOut` inside `2026-12-30-broccoli.swift:396` `broccoliBenjie`; `stages/broccoli.py` `leaping` and `diving`, made from his gallop
- Used in: broccoli at 5.5 to 6.54 s and 14.75 to 18.89 s
- Status: tied to broccoli
- To share: needs the container's middle and height, and where he starts. The container is drawn at `.front` while he is inside, and at `.desktop` before and after
