# Transitions and cuts

## Hush before the drop

The lights go down through the breakdown while the zoom eases in and the shake builds, then the drop hits with a white flash and the lights snap back.

![Sphynx at 13.7 s: the silhouette in the dark, pushing in](breakdown-dim.jpg)

- Where: `picture/shot.swift:105` `hushThenHit`; the originals are inline in about 12 videos, for example `2026-12-02-sphynx.swift:145` `lastChance` and `:163` `reveal`, `2026-12-02-yarn.swift:441`, `2026-12-04-mouse.swift:366`, `2026-12-03-music.swift:353`, and the glowup, dangle, replay, grounded, blowup and playfight scenes
- Used in: nearly every video at `Music.breakdown` (13 s) and `Music.drop` (14 s)
- Status: shared in `picture/shot.swift`; the older videos keep their own copies
- To share: already shared; set the shot's own camera first, as it adds to it. The videos' usual night is 0.4 to 0.55. For the sound, use `Effects.drumroll`

## Flash-forward cold open

Frame 0 shows the climax, then a flash or a rewind takes the video back to the start of the story.

![Timber at 0.3 s: the tree falling in slow motion before the story starts](timber-flash-forward.jpg)

- Where: `2026-12-01-cursor.swift:75` `glimpse` (with `Cue.glimpses` at `:28`); `2026-12-14-timber.swift:775` `timberScene` (story time `15 + 0.4 * t` for the first second); `2026-12-17-glitch.swift:688` `glitchScene` (story time `8 + t` for 1.5 s, then a rewind)
- Used in: cursor at 0.5 to 1.5 s (4 quarter-second glimpses, each with a flash and a whoosh); timber at 0 to 1 s; glitch at 0 to 2 s
- Status: tied to each video
- To share: it works because each scene is a function of story time rather than `t`, so the wrapper is 5 lines; a shared `flashForward(from:speed:)` could sit beside `Cut` and `edit` in `picture/film.swift`

## Rewind with rolling white lines

The last few seconds play backwards fast under white lines rolling up the frame, with a flickering dark and a falling square-wave warble.

![Dangle at 4.3 s: rewinding the swing](rewind.jpg)

- Where: `2026-12-04-glowup.swift:222` `drawRewind(age:ctx:)`; the scene is drawn at `cue - since * k` in `2026-12-05-dangle.swift:219` `dangleRewinding` (k = 8) and `2026-12-07-grounded.swift:379` `groundedRewinding` (k = 5); the warble is copied in glowup at `:473`, dangle at `:492` and grounded at `:486`; `2026-12-26-silent.swift:486` `silentRewind` plays its opening backwards at 4 times the speed with no lines, then cuts to a title card
- Used in: glowup at 19.5 to 20 s (back to the old pose for the loop); dangle at 4 to 4.5 s; grounded at 2.5 to 3 s; silent at 2 to 2.5 s
- Status: tied to glowup, borrowed by dangle and grounded
- To share: the warble is shared, as `Effects.rewindWarble`; move `drawRewind` to `picture/film.swift`, and rename it first, because vfx has a different `drawRewind(_:paused:ctx:)`

## Pause sign, then a VHS rewind

The action freezes under a blinking pause sign and scan lines, then plays backwards under a blinking rewind sign, with a tape-stop sound.

![Vfx at 2 s: the rewind sign over the burst playing backwards](pause-rewind.jpg)

- Where: `2026-12-08-vfx.swift:255` `drawRewind(_:paused:ctx:)`, `:300` `vfxOpening`, `:311` `vfxRewinding`; the tape stop is at `:573`
- Used in: vfx at 0.5 to 1 s (pause) and 1 to 3.5 s (rewind)
- Status: tied to vfx
- To share: the overlay needs only `width` and `height`; ready to move once renamed

## VHS rewind with a tracking band

The story runs backwards, speeding up, under a rolling tracking band, noise streaks and a "REW" mark.

![Glitch at 1.7 s: rewinding through the code](vhs-rewind.jpg)

- Where: `2026-12-17-glitch.swift:609` `GlitchRewind`; the reversed story time is at `:693` to `:695`
- Used in: glitch at 1.5 to 2 s
- Status: tied to glitch
- To share: self-contained; it uses `fps`, `width`, `height` and the shared `drawPixelText`

## Glitch tear

Green and magenta bars knock the frame sideways for 3 frames.

![Glitch at 3 s: the tear](glitch-tear.jpg)

- Where: `2026-12-17-glitch.swift:641` `GlitchTear`
- Used in: glitch at 3 s and 5 s
- Status: tied to glitch
- To share: self-contained; ready to move

## Slow motion by remapping the clock

A stretch of action slows to about a quarter speed while the music keeps time, then snaps back on the drop.

![Mouse at 13.3 s: the last leap in slow motion](slow-clock.jpg)

- Where: `picture/film.swift:86` `remap` (shared); `2026-12-02-yarn.swift:139` `yarnSpeed`, `:144` `yarnClock`, `:151` `videoTime`; `2026-12-04-mouse.swift:108` `sceneClock`, `:115` `videoTime(sceneClock:)`; replay builds its own at `2026-12-06-replay.swift:262` `replayOld` and `:291` `newWindUp`
- Used in: yarn at 13 to 14 s (the ball at 0.244x); mouse at 12.8 to 14 s; replay at 2 to 14.5 s (a quarter and an eighth); timber's fall (`2026-12-14-timber.swift:116` `timberFall`); typing at 14 to 14.5 s; glitch's leap
- Status: shared in `picture/film.swift` for the forward map; the inverse, from scene time back to video time, is tied to yarn and mouse
- To share: add the inverse beside `remap`, which lets sound effects follow a slowed scene

## Freeze frame and hit stop

The action holds still on contact for a moment, then carries on.

![Replay at 14.1 s: CONTACT, held](hit-stop.jpg)

- Where: `2026-12-06-replay.swift:103` `replaySwatFrame` (a 0.25 s hold on the strike frame) and `:338` (the freeze in the hush); `2026-12-10-catman.swift:971` `catmanTackleShot` (`min(t, freeze)`)
- Used in: replay at 13 to 14.25 s; catman at 35.35 to 38 s
- Status: tied to replay and catman
- To share: a hold is one `min` or one `remap` key; copy the idea

## Juice ladder

A burst gets 0 to 3 of these, by level: a white flash, a zoom wind-up then punch, and a shake wind-up then shake.

![Vfx at 28.6 s: a level 3 burst](juice.jpg)

- Where: `2026-12-08-vfx.swift:92` `withJuice(_:_:boom:level:)`
- Used in: vfx at 0, 14, 22.5, 24.5, 26.5, 28.5, 34 and 40 s
- Status: tied to vfx
- To share: no dependencies; ready to move to `picture/motion.swift` as it is

## Colour grade that changes mood

The colour moves between grades, for example from cold and drained to warm and saturated in a third of a second on the drop.

![Lonely at 14.1 s: colour coming back as the calico bursts out](burst-out.jpg)

- Where: `picture/film.swift:15` `Grade` with the presets `.dawn`, `.day`, `.dusk` and `.drained`, and `:33` `Grade.mix`; `2026-12-10-lonely.swift:89` to `:96` `lonelySadness` with `lonelySadGrade` and `lonelyHappyGrade`
- Used in: lonely at 14 to 14.35 s, and back to sad at 19.5 to 20 s; typing (lonely's grades); timber (dusk to drained in the slow motion)
- Status: shared in `picture/film.swift`; lonely's 2 grades are tied to lonely and borrowed by typing
- To share: move the 2 lonely grades into `Grade` as presets

## Letterbox bars

Black bars slide in for a sad close-up or a slow-motion stretch, and snap away on the drop.

![Timber at 15.5 s: bars in and the colour drained](letterbox-drain.jpg)

- Where: `picture/film.swift:330` `LetterboxBars`, with `picture/film.swift:342` `LetterboxBars.size` to slide them in and out; the originals are `2026-12-10-lonely.swift:160` `LonelyBars`; `2026-12-14-timber.swift:702` `TimberLetterbox` (with the grade change at `:806` to `:810`); `2026-12-14-typing.swift:134` `typingBars`; `2026-12-10-catman.swift:362` `catmanBars` (fixed, 300 px)
- Used in: lonely at 9 to 14 s; timber at 13 to 16 s; typing at 10.5 to 14 s; catman throughout
- Status: shared in `picture/film.swift`; the older videos keep their own copies
- To share: already shared

## Fast cuts on a heartbeat

Nine cuts, each shorter and tighter than the last, each punching in 6% as it arrives.

![Catman at 27.2 s: claws sliding out](fast-cuts.jpg)

- Where: `2026-12-10-catman.swift:886` `catmanCutsShot`, `:53` `CatmanCue.cutTimes`, `:931` `catmanClawFrame`; `2026-12-26-silent.swift:329` `silentMontage` goes round 4 subjects twice, the second time closer, with cuts from 0.5 s down to 0.1 s
- Used in: catman at 26 to 30 s; silent at 11.5 to 13.5 s
- Status: tied to catman and silent
- To share: a cut list plus a punch is about 10 lines; `Cut` and `edit` in `picture/film.swift` already do the cutting and no video uses them yet

## Iris out on a face

The picture closes to a circle on one face, waits, then shuts, as silent films ended.

![Silent at 25.8 s: the circle holding on Benjie](iris-out.jpg)

- Where: `2026-12-26-silent.swift:459` `silentIris`
- Used in: silent at 25 to 26.2 s
- Status: tied to silent
- To share: the circle is an even-odd fill; pass in the face's place on screen, the frame's size and the start time, which it now reads from `SilentStage` and `SilentCue`

## Something tiny shot to look huge

A tiny train fills the frame from low down, with its lamp glaring, the lake streaming past and steam blowing back. Nothing in the shot shows its real size, so the cut to a wide shot is the joke.

![Silent at 14.7 s: the train's lamp filling the frame](fake-scale.jpg)

- Where: `2026-12-26-silent.swift:195` `silentTrainClose` (`u` runs from 0, where the train fills the frame, to 1, where its lamp does), `:363` `silentReveal` (the snap out, in 0.17 s from 6x), `:116` `silentTrack` (the scrolling rail)
- Used in: silent at 0 to 1 s, 11.5 to 13.5 s (its wheels) and 13.5 to 15 s; the snap out is at 15 s
- Status: tied to silent
- To share: `silentTrack` needs only a context; the close-up needs the train's sprites, and its lamp's place is measured from them
