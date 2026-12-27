# Timing and structure

## Beat grid that speeds up

Swats, hits and notes come closer together as the tempo ramps, from a closed formula for a linear tempo ramp.

![Panic at 8.9 s: swatting on the speeding beat](tempo-ramp.jpg)

- Where: `2026-12-04-panic.swift:52` `PanicCue.beat`, `:54` `PanicCue.swats`; `2026-12-04-mouse.swift:40` `MouseCue.beat`
- Used in: panic at 8 to 14 s; mouse at 2 to 14 s
- Status: tied to panic and mouse
- To share: a `TempoRamp(from:to:over:)` type in `shared.swift`

## Hits taken from the score

The cat swats and the props bounce on the exact notes of the music, because the picture reads the same score as the sound.

![Phase at 5 s: her paws on the drum hits](drum-kit.jpg)

- Where: `shared.swift` `ChristmasScore.at(bar:step:)` and `RockScore.drums` (shared); `2026-12-11-christmas.swift:94` `christmasNotes`, `:99` `christmasSwats`; `2026-12-11-phase.swift:74` `phaseKit`, `:115` `phaseDrumHits`
- Used in: christmas, phase and timber
- Status: the scores are shared in `shared.swift`; the hit lists are tied to each video
- To share: generic once the hit list is a parameter

## Frame-exact cues for a TikTok sound

Every cue is a frame number measured from a sound added at posting, so the mouth opens on each syllable and stomps hit on the beat.

![Dino at 3.8 s: rawr](lip-sync.jpg)

- Where: `2026-12-16-dino.swift:31` `DinoCue`, `:132` `dinoMouth`; `2026-12-27-huss.swift:31` `HussCue`, `:74` `hussMouth`
- Used in: dino, all 251 frames; huss, all 441
- Status: tied to dino and huss
- To share: the frame ranges for the mouth and the on-screen line are a generic pattern

## Loop seams

The last frames wind up the first frame's action, so the replay starts mid-hit with no jump.

![Grounded at 0 s: already falling on frame 0](loop-seam.jpg)

- Where: `clipFrame(swatClip, t - duration + swatHitsAfter)` in `2026-12-01-cursor.swift:233`, `2026-12-02-coats.swift:152` and `2026-12-02-sphynx.swift:206`; `2026-12-03-music.swift:374` `loopCrashLead` and `:378` `loopCrash`; bursts at a negative age in `2026-12-03-install.swift:392` to `:418`; `2026-12-05-dangle.swift:153` (the physics run from the last pick-up); grounded's first fall starts at the last let-go minus the length; `2026-12-10-lonely.swift:265` `lonelyLoopTear`; `2026-12-10-band.swift:222` (a leap at 19.75 s that comes down at 0.5 s)
- Used in: nearly every video
- Status: tied to each video
- To share: a `loopSwat(t)` helper for the common swat case

## Borrowing another video's scenes

The coats video plays the cursor video's scenes again with other coats at other times.

![Coats at 9 s: the black cat mid-pounce, from the cursor video](reused-shots.jpg)

- Where: `2026-12-02-coats.swift:164` `coatsScene`, calling cursor's `zoomies`, `pounce`, `pat` and `purr`
- Used in: coats at 2 to 13 s
- Status: tied to coats
- To share: it works because every file compiles together; it is the cheapest way to make a new video from an old one

## Chase worked out a tick at a time

Two cats run to each end of the Dock in turn, the second following a set gap behind, a little faster, turning when the first turns.

![Playfight at 15.7 s: the chase](chase.jpg)

- Where: `2026-12-08-playfight.swift:146` `PlayfightChase`, `:219` `playfightRunning`
- Used in: playfight at 14 to 17 s
- Status: tied to playfight
- To share: a type that takes the start positions, the waypoints, the speeds and the gap

## Replay of a log from the app

The render plays back a real session of the app tick for tick, from a log of every pose. No grab: it needs the footage.

- Where: `2026-12-05-morph.swift:89` `morphTake`, `:120` `morphTick`, `:62` `MorphCue.takeTime`; `morph/take.jsonl` from `scripts/film.sh`
- Used in: morph throughout
- Status: tied to morph
- To share: the log parser is generic; the positions are the filming Mac's
