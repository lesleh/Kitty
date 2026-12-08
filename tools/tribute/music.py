#!/usr/bin/env python3
"""A 20-second music-box chiptune in F major at 96 bpm, 8 bars of 4/4, that loops without a seam.

    python tools/tribute/music.py <out.wav>

Bars start every 2.5 seconds. A sparkly arpeggio rises through bars 4 and 5 and resolves on the downbeat
of bar 6, at 12.5 seconds. Bars 7 and 8 turn round, with a small swell, into bar 1. Every note and echo
that runs past 20 seconds wraps round to the start, so the end flows into the beginning.
"""
import re
import subprocess
import sys
import wave

import numpy as np

RATE = 48000
BPM = 96
BEAT = 60 / BPM
BARS = 8
LENGTH = int(round(BARS * 4 * BEAT * RATE))
TARGET_LUFS = -14.0

# Chord roots and tones per half bar (2 beats), as MIDI notes. F | C/E | Dm | Bb | Gm7 C | F | Bb | Gm7 C.
HALF_BARS = [
    ("F", [65, 69, 72]), ("F", [65, 69, 72]),
    ("C/E", [64, 67, 72]), ("C/E", [64, 67, 72]),
    ("Dm", [62, 65, 69]), ("Dm", [62, 65, 69]),
    ("Bb", [58, 62, 65]), ("Bb", [58, 62, 65]),
    ("Gm7", [55, 58, 62, 65]), ("C", [60, 64, 67, 70]),
    ("F", [65, 69, 72]), ("F", [65, 69, 72]),
    ("Bb", [58, 62, 65]), ("Bb", [58, 62, 65]),
    ("Gm7", [55, 58, 62, 65]), ("C", [60, 64, 67, 70]),
]
# Bass: (beat, MIDI note, beats long).
BASS = [
    (0, 41, 2), (2, 41, 2), (4, 40, 2), (6, 36, 2), (8, 38, 2), (10, 33, 2),
    (12, 34, 2), (14, 41, 2), (16, 43, 2), (18, 36, 2), (20, 41, 4),
    (24, 34, 2), (26, 38, 2), (28, 43, 2), (30, 36, 2),
]
# Lead melody: (beat, MIDI note, beats long). It ends on a C that leads back into the first A.
MELODY = [
    (0, 69, 1), (1, 72, 1), (2, 77, 1.5), (3.5, 76, 0.5),
    (4, 76, 1), (5, 74, 0.5), (5.5, 72, 0.5), (6, 67, 2),
    (8, 65, 1), (9, 69, 1), (10, 74, 1.5), (11.5, 72, 0.5),
    (12, 70, 1), (13, 74, 1), (14, 77, 2),
    (16, 79, 1.5), (17.5, 77, 0.5), (18, 76, 1), (19, 79, 1),
    (20, 81, 2), (22, 79, 1), (23, 77, 1),
    (24, 74, 1), (25, 77, 1), (26, 82, 1.5), (27.5, 81, 0.5),
    (28, 79, 2), (30, 76, 1), (31, 72, 1),
]


def hz(note):
    return 440 * 2 ** ((note - 69) / 12)


def additive(freq, seconds, harmonics, vibrato=0.0):
    """Band-limited waveform from a list of (harmonic, amplitude), so nothing aliases."""
    t = np.arange(int(seconds * RATE)) / RATE
    wobble = vibrato * np.clip((t - 0.25) / 0.3, 0, 1) * np.sin(2 * np.pi * 5.2 * t)
    phase = 2 * np.pi * freq * np.cumsum(1 + wobble) / RATE
    out = np.zeros_like(t)
    for n, amp in harmonics:
        if n * freq < RATE / 2.2:
            out += amp * np.sin(n * phase)
    return out


def triangle(freq, seconds, steps=None):
    wave_ = additive(freq, seconds, [(n, (-1) ** ((n - 1) // 2) / n**2) for n in range(1, 40, 2)])
    wave_ *= 8 / np.pi**2
    if steps:
        wave_ = np.round(wave_ * steps / 2) / (steps / 2)
    return wave_


def pulse(freq, seconds, duty, top=12, vibrato=0.0):
    harmonics = [(n, 2 * np.sin(np.pi * n * duty) / (np.pi * n)) for n in range(1, top + 1)]
    return additive(freq, seconds, harmonics, vibrato)


def envelope(samples, attack=0.005, decay=0.6, sustain=0.0, release=0.04, held=None):
    t = np.arange(samples) / RATE
    env = np.minimum(t / attack, 1) * (sustain + (1 - sustain) * np.exp(-t / decay))
    if held is not None:
        env *= np.clip(1 - (t - held) / release, 0, 1)
    return env


class Track:
    def __init__(self):
        self.left = np.zeros(LENGTH)
        self.right = np.zeros(LENGTH)

    def add(self, start, sound, gain=1.0, pan=0.0):
        """Adds sound at start seconds, wrapping anything past the end round to the beginning."""
        index = (int(round(start * RATE)) + np.arange(len(sound))) % LENGTH
        np.add.at(self.left, index, sound * gain * np.sqrt((1 - pan) / 2))
        np.add.at(self.right, index, sound * gain * np.sqrt((1 + pan) / 2))

    def mix(self, other, gain=1.0):
        self.left += other.left * gain
        self.right += other.right * gain


def circular(signal, impulse):
    """Convolution that wraps round, so echoes and reverb past the end land at the start."""
    size = len(signal)
    kernel = np.zeros(size)
    kernel[: len(impulse)] = impulse
    return np.fft.irfft(np.fft.rfft(signal) * np.fft.rfft(kernel), size)


def lowpass(signal, cutoff):
    spectrum = np.fft.rfft(signal)
    freqs = np.fft.rfftfreq(len(signal), 1 / RATE)
    return np.fft.irfft(spectrum / np.sqrt(1 + (freqs / cutoff) ** 4), len(signal))


def highpass(signal, cutoff):
    spectrum = np.fft.rfft(signal)
    freqs = np.fft.rfftfreq(len(signal), 1 / RATE)
    return np.fft.irfft(spectrum / np.sqrt(1 + (cutoff / np.maximum(freqs, 1e-3)) ** 4), len(signal))


def lead_note(note, beats):
    seconds = beats * BEAT
    tone = triangle(hz(note), seconds + 0.3) + 0.35 * pulse(hz(note), seconds + 0.3, 0.25, top=8, vibrato=0.004)
    return tone * envelope(len(tone), attack=0.012, decay=0.9, sustain=0.35, release=0.25, held=seconds)


def box_note(note, seconds=0.9):
    """Music-box pluck: a triangle with a quiet octave ping, quick to fade."""
    t = triangle(hz(note), seconds) + 0.25 * additive(hz(note) * 2, seconds, [(1, 1.0)])
    return t * envelope(len(t), attack=0.002, decay=0.28)


def sparkle_note(note, seconds=0.5):
    tone = pulse(hz(note), seconds, 0.125, top=10) * 0.6 + additive(hz(note) * 2, seconds, [(1, 0.4)])
    return tone * envelope(len(tone), attack=0.002, decay=0.12)


def box_notes():
    """The music box: (beat, MIDI note) pairs. Bars 1 to 3 and 6 to 8, a gentle 8th-note pattern over each
    half bar's chord."""
    notes = []
    for half, (_, chord) in enumerate(HALF_BARS):
        if half in (6, 7, 8, 9):
            continue
        tones = [n + 12 for n in chord[:3]]
        pattern = [tones[0], tones[1], tones[2], tones[1]]
        if half in (10, 11):
            # Bar 6: falling after the resolution, so it settles.
            pattern = [tones[2] + 12, tones[2], tones[1], tones[0]]
        notes += [(half * 2 + i / 2, note) for i, note in enumerate(pattern)]
    return notes


def main():
    out = sys.argv[1]
    sixteenth = BEAT / 4

    lead = Track()
    for beat, note, beats in MELODY:
        lead.add(beat * BEAT, lead_note(note, beats), 0.32)

    bass = Track()
    for beat, note, beats in BASS:
        seconds = beats * BEAT
        tone = triangle(hz(note), seconds + 0.08, steps=16)
        bass.add(beat * BEAT, tone * envelope(len(tone), 0.006, 1.2, 0.6, 0.06, held=seconds - 0.02), 0.5)

    box = Track()
    for i, (beat, note) in enumerate(box_notes()):
        box.add(beat * BEAT, box_note(note), 0.17, pan=-0.25 if i % 2 else 0.25)

    sparkle = Track()
    # Bars 4 and 5: 16th notes climbing through each chord, an octave higher every half bar, ending high on
    # the bar 6 downbeat.
    climb = []
    for step in range(4):
        tones = HALF_BARS[6 + step][1][:3]
        floor = 65 + 3 * step
        every = sorted(t + 12 * k for t in tones for k in range(-2, 5) if t + 12 * k >= floor)
        climb += every[:8]
    for i, note in enumerate(climb):
        swell = 0.5 + 0.5 * i / len(climb)
        sparkle.add(6 * 2 * BEAT + i * sixteenth, sparkle_note(note), 0.11 * swell, pan=np.sin(i * 0.9) * 0.5)
    # The resolution: a bright F major spread on the downbeat of bar 6.
    for i, note in enumerate([77, 81, 84, 89, 93]):
        sparkle.add(10 * 2 * BEAT + i * 0.018, box_note(note, 1.6), 0.2, pan=(i - 2) * 0.2)

    drums = Track()
    rng = np.random.default_rng(3)
    tick = rng.normal(0, 1, int(0.03 * RATE)) * envelope(int(0.03 * RATE), 0.001, 0.008)
    t = np.arange(int(0.18 * RATE)) / RATE
    kick = np.sin(2 * np.pi * np.cumsum(55 + 90 * np.exp(-t / 0.02)) / RATE) * np.exp(-t / 0.09)
    for beat in range(BARS * 4):
        if beat >= 4:
            drums.add((beat + 0.5) * BEAT, tick, 0.05, pan=0.3)
    # A soft shimmer that swells into the resolution at 12.5 seconds.
    swell = rng.normal(0, 1, int(2.5 * RATE)) * np.linspace(0, 1, int(2.5 * RATE)) ** 3
    drums.add(10 * BEAT * 2 - 2.5, swell, 0.03)
    # And a smaller one into bar 1, under the camera's move back into the close-up.
    drums.add(LENGTH / RATE - 2.5, swell, 0.02)
    drums.left, drums.right = highpass(drums.left, 300), highpass(drums.right, 300)
    kick_track = Track()
    for beat in range(0, BARS * 4, 4):
        kick_track.add(beat * BEAT, kick, 0.35)

    mix = Track()
    mix.mix(lead)
    mix.mix(bass)
    mix.mix(box)
    mix.mix(sparkle)
    mix.mix(drums)
    mix.mix(kick_track)
    # A dotted-8th echo on the music box and sparkles, and a short soft room on everything.
    echo = np.zeros(int(0.8 * RATE))
    echo[int(0.75 * BEAT * RATE)] = 0.28
    for track in (box, sparkle, lead):
        mix.left += circular(track.right, echo)
        mix.right += circular(track.left, echo)
    room_t = np.arange(int(1.2 * RATE)) / RATE
    room = rng.normal(0, 1, (2, len(room_t))) * np.exp(-room_t / 0.32) * 0.012
    room[:, : int(0.012 * RATE)] = 0
    left = mix.left + circular(lowpass(mix.left, 5000), room[0])
    right = mix.right + circular(lowpass(mix.right, 5000), room[1])
    stereo = np.stack([lowpass(left, 11000), lowpass(right, 11000)], axis=1)

    stereo = loudness(stereo)
    write(out, stereo)
    # The K-weighting above is an approximation, so trim once against ffmpeg's own meter.
    stereo = limit(stereo * 10 ** ((TARGET_LUFS - measured(out)) / 20))
    write(out, stereo)
    print(f"{out}: {LENGTH / RATE:.3f} s, peak {20 * np.log10(np.abs(stereo).max()):.2f} dBFS")


def write(path, stereo):
    pcm = np.clip(np.round(stereo * 32767), -32768, 32767).astype("<i2")
    with wave.open(path, "wb") as f:
        f.setnchannels(2)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(pcm.tobytes())


def measured(path):
    report = subprocess.run(
        ["ffmpeg", "-hide_banner", "-nostats", "-i", path, "-af", "ebur128", "-f", "null", "-"],
        capture_output=True, text=True).stderr
    return float(re.findall(r"I:\s+(-?[\d.]+) LUFS", report)[-1])


def k_weight(signal):
    """The K-weighting of ITU-R BS.1770, as a frequency response: a high shelf and a high-pass."""
    freqs = np.fft.rfftfreq(len(signal), 1 / RATE)
    shelf = 1 + (10 ** (4 / 20) - 1) / (1 + (1500 / np.maximum(freqs, 1e-3)) ** 2)
    high = 1 / np.sqrt(1 + (38 / np.maximum(freqs, 1e-3)) ** 4)
    return np.fft.irfft(np.fft.rfft(signal, axis=0) * (shelf * high)[:, None], len(signal), axis=0)


def loudness(stereo):
    """Scales to about TARGET_LUFS, with a soft limit so the peak stays under -1 dBFS."""
    weighted = k_weight(stereo)
    lufs = -0.691 + 10 * np.log10((weighted**2).mean(0).sum())
    return limit(stereo * 10 ** ((TARGET_LUFS - lufs) / 20))


def limit(stereo):
    """Soft limit, so the peak stays under -1 dBFS."""
    stereo = stereo.copy()
    ceiling = 10 ** (-1.2 / 20)
    over = np.abs(stereo) > ceiling * 0.8
    knee = ceiling * 0.8
    stereo[over] = np.sign(stereo[over]) * (knee + (ceiling - knee) * np.tanh((np.abs(stereo[over]) - knee) / (ceiling - knee)))
    return stereo


if __name__ == "__main__":
    main()
