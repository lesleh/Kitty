# The Critters theme

Every video uses one 20-second chiptune theme, made sample by sample in `sound/main.swift` from the notes in `Score` in `shared.swift`. The music video plays its parts alone, from slices of the same theme. The user likes it and wants it kept across the series. Change it only when asked, and keep the limits below.

## Its shape

- 120 bpm, a bar every 2 seconds, 10 bars in all.
- F major. Bars 1 to 8 play F, C, Dm, Bb twice (I, V, vi, IV). Bars 9 and 10 are a Gm, C7 turnaround (ii, V7). The melody climbs A, Bb, B into the C that opens bar 1.
- The breakdown at 13 seconds: the drums, bass and melody stop, and the chords switch from a thin square wave to a softer triangle wave. A noise riser and a snare roll build to the drop.
- The drop at 14 seconds: a crash, and everything comes back. Each video puts its payoff here.
- A short riser in the last half-second, so every replay starts on the crash at 0 seconds.

## The mouse video's chase music

The mouse video keeps the theme's first bar and its turnaround, so it loops like every other video, and plays its own chase in between, from `mouseSoundtrack` in its file. The chase is in D minor, which shares the theme's notes, over 32 beats whose tempo rises from 120 to 200 bpm, so its cues sit on `MouseCue.beat` instead of the half-second grid. Every chase sound is cut short at 14 seconds, and the music is silent until the turnaround at 16. Its chord stabs sit on the off-beats, because the swats' swipes land on the beats.

## The lonely video's sad theme

The lonely video plays the theme's first 4 chords in F minor (Fm, Cm, Db, Bbm) at 80 bpm, 3 seconds a bar, on recorded piano and strings from `sound/orchestra.swift`. The tune is the theme's, with A, D and E flattened. An F major swell at 12 seconds leads to the hush, and the chiptune theme's last 3 bars come back on the drop. The recorded instruments are doubled in level, so the sad part sits about 3 dB under the chiptune. The chiptune's build at the very end is left out, because the loop goes back to the rain and no crash.

## The catman video's score

The catman video does not use the chiptune theme. Its score is all recorded instruments, built in `catmanScore` in its file. A drone of cellos on F, with violas on B a tritone above, never changes chord. A music box, the glockenspiel samples detuned and wobbling, plays the theme slowly with every C turned to B. It stops one note before the end, and the missing F arrives as the whole orchestra on the tackle. The fight plays the theme at 120 bpm, and a low cello plays it in tune for Catman. The silences cut the music to zero, reverb included, with `catmanMusicGate`, so a silence is never a fading tail. The 8-bit sounds are only the jokes: the ta-da, the slaps and the scrabbling. The glockenspiel files end in the note name, such as `glock_medium_C6.wav`, which `Instrument` cannot read, so the file loads them itself.

## Limits for any change

- Keep the turnaround as the last 2 bars. Without it the loop restarts the tune halfway through its phrase, which the user heard as music that "doesn't loop".
- Change the length only in whole 2-second bars, and keep it in step with `duration` in `shared.swift`.
- Keep the bass above about 100 Hz. Phone speakers barely play anything lower, so a deeper bass disappears on TikTok.
- The music is mixed at half volume (`volume=0.5` in `make_sound` in `lib.sh`) under the sound effects. The user found it too loud before that.
- Noise uses fixed seeds (`Seed`), so repeated bars come out identical. The Audacity project depends on that to share one sample file between repeats.

## Sound bugs already fixed

- Clicks. A sound that starts or stops away from zero makes the speaker jump, which is heard as a click. `Track.add` fades every sound out over its last 3 milliseconds. A sound whose wave starts away from zero, such as a triangle, needs its own fade-in too, as the bass has (`min(1, u * 333)`). To check for clicks, measure the biggest jump between samples at note changes against the jumps inside a note. The bass clicks were 35 times bigger before the fix.
- A square wave starting on a beat with other hits pushed the encoded true peak to +0.9 dBFS in the yarn video, though the mix peaked at -1.8 dBFS. A triangle wave with a 3 millisecond fade-in fixed it. Use soft-edged sounds for anything that lands with a swipe on the beat.
- Peaks over full scale after AAC encoding. Loudness is set in 2 passes to -14 LUFS with a true peak limit of -2 dB, which leaves room for the encoder.
- Clipping when downmixing. Converting the stereo mix to mono raised it by 3 to 4 dB and clipped it. Lower the level before any downmix.

## Audacity

The user has Audacity 4.0.2. It ignores clip names in the Audacity 2 project format, so each instrument gets a label track that names its clips. Music clips are cut at each bar and at `Music.breakdown`, and silence is trimmed off both ends of every clip.

## Explaining the music

The user is learning how the music works, so explain changes in plain terms: note numbers, wave shapes and fades. An HTML explainer of the theme was built by hand in one session, with playable piano keys. It is not in the repo, and its audio clips in the full theme, drums and chords. The user said to leave that for now.
