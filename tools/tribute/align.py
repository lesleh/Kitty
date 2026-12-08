#!/usr/bin/env python3
"""Warps the reference photo onto the painting's canvas, so Hazel's features sit on the painted ones.

    python tools/tribute/align.py <reference.jpg> <out-dir>

Reads canvas.png and wall.png from out-dir, written by prepare.py. Writes photo.png (the photo, warped,
colour-matched and set on the same clean wall), overlay.png (50/50 blend), points.png (the landmarks on
both images) and flicker-*.png (the 2 frames of the flicker check).

Only the photo is ever warped. The painting is the master.
"""
import sys
from pathlib import Path

import cv2
import numpy as np

# Matching points, (canvas x, y) on the painting then (x, y) on the photo, placed by hand.
LANDMARKS = [
    # Ears: tip, the base on the inside, the base on the outside.
    ((467, 1383), (1280, 480)),
    ((1233, 1933), (2060, 1060)),
    ((367, 2433), (1420, 1500)),
    ((2933, 1383), (3510, 470)),
    ((2207, 1933), (2800, 1027)),
    ((3117, 2400), (3330, 1320)),
    # Top of the head, between the ears.
    ((1725, 1950), (2416, 1050)),
    # The dark stripe down the forehead, top and bottom.
    ((1867, 2350), (2712, 1290)),
    ((1867, 2780), (2700, 1740)),
    # Eyes: centre, inner corner, outer corner.
    ((1163, 2967), (2136, 1877)),
    ((1317, 2967), (2327, 1923)),
    ((1010, 2967), (1945, 1823)),
    ((2295, 2967), (3036, 1850)),
    ((2140, 2967), (2900, 1914)),
    ((2450, 2967), (3173, 1786)),
    # Nose, the bottom of the nose, the mouth, the chin.
    ((1717, 3492), (2700, 2420)),
    ((1717, 3550), (2700, 2542)),
    ((1717, 3767), (2708, 2690)),
    ((1717, 4130), (2712, 2890)),
    # Face outline, left side then right side, from the eyes down to the chin.
    ((283, 2967), (1452, 1904)),
    ((283, 3450), (1618, 2237)),
    ((483, 3783), (1809, 2523)),
    ((700, 4017), (2047, 2713)),
    ((1017, 4150), (2350, 2845)),
    ((3167, 2967), (3475, 1904)),
    ((3167, 3450), (3480, 2300)),
    ((2983, 3783), (3332, 2570)),
    ((2767, 4017), (3094, 2808)),
    ((2483, 4150), (2950, 2880)),
]
# How far each landmark moves from where a plain scale-and-turn fit puts it towards the painted point:
# 0 keeps Hazel's own face, 1 matches the painting. Matching in full makes her eyes small and wide-set,
# her chin long and her cheeks puffed, so every point goes only part of the way. None marks an eye
# corner, which moves with its eye's centre, so the eyes keep their real size and shape.
PULL = [
    0.7, 0.6, 0.5, 0.7, 0.6, 0.5,  # ears
    0.5,  # top of the head
    0.4, 0.4,  # forehead stripe
    0.5, None, None, 0.5, None, None,  # eyes
    0.5, 0.5, 0.3, 0.2,  # nose, bottom of the nose, mouth, chin
] + [0.2] * 10  # face outline
EYES = {10: 9, 11: 9, 13: 12, 14: 12}
# Smoothing for the spline, in units of (1000 px) squared. Higher bends less but matches less exactly.
SMOOTHING = 0.002
# How much of the gap between the photo's wall colour and the painting's to close.
COLOUR_MATCH = 1.0


def similarity(src, dst):
    """Least-squares scale, rotation and shift that maps src onto dst (Umeyama)."""
    ms, md = src.mean(0), dst.mean(0)
    s, d = src - ms, dst - md
    u, sv, vt = np.linalg.svd(d.T @ s / len(src))
    r = u @ vt
    scale = sv.sum() / (s**2).sum() * len(src)
    return lambda p: (p - ms) @ (scale * r).T + md


def kernel(r2):
    return np.where(r2 > 0, 0.5 * r2 * np.log(np.maximum(r2, 1e-12)), 0)


def thin_plate(src, dst):
    """Fits a thin-plate spline taking src points to dst points. Coordinates are in 1000s of pixels."""
    n = len(src)
    k = kernel(((src[:, None] - src[None]) ** 2).sum(-1)) + SMOOTHING * np.eye(n)
    p = np.hstack([np.ones((n, 1)), src])
    a = np.zeros((n + 3, n + 3))
    a[:n, :n], a[:n, n:], a[n:, :n] = k, p, p.T
    b = np.vstack([dst, np.zeros((3, 2))])
    w = np.linalg.solve(a, b)

    def apply(q):
        u = kernel(((q[:, None] - src[None]) ** 2).sum(-1))
        return u @ w[:n] + np.hstack([np.ones((len(q), 1)), q]) @ w[n:]

    return apply


def targets(pull=PULL, eyes=EYES):
    """Where each landmark goes on the canvas: from the plain fit, pull of the way to the painted point.
    Eye corners in eyes keep their offset from their eye's centre."""
    paint = np.array([p for p, _ in LANDMARKS], float)
    photo = np.array([q for _, q in LANDMARKS], float)
    plain = similarity(photo, paint)(photo)
    target = plain.copy()
    for i, amount in enumerate(pull):
        if amount is not None:
            target[i] = plain[i] + (paint[i] - plain[i]) * amount
    for corner, centre in eyes.items():
        target[corner] = target[centre] + plain[corner] - plain[centre]
    return target


def to_photo(target, width, height):
    """The spline taking canvas points (in 1000s of px) to photo points, with the landmarks at target."""
    paint = np.array([p for p, _ in LANDMARKS], float)
    photo = np.array([q for _, q in LANDMARKS], float)
    # Anchors round the canvas edge follow the plain similarity fit, so the background does not bend.
    sim = similarity(paint, photo)
    edge = [(x, y) for x in np.linspace(0, width, 6) for y in (0, height)]
    edge += [(x, y) for y in np.linspace(0, height, 9)[1:-1] for x in (0, width)]
    edge = np.array(edge, float)
    return thin_plate(np.vstack([target, edge]) / 1000, np.vstack([photo, sim(edge)]) / 1000)


def warp_map(width, height, step=8):
    spline = to_photo(targets(), width, height)
    gy, gx = np.mgrid[0 : height + step : step, 0 : width + step : step].astype(float)
    mapped = spline(np.stack([gx.ravel(), gy.ravel()], 1) / 1000) * 1000
    mx = mapped[:, 0].reshape(gx.shape).astype(np.float32)
    my = mapped[:, 1].reshape(gx.shape).astype(np.float32)
    size = (gx.shape[1] * step, gx.shape[0] * step)
    mx = cv2.resize(mx, size, interpolation=cv2.INTER_CUBIC)[:height, :width]
    my = cv2.resize(my, size, interpolation=cv2.INTER_CUBIC)[:height, :width]
    return mx, my


def lab_of(image):
    small = cv2.resize(np.clip(image, 0, 255).astype(np.uint8), None, fx=0.25, fy=0.25, interpolation=cv2.INTER_AREA)
    lab = cv2.cvtColor(small, cv2.COLOR_BGR2LAB).astype(np.float32)
    return cv2.resize(lab, image.shape[1::-1], interpolation=cv2.INTER_LINEAR)


def smooth_fit(image, where):
    """Quadratic surface per channel, fitted to image where `where` is true and evaluated everywhere."""
    h, w = image.shape[:2]
    step = 16
    small = image[::step, ::step].astype(np.float64)
    keep = cv2.erode(where[::step, ::step].astype(np.uint8), np.ones((5, 5), np.uint8)) > 0
    ys, xs = np.nonzero(keep)

    def terms(x, y):
        return np.stack([np.ones_like(x), x, y, x * x, x * y, y * y], axis=-1)

    a = terms(xs * step / w, ys * step / h)
    gy, gx = np.mgrid[0:h:step, 0:w:step].astype(np.float64)
    grid = terms(gx / w, gy / h)
    out = np.zeros(gx.shape + (3,))
    for channel in range(3):
        values = small[ys, xs, channel]
        weights = np.ones_like(values)
        for _ in range(4):
            c, *_ = np.linalg.lstsq(a * weights[:, None], values * weights, rcond=None)
            weights = 1 / np.maximum(np.abs(values - a @ c), 1.5)
        out[..., channel] = grid @ c
    return cv2.resize(out.astype(np.float32), (w, h), interpolation=cv2.INTER_LINEAR)


def clear_of_head(height, width):
    """Wall for certain: above the chin, more than 200 px from the head's outline in the painting."""
    hull = cv2.convexHull(np.array([p for p, _ in LANDMARKS], np.int32))
    head = np.zeros((height, width), np.uint8)
    cv2.fillConvexPoly(head, hull, 1)
    clear = cv2.dilate(head, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (401, 401))) == 0
    clear[max(p[1] for p, _ in LANDMARKS) - 800 :] = False
    return clear


def hazel_mask(photo, wall, clear):
    """Soft mask of Hazel (and what she lies on) in the warped photo: GrabCut, seeded by distance from the wall."""
    small = cv2.resize(photo, None, fx=0.25, fy=0.25, interpolation=cv2.INTER_AREA)
    small_wall = cv2.resize(wall, small.shape[1::-1], interpolation=cv2.INTER_AREA)
    lab = cv2.cvtColor(small, cv2.COLOR_BGR2LAB).astype(np.float32)
    wall_lab = cv2.cvtColor(small_wall, cv2.COLOR_BGR2LAB).astype(np.float32)
    distance = np.linalg.norm(lab - wall_lab, axis=2)
    seed = np.full(distance.shape, cv2.GC_PR_BGD, np.uint8)
    seed[distance > 10] = cv2.GC_PR_FGD
    seed[cv2.erode((distance > 25).astype(np.uint8), np.ones((9, 9), np.uint8)) > 0] = cv2.GC_FGD
    seed[cv2.erode((distance < 4).astype(np.uint8), np.ones((15, 15), np.uint8)) > 0] = cv2.GC_BGD
    seed[cv2.resize(clear.astype(np.uint8), small.shape[1::-1], interpolation=cv2.INTER_NEAREST) > 0] = cv2.GC_BGD
    bgd, fgd = np.zeros((1, 65)), np.zeros((1, 65))
    cv2.grabCut(small, seed, None, bgd, fgd, 6, cv2.GC_INIT_WITH_MASK)
    hard = np.isin(seed, (cv2.GC_FGD, cv2.GC_PR_FGD)).astype(np.uint8)
    count, labels, stats, _ = cv2.connectedComponentsWithStats(hard)
    hard = (labels == 1 + np.argmax(stats[1:, cv2.CC_STAT_AREA])).astype(np.float32)
    soft = cv2.resize(hard, photo.shape[1::-1], interpolation=cv2.INTER_LINEAR)
    return cv2.GaussianBlur(soft, (0, 0), 6)[..., None]


def main():
    source, out = Path(sys.argv[1]), Path(sys.argv[2])
    canvas = cv2.imread(str(out / "canvas.png"))
    wall = cv2.imread(str(out / "wall.png"))
    height, width = canvas.shape[:2]
    image = cv2.imread(str(source))

    mx, my = warp_map(width, height)
    inside = cv2.remap(np.ones(image.shape[:2], np.float32), mx, my, cv2.INTER_NEAREST, borderValue=0)
    photo = cv2.remap(image, mx, my, cv2.INTER_LANCZOS4, borderMode=cv2.BORDER_REPLICATE).astype(np.float32)
    # Past the photo's bottom edge, the stretched last row fades into a soft blur, like an out-of-focus foreground.
    outside = cv2.distanceTransform((inside < 0.5).astype(np.uint8), cv2.DIST_L2, 5)[..., None]
    # Blurred mostly sideways, so the stretched edge pixels do not show as vertical streaks.
    blurred = cv2.GaussianBlur(photo, (0, 0), sigmaX=160, sigmaY=12)
    within = cv2.distanceTransform((inside >= 0.5).astype(np.uint8), cv2.DIST_L2, 5)[..., None]
    # The fade starts 120 px inside the photo, so its edge never shows as a line.
    fade = np.clip((outside - within + 120) / 240, 0, 1)
    photo = photo * (1 - fade) + blurred * fade

    # Light and colour match: a smooth gain field that makes the photo's wall the painting's clean wall.
    # It is low-frequency, so the photo stays a photo.
    rough = np.linalg.norm(lab_of(photo) - lab_of(wall), axis=2) > 12
    field = np.clip(smooth_fit(wall, ~rough & (inside > 0.5)) / smooth_fit(photo, ~rough & (inside > 0.5)), 0.85, 1.15)
    field = 1 + (field - 1) * COLOUR_MATCH
    print("gain field (b, g, r) min", np.round(field.reshape(-1, 3).min(0), 3), "max", np.round(field.reshape(-1, 3).max(0), 3))
    matched = np.clip(photo * field, 0, 255)
    mask = hazel_mask(matched.astype(np.uint8), wall, clear_of_head(height, width))
    result = (matched * mask + wall * (1 - mask)).round().astype(np.uint8)

    cv2.imwrite(str(out / "photo.png"), result)
    cv2.imwrite(str(out / "photo-mask.png"), (mask[..., 0] * 255).round().astype(np.uint8))
    cv2.imwrite(str(out / "overlay.png"), cv2.addWeighted(canvas, 0.5, result, 0.5, 0))

    points = []
    for picture, index in ((canvas, 0), (result, 0)):
        p = picture.copy()
        for pair in LANDMARKS:
            cv2.circle(p, tuple(int(v) for v in pair[index]), 22, (0, 0, 255), -1)
        points.append(p)
    raw = image.copy()
    for pair in LANDMARKS:
        cv2.circle(raw, tuple(int(v) for v in pair[1]), 22, (0, 0, 255), -1)
    cv2.imwrite(str(out / "points-painting.png"), points[0])
    cv2.imwrite(str(out / "points-photo-warped.png"), points[1])
    cv2.imwrite(str(out / "points-photo.png"), raw)


if __name__ == "__main__":
    main()
