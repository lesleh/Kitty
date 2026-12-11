#!/usr/bin/env python3
"""Frames the painting, on its real wall, as a 9:16 canvas.

    python tools/tribute/prepare.py <painting.jpg> <out-dir>

Writes canvas.png (the painting on its wall), mask.png (where the painting is) and wall.png (the wall
alone). The painting and the wall are copied as shot, never resampled. A smooth fitted wall fills only
what the shot does not reach, at the bottom of the frame, and the space behind the painting in wall.png.
"""
import sys
from pathlib import Path

import cv2
import numpy as np

# The canvas is 9:16, with the painting 86% of its width and its centre 46% of the way down.
WIDTH_SHARE = 0.86
CENTRE_DOWN = 0.46


def painting_mask(lab, wall_lab):
    distance = np.linalg.norm(lab - wall_lab, axis=2)
    mask = (distance > 18).astype(np.uint8)
    mask = cv2.morphologyEx(mask, cv2.MORPH_CLOSE, np.ones((15, 15), np.uint8))
    count, labels, stats, _ = cv2.connectedComponentsWithStats(mask)
    biggest = 1 + np.argmax(stats[1:, cv2.CC_STAT_AREA])
    mask = (labels == biggest).astype(np.uint8)
    filled = mask.copy()
    cv2.floodFill(filled, None, (0, 0), 2)
    return (filled != 2).astype(np.uint8)


def wall_model(image, mask, size):
    """Fits a smooth surface to the wall, so specks and holes go and it can extend past the photo."""
    small = cv2.resize(image, (image.shape[1] // 16, image.shape[0] // 16), interpolation=cv2.INTER_AREA)
    small = cv2.medianBlur(small, 5).astype(np.float64)
    keep = cv2.resize(cv2.dilate(mask, np.ones((161, 161), np.uint8)), small.shape[1::-1]) == 0
    ys, xs = np.nonzero(keep)
    h, w = small.shape[:2]

    def terms(x, y):
        return np.stack([np.ones_like(x), x, y, x * x, x * y, y * y], axis=-1)

    a = terms(xs / w, ys / h)
    coefficients = []
    for channel in range(3):
        values = small[ys, xs, channel]
        weights = np.ones_like(values)
        for _ in range(4):
            c, *_ = np.linalg.lstsq(a * weights[:, None], values * weights, rcond=None)
            residual = values - a @ c
            weights = 1 / np.maximum(np.abs(residual), 1.5)
        coefficients.append(c)
    return coefficients


def push_pull(image, known):
    """Fills unknown pixels smoothly from the known ones round them, at any hole size (a pyramid fill)."""
    levels = [(image * known[..., None], known)]
    while levels[-1][1].min() < 0.05 and min(levels[-1][1].shape) > 2:
        values, weights = levels[-1]
        levels.append((cv2.pyrDown(values), cv2.pyrDown(weights)))
    values, weights = levels[-1]
    mean = (image * known[..., None]).sum((0, 1)) / known.sum()
    result = np.where(weights[..., None] > 1e-3, values / np.maximum(weights, 1e-3)[..., None], mean)
    for values, weights in reversed(levels[:-1]):
        up = cv2.pyrUp(result, dstsize=weights.shape[::-1])
        alpha = np.clip(weights, 0, 1)[..., None]
        result = alpha * values / np.maximum(weights, 1e-6)[..., None] + (1 - alpha) * up
    return result


def main():
    source, out = Path(sys.argv[1]), Path(sys.argv[2])
    out.mkdir(parents=True, exist_ok=True)
    image = cv2.imread(str(source))
    lab = cv2.cvtColor(image, cv2.COLOR_BGR2LAB).astype(np.float32)
    border = np.concatenate([lab[:300].reshape(-1, 3), lab[-300:].reshape(-1, 3)])
    mask = painting_mask(lab, np.median(border, 0))

    ys, xs = np.nonzero(mask)
    x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
    canvas_w = int(round((x1 - x0) / WIDTH_SHARE / 18)) * 18
    canvas_h = canvas_w * 16 // 9
    # Canvas pixel (0, 0) sits at this point of the source photo.
    left = (x0 + x1) // 2 - canvas_w // 2
    top = (y0 + y1) // 2 - int(canvas_h * CENTRE_DOWN)

    # The fitted wall, only for what the shot does not cover: the bottom of the 9:16 frame, and behind the
    # painting in wall.png.
    coefficients = wall_model(image, mask, (canvas_w, canvas_h))
    gy, gx = np.mgrid[top : top + canvas_h, left : left + canvas_w].astype(np.float32)
    u, v = gx / image.shape[1], gy / image.shape[0]
    terms = [np.ones_like(u), u, v, u * u, u * v, v * v]
    fitted = np.stack([sum(c[i] * terms[i] for i in range(6)) for c in coefficients], axis=-1)
    rng = np.random.default_rng(7)
    grain = cv2.GaussianBlur(rng.normal(0, 1, (canvas_h, canvas_w)).astype(np.float32), (0, 0), 1.2)
    fitted = np.clip(fitted + (grain * 1.6)[..., None], 0, 255)

    # The real wall and painting, as shot, wherever the shot reaches.
    real = np.zeros((canvas_h, canvas_w, 3), np.float32)
    covered = np.zeros((canvas_h, canvas_w), np.uint8)
    sy0, sy1 = max(top, 0), min(top + canvas_h, image.shape[0])
    sx0, sx1 = max(left, 0), min(left + canvas_w, image.shape[1])
    real[sy0 - top : sy1 - top, sx0 - left : sx1 - left] = image[sy0:sy1, sx0:sx1]
    covered[sy0 - top : sy1 - top, sx0 - left : sx1 - left] = 1
    # Below the shot: the fitted wall, shifted to meet the last real rows, with real wall texture borrowed
    # from the top of the shot.
    last = sy1 - top
    offset = (real[last - 150 : last] - fitted[last - 150 : last]).mean(0)
    offset = cv2.GaussianBlur(offset[None], (0, 0), sigmaX=120, sigmaY=0.1)[0]
    texture = real[: canvas_h - last + 200] - cv2.GaussianBlur(real[: canvas_h - last + 200], (0, 0), 12)
    fitted[last - 200 :] = np.clip(fitted[last - 200 :] + offset + texture, 0, 255)
    # Fade from the real wall to the fitted one over the last 200 px the shot covers.
    reach = cv2.distanceTransform(covered, cv2.DIST_L2, 5)
    cover = np.clip(reach / 200, 0, 1)[..., None]
    canvas = real * cover + fitted * (1 - cover)

    canvas_mask = np.zeros((canvas_h, canvas_w), np.uint8)
    canvas_mask[y0 - top : y1 - top, x0 - left : x1 - left] = mask[y0:y1, x0:x1]
    canvas_mask = cv2.dilate(canvas_mask, np.ones((13, 13), np.uint8))
    soft = cv2.GaussianBlur(canvas_mask.astype(np.float32), (0, 0), 3.0)[..., None]
    # The wall alone, for behind the photo. Where the painting hangs, and its edge shadow, the wall is
    # rebuilt: brightness spread in from the wall round it, and texture borrowed from above the painting.
    behind = cv2.dilate(canvas_mask, np.ones((241, 241), np.uint8)).astype(np.float32)
    known = 1 - behind
    spread = push_pull(canvas, known)
    above = canvas[: y0 - top - 200]
    grain_of = above - cv2.GaussianBlur(above, (0, 0), 12)
    tiled = np.concatenate([grain_of, grain_of[::-1]] * (canvas_h // (2 * len(grain_of)) + 1))[:canvas_h]
    rebuilt = np.clip(spread + tiled, 0, 255)
    fade = cv2.GaussianBlur(behind, (0, 0), 25)[..., None]
    wall = canvas * (1 - fade) + rebuilt * fade
    canvas = canvas.round().astype(np.uint8)
    wall = wall.round().astype(np.uint8)
    print(f"shot covers rows {sy0 - top} to {sy1 - top} of {canvas_h}")

    cv2.imwrite(str(out / "canvas.png"), canvas)
    cv2.imwrite(str(out / "wall.png"), wall)
    cv2.imwrite(str(out / "mask.png"), (soft[..., 0] * 255).round().astype(np.uint8))
    print(f"canvas {canvas_w}x{canvas_h}, painting {x1 - x0}x{y1 - y0} at {x0 - left},{y0 - top}")


main()
