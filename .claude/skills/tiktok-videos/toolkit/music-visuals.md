# Music you can see

## Waveform of the real soundtrack

The last 2 seconds of the rendered music scroll past as a waveform, then stop and zoom until each sample is a dot on a stem.

![Made at 31 s: samples as dots](waveform-samples.jpg)

- Where: `2026-12-09-made.swift:868` `musicSamples`, `:908` `drawSound`
- Used in: made at 26 to 33 s
- Status: tied to made
- To share: needs the sound step to write `music.wav` first; waves has a near copy of the reader in `stemSamples`

## Standing wave for each note

10 milliseconds of a part's real audio, drawn as a green line that holds still, with the note's name and frequency under it.

![Waves at 32 s: 3 parts added into one wave](standing-wave.jpg)

- Where: `2026-12-09-waves.swift:228` `stemSamples`, `:264` `waveStart`, `:275` `waveWindow`, `:280` `drawWave`, `:313` `drawOneWave`, `:324` `drawStacked`, `:333` `drawSum`; `:54` `noteHz`, `:57` `noteName`
- Used in: waves at 4 to 14 s and 20 to 34 s
- Status: tied to waves
- To share: `drawWave` is generic and needs the `stems/` from the sound step; `noteHz` and `noteName` belong in `shared.swift`. Without the stems the waves draw as flat lines, with no error

## Lane of notes

Note blocks scroll past a playhead with pitch as height, each one named and the playing one orange.

![Waves at 4.5 s: the melody's lane](note-lane.jpg)

- Where: `2026-12-09-waves.swift:369` `drawLane(_:_:ctx:)`, `:348` `LaneNote`
- Used in: waves at 4 to 14 s and 20 to 26 s
- Status: tied to waves
- To share: rename it first, because music has a different `drawLane`

## Piano roll

A dark panel with a lane per part; notes wait dim, flash white as the playhead hits them and stay lit, with the chord name popping each bar.

![Music at 36 s: all 4 lanes lit](piano-roll.jpg)

- Where: `2026-12-03-music.swift:80` `RollLane`, `:133` `notes`, `:172` `drawLane`, `:204` `drawBeats`, `:221` `drawRoll`
- Used in: music throughout, and the numbered beat squares at 2 to 6 s
- Status: tied to music
- To share: it reads `Score` directly; pass the lanes in to show other music

## Row of keys lit by the notes

A row of pixel piano keys, each flashing and pressing down as its note plays, with a pixel crown hopping between keys.

![Panic at 5.5 s: the red C# squeezed in](key-row.jpg)

- Where: `2026-12-04-panic.swift:191` `drawKeys`, `:168` `panicNoteNow`, `:165` `crownPixels`, `:156` `panicKeys`
- Used in: panic at 2 to 8 s
- Status: tied to panic
- To share: take a closure that returns the playing note and its age

## Tempo counter

A pixel box reads the tempo, kicking bigger on each beat, then a big red "0 bpm" on the stop.

![Panic at 14 s: 0 bpm](bpm-counter.jpg)

- Where: `2026-12-04-panic.swift:261` `drawCounter`, `:252` `panicTempo`
- Used in: panic at 8 to 16 s
- Status: tied to panic
- To share: take the text, the last beat time and a stopped flag

## Bauble that swings on its note

An ornament swings on its hook, with a sparkle, each time its note rings.

![Christmas at 0.1 s: the frame 0 swat](bauble-swing.jpg)

- Where: `2026-12-11-christmas.swift:107` `christmasSwing`, `:117` `christmasSparkle`, `:186` `drawBauble`; `2026-12-14-timber.swift:377` `timberSwing`
- Used in: christmas throughout; timber at 0 to 14 s
- Status: tied to christmas, with a copy in timber
- To share: a `swing(hits:t:)` taking times and notes

## Drum kit that reacts

Drums squash and cymbals rock on each hit of the score.

![Phase at 5 s: the kit under her paws](drum-kit.jpg)

- Where: `2026-12-11-phase.swift:64` `PhaseDrum`, `:88` `PhaseKit`, `:115` `phaseDrumHits`; sprites in `stages/phase.py`
- Used in: phase throughout
- Status: tied to phase
- To share: the hits come from the shared `RockScore.drums`; otherwise generic

## Instruments falling into a pile

Each prop drops in with a growing shadow, squashes as it hits, then twitches on its own beats; at the end everything flies off upwards.

![Band at 16.7 s: the full pile](instrument-pile.jpg)

- Where: `2026-12-10-band.swift:81` `BandProp`, `:105` `bandProps`, `:145` `bandHeight`, `:160` `BandPile`, `:171` `drawBandProp`, `:201` `BandShadows`; 13 instrument sprites in `stages/band.py`
- Used in: band at 0 to 19.85 s
- Status: tied to band
- To share: make it a layer that takes a list of props and a lift-off time
