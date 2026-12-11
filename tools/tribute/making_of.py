#!/usr/bin/env python3
"""Renders the making-of video: 1080x1920, 30 fps, 40 seconds, on the tribute's music played twice.

    python tools/tribute/making_of.py <work-dir> <reference.jpg> [--stills 0.0,9.0] [--text-dir <dir>]

Reads what prepare.py, align.py and music.py write to work-dir, and the reference photo. Writes
out/hazel-making-of-no-text.mp4 and, when --text-dir holds the captions from text.swift (see make.sh),
out/hazel-making-of.mp4. With --stills it writes only PNG stills at the given times.

The timeline, on the music's bars of 2.5 seconds:

    0.0 to 2.5   the photo and the painting, split down the middle, the split swinging across her face
    2.5 to 5.0   a line traces round the painting
    5.0 to 7.5   lines snap onto the painting's grid of squares
    7.5 to 10.0  the 29 landmarks pop onto both faces, then join up
    10.0 to 17.5 the photo warps all the way to the painting, holds, then eases back to part way
    17.5 to 20.0 a scan line swaps the raw photo for the cut-out, relit one
    20.0 to 22.5 the 50/50 overlay, then a flicker between the 2
    22.5 to 25.0 the music's notes scroll past as squares
    25.0 to 37.5 the tribute's tile-flip reveal and hold, 20 seconds on
    37.5 to 40.0 the split swings back in, landing on frame 0

The painting is only ever scaled, as in the tribute.
"""
import argparse
import subprocess
import sys
from pathlib import Path

import cv2
import numpy as np

sys.path.insert(0, str(Path(__file__).parent))
import align  # noqa: E402
import music  # noqa: E402
import render as tribute  # noqa: E402
from render import EIGHTH, FPS, GRID_X, GRID_Y, H, HOLD_ZOOM, SIXTEENTH, W, Picture, hermite, smoothstep  # noqa: E402

SECONDS = 40
FRAMES = SECONDS * FPS
LOOP = 20  # the tribute, and its music, repeat every 20 seconds
# The camera on the face: ear tips to chin, between the captions and TikTok's own caption at the bottom.
FACE = (np.array([1717.0, 2755.0]), 1.21)
SWING = 200  # how far the split swings either side of the middle, in screen px
PANELS = (520, 1480)  # top and bottom of the side-by-side faces
DOT = (70, 60, 235)  # landmark red, BGR
WHITE = np.float32([255, 255, 255])

TEXT = [
    # (file, start, end, fade in, fade out)
    ("hook.png", 0.0, 2.5, 0.0, 0.2),
    ("find.png", 2.5, 5.0, 0.2, 0.2),
    ("squares.png", 5.0, 7.5, 0.2, 0.2),
    ("dots.png", 7.5, 10.0, 0.2, 0.2),
    ("exact.png", 10.0, 12.5, 0.2, 0.15),
    ("editor.png", 12.5, 15.0, 0.0, 0.2),
    ("half.png", 15.0, 17.5, 0.2, 0.2),
    ("light.png", 17.5, 20.0, 0.2, 0.2),
    ("lining.png", 20.0, 22.5, 0.2, 0.2),
    ("music.png", 22.5, 25.0, 0.2, 0.2),
    ("then.png", 25.0, 27.5, 0.2, 0.2),
    ("touched.png", 32.5, 35.0, 0.3, 0.2),
    ("warped.png", 35.0, 37.5, 0.2, 0.2),
    # The hook fades back in at the end, so it is already there when the video loops.
    ("hook.png", 39.6, 40.0, 0.4, 0.0),
]


def scale_of(zoom, width):
    return zoom * W / width


def blend(base, colour, alpha):
    a = alpha[..., None] if alpha.ndim == 2 else alpha
    return base * (1 - a) + colour * a


class MakingOf:
    def __init__(self, work, reference):
        canvas = cv2.imread(str(work / "canvas.png"))
        self.width = canvas.shape[1]
        self.size = (canvas.shape[1], canvas.shape[0])
        self.middle = np.array(self.size, float) / 2
        self.painting = Picture(canvas)
        self.photo = Picture(cv2.imread(str(work / "photo.png")))
        self.wall = Picture(cv2.imread(str(work / "wall.png")))
        mask = cv2.imread(str(work / "mask.png"), cv2.IMREAD_GRAYSCALE)
        self.tiles = tribute.Tiles(canvas.shape[1], mask)

        image = cv2.imread(str(reference))
        self.reference = [(1.0, image)] + [
            (f, cv2.resize(image, None, fx=f, fy=f, interpolation=cv2.INTER_AREA)) for f in (0.5, 0.25, 0.125)
        ]
        n = len(align.LANDMARKS)
        self.plain = align.targets([0] * n, {})
        self.exact = align.targets([1] * n, {})
        self.kept = align.targets()

        # Zoom-1 views, and the painting's outline on screen.
        self.full_painting = self.painting.view(self.middle, 1)
        self.full_wall = self.wall.view(self.middle, 1)
        self.inside = cv2.resize(mask, (W, H), interpolation=cv2.INTER_AREA).astype(np.float32) / 255
        contours, _ = cv2.findContours((self.inside > 0.5).astype(np.uint8), cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
        outline = max(contours, key=cv2.contourArea)[:, 0, :]
        # Start at the top of the left ear and go round clockwise.
        start = np.argmin(outline[:, 1] + 0.3 * outline[:, 0])
        self.outline = np.roll(outline, -start, 0)
        self.dimmed = self.full_painting * (self.inside + (1 - self.inside) * 0.82)[..., None]
        self.grid = self.grid_lines()

        self.hold_painting = self.painting.view(self.middle, HOLD_ZOOM)
        self.hold_photo = self.photo.view(self.middle, HOLD_ZOOM)
        self.face_painting = self.painting.view(*FACE)
        self.face_photo = self.photo.view(*FACE)
        self.face_kept = self.raw(self.kept, *FACE)
        self.panels = self.side_by_side()
        self.notes = self.music_notes()

    # The raw reference photo, warped so its landmarks land on target, seen through a camera.
    def raw(self, target, centre, zoom):
        s = scale_of(zoom, self.width)
        step = 8
        gy, gx = np.mgrid[0 : H + step : step, 0 : W + step : step].astype(float)
        points = np.stack([gx.ravel() + 0.5, gy.ravel() + 0.5], 1)
        on_canvas = centre + (points - [W / 2, H / 2]) / s
        mapped = align.to_photo(target, *self.size)(on_canvas / 1000) * 1000
        # Pick the pre-shrunk copy that gives about 1 photo pixel per screen pixel.
        spacing = np.hypot(*(mapped[1] - mapped[0])) / step
        factor, image = min((r for r in self.reference if r[0] * spacing >= 0.9), key=lambda r: r[0], default=self.reference[0])
        mx = (mapped[:, 0] * factor - 0.5).reshape(gx.shape).astype(np.float32)
        my = (mapped[:, 1] * factor - 0.5).reshape(gx.shape).astype(np.float32)
        size = (gx.shape[1] * step, gx.shape[0] * step)
        mx = cv2.resize(mx, size, interpolation=cv2.INTER_CUBIC)[:H, :W]
        my = cv2.resize(my, size, interpolation=cv2.INTER_CUBIC)[:H, :W]
        photo = cv2.remap(image, mx, my, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE).astype(np.float32)
        inside = cv2.remap(np.ones(image.shape[:2], np.float32), mx, my, cv2.INTER_LINEAR, borderValue=0)
        inside = cv2.GaussianBlur(inside, (0, 0), 40) * inside
        return blend(self.wall.view(centre, zoom), photo, inside)

    def grid_lines(self):
        """Every grid line on the painting, with the time it snaps on: from the middle out, on the 16th notes."""
        s = W / self.width
        ys, xs = np.nonzero(self.inside > 0.5)
        cx, cy = xs.mean(), ys.mean()
        lines = []
        k = 0
        while (x := (GRID_X[0] + k * GRID_X[1]) * s) < W:
            if xs.min() - 4 <= x <= xs.max() + 4:
                lines.append((abs(x - cx) / (xs.max() - xs.min()), ((x, 0), (x, H))))
            k += 1
        k = 0
        while (y := (GRID_Y[0] + k * GRID_Y[1]) * s) < H:
            if ys.min() - 4 <= y <= ys.max() + 4:
                lines.append((abs(y - cy) / (ys.max() - ys.min()), ((0, y), (W, y))))
            k += 1
        order = np.array([d for d, _ in lines])
        rank = order.argsort().argsort() / len(lines)
        return [(5.1 + np.floor(r * 8) * SIXTEENTH, line) for r, (_, line) in zip(rank, lines)]

    def side_by_side(self):
        """The painting and the photo before any warp, side by side, with where the landmarks fall on each."""
        top, bottom = PANELS
        half = (W - 8) // 2
        zoom = 0.54
        s = scale_of(zoom, self.width)
        centre = FACE[0]
        y0 = H // 2 - (bottom - top) // 2
        crop = slice(y0, y0 + bottom - top), slice(W // 2 - half // 2, W // 2 - half // 2 + half)
        left = self.painting.view(centre, zoom)[crop]
        right = self.raw(self.plain, centre, zoom)[crop]

        def place(points, x0):
            return (points - centre) * s + [x0 + half / 2, top + (bottom - top) / 2]

        paint = np.array([p for p, _ in align.LANDMARKS], float)
        return left, right, place(paint, 0), place(self.plain, W - half), half

    def music_notes(self):
        """(beat, MIDI note, beats long, lane) for every note of the theme, lanes 0 (box), 1 (melody), 2 (bass)."""
        notes = [(b, n, 0.5, 0) for b, n in music.box_notes()]
        notes += [(b, n, length, 1) for b, n, length in music.MELODY]
        notes += [(b, n, length, 2) for b, n, length in music.BASS]
        return notes

    # Scenes. Each takes the time in seconds and returns a float BGR frame.
    def split(self, t):
        if t < 2.5:
            x = W / 2 + SWING * np.sin(2 * np.pi * t / 2.5)
        else:
            # Swings in from the left, arriving at frame 0's place and speed.
            x = hermite(-30.0, 0.0, W / 2, SWING * 2 * np.pi / 2.5, (t - 37.5) / 2.5, 2.5)
        columns = np.arange(W, dtype=np.float32) + 0.5
        right = np.clip(columns - x + 0.5, 0, 1)[None, :, None]
        out = self.hold_photo * (1 - right) + self.hold_painting * right
        glow = np.exp(-(((columns - x) / 10) ** 2))[None, :, None]
        line = np.clip(1.5 - np.abs(columns - x), 0, 1)[None, :, None]
        out = out * (1 - 0.35 * glow)
        return blend(out, WHITE, line * 0.95)

    def trace(self, t):
        dim = smoothstep(3.9, 4.6, t)
        out = self.full_painting * (self.inside + (1 - self.inside) * (1 - 0.18 * dim))[..., None]
        done = smoothstep(2.6, 4.3, t)
        count = int(done * len(self.outline))
        return self.draw_outline(out, count, head=0 < done < 1)

    def draw_outline(self, out, count, head=False, alpha=1.0):
        if count < 2:
            return out
        layer = np.zeros((H, W), np.float32)
        glow = np.zeros((H, W), np.float32)
        path = self.outline[:count].reshape(-1, 1, 2)
        cv2.polylines(layer, [path], False, 1.0, 5, cv2.LINE_AA)
        cv2.polylines(glow, [path], False, 1.0, 16, cv2.LINE_AA)
        if head:
            cv2.circle(layer, tuple(int(v) for v in self.outline[count - 1]), 11, 1.0, -1, cv2.LINE_AA)
        glow = cv2.GaussianBlur(glow, (0, 0), 8)
        out = out * (1 - 0.3 * alpha * glow)[..., None]
        return blend(out, WHITE, layer * alpha)

    def squares(self, t):
        out = self.draw_outline(self.dimmed, len(self.outline), alpha=1 - smoothstep(5.0, 5.4, t))
        layer = np.zeros((H, W), np.float32)
        for start, (a, b) in self.grid:
            if t < start:
                continue
            # Each line flashes on, then settles.
            level = 0.55 + 0.45 * (1 - smoothstep(start, start + 0.25, t))
            cv2.line(layer, tuple(int(round(v * 16)) for v in a), tuple(int(round(v * 16)) for v in b), level, 2, cv2.LINE_AA, 4)
        inside = cv2.dilate(self.inside, np.ones((9, 9), np.uint8))
        return blend(out, WHITE, layer * inside * smoothstep(5.0, 5.1, t))

    def dots(self, t):
        left, right, paint, photo, half = self.panels
        top, bottom = PANELS
        out = self.full_wall * 0.88
        out[top:bottom, :half] = left
        out[top:bottom, W - half :] = right
        layer = np.zeros((H, W), np.float32)
        for i, (a, b) in enumerate(zip(paint, photo)):
            # The pairs join up once every dot is on.
            grown = smoothstep(8.95 + i * 0.02, 9.3 + i * 0.02, t)
            if grown > 0:
                end = a + (b - a) * grown
                cv2.line(layer, tuple(int(round(v * 16)) for v in a), tuple(int(round(v * 16)) for v in end), 1.0, 2, cv2.LINE_AA, 4)
        out = blend(out, WHITE, layer * 0.7)
        out = out.astype(np.uint8)
        for i, (a, b) in enumerate(zip(paint, photo)):
            # 4 dots on every 16th note, popping in a little big.
            on = 7.6 + (i // 4) * SIXTEENTH
            if t < on:
                continue
            radius = 9 * (1 + 0.6 * (1 - smoothstep(on, on + 0.12, t)))
            for p in (a, b):
                centre = tuple(int(round(v * 16)) for v in p)
                cv2.circle(out, centre, int(round((radius + 2.5) * 16)), (255, 255, 255), -1, cv2.LINE_AA, 4)
                cv2.circle(out, centre, int(round(radius * 16)), DOT, -1, cv2.LINE_AA, 4)
        return out.astype(np.float32)

    def warp(self, t):
        if t < 15:
            target = self.plain + (self.exact - self.plain) * smoothstep(10.0, 10.0 + 6 * EIGHTH, t)
            push = smoothstep(12.5, 14.5, t)
        else:
            target = self.exact + (self.kept - self.exact) * smoothstep(15.0, 15.0 + 5 * EIGHTH, t)
            push = 1 - smoothstep(15.0, 16.5, t)
        # On "I am not a video editor", a slow push in towards the eyes, and back out as the warp eases off.
        centre = FACE[0] + np.array([0.0, 210.0]) * push
        return self.raw(target, centre, FACE[1] * (1 + 0.1 * push))

    def cutout(self, t):
        edge = -60 + (H + 120) * smoothstep(17.6, 19.4, t)
        rows = np.arange(H, dtype=np.float32)[:, None, None] + 0.5
        done = np.clip((edge - rows) / 24 + 0.5, 0, 1)
        out = self.face_kept * (1 - done) + self.face_photo * done
        glow = np.exp(-(((rows - edge) / 14) ** 2))
        line = np.clip(1.5 - np.abs(rows - edge), 0, 1)
        out = blend(out, WHITE, glow * 0.25)
        return blend(out, WHITE, line * 0.9)

    def overlay(self, t):
        if t < 21.25:
            a = 0.5 * smoothstep(20.0, 20.3, t)
        else:
            a = 1.0 if int((t - 21.25) / EIGHTH) % 2 == 0 else 0.0
        return self.face_photo * (1 - a) + self.face_painting * a

    def roll(self, t):
        out = self.full_wall.copy().astype(np.uint8)
        beat = (t - LOOP) / music.BEAT
        tile, gap = 32, 4
        per_beat = 4 * (tile + gap)
        playhead = 300
        lanes = [(640, 83), (990, 73), (1340, 38)]  # screen y and the pitch that sits on it
        colours = [(178, 146, 222), (58, 148, 226), (42, 36, 32)]  # pink, orange, near black: her palette
        for start, note, length, lane in self.notes:
            for k in range(int(round(length * 4))):
                at = start + k / 4
                x = playhead + (at - beat) * per_beat
                if not -tile < x < W + tile:
                    continue
                y = lanes[lane][0] - (note - lanes[lane][1]) * 16
                playing = start <= beat < start + length
                size = tile * (1.3 if playing else 1.0)
                colour = np.float32(colours[lane])
                if playing:
                    colour = colour + (255 - colour) * 0.35
                elif at + 0.25 <= beat:
                    colour = colour + (np.float32([200, 210, 215]) - colour) * 0.45
                x0, y0 = int(round(x - size / 2)), int(round(y - size / 2))
                cv2.rectangle(out, (x0, y0), (x0 + int(size), y0 + int(size)), tuple(float(c) for c in colour), -1)
        out = out.astype(np.float32)
        out[460:1500, playhead - 1 : playhead + 2] = out[460:1500, playhead - 1 : playhead + 2] * 0.2 + 255 * 0.8
        return out

    def then(self, t):
        zoom = 1.1 - 0.1 * smoothstep(25.0, 27.5, t)
        return self.photo.view(self.middle, zoom)

    def frame(self, t):
        if t < 2.5 or t >= 37.5:
            return self.split(t)
        if t < 5:
            return self.trace(t)
        if t < 7.5:
            return self.squares(t)
        if t < 10:
            return self.dots(t)
        if t < 17.5:
            return self.warp(t)
        if t < 20:
            return self.cutout(t)
        if t < 22.5:
            return self.overlay(t)
        if t < 25:
            return self.roll(t)
        if t < 27.5:
            return self.then(t)
        return tribute.frame_at(t - LOOP, self.painting, self.photo, self.tiles, self.size)


def load_text(text_dir):
    layers = []
    for name, start, end, fade_in, fade_out in TEXT:
        image = cv2.imread(str(Path(text_dir) / name), cv2.IMREAD_UNCHANGED).astype(np.float32)
        layers.append((image[..., :3], image[..., 3:] / 255, start, end, fade_in, fade_out))
    return layers


def encoder(path, audio):
    return subprocess.Popen(
        ["ffmpeg", "-y", "-loglevel", "error",
         "-f", "rawvideo", "-pix_fmt", "bgr24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-",
         "-stream_loop", "1", "-i", str(audio),
         "-map", "0:v", "-map", "1:a",
         "-c:v", "libx264", "-preset", "slow", "-crf", "16", "-pix_fmt", "yuv420p", "-profile:v", "high",
         "-color_primaries", "bt709", "-color_trc", "bt709", "-colorspace", "bt709",
         "-c:a", "aac", "-b:a", "256k", "-ar", "48000",
         "-t", str(SECONDS), "-movflags", "+faststart", str(path)],
        stdin=subprocess.PIPE)


def to_bytes(frame):
    return np.clip(frame, 0, 255).round().astype(np.uint8)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("work")
    parser.add_argument("reference")
    parser.add_argument("--stills")
    parser.add_argument("--text-dir")
    args = parser.parse_args()
    work = Path(args.work)
    out = work / "out"
    out.mkdir(exist_ok=True)

    video = MakingOf(work, Path(args.reference))
    layers = load_text(args.text_dir) if args.text_dir else []

    if args.stills:
        for t in (float(v) for v in args.stills.split(",")):
            frame = video.frame(t)
            if layers:
                frame = tribute.with_text(frame, t, layers)
            cv2.imwrite(str(out / f"making-of-{t:05.2f}.png"), to_bytes(frame))
        return

    audio = out / "music.wav"
    plain = encoder(out / "hazel-making-of-no-text.mp4", audio)
    texted = encoder(out / "hazel-making-of.mp4", audio) if layers else None
    for i in range(FRAMES):
        t = i / FPS
        frame = video.frame(t)
        plain.stdin.write(to_bytes(frame).tobytes())
        if texted:
            texted.stdin.write(to_bytes(tribute.with_text(frame, t, layers)).tobytes())
        if i % 30 == 0:
            print(f"{t:.0f}s", end=" ", flush=True)
    print()
    for proc in (plain, texted):
        if proc:
            proc.stdin.close()
            if proc.wait():
                raise SystemExit("ffmpeg failed")


if __name__ == "__main__":
    main()
