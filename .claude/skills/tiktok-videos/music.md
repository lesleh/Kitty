# The Critters theme

Every video uses one 20-second chiptune theme, made sample by sample in `sound/main.swift` and `sound/theme.swift` from the notes in `Score` in `shared.swift`. The music video plays its parts alone, from slices of the same theme. The user likes it and wants it kept across the series. Change it only when asked, and keep the limits below.

## Its shape

- 120 bpm, a bar every 2 seconds, 10 bars in all.
- F major. Bars 1 to 8 play F, C, Dm, Bb twice (I, V, vi, IV). Bars 9 and 10 are a Gm, C7 turnaround (ii, V7). The melody climbs A, Bb, B into the C that opens bar 1.
- The parts, chosen on 19 December 2026 in the theme mixer: disco drums (four on the floor with an open hat on every off-beat), a syncopated bass that fills the gaps the kick and tune leave, a galloping arpeggio (an 8th then two 16ths), and the tune on an NES-style stepped triangle. `Theme` in `sound/theme.swift` sets them.
- The tune keeps the score's notes and adds 2 ornaments, chosen the same day: a grace note a step below each bar's first note and each beat 3 note, and a turnaround run in 16ths up to C and back, then B into bar 1. `Score.melody` stays plain, and `graceNotes` and `turnaroundRun` in `sound/theme.swift` add them.
- The music and waves videos draw the parts they play, so they call `music(version: .original)`, the parts from before that date. Keep any video that draws the theme's notes on the version it was drawn for.
- The breakdown at 13 seconds: the drums, bass and melody stop, and the chords switch from a thin square wave to a softer triangle wave. A noise riser and a snare roll build to the drop.
- The drop at 14 seconds: a crash, and everything comes back. Each video puts its payoff here.
- A short riser in the last half-second, so every replay starts on the crash at 0 seconds.

## The mouse video's chase music

The mouse video keeps the theme's first bar and its turnaround, so it loops like every other video, and plays its own chase in between, from `mouseSoundtrack` in its file. The chase is in D minor, which shares the theme's notes, over 32 beats whose tempo rises from 120 to 200 bpm, so its cues sit on `MouseCue.beat` instead of the half-second grid. Every chase sound is cut short at 14 seconds, and the music is silent until the turnaround at 16. Its chord stabs sit on the off-beats, because the swats' swipes land on the beats.

## The lonely video's sad theme

The lonely video plays the theme's first 4 chords in F minor (Fm, Cm, Db, Bbm) at 80 bpm, 3 seconds a bar, on recorded piano and strings from `sound/orchestra.swift`. The tune is the theme's, with A, D and E flattened. An F major swell at 12 seconds leads to the hush, and the chiptune theme's last 3 bars come back on the drop. The recorded instruments are doubled in level, so the sad part sits about 3 dB under the chiptune. The chiptune's build at the very end is left out, because the loop goes back to the rain and no crash.

## The catman video's score

The catman video does not use the chiptune theme. Its score is all recorded instruments, built in `catmanScore` in its file. A drone of cellos on F, with violas on B a tritone above, never changes chord. A music box, the glockenspiel samples detuned and wobbling, plays the theme slowly with every C turned to B. It stops one note before the end, and the missing F arrives as the whole orchestra on the tackle. The fight plays the theme at 120 bpm, and a low cello plays it in tune for Catman. The silences cut the music to zero, reverb included, with `catmanMusicGate`, so a silence is never a fading tail. The 8-bit sounds are only the jokes: the ta-da, the slaps and the scrabbling. The glockenspiel files end in the note name, such as `glock_medium_C6.wav`, which `Instrument` cannot read, so the file loads them itself.

## The band version of the theme

`sound/band.swift` plays the theme on recorded instruments from the sample library in `sound/orchestra.swift`, with the same notes, form, hush and drop as the chiptune, so it fits any video cut to the theme:

- drums: a concert bass drum over the theme's synth kick, which gives the punch a phone speaker can play, a snare on 2 and 4, and a tambourine on the off-beats
- bass: a double bass, plucked
- chords: a marimba arpeggio, piano off-beats, a violin pad and horn stabs, with a harp arpeggio in the hush
- tune: xylophone and plucked violins, then trumpet, then trumpet and violins from the drop

`BandLineup` sets when the band takes over each part, which instrument plays the arpeggio, when the trumpet, the piano off-beats and the violin pad come in, and whether the full band's extra colour plays: the triangle, the harp in the hush, the xylophone on the tune and the horn stabs. Each part is silent until its time, so a video can play the chiptune's part until then. Some of the library's file names are an octave or 2 off the pitch they sound, so each instrument's offset was measured. The glockenspiel files are near silent, so the band leaves them out.

The band video plays only the band, and brings each part in as its first instrument lands: drums from frame 0, double bass at 2 seconds, the marimba arpeggio at 4, piano off-beats at 6, the tune on xylophone and plucked violins at 8, and the trumpet and the violin pad at 10. The full band's extra colour plays as usual, so the triangle, the harp in the hush and the horn stabs each get an instrument too. The loop goes from the full band back to drums alone on frame 0, with the crash. An earlier version swapped the chiptune for the band a part at a time, then crushed the band back to chiptune at the end. The user replaced it with this simpler one.

## The pop punk version of the theme

`sound/rock.swift` plays the theme as pop punk, aiming for Paramore. The phase video plays it. It runs at 180 bpm in a loop of 12 bars, 16 seconds. The user said a video can follow the music's length, so it is not stretched to 20 seconds. Its cues do not match `Music.breakdown` and `Music.drop`, so a video cut to it takes its cues from `RockScore` in `shared.swift`, as the phase video does. `RockScore.drums` lists every drum hit, so the picture can move with the drums. The samples come from 3 free libraries in `~/oss`, or the folder in `ROCK_SAMPLES`, and the file's header lists them. All 3 are public domain or CC0.

The form uses all of the theme's chords and tune:

- bars 0 and 1, drums alone: the verse beat with a crash on frame 0 and a snare pickup into the verse. The user asked for this so the music video can open on the drums
- bars 2 to 5, verse: from 2.67 seconds, palm-muted guitars, closed hi-hat, the tune on lead guitar at its own pitch
- bars 6 and 7, pre-chorus: from 8 seconds, the theme's Gm and C7 turnaround, open guitars, the kick on every beat and the tune an octave up. The band stops halfway through bar 7, at 10 seconds, and a snare roll and the tune's climb lead into the chorus
- bars 8 to 11, chorus: from 10.67 seconds, a crash every bar, the second guitar an octave up and the tune doubled in octaves. A tom fill in the last bar leads back into the drums

2 rhythm guitars strum power chords in 8ths all the way through, each from different takes, so they sound like 2 players. The bass plays 8ths on the root. An earlier version at 120 bpm, with piano and a clean guitar, sounded like pop and not rock, and the user rejected it.

No free library has a distorted guitar, so `overdrive` plays the FreePats direct guitar through a high-pass, 2 stages of soft clipping and a speaker roll-off. The clipping comes out near full scale whatever goes in, so `overdrive` sets the guitar's level after it.

## The Christmas special

`sound/christmas.swift` plays the theme's Christmas special. It keeps the tune's pitches, the form, 120 bpm and 2-second bars, so it still cuts to the other videos. It is a 20-second loop with no intro and no ending: bar 10's C7 leads straight back into bar 1, and the reverb's tails wrap round to the start. The Christmas video plays it, and `tools/video/christmas-music.sh` makes it on its own in `build/video/christmas`.

- Why it changed: the first version kept the tune's rhythm and added richer chords, and the user said it sounded bad. The tune moves every half-beat and never holds a note, so the new chords had nothing to sit on. A sketch with held phrase ends won against a 3/4 waltz sketch.
- Harmony: `ChristmasScore` in `shared.swift` leaves `Score` unchanged. Bars 1 and 5 are F6, bars 2 and 6 are A7, bars 3 and 7 are Dm7, bar 4 is Bbmaj7, bar 8 goes Bb then Bbm6 (the minor iv) on beat 3, bar 9 is Gm7 and bar 10 is C7.
- Tune: bars 2 and 6 hold their G from beat 3, bar 4 holds its A (the major 7th of Bbmaj7) and bar 8 holds a Db, the minor iv's sigh. Every other bar is unchanged.
- Feel: a light shuffle, each off-beat 8th pushed to 0.6 of the beat.
- Shape: bars 1 to 4 are glockenspiel, a ringing upright piano chord on every beat, a walking double bass and sleigh bells. Bars 5 to 10 add the flute doubling the glockenspiel, the violin pad and a soft snare on 2 and 4. Horn and trombone stabs play bars 8 to 10. A bell tree marks bars 1 and 5, and a harp run leads into each.
- Balance: the tune sits about 3 dB over the next loudest part in every section.
- The library has no celesta, chimes, brushes or handclaps, so the glockenspiel takes the tune and a soft snare takes the backbeat.
- The glockenspiel sounds an octave above its file names, and is quiet rather than silent: about 15 dB under the piano, so it plays at a high gain. The upright piano in `Keys/Upright Piano` numbers its files instead of naming notes, a major third apart from A0.
- The double bass fades in over 12 milliseconds rather than 4. Each recorded pluck starts with finger noise that measured 47 times the jumps inside the note with a 4-millisecond fade, and 17 times with 12. The pluck's body peaks about 70 milliseconds in, so the longer fade keeps it.

## Limits for any change

- Keep the turnaround as the last 2 bars. Without it the loop restarts the tune halfway through its phrase, which the user heard as music that "doesn't loop".
- Change the length only in whole 2-second bars, and keep it in step with `duration` in `shared.swift`.
- Keep the bass above about 100 Hz. Phone speakers barely play anything lower, so a deeper bass disappears on TikTok.
- The clap and hats are noise with each sample's difference from the last, which rises 6 dB an octave, so one low-pass stage only stops it rising. The theme's drums use 2 stages (`DrumTone.soft`), chosen after the user found the disco drums a little harsh. Use `LowPassChain` with 2 or more stages for any new noise drum.
- Keep the theme soft and chiptune. On 19 December 2026 the user found it loud and grating: the square voices are band-limited (`pulse`) and filtered, the hats and claps are filtered and quiet, and the tune sits about 3 dB under the drums rather than 11. Do not bring back raw square waves. The user rejected sampled drums and every non-chip voice.
- Try a change to a part in the theme mixer first: add a `Variation` to its row in `tools/video/mixer/variations.swift` and run `tools/video/theme-mixer.sh`. The user picks by ear there. Each option is matched to the theme part's loudness, so a choice is about the sound, not the level.
- An added note must be in key, and a note on a beat must not be a semitone from the chord. The mixer build checks the spiced tunes with `clashes` and prints any that break this.
- Write bass and walking lines from music theory, and check every note against the tune: chord notes on beats 1 and 3, no note a semitone from the tune. The first walking bass broke both rules and the user heard it as "half wrong". The user also preferred a steady drum pulse: syncopated drums under the straight tune sounded wrong, while syncopation in the bass worked.
- The music sits 8 dB under each video's sound effects, measured in `music_gain_for` in `lib.sh`. A video whose own score is the point sets `music_gain=0.5` in its script, the old fixed level.
- Every video's sound is set to -18 LUFS (`loudness` in `lib.sh`), quieter than TikTok's usual -14, because the user found the louder mix tiring.
- Noise uses fixed seeds (`Seed`), so repeated bars come out identical.

## Sound bugs already fixed

- Clicks. A sound that starts or stops away from zero makes the speaker jump, which is heard as a click. `Track.add` fades every sound out over its last 3 milliseconds. A sound whose wave starts away from zero, such as a triangle, needs its own fade-in too, as the bass has (`min(1, u * 333)`). To check for clicks, measure the biggest jump between samples at note changes against the jumps inside a note. The bass clicks were 35 times bigger before the fix.
- A square wave starting on a beat with other hits pushed the encoded true peak to +0.9 dBFS in the yarn video, though the mix peaked at -1.8 dBFS. A triangle wave with a 3 millisecond fade-in fixed it. Use soft-edged sounds for anything that lands with a swipe on the beat.
- Peaks over full scale after AAC encoding. Loudness is set in 2 passes to `loudness` with a true peak limit of -2 dB, which leaves room for the encoder.
- Clipping when downmixing. Converting the stereo mix to mono raised it by 3 to 4 dB and clipped it. Lower the level before any downmix.

## Explaining the music

The user is learning how the music works, so explain changes in plain terms: note numbers, wave shapes and fades. An HTML explainer of the theme was built by hand in one session, with playable piano keys. It is not in the repo, and its audio clips in the full theme, drums and chords. The user said to leave that for now.
