#!/usr/bin/env python3
"""Renders the tribute video: 1080x1920, 30 fps, exactly 20 seconds.

    python tools/tribute/render.py <work-dir> [--reveal brush|tiles] [--name <name>] [--stills 0.0,6.0,9.0]
        [--text-dir <dir>]

Reads canvas.png and photo.png from work-dir, written by prepare.py and align.py, and music.wav from
work-dir/out. Writes out/<name>-no-text.mp4 and, when --text-dir holds the text overlays from text.swift,
out/<name>.mp4. The name is hazel-tribute unless given. With --stills it writes only PNG stills at the given times.

The timeline, on the music's bars of 2.5 seconds:

    0.0 to 5.0   close-up pan across the brushwork, easing out to the full painting
    5.0 to 7.5   soft dissolve to the aligned photo, then a hold
    7.5 to 12.5  the painting comes back over the photo, finishing on the music's resolution. With
                 --reveal brush, in brush strokes, 2 on every 16th note. With --reveal tiles, the photo
                 pixelates down to the painting's own block grid on the 8th notes, then every block
                 flips over to the painted one, a ring at a time out from the nose on the 16th notes
    12.5 to 17.5 the full painting, with a gentle push in
    17.5 to 20.0 the camera moves back into the opening close-up, so the last frame flows into frame 0

The painting is only ever scaled for the camera. The strokes are masks over it, never paint on it, and a
flipping tile only squashes her block while it turns: every block lands as her own pixels.
"""
import argparse
import subprocess
from pathlib import Path

import cv2
import numpy as np

W, H = 1080, 1920
FPS = 30
SECONDS = 20
FRAMES = SECONDS * FPS
REVEAL = (7.5, 12.5)
# The painting's block grid, in canvas pixels: where the first line falls, and the spacing. Fitted from the
# edges between her painted blocks.
GRID_X = (12.5, 100.65)
GRID_Y = (53.0, 99.25)
RETURN = 17.5
SIXTEENTH = 60 / 96 / 4
EIGHTH = 2 * SIXTEENTH

# Camera keys, in canvas pixels. The opening starts on the left ear's pink blocks and pans down towards
# the left eye while it eases out.
OPEN_FROM = np.array([760.0, 1950.0])
OPEN_TO = np.array([1350.0, 2900.0])
OPEN_ZOOM = 4.0
HOLD_ZOOM = 1.06

TEXT = [
    # (file, start, end, fade in, fade out)
    ("text-1.png", 0.0, 5.0, 0.0, 0.25),
    ("text-2.png", 5.0, 7.5, 0.25, 0.25),
    ("text-3.png", 12.5, 17.5, 0.3, 0.3),
    # The first line fades back in at the end, so it is already there when the video loops.
    ("text-1.png", 19.6, 20.0, 0.4, 0.0),
]


def smoothstep(a, b, t):
    u = np.clip((t - a) / (b - a), 0, 1)
    return u * u * (3 - 2 * u)


class Picture:
    """An image with a few pre-shrunk copies, so every camera zoom samples from at most 1.41 times its size."""

    def __init__(self, image):
        self.width = image.shape[1]
        self.levels = []
        for factor in (1.0, 0.7071, 0.5, 0.3536, W / image.shape[1]):
            size = (round(image.shape[1] * factor), round(image.shape[0] * factor))
            level = image if factor == 1.0 else cv2.resize(image, size, interpolation=cv2.INTER_AREA)
            self.levels.append((level.shape[1] / image.shape[1], level))

    def view(self, centre, zoom):
        scale = zoom * W / self.width
        factor, level = min((lv for lv in self.levels if lv[0] >= scale * 0.999), key=lambda lv: lv[0], default=self.levels[0])
        r = scale / factor
        cx, cy = centre * factor
        m = np.float32([[r, 0, W / 2 - r * cx], [0, r, H / 2 - r * cy]])
        if abs(r - 1) < 1e-6 and abs(m[0, 2] - round(m[0, 2])) < 1e-6 and abs(m[1, 2] - round(m[1, 2])) < 1e-6:
            x0, y0 = int(round(-m[0, 2])), int(round(-m[1, 2]))
            return level[y0 : y0 + H, x0 : x0 + W].astype(np.float32)
        return cv2.warpAffine(level, m, (W, H), flags=cv2.INTER_LANCZOS4, borderMode=cv2.BORDER_REFLECT).astype(np.float32)


def opening(t, middle):
    """The opening move: a pan across the close-up, easing out to the whole canvas by 5 seconds."""
    u = t / 5
    ease = smoothstep(0, 1, u) ** 1.4
    zoom = OPEN_ZOOM ** (1 - ease)
    path = OPEN_FROM + (OPEN_TO - OPEN_FROM) * u
    return path + (middle - path) * ease, zoom


def hermite(p0, v0, p1, v1, u, span):
    """Cubic from p0 to p1 over span seconds, leaving at velocity v0 and arriving at velocity v1."""
    return (
        (2 * u**3 - 3 * u**2 + 1) * p0
        + (u**3 - 2 * u**2 + u) * span * v0
        + (-2 * u**3 + 3 * u**2) * p1
        + (u**3 - u**2) * span * v1
    )


def camera(t, size, push_from=5.0):
    """Centre (canvas px) and zoom at t seconds. Zoom 1 shows the whole canvas."""
    middle = np.array(size, float) / 2
    if t < 5:
        centre, zoom = opening(t, middle)
    elif t < RETURN:
        # A gentle push in on the middle of the painting, from rest to rest. The tile reveal needs the
        # camera still, so it starts later there.
        centre, zoom = middle, 1 + (HOLD_ZOOM - 1) * smoothstep(push_from, RETURN, t)
    else:
        # Back into the opening close-up, arriving at frame 0's framing at frame 0's speed, so the loop has
        # no seam. Zoom moves in log steps, so it feels even.
        span = SECONDS - RETURN
        u = (t - RETURN) / span
        start, start_zoom = opening(0, middle)
        later, later_zoom = opening(1e-3, middle)
        speed = (later - start) / 1e-3
        zoom_speed = (np.log(later_zoom) - np.log(start_zoom)) / 1e-3
        centre = hermite(middle, 0, start, speed, u, span)
        zoom = np.exp(hermite(np.log(HOLD_ZOOM), 0, np.log(start_zoom), zoom_speed, u, span))
    # Keep the view inside the canvas.
    half = np.array(size, float) / zoom / 2
    centre = np.clip(centre, half, np.array(size, float) - half)
    return centre, zoom


def noise(shape, cell, rng):
    """Smooth value noise in -1 to 1, with features about cell pixels apart (cell is (rows, cols))."""
    small = rng.uniform(-1, 1, (max(2, int(shape[0] / cell[0]) + 2), max(2, int(shape[1] / cell[1]) + 2)))
    big = cv2.resize(small.astype(np.float32), (shape[1] + 2 * int(cell[1]), shape[0] + 2 * int(cell[0])), interpolation=cv2.INTER_CUBIC)
    return big[int(cell[0]) : int(cell[0]) + shape[0], int(cell[1]) : int(cell[1]) + shape[1]]


class Stroke:
    """One brush stroke in screen space: a bowed band with bristle streaks and a dry, broken tail."""

    def __init__(self, start, centre, angle, length, width, bow, rng):
        self.start = start
        self.duration = 0.35 + 0.004 * length / 10
        direction = np.array([np.cos(angle), np.sin(angle)])
        normal = np.array([-direction[1], direction[0]])
        reach = length / 2 + width
        x0, x1 = int(max(centre[0] - reach, 0)), int(min(centre[0] + reach, W))
        y0, y1 = int(max(centre[1] - reach, 0)), int(min(centre[1] + reach, H))
        self.box = (y0, y1, x0, x1)
        gy, gx = np.mgrid[y0:y1, x0:x1].astype(np.float32)
        rel = np.stack([gx - centre[0], gy - centre[1]], -1)
        s = rel @ direction + length / 2  # 0 at the stroke's start, length at its end
        u = np.clip(s / length, 0, 1)
        d = rel @ normal - bow * (1 - (2 * u - 1) ** 2)

        # Bristle streaks: noise fine across the stroke and long along it, in stroke coordinates.
        cols, rows = int(length + 2 * width), int(2 * width)
        streaks = noise((rows, cols), (5, 90), rng)
        wobble = noise((1, cols), (1, 160), rng)[0]
        si = np.clip((s + width).astype(np.int32), 0, cols - 1)
        di = np.clip((d + width).astype(np.int32), 0, rows - 1)
        edge = width / 2 * (1 + 0.12 * wobble[si])
        # The head is round, and the tail thins as the brush runs dry.
        taper = np.clip(s / (width * 0.6), 0, 1) ** 0.5 * (1 - 0.35 * u**2)
        streak = streaks[di, si]
        # Ragged, soft sides where single bristles run out, rather than a cut edge.
        body = smoothstep(-12, 12, edge * taper - np.abs(d) + 20 * streak)
        # The paint thins towards the tail, more between the bristles, but never breaks into holes.
        thin = 0.15 + 0.35 * u**1.5
        mask = body * (1 - thin * smoothstep(-0.2, 0.6, streak))
        # Keep only the part of the box the stroke touches.
        rows, cols = np.nonzero(mask.max(1) > 0)[0], np.nonzero(mask.max(0) > 0)[0]
        r0, r1, c0, c1 = rows[0], rows[-1] + 1, cols[0], cols[-1] + 1
        self.box = (y0 + r0, y0 + r1, x0 + c0, x0 + c1)
        self.mask = mask[r0:r1, c0:c1].astype(np.float32)
        self.along = s[r0:r1, c0:c1].astype(np.float32)
        self.length = length

    def at(self, t):
        """The stroke's mask at t seconds, drawn on from its start along its length."""
        p = smoothstep(self.start, self.start + self.duration, t)
        if p <= 0:
            return None
        if p >= 1:
            return self.mask
        head = p * (self.length + 40)
        return self.mask * smoothstep(head, head - 70, self.along)


def strokes(seed=11):
    """2 strokes on every 16th note through the reveal. Each goes where the least is covered,
    the face first, so the painting comes back where people look and the wall fills in last."""
    rng = np.random.default_rng(seed)
    cell = 20
    covered = np.zeros((H // cell, W // cell), np.float32)
    gy, gx = np.mgrid[0 : H // cell, 0 : W // cell].astype(np.float32) * cell
    face = np.exp(-(((gx - 540) / 380) ** 2 + ((gy - 900) / 420) ** 2))
    made = []
    beat = 0
    t = REVEAL[0]
    while t < REVEAL[1] - 0.5:
        for _ in range(2):
            progress = (t - REVEAL[0]) / (REVEAL[1] - 0.5 - REVEAL[0])
            want = (1 - covered) * (face * max(0, 1 - 2 * progress) + min(1, 2 * progress) + 0.05)
            best = None
            for _ in range(40):
                centre = np.array([rng.uniform(60, W - 60), rng.uniform(60, H - 60)])
                angle = rng.normal(0, 0.35) + (np.pi / 2 if rng.random() < 0.2 else 0)
                angle += np.pi * (rng.random() < 0.5)
                length = rng.uniform(520, 950)
                width = rng.uniform(190, 300)
                band = np.abs((gx - centre[0]) * -np.sin(angle) + (gy - centre[1]) * np.cos(angle)) < width / 2
                along = np.abs((gx - centre[0]) * np.cos(angle) + (gy - centre[1]) * np.sin(angle)) < length / 2
                score = (want * (band & along)).sum()
                if best is None or score > best[0]:
                    best = (score, centre, angle, length, width, band & along)
            _, centre, angle, length, width, area = best
            covered = np.maximum(covered, area * 0.9)
            bow = rng.normal(0, 0.12) * length
            made.append(Stroke(t + rng.uniform(0, 0.04), centre, angle, length, width, bow, rng))
        beat += 1
        t = REVEAL[0] + beat * SIXTEENTH
    return made


def reveal(t, made):
    """How much of the painting shows over the photo, 0 to 1, at t seconds."""
    if t < REVEAL[0]:
        return None
    # Strokes build up where they overlap, like layers of paint.
    bare = np.ones((H, W), np.float32)
    for stroke in made:
        part = stroke.at(t)
        if part is not None:
            y0, y1, x0, x1 = stroke.box
            bare[y0:y1, x0:x1] *= 1 - part
    m = 1 - bare
    # Whatever the strokes missed fills in softly just before the reveal ends.
    return np.maximum(m, smoothstep(REVEAL[1] - 0.45, REVEAL[1], t))


def load_text(text_dir):
    layers = []
    for name, start, end, fade_in, fade_out in TEXT:
        image = cv2.imread(str(Path(text_dir) / name), cv2.IMREAD_UNCHANGED).astype(np.float32)
        layers.append((image[..., :3], image[..., 3:] / 255, start, end, fade_in, fade_out))
    return layers


def with_text(frame, t, layers):
    out = frame
    for rgb, alpha, start, end, fade_in, fade_out in layers:
        if not start <= t < end:
            continue
        a = 1.0
        if fade_in:
            a *= smoothstep(start, start + fade_in, t)
        if fade_out:
            a *= 1 - smoothstep(end - fade_out, end, t)
        out = out * (1 - alpha * a) + rgb * alpha * a
    return out


class Brushes:
    def __init__(self):
        self.made = strokes()
        self.push_from = 5.0

    def frame(self, t, real, paint):
        m = reveal(t, self.made)[..., None]
        return real * (1 - m) + paint * m


class Tiles:
    """The photo pixelates to the painting's block grid, then each block flips over to the painted one.
    Works in screen space, with the camera still at zoom 1 for the whole reveal."""

    FLIP = 0.22
    STEPS = (8, 4, 2, 1)  # sub-blocks per block side at each 8th note of the pixelation

    def __init__(self, canvas_width, mask):
        self.push_from = REVEAL[1]
        self.scale = W / canvas_width
        ys, xs = np.mgrid[0:H, 0:W].astype(np.float32)
        self.u = ((xs + 0.5) / self.scale - GRID_X[0]) / GRID_X[1] + 1  # block coordinates, 1 block per unit
        self.v = ((ys + 0.5) / self.scale - GRID_Y[0]) / GRID_Y[1] + 1
        self.tx, self.ty = self.u.astype(np.int32), self.v.astype(np.int32)
        self.cols, self.rows = self.tx.max() + 1, self.ty.max() + 1
        fu, fv = self.u - self.tx, self.v - self.ty
        # A hairline of grout between the pixelated blocks, so they read as tiles.
        edge = np.minimum(np.minimum(fu, 1 - fu) * GRID_X[1], np.minimum(fv, 1 - fv) * GRID_Y[1]) * self.scale
        # Only blocks on the painting flip; the rest of the frame dissolves evenly to the wall.
        screen = cv2.resize(mask, (W, H), interpolation=cv2.INTER_AREA).astype(np.float32) / 255
        count = np.bincount((self.ty * self.cols + self.tx).ravel(), minlength=self.rows * self.cols)
        cover = np.bincount((self.ty * self.cols + self.tx).ravel(), screen.ravel(), self.rows * self.cols)
        self.flips = (cover / np.maximum(count, 1)).reshape(self.rows, self.cols) > 0.5
        grouted = self.flips[self.ty, self.tx]
        self.grout = np.where(grouted, 1 - 0.14 * np.clip(1.2 - edge, 0, 1), 1)[..., None]
        self.boxes = {}
        for ty in range(self.rows):
            for tx in range(self.cols):
                x0 = int(np.ceil(((tx - 1) * GRID_X[1] + GRID_X[0]) * self.scale - 0.5))
                x1 = int(np.ceil((tx * GRID_X[1] + GRID_X[0]) * self.scale - 0.5))
                y0 = int(np.ceil(((ty - 1) * GRID_Y[1] + GRID_Y[0]) * self.scale - 0.5))
                y1 = int(np.ceil((ty * GRID_Y[1] + GRID_Y[0]) * self.scale - 0.5))
                x0, x1, y0, y1 = max(x0, 0), min(x1, W), max(y0, 0), min(y1, H)
                if x1 > x0 and y1 > y0:
                    self.boxes[(ty, tx)] = (y0, y1, x0, x1)
        # Flip order: rings out from the nose, a ring on each 16th note, with a little scatter.
        rng = np.random.default_rng(5)
        nose = np.array([1717 / GRID_X[1], 3492 / GRID_Y[1]]) + 1
        ty, tx = np.mgrid[0 : self.rows, 0 : self.cols].astype(np.float32)
        distance = np.hypot(tx + 0.5 - nose[0], (ty + 0.5 - nose[1]) * 0.9) + rng.uniform(0, 1.6, tx.shape)
        rank = distance.ravel().argsort().argsort().reshape(distance.shape) / distance.size
        self.first = first = REVEAL[0] + 4 * EIGHTH
        beats = int((REVEAL[1] - 0.3 - first) / SIXTEENTH)
        self.flip_at = first + np.floor(rank * beats) * SIXTEENTH + rng.uniform(0, 0.05, tx.shape)
        self.mosaics = None

    def pixelate(self, real, k):
        su = (self.u * k).astype(np.int32)
        sv = (self.v * k).astype(np.int32)
        index = (sv * (self.cols * k + 1) + su).ravel()
        count = np.bincount(index)
        means = np.stack([np.bincount(index, real[..., c].ravel()) for c in range(3)], -1) / np.maximum(count, 1)[:, None]
        out = means[index].reshape(H, W, 3).astype(np.float32)
        return out * self.grout if k == 1 else out

    def frame(self, t, real, paint):
        if self.mosaics is None:
            self.mosaics = [self.pixelate(real, k) for k in self.STEPS]
        step = int((t - REVEAL[0]) / EIGHTH)
        if step < len(self.STEPS) - 1:
            return self.mosaics[step]
        mosaic = self.mosaics[-1]
        progress = np.clip((t - self.flip_at) / self.FLIP, 0, 1)
        wall = smoothstep(self.first, REVEAL[1] - 0.1, t)
        fade = np.where(self.flips, progress >= 1, wall)[self.ty, self.tx][..., None]
        out = mosaic + (paint - mosaic) * fade
        for (ty, tx), (y0, y1, x0, x1) in self.boxes.items():
            p = progress[ty, tx]
            if not (self.flips[ty, tx] and 0 < p < 1):
                continue
            # Turning on its horizontal axis: the old face folds away, the painted face unfolds, with the
            # gap behind it in soft shadow.
            face = (mosaic if p < 0.5 else paint)[y0:y1, x0:x1]
            open_ = abs(np.cos(np.pi * p))
            height = max(1, int(round((y1 - y0) * open_)))
            behind = (mosaic[y0:y1, x0:x1].mean((0, 1)) + paint[y0:y1, x0:x1].mean((0, 1))) / 2
            out[y0:y1, x0:x1] = behind * 0.6
            top = y0 + ((y1 - y0) - height) // 2
            squashed = cv2.resize(face, (x1 - x0, height), interpolation=cv2.INTER_AREA)
            out[top : top + height, x0:x1] = squashed * (0.55 + 0.45 * open_)
        return out


def frame_at(t, painting, photo, reveal_, size):
    centre, zoom = camera(t, size, reveal_.push_from)
    paint = painting.view(centre, zoom)
    if t < 5:
        return paint
    real = photo.view(centre, zoom)
    if t < REVEAL[0]:
        a = smoothstep(5.0, 6.25, t)
        return paint * (1 - a) + real * a
    if t < REVEAL[1]:
        return reveal_.frame(t, real, paint)
    return paint


def encoder(path, audio):
    return subprocess.Popen(
        ["ffmpeg", "-y", "-loglevel", "error",
         "-f", "rawvideo", "-pix_fmt", "bgr24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-",
         "-i", str(audio),
         "-map", "0:v", "-map", "1:a",
         "-c:v", "libx264", "-preset", "slow", "-crf", "16", "-pix_fmt", "yuv420p", "-profile:v", "high",
         "-color_primaries", "bt709", "-color_trc", "bt709", "-colorspace", "bt709",
         "-c:a", "aac", "-b:a", "256k", "-ar", "48000",
         "-t", str(SECONDS), "-movflags", "+faststart", str(path)],
        stdin=subprocess.PIPE)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("work")
    parser.add_argument("--stills")
    parser.add_argument("--text-dir")
    parser.add_argument("--reveal", choices=("brush", "tiles"), default="brush")
    parser.add_argument("--name", default="hazel-tribute")
    args = parser.parse_args()
    work = Path(args.work)
    out = work / "out"
    out.mkdir(exist_ok=True)

    canvas = cv2.imread(str(work / "canvas.png"))
    size = (canvas.shape[1], canvas.shape[0])
    painting = Picture(canvas)
    photo = Picture(cv2.imread(str(work / "photo.png")))
    if args.reveal == "tiles":
        reveal_ = Tiles(canvas.shape[1], cv2.imread(str(work / "mask.png"), cv2.IMREAD_GRAYSCALE))
    else:
        reveal_ = Brushes()
    layers = load_text(args.text_dir) if args.text_dir else []

    if args.stills:
        for t in (float(v) for v in args.stills.split(",")):
            frame = frame_at(t, painting, photo, reveal_, size)
            cv2.imwrite(str(out / f"still-{t:05.2f}.png"), np.clip(frame, 0, 255).round().astype(np.uint8))
            if layers:
                frame = with_text(frame, t, layers)
                cv2.imwrite(str(out / f"still-{t:05.2f}-text.png"), np.clip(frame, 0, 255).round().astype(np.uint8))
        return

    audio = out / "music.wav"
    plain = encoder(out / f"{args.name}-no-text.mp4", audio)
    texted = encoder(out / f"{args.name}.mp4", audio) if layers else None
    for i in range(FRAMES):
        t = i / FPS
        frame = frame_at(t, painting, photo, reveal_, size)
        plain.stdin.write(np.clip(frame, 0, 255).round().astype(np.uint8).tobytes())
        if texted:
            texted.stdin.write(np.clip(with_text(frame, t, layers), 0, 255).round().astype(np.uint8).tobytes())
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
