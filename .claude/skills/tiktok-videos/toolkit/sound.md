# Sound and music

## Sound effects table

Sounds have no picture, so these entries have no grabs. Every `Effects` method in any video's file can already be called from any other video. Unless a row says shared, a sound is tied to the video that defines it.

| Sound | What it sounds like | Where | Used by |
|---|---|---|---|
| `swipe`, `click`, `pop`, `tick`, `whoosh`, `blip` | a paw swish, a mouse click, a rising bubble, a short tick, a noise sweep, a chiptune note | `sound/main.swift:239` to `:269`, shared | nearly every video |
| `alertBonk` | a struck wooden bar with a low thump, at any note, like an alert when a dialog pops up | `sound/main.swift:276`, shared | letmeout |
| `purr`, `pounce`, `zoomies`, `sigh`, `sparkle` | a pulsing rumble; wiggle ticks, a leap and a thud; a whoosh and paw ticks; a sleepy fall; 4 rising blips | `sound/main.swift:288` to `:313`, shared | 3 to 15 videos each |
| `thud` | a body hitting the Dock, 130 to 40 Hz | `2026-12-04-mouse.swift:549`, ready to call from any video; copies in `glitchThud` and inline in about 8 videos | 12 videos |
| `squeak`, `patter`, `skid`, `hiss`, `growl` | a mouse chirp, tiny feet, a skid, a cat hiss, a low growl | `2026-12-04-mouse.swift:525` to `:563`, ready to call from any video | mouse, panic, catman |
| `sting` | dun, dun, DUN over timpani | `2026-12-04-mouse.swift:574` | mouse, panic, typing |
| `drumroll` | ticks speeding up into the drop | `sound/main.swift:317`, shared; the originals are inline in `2026-12-02-sphynx.swift:272`, `2026-12-02-yarn.swift:519`, `2026-12-04-glowup.swift:450`, `2026-12-05-dangle.swift:506`, `2026-12-06-replay.swift:477` | 5 videos |
| `rewindWarble` | a falling square wave under a rewind | `sound/main.swift:326`, shared; the originals are inline in `2026-12-04-glowup.swift:473`, `2026-12-05-dangle.swift:492` and `2026-12-07-grounded.swift:486` | 3 videos |
| crunch, zip, sad horn | a crunch with pixel patter; a falling zip; a 2-note party horn | `2026-12-04-glowup.swift:435`, `:426`, `:460`; `2026-12-07-blowup.swift:604` | glowup, blowup |
| `puffCrunch`, `rustle` | a cheese puff between the teeth, from tiny to huge by `size`; a foil bag being moved about | `2026-12-30-broccoli.swift:494`, `:514` | broccoli |
| `slowSwipe`, `bonk`, `clunk`, `fallWhistle` | a slowed swipe, a bonk, a wooden clunk, a falling slide whistle | `2026-12-06-replay.swift:446`, `2026-12-07-blowup.swift:564`, `2026-12-05-dangle.swift:479`, `2026-12-07-grounded.swift:469` | one video each |
| `vfxWhine`, `vfxBoom` | a rising, wobbling whine into a burst, with more parts at higher levels | `2026-12-08-vfx.swift:546`, `:556` | vfx |
| `strain` | wood or rope creaking under a weight | `sound/main.swift:314`, shared; the original is `timberCreak` | anvil |
| `snip`, `pawPat`, `boing`, `anvilClang` | scissors locking shut; a soft pat of a paw; a rubbery slide up; an anvil landing, tuned to a note | `2026-12-28-anvil.swift:848` to `:876`; each takes its own time | anvil |
| `creak`, `slam` | wooden clicks that speed up and slow; a thud, a knock and a latch | `2026-12-09-made.swift:1058`, `:1063` | made |
| `timberCreak`, `timberCrack`, `timberCrash`, `timberSpring` | creaking wood, a crack, a heavy crash, a cartoon spring | `2026-12-14-timber.swift:858` to `:897` | timber |
| `drip`, `rain`, `rumble` | rising drips, band-passed rain, low thunder | `2026-12-10-lonely.swift:647`, `:652`, `:666`; `catmanRain` and `catmanThunder` at `2026-12-10-catman.swift:1728` and `:1740` | lonely, typing, catman |
| catman's sounds | breathing, snore, claw scrape, growl, sigh, 8-bit chip, ta-da, slap, scrabble, far crash, yawn | `2026-12-10-catman.swift:1755` to `:1861` | catman |
| glitch's sounds | code hum, scatter, rewind squeal, skipping record, stutter, shatter, glass tink, rise, rumble, hush tone, snap back | `2026-12-17-glitch.swift:821` to `:924` | glitch |
| `dinoStomp` | a boom, tick and pop | `2026-12-16-dino.swift:254` | dino |
| projector ticks | a tick for every frame that crosses the middle of the strip | `2026-12-09-made.swift:1107` | made |
| `projector` | a running film projector: 24 soft ticks a second over a motor hum, racing for the rewind, with a faint crackle. It returns a whole `Track`, not an `Effects` method, and reads `SilentCue` for its length and the rewind | `sound/silent.swift:271` | silent |
| `clockwork` | a wind-up key clicking, then running down and stopping. It returns a `Track`, and reads its times from `SilentCue.clicks`, which also turn the key in the picture | `sound/silent.swift:298` | silent |
| `newYearThump`, `newYearFirework` | something very heavy landing, with a knock for phone speakers; a soft boom and crackle, with no sharp bang, as people watch with their cats | `2026-12-30-newyear.swift:515`, `:526`; each takes its own time | newyear |

## Music tricks

The music can do more than play the theme. These are the ways videos have changed it:

- chase music that speeds up from 120 to 200 bpm and stops dead: `2026-12-04-mouse.swift:40` `MouseCue.beat`, `:397` `ChaseScore`, `:409` `addChase`, `:514` `mouseSoundtrack`; panic builds it a step at a time in `2026-12-04-panic.swift:332` `panicSoundtrack`, with a riser and a crash. `addChase` hard-codes mouse's miss time
- paste part of one track into another with 3 ms fades: `Track.mix` at `2026-12-03-music.swift:411`, called by mouse, panic, vfx, made, waves, band, catman and phase
- one part at a time, then all together: `2026-12-03-music.swift:425` `musicVideoSoundtrack`
- the theme twice for a 40-second video, with parts muted or played on another wave: `2026-12-08-vfx.swift:613`, `2026-12-09-made.swift:1020`, `2026-12-09-waves.swift:569`, `:541` `slowMelody`, `:554` `shapeMelody`
- the theme slowed to 80 bpm in F minor on recorded piano and strings: `2026-12-10-lonely.swift:541` `lonelySoundtrack`, also played by typing
- real silences, a sour music box, a drone, a heartbeat, climbing strings and an orchestral hit: `2026-12-10-catman.swift:1421` `catmanMusicGate`, `:1447` `catmanSour`, `:1490` `catmanDrone`, `:1527` `catmanHeartbeat`, `:1545` `catmanClimb`, `:1566` `catmanHit`
- each band part starts as its instrument arrives: `2026-12-10-band.swift:351` `bandSoundtrack` with `BandLineup` in `sound/band.swift`
- the theme on an old upright piano, with 2 strings a little out of tune with each other for each key, a little late and uneven like a person: `sound/silent.swift:43` `SilentPiano.key`, `:61` `silentPiano` (the theme's 20-second loop). It needs the VSCO 2 samples
- a piano that follows the picture, with a villain's tremolo, a run down the keys for a rewind, a tiptoe, a fanfare and dead silence for the joke: `sound/silent.swift:129` `silentFilmPiano`. It keeps what comes before the reveal on its own track, so it can stop dead there, echo and all. To keep it warm on a phone, the tune is played where it is written, not an octave up, and part of the top is filtered off
- a hush with only the glockenspiel, and extra notes where ornaments hit: `christmasTheme(hush:rings:)` at `sound/christmas.swift:59`, shared
- the theme crunched, reversed, tape-stopped and slowed to match the picture: `2026-12-17-glitch.swift:730` `glitchMusicRead`, `:750` `glitchMusic`
- a chiptune fanfare that belongs to a place on screen: it bursts in as a door opens, and is muffled and cut off as the door shuts, while the theme drops under it: `2026-12-27-letmeout.swift:340` `letMeOutGlory`, `:433` `letMeOutScore`. The script sets `music_gain=1` to keep that balance
- no music, so a TikTok sound can be added at posting: set `music=false` in the `.sh`, as `2026-12-16-dino.sh` does
- the theme's own tune over dread chords, faster each bar, then a held chord, silence and the plain theme, with only the tune for a stand-off: `2026-12-28-anvil.swift:814` `anvilScore`, `:715` `addDarkTune`, `:772` `addDrama`
- a shorter theme with no join to hear: play it from the start, stop dead for a second, and come back at its own drop, so the cut is hidden in the silence: `2026-12-30-newyear.swift:501` `newYearMusic`. A cut in the middle of the tune, where a chord played twice, sounded wrong to the user
