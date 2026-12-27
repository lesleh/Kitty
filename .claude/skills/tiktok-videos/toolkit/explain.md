# Explaining and pointing things out

## Real source code on screen

A rounded dark panel with a green border shows the repo's own Swift, read from the source as the video renders, coloured like Xcode.

![Made at 6.7 s: the cue enum over the timeline](source-code.jpg)

- Where: `2026-12-09-made.swift:216` `sourceLines`, `:227` `excerpt`, `:254` `swiftRuns`, `:286` `codeLine`, `:300` `drawCodeLine`, `:401` `drawCodePanel`; `2026-12-09-waves.swift:407` `splitLine`
- Used in: made at 6, 8, 16 and 28 s; waves at 8, 10 and 23 s
- Status: tied to made, borrowed by waves
- To share: needs `repo` and nothing else from the video; move it with the colours, `swiftKeywords` and `drawMadeTag` into a `picture/code.swift`. Editing lines near the jokes in made's own source changes what made shows

## Highlighted line of code

An orange outline rings the line of a code panel that is playing right now.

![Waves at 12.5 s: the triangle branch lit](lit-code.jpg)

- Where: `2026-12-09-waves.swift:464` `litLine`, `:434` `shapeSwitch`
- Used in: waves at 10 to 14 s
- Status: tied to waves
- To share: it hard-codes the panel's top; have `drawCodePanel` return its line rectangles instead

## Dark room inside the code

An Xcode-dark screen with a faint green grid drifting down, faded in once the camera is through the doorway.

![Waves at 4.7 s: the room behind the first note](dark-room.jpg)

- Where: `2026-12-09-made.swift:449` `drawRoom`; `2026-12-09-waves.swift:478` `insideness`
- Used in: made at 3 to 33 s; waves at 3.5 to 14 s and 19.5 to 34 s
- Status: tied to made, borrowed by waves
- To share: move it with the `codeBackground` and `codeGreen` colours

## Timeline with cue markers

A 40-second ruler slides in with beat and bar ticks, named cue markers pop up on the beat, and an orange playhead scrubs along it.

![Made at 7.7 s: the markers up](timeline.jpg)

- Where: `2026-12-09-made.swift:494` `drawRuler(_:alpha:ctx:)`, `:491` `rulerX`, `:530` `playhead`, `:550` `drawTimeline`
- Used in: made at 4 to 12.4 s
- Status: tied to made
- To share: the markers are made's cue names and the length is fixed at 40 s; rename it first, because vfx has its own `drawRuler`

## The video inside itself

The video's own frame at the playhead's time is drawn into a bordered thumbnail, on-screen lines and all, which scrubs and then grows to full screen.

![Made at 9 s: the thumbnail scrubbing](live-preview.jpg)

- Where: `2026-12-09-made.swift:470` `drawPreview`, `:543` `lerp` for rectangles
- Used in: made at 8 to 12.8 s
- Status: tied to made
- To share: take the scene and the on-screen lines as parameters

## Frame split into its layers

The full frame tilts back into a slab, then splits into 5 stacked, labelled layers: desktop, door, cats, glow and on-screen line.

![Made at 14.5 s: the layers bursting apart](layer-stack.jpg)

- Where: `2026-12-09-made.swift:579` `slab`, `:587` `stackParts`, `:592` `drawStack`
- Used in: made at 13 to 16 s
- Status: tied to made; it draws through the shared `drawWorld` with `WorldPart` sets
- To share: `slab` is generic; `drawStack` needs a shot and on-screen lines passed in

## Frame rebuilt from a paste log

On black, each part of the frame drops in with an overshoot on the beat, while a log lists each "paste x.png".

![Made at 18.9 s: everything pasted and the log full](paste-rebuild.jpg)

- Where: `2026-12-09-made.swift:656` `drawBuild`, `:645` `withFrozenCamera`, `:632` `pasteLog`
- Used in: made at 16 to 19.5 s
- Status: tied to made
- To share: the paste steps are written for one frame; `withFrozenCamera` is the reusable part

## Film strip that speeds up until it plays

The camera zooms into an eye until a pixel grid shows, then shrinks into a film strip of the video's own frames, which speeds up to 30 fps and runs into an "ffmpeg" box.

![Made at 25.5 s: the strip running into ffmpeg](film-strip.jpg)

- Where: `2026-12-09-made.swift:757` `drawShownFrame`, `:783` `drawStrip`, `:87` `stripFrame`, `:738` `stripImage`, `:707` `drawMadeFrame`, `:717` `videoContext`
- Used in: made at 20 to 26 s
- Status: tied to made
- To share: take a scene closure; keep the frame cache, because drawing frames within a frame is slow

## Grid over the sprite

A white grid snaps over the 32 by 32 sprite, each row flashes as it is counted, and the squares spring apart and back.

![Vfx at 5.5 s: rows being counted](sprite-grid.jpg)

- Where: `2026-12-08-vfx.swift:146` `drawGrid`, `:104` `drawWhole(apart:lit:)`, `:326` `countGlow`, `:334` `vfxCutOut`
- Used in: vfx at 4 to 8 s and 33 to 35 s
- Status: tied to vfx
- To share: `drawGrid` needs only `home` and `ground`; `drawWhole` walks blowup's pixel list

## Bounding boxes and a pixel ruler

Dashed boxes show the normal and the swollen frame, and a ruler with a plumb line makes each rattle read as one pixel.

![Vfx at 11 s: an inflate step over a ghost, with both boxes](bounding-boxes.jpg)

- Where: `2026-12-08-vfx.swift:159` `drawOutline`, `:169` `drawFrames(_:alpha:ctx:)`, `:186` `drawRuler(jitter:alpha:ctx:)`, `:374` `rattleJitter`
- Used in: vfx at 8 to 14 s
- Status: tied to vfx
- To share: `drawOutline` is ready; rename the other 2 first, because made has its own `drawRuler` and `drawFrames`

## Flight arcs and target marks

Each flying square leaves a dotted trail, and squares mark where they will come down before they get there.

![Vfx at 21.7 s: arcs and blinking target marks](arcs.jpg)

- Where: `2026-12-08-vfx.swift:201` `drawArcs`, `:221` `drawLandingMarks`, `:397` `vfxArcs` (real speed, then a quarter, then 0.3)
- Used in: vfx at 14 to 22 s and 34 to 37 s
- Status: tied to vfx
- To share: take a list of flights instead of `blowupLandings`

## Scan line for a rebuild

An orange line sweeps up the rows as the pixels fly home.

![Vfx at 32 s: the scan line](scan-line.jpg)

- Where: `2026-12-08-vfx.swift:244` `drawScanLine`, `:439` `vfxRebuilding`
- Used in: vfx at 30 to 33 s and 37 s
- Status: tied to vfx
- To share: depends on blowup's row timing

## Physics rods

Dashed rods run from the cursor to the hips to the feet, with orange weights and a fading trail behind the feet.

![Dangle at 9.5 s: the rods](physics-rods.jpg)

- Where: `2026-12-05-dangle.swift:279` `drawRods`, `:268` `rodWeights`
- Used in: dangle at 8.25 to 13.3 s
- Status: tied to dangle
- To share: pass in a closure that looks up the physics state

## Grid of sprite frames

Every frame of an animation in a grid, fanning out from the middle, with the frame in use lit orange.

![Dangle at 12 s: 35 ways to dangle](frame-grid.jpg)

- Where: `2026-12-05-dangle.swift:320` `drawFrameGrid`
- Used in: dangle at 10.5 to 13 s
- Status: tied to dangle
- To share: make the sprite name and the grid size parameters

## Red marker circle and arrows

A hurried, wobbly red marker loop slams round the cat, then arrows draw on.

![Glowup at 1.6 s: the circle and 3 arrows](marker-circle.jpg)

- Where: `2026-12-04-glowup.swift:129` `drawMarkerCircle`, `:107` `drawMarkerArrow`, `:104` `marker`
- Used in: glowup at 0 to 2 s
- Status: tied to glowup
- To share: the arrow is generic; the circle needs a centre and size

## Telestrator lines

Sports-broadcast yellow pen lines draw themselves on: a curved paw path, a wobbly ring, a dashed prediction and a measuring line.

![Replay at 9 s: the paw path and ring](telestrator.jpg)

- Where: `2026-12-06-replay.swift:153` `drawTelestrator`, `:170` `drawTelestratorRing`, `:180` `drawMeasure`, `:128` `curve`, `:136` `partOf`
- Used in: replay at 3.1, 7.3, 8.3 and 11.5 s
- Status: tied to replay
- To share: no dependencies; ready to move

## Selection box

The cursor drags a blue editor marquee with marching dashed edges round the cat.

![Glowup at 4.8 s: the box mid-drag](selection-box.jpg)

- Where: `2026-12-04-glowup.swift:193` `drawSelection`
- Used in: glowup at 4.5 to 5.5 s
- Status: tied to glowup
- To share: ready to move
