# Looks and light

## Broadcast replay look

A cool blue tint, faint scan lines and a "REPLAY" badge whose red light blinks on the beat.

![Replay at 2.5 s: the replay look](broadcast.jpg)

- Where: `2026-12-06-replay.swift:231` `drawBroadcast`, `:204` `drawReplayBadge`
- Used in: replay at 2 to 14 s
- Status: tied to replay
- To share: pass in a start time and a blink rate

## Film look

The desktop is filmed like a real camera, with each plane blurred on its own, a colour grade, bloom, grain and a vignette.

![Lonely at 11 s: close on the face with the background blurred](film-look.jpg)

- Where: `picture/film.swift:45` `Look`, `:186` `film`, `:114` `filmLayer`, `:146` `graded`, `:165` `grained`, `:96` `handheld`; a scene turns it on by setting `shot.look`
- Used in: lonely, band, christmas, phase, timber, typing, dino and glitch; catman reuses its pieces in its own renderer
- Status: shared in `picture/film.swift`
- To share: already shared; for a worn sepia film instead of a modern camera, see 'Old sepia film'; `Look.foreground` adds a blurred layer in front of the lens, as timber does

## Old sepia film

The picture is a 4:3 strip on black, turned sepia with grain, flicker and dark corners, with specks, hairs and faint scratches over it and a slight weave. The dirt is light, so the pixel art stays clear.

![Silent at 9 s: Benjie polishing his monocle in sepia](old-film.jpg)

- Where: `picture/old-film.swift:97` `Shot.oldFilm`, from `picture/old-film.swift:40` `OldFilm.sepia` and `picture/old-film.swift:10` `OldFilm.dirt`; the originals are `2026-12-26-silent.swift:557` `silentSepia` (the colour, grain and flicker), `:526` `silentDirt`, `:600` `silentScene` (the strip, the weave and the order they go in)
- Used in: silent throughout
- Status: shared in `picture/old-film.swift`; silent keeps its own copy
- To share: already shared; draw the picture in colour in the closure, and pass `still: true` for a title card. It changes 24 times a second, whatever the frame rate

## Night renderer

A dark film with a sky, a far plane on its own camera, the Dock, near cats, glowing eyes, rain, heavy bloom, bars and flashes.

![Catman at 12 s: the whole Dock in a lightning flash](night-wide.jpg)

- Where: `2026-12-10-catman.swift:311` `NightShot`, `:512` `catmanFilm`, `:213` `NightCam`, `:241` `Figure`, `:277` `Art`
- Used in: catman throughout; it hides the normal world and draws everything in one `.screen` layer
- Status: tied to catman
- To share: a medium job; the light pool and the Dock are hard-coded, so make them fields, then move it to a `picture/night.swift`

## One thing in colour

The world grades grey and cold while one icon and its bubbles stay in colour with a glow.

![Typing at 6.3 s: Messages in colour, the rest grey](one-in-colour.jpg)

- Where: `2026-12-14-typing.swift:359` `TypingLit` (draws a layer again after the grade), `:371` `TypingGlow`, `:121` `typingLook`
- Used in: typing at 0 to 14 s
- Status: tied to typing
- To share: `TypingLit` wraps any layer, so it is ready to move to `picture/film.swift`

## Stage lights

Two coloured beams shine down from the top of the frame and pulse on every kick.

![Phase at 12 s: the lights on the emo drop](stage-lights.jpg)

- Where: `2026-12-11-phase.swift:181` `PhaseLights`
- Used in: phase from 10.67 s
- Status: tied to phase
- To share: needs a list of kicks

## Tree lights and a glowing star

Strings of coloured lights twinkle, chase on the beat after the drop and dim for a held chord, and the star swells with a halo.

![Christmas at 9 s: the lights chasing](tree-lights.jpg)

- Where: `2026-12-11-christmas.swift:137` `ChristmasTree.drawLights`, `:170` `drawStar`; `2026-12-14-timber.swift:495` `drawTimberLights`, `:473` `drawTimberStar`, `:486` `timberStarGlow`
- Used in: christmas and timber, with the chase from 8 s and the dim at 15 to 16 s
- Status: tied to christmas and timber (copied)
- To share: both hard-code the rows of their tree sprite; take the rows as input

## Chunky golden light

See-through golden rays burst out of a point in flat square blocks and jerk round on the beat, like a prize in an old game.

![Letmeout at 16.5 s: glory, for an empty doorway](pixel-light.jpg)

- Where: `2026-12-27-letmeout.swift:161` `drawPixelLight`
- Used in: letmeout at 9 to 18.5 s
- Also: `2026-12-30-broccoli.swift:186` `drawBroccoliGlory` turns smoothly, fades out with distance and stops at the Dock, in broccoli at 4.55 to 5.9 s
- Status: tied to letmeout's file, but ready to call: it takes the point, how far the rays reach, from 0 to 1, and the time
- To share: move it to `picture/layers.swift`. Each colour is filled as one shape, because separate see-through blocks show seams. It is drawn twice, once lit and once tinted, so the yellow does not turn green over the water

## Beam from above

Night falls on the desktop but for one stepped beam of light on whoever is in trouble, in blocks the size of the cat's pixels.

![Anvil at 1 s: the hostage](light-beam.jpg)

- Where: `2026-12-28-anvil.swift:413` `drawAnvilBeam`
- Used in: anvil at 0 to 6.1 s. The cut to plain daylight as he jumps is the joke
- Status: tied to anvil
- To share: pass in where its middle is, which is fixed at 60 sprite pixels across. It only darkens the desktop, so the cats stay bright
