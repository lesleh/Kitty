# On-screen lines

## Title captions

No box: the plain words small and bold, the highlighted word big in pixel bands from near white to the highlight colour, with a plum outline and a hard drop shadow. The big word's letters drop in one by one, and after the drop alternate letters hop on each beat. A sparkle off the last big word flares on the beat.

![Date test at 14.6 s: catfished in the title look](title-captions.jpg)

- Where: `picture/title-captions.swift` `TitleRow` (rows and sizes), `PixelCaptions.drawTitle`, and the bold font `titleGlyphs`
- Also: `places` moves a line, by its start time, down and left or right, such as low and clear of TikTok's buttons while the action is up high. Anvil does at 6.7 s
- Used in: no posted video yet; opt in with `PixelCaptions(..., style: .title)`
- Status: shared in `picture/title-captions.swift`
- To share: already shared; the bold font covers both cases, digits and `! ' + , . = ?`, and other characters fall back to the thin regular font

## Impact captions and hits

Pixel captions jolt on each hit, slam in oversized for an impact, and pulse on the kicks once the music is back.

![Yarn at 14 s: AIR SWAT](impact-caption.jpg)

- Where: `picture/captions.swift:166` `PixelCaptions` (hits from `:235`, the kick pulse at `:242`, the 1.45x impact at `:261`)
- Used in: every video since yarn
- Status: shared in `picture/captions.swift`
- To share: already shared; the pulse assumes 120 bpm, so phase and dino set `pulseFrom` past the end to turn it off

## Word colours and the heart glyph

Chosen words take their own colour, and a pixel heart glyph can sit in an on-screen line.

![Pixels at 5.3 s: red, green and blue, each in its colour](caption-colours.jpg)

- Where: `picture/captions.swift:295` (the `colours` lookup) and `:87` (the heart in `pixelGlyphs`)
- Used in: pixels at 4 s and 8 s
- Status: shared in `picture/captions.swift`
- To share: already shared

## Empty on-screen line to clear the screen

An empty on-screen line takes the box away for a big moment or a busy overlay.

![Grounded at 13.6 s: no on-screen line during the fall](gravity-fall.jpg)

- Where: `2026-12-07-grounded.swift:440`, `2026-12-07-blowup.swift:543`, `2026-12-03-install.swift:695` and `:701`
- Used in: grounded at 13 and 18.5 s; blowup at 12 s; install at 13.5 s
- Status: shared in `picture/captions.swift`
- To share: already shared

## On-screen lines built a syllable at a time

The on-screen line builds "DI", "DINO", "DINOSAUR" on each syllable of a sound, every line an impact.

![Dino at 0.8 s: DINOSAUR](syllable-caption.jpg)

- Where: `2026-12-16-dino.swift:229` `dinoCaptionLines`, `:244`
- Used in: dino throughout
- Status: tied to dino
- To share: the pattern is generic; the frame cues are dino's

## Serif subtitles

White Georgia subtitles with a shadow fade in and out, like a documentary, before the pixel captions take over.

![Lonely at 0 s: "my desktop cat slept all day"](subtitles.jpg)

- Where: `picture/film.swift:265` `georgiaLine`, `:281` `drawLine`, `:292` `drawSubtitle`, `:308` `drawLowerThird`; `2026-12-10-lonely.swift:179` `LonelySubtitle`; `2026-12-14-typing.swift:154` `typingSubtitles`, `:160` `TypingSubtitle`
- Used in: lonely at 0 to 14 s; typing at 0 to 12.75 s
- Status: shared in `picture/film.swift`, but no video calls `drawSubtitle` or `drawLowerThird`; lonely and typing each have their own copy
- To share: give `drawSubtitle` size, italic and fade parameters, then both copies can use it

## Silent film title cards

Cream Baskerville on near black, with the key word in italics, in a double Art Deco border with a pixel paw print. The user wants the cards still: no scrolling, rolling or weaving.

![Silent at 6.7 s: "Our hero arrives"](title-card.jpg)

- Where: `picture/title-card.swift:41` `TitleCard.draw`, `:26` `TitleCard.text`; `2026-12-26-silent.swift:475` `silentCard` flips it for a context whose y goes down
- Used in: silent at 2.5, 6 and 22.5 s, and "The End" at 26.25 s
- Status: shared in `picture/title-card.swift`
- To share: already shared; words between `*` marks are italic. For a second line that appears later, pass a space in its place first, so the first line does not move

## Pixel tags

A small cream pixel box with plum pixel text, for labels such as "before", "after", a tempo or a view count.

![Glowup at 18.5 s: before and after](pixel-tags.jpg)

- Where: `2026-12-04-glowup.swift:84` `drawTag`; `2026-12-04-panic.swift:177` `drawPixelBox`; `2026-12-06-replay.swift:204` `drawReplayBadge`; `2026-12-09-made.swift:431` `drawMadeTag`
- Used in: glowup at 18 s; panic at 2 to 16 s; blowup at 5.75 to 14 s; replay at 2 to 14 s; made and waves throughout
- Status: tied to each video (4 versions)
- To share: they use only `pixelBoxPath` and `drawPixelText`, so merge them into one `drawPixelTag` in `picture/captions.swift`

## Label slammed across the bars

A one-line pixel caption slams in at 1.5x across the edge of the top bar.

![Catman at 36.2 s: PLOT TWIST!](plot-twist.jpg)

- Where: `2026-12-10-catman.swift:1039` `catmanPlotTwistLabel`, `:1044` `catmanPlotTwist`
- Used in: catman at 36 to 37.85 s
- Status: tied to catman
- To share: a `PixelCaptions` used as a label; copy it

## System font text

Plain SF text for macOS mock-ups such as menus, labels and windows.

![Install at 13.8 s: menu text](context-menu.jpg)

- Where: `picture/mac.swift:15` `SystemText`; the originals are `2026-12-03-install.swift:149` `installLine`, `:161` `drawInstallLine` and `2026-12-03-music.swift:154` `drawRollText`
- Used in: letmeout; install; music; typing borrows `installLine`
- Status: shared in `picture/mac.swift`; the older videos keep their own copies
- To share: already shared

## Big countdown

3, 2, 1 in the title style, each number slamming in bigger than the last while the desktop gets darker.

![Newyear at 4.3 s: 3](big-countdown.jpg)

- Where: `2026-12-30-newyear.swift:310` `drawNewYearCount`, `:213` `newYearDark`
- Used in: newyear at 4 to 7 s
- Status: tied to newyear
- To share: takes its times from `NewYearCue.count`; keep it small enough not to cover the cat's face
