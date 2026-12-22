#!/usr/bin/env python3
"""Pachelbel's Canon in D, sung by 4 cats. Every sound is a recorded meow, moved to each note's pitch and length.

    pip install numpy scipy pyworld
    tools/video/canon/get-cats.sh build/video/canon
    python3 tools/video/canon/canon.py build/video/canon build/video/canon/canon.wav [--full]

The folder holds one meow for each cat, as mono 16-bit WAVs at 44100 Hz: tenor.wav (the kitten), lead.wav, bari.wav
and bass.wav. By default this writes the 20-second cut for a video, at 120 bpm with a chord every second: 3 cats sing,
the kitten tries one note at 9.25 seconds, everyone stops at 13, the fast bit starts on the drop at 14, and the last
chord lands at 18. The reverb's tail wraps round to the start, so it loops. --full writes the 44-second version, where
the cats join one at a time.
"""
import argparse
import wave

import numpy as np
import pyworld as pw
from scipy.signal import butter, fftconvolve, sosfilt

RATE = 44100
FRAME = 5.0  # milliseconds between pitch readings
# Each cat's place from left to right, level in dB, and how far its vowel follows its pitch: 0 keeps the cat's own
# size, and 1 makes it shrink or grow with the note.
CATS = {"tenor": (0.45, -9.5, 0.6), "lead": (-0.15, -4, 0.5), "bari": (0.15, -8, 0.6), "bass": (-0.4, -4, 0.55)}

# MIDI notes for each chord, D A Bm F#m G D G A. The bass sings an octave above Pachelbel's, for phone speakers.
BASS = [[62], [57], [59], [54], [55], [50], [55], [57]]
FIRST = [[78], [76], [74], [73], [71], [69], [71], [73]]
SECOND = [[74], [73], [71], [69], [67], [66], [67], [64]]
THIRD = [[74, 78], [81, 79], [78, 74], [78, 76], [74, 71], [74, 81], [79, 83], [81, 79]]
FAST = [
    [81, 78, 79, 81, 78, 79], [81, 69, 71, 73, 74, 76, 78, 79], [78, 74, 76, 78, 66, 67], [69, 71, 69, 67, 69, 66, 67, 69],
    [67, 71, 69, 67, 66, 64], [66, 64, 62, 64, 66, 67, 69, 71], [67, 71, 69, 71, 73, 74], [69, 71, 73, 74, 76, 78, 79, 81],
]
LAST = {"bass": 50, "bari": 69, "lead": 74, "tenor": 78}


def hertz(note):
    return 440 * 2 ** ((note - 69) / 12)


class Meow:
    """One recorded meow, taken apart into its pitch, its vowel and its breath."""

    def __init__(self, path):
        with wave.open(path) as w:
            if (w.getnchannels(), w.getsampwidth(), w.getframerate()) != (1, 2, RATE):
                raise SystemExit(f"{path} must be a mono 16-bit WAV at {RATE} Hz")
            x = np.frombuffer(w.readframes(-1), "<i2").astype(float) / 32768
        x = x / abs(x).max() * 0.8
        f0, t = pw.harvest(x, RATE, f0_floor=350, f0_ceil=1100, frame_period=FRAME)
        f0 = pw.stonemask(x, f0, t, RATE)
        voiced = np.flatnonzero(f0 > 0)
        if not len(voiced):
            raise SystemExit(f"{path} has no clear pitch between 350 and 1100 Hz")
        self.pitch = np.median(f0[voiced])
        f0 = np.interp(np.arange(len(f0)), voiced, f0[voiced])
        vowel, breath = pw.cheaptrick(x, f0, t, RATE), pw.d4c(x, f0, t, RATE)
        level = np.sqrt(vowel.sum(1))
        loud = np.flatnonzero(level > 0.12 * level.max())
        keep = slice(loud[0], loud[-1] + 1)
        self.f0, self.vowel, self.breath = f0[keep], np.log(vowel[keep] + 1e-16), breath[keep]

    def sing(self, hz, length, follow, rng):
        n, count = max(8, int(length * 1000 / FRAME)), len(self.f0)
        # The "m" and the "ow" stay near their own speed, and the vowel between them stretches.
        a, b = 0.25 * count, 0.72 * count
        squeeze = min(1, 0.5 * n / (a + count - b))
        start, stop = a * squeeze, n - (count - b) * squeeze
        frame = np.arange(n)
        at = np.interp(frame, [0, start, stop, n - 1], [0, a, b, count - 1])
        if stop - start > 60:  # keeps a long vowel from freezing
            at += np.where((frame > start) & (frame < stop), 1.5 * np.sin(frame / 19), 0)
        at = np.clip(at, 0, count - 1)
        low = at.astype(int)
        high, mix = np.minimum(low + 1, count - 1), (at - low)[:, None]
        # Moves the vowel part of the way with the pitch, so the bass sounds like a bigger cat.
        bins = np.arange(self.vowel.shape[1])
        source = np.minimum(bins / (hz / self.pitch) ** follow, bins[-1])
        left = source.astype(int)
        right, part = np.minimum(left + 1, bins[-1]), source - left

        def shape(table):
            rows = table[low] * (1 - mix) + table[high] * mix
            return (rows[:, left] * (1 - part) + rows[:, right] * part).copy(order="C")

        # The pitch, in cents from the note: a scoop up, some of the meow's own slide, a fall and a little vibrato.
        t, short = frame * FRAME / 1000, length < 0.3
        scoop, settle, fall, tail = (50, 0.01, 60, 0.03) if short else (130, 0.028, 170, 0.09)
        slide = 1200 * np.log2(self.f0[low] / np.median(self.f0[low]))
        cents = 0.4 * slide * np.clip((t - 0.03) / 0.05, 0, 1) - scoop * np.exp(-t / settle)
        cents -= fall * np.clip((t - (length - tail)) / tail, 0, 1) ** 2
        # Centres the middle of the meow on the note. Without this the baritone sang half a semitone sharp.
        cents -= np.mean(cents[int(0.25 * n):int(0.8 * n)]) - rng.normal(0, 4)
        if length > 0.5:
            cents += 16 * np.sin(2 * np.pi * 5.4 * t + rng.uniform(0, 6)) * np.clip((t - 0.3) / 0.4, 0, 1)
        y = pw.synthesize(hz * 2 ** (cents / 1200), np.exp(shape(self.vowel)), np.clip(shape(self.breath), 0, 1), RATE, FRAME)
        y = y[:int(length * RATE)]
        # Evens out the level a little, but keeps the swell.
        level = np.sqrt(np.convolve(y * y, np.ones(1323) / 1323, "same") + 1e-9)
        y = y / (level + 0.15 * level.max()) ** 0.3
        u = np.arange(len(y)) / RATE
        y *= np.clip(u / 0.012, 0, 1) * np.clip((length - u) / (0.02 if short else 0.05), 0, 1)
        return y / np.sqrt((y * y).mean() + 1e-12) * 0.1


class Score:
    """Each cat's notes, as (start, length, MIDI note, gain)."""

    def __init__(self, chord):
        self.chord, self.notes = chord, {cat: [] for cat in CATS}

    def add(self, cat, start, length, note, gain=1.0):
        self.notes[cat].append((start, length, note, gain))

    def line(self, cat, start, line):
        for i, notes in enumerate(line):
            for k, note in enumerate(notes):
                self.add(cat, start + (i + k / len(notes)) * self.chord, self.chord / len(notes), note)

    def fast(self, start, chords):
        """The fast bit, for the kitten: a bar of 6 notes gallops, an 8th then two 16ths, and a bar of 8 is all 16ths."""
        step = self.chord / 8
        for i, notes in enumerate(chords):
            at = start + i * self.chord
            for note, held in zip(notes, [2, 1, 1, 2, 1, 1] if len(notes) == 6 else [1] * 8):
                self.add("tenor", at, held * step, note, 1.5)
                at += held * step

    def end(self, start, length):
        for cat, note in LAST.items():
            self.add(cat, start, length, note)


def video_score():
    score = Score(1.0)

    def pick(line, chords):
        return [line[i] for i in chords]

    # The second time round skips F#m, G and D, so the hush falls after the A chord, which wants to go home to D.
    short, drop = [0, 1, 2, 6, 7], [0, 1, 6, 7]
    for start, chords, lead, bari in [(0, range(8), FIRST, SECOND), (8, short, SECOND, FIRST), (14, drop, FIRST, SECOND)]:
        score.line("bass", start, pick(BASS, chords))
        score.line("lead", start, pick(lead, chords))
        score.line("bari", start, pick(bari, chords))
    score.add("tenor", 9.25, 0.35, 76, 1.2)
    score.fast(14, pick(FAST, drop))
    score.end(18, 1.85)
    return score, 20.0


def full_score():
    score = Score(0.96)
    cycle = 8 * score.chord
    for i in range(5):
        score.line("bass", i * cycle, BASS)
    for cat, i, line in [("lead", 1, FIRST), ("lead", 2, SECOND), ("lead", 3, THIRD), ("lead", 4, FIRST),
                         ("bari", 2, FIRST), ("bari", 3, SECOND), ("bari", 4, THIRD), ("tenor", 3, FIRST)]:
        score.line(cat, i * cycle, line)
    score.fast(4 * cycle, FAST)
    score.end(5 * cycle, 3.2)
    return score, 5 * cycle + 5.2


def perform(folder, score, length, loop):
    rng = np.random.default_rng(4)
    total, tail = int(length * RATE), int(1.3 * RATE)
    mix = np.zeros((total + tail, 2))
    for cat, (pan, level, follow) in CATS.items():
        meow, voice = Meow(f"{folder}/{cat}.wav"), np.zeros(total + tail)
        print(f"{cat}: a meow at {meow.pitch:.0f} Hz, {len(score.notes[cat])} notes")
        for start, held, note, gain in score.notes[cat]:
            y = meow.sing(hertz(note), max(0.1, held - 0.025), follow, rng) * gain
            at = max(0, int((start + abs(rng.normal(0, 0.004 if held < 0.3 else 0.01))) * RATE))
            voice[at:at + len(y)] += y
        voice = sosfilt(butter(2, 90 if cat == "bass" else 200, "high", fs=RATE, output="sos"), voice)
        if cat != "bass":
            voice = sosfilt(butter(1, 7500, fs=RATE, output="sos"), voice)
        angle = (pan + 1) * np.pi / 4
        mix += (voice * 10 ** (level / 20))[:, None] * [np.cos(angle), np.sin(angle)]
    # A small hall: noise that dies away over about a second.
    u = np.arange(tail) / RATE
    for side in (0, 1):
        hall = sosfilt(butter(2, [250, 4500], "band", fs=RATE, output="sos"), rng.normal(size=tail))
        hall *= np.exp(-u * 5.5) * np.clip((u - 0.012) / 0.01, 0, 1)
        hall *= 0.28 / np.sqrt((hall ** 2).sum())
        mix[:, side] += fftconvolve(mix[:, side], hall)[:len(mix)]
    out = mix[:total]
    if loop:
        out[:tail] += mix[total:]
    return out * 0.7 / abs(out).max()


def main():
    parser = argparse.ArgumentParser(description="Canon in D, sung by 4 cats")
    parser.add_argument("cats", help="the folder with tenor.wav, lead.wav, bari.wav and bass.wav")
    parser.add_argument("out", help="the WAV to write")
    parser.add_argument("--full", action="store_true", help="the 44-second version, where the cats join one at a time")
    args = parser.parse_args()
    score, length = full_score() if args.full else video_score()
    mix = perform(args.cats, score, length, loop=not args.full)
    with wave.open(args.out, "wb") as w:
        w.setparams((2, 2, RATE, 0, "NONE", ""))
        w.writeframes((mix * 32767).astype("<i2").tobytes())


if __name__ == "__main__":
    main()
