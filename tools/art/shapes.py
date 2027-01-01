"""Block out a pose from simple shapes, then outline and shade it into palette letters."""
import math

RAMPS = {
    "fur": ("H", "O", "M"),
    "furdark": ("O", "M", "S"),   # far-side limbs, in shadow
    "cream": ("C", "C", "c"),
    "pink": ("P", "P", "p"),
}

class Canvas:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.part = [[None] * w for _ in range(h)]
        self.order = []
        self.ramp = {}

    def _paint(self, name, ramp, test):
        if name not in self.ramp:
            self.order.append(name); self.ramp[name] = ramp
        for y in range(self.h):
            for x in range(self.w):
                if test(x + 0.5, y + 0.5):
                    self.part[y][x] = name

    def ellipse(self, name, cx, cy, rx, ry, ramp="fur"):
        self._paint(name, ramp, lambda x, y: ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1)

    def poly(self, name, pts, ramp="fur"):
        def inside(x, y):
            c = False
            for i in range(len(pts)):
                (x1, y1), (x2, y2) = pts[i], pts[i - 1]
                if (y1 > y) != (y2 > y) and x < (x2 - x1) * (y - y1) / (y2 - y1) + x1:
                    c = not c
            return c
        self._paint(name, ramp, inside)

    def capsule(self, name, pts, r, ramp="fur"):
        """A thick line through pts with radius r (radius may be a list, one per point)."""
        rs = r if isinstance(r, list) else [r] * len(pts)
        def inside(x, y):
            for i in range(len(pts) - 1):
                (ax, ay), (bx, by) = pts[i], pts[i + 1]
                dx, dy = bx - ax, by - ay
                t = max(0, min(1, ((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy or 1)))
                rr = rs[i] + (rs[i + 1] - rs[i]) * t
                if (x - ax - t * dx) ** 2 + (y - ay - t * dy) ** 2 <= rr * rr:
                    return True
            return False
        self._paint(name, ramp, inside)

    def render(self, light=(-0.35, -1.0), soft_lines=True):
        """Outline every part against empty space with X, and against parts behind it with S."""
        g = [["."] * self.w for _ in range(self.h)]
        boxes = {}
        for y in range(self.h):
            for x in range(self.w):
                p = self.part[y][x]
                if p:
                    b = boxes.setdefault(p, [x, y, x, y])
                    b[0] = min(b[0], x); b[1] = min(b[1], y); b[2] = max(b[2], x); b[3] = max(b[3], y)
        lx, ly = light
        n = math.hypot(lx, ly); lx, ly = lx / n, ly / n
        for y in range(self.h):
            for x in range(self.w):
                p = self.part[y][x]
                if not p: continue
                nb = [self.part[y + dy][x + dx] if 0 <= y + dy < self.h and 0 <= x + dx < self.w else None
                      for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))]
                if any(q is None for q in nb):
                    g[y][x] = "X"; continue
                if soft_lines and any(q != p and self.order.index(q) < self.order.index(p) for q in nb):
                    g[y][x] = "S"; continue
                x0, y0, x1, y1 = boxes[p]
                cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
                rx, ry = max(1, (x1 - x0) / 2), max(1, (y1 - y0) / 2)
                nx, ny = (x - cx) / rx, (y - cy) / ry
                lit = nx * lx + ny * ly  # 1 = facing the light
                hi, mid, lo = RAMPS[self.ramp[p]]
                g[y][x] = hi if lit > 0.45 else lo if lit < -0.3 else mid
        # Remove outline spurs: outline pixels touching at most one other filled pixel.
        for _ in range(2):
            for y in range(self.h):
                for x in range(self.w):
                    if g[y][x] != "X": continue
                    filled = sum(1 for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))
                                 if 0 <= y + dy < self.h and 0 <= x + dx < self.w and g[y + dy][x + dx] != ".")
                    if filled <= 1:
                        g[y][x] = "."; self.part[y][x] = None
        return g


def closed_outline(g, c=None):
    """Closes the outline wherever a colour touches the background. Given the canvas, it leaves the head's tufts."""
    h, w = len(g), len(g[0])

    def empty(x, y):
        return not (0 <= x < w and 0 <= y < h) or g[y][x] == "."

    gaps = [(x, y) for y in range(h) for x in range(w) if g[y][x] not in ".XSw" and not (c and c.part[y][x] == "head")
            and (empty(x + 1, y) or empty(x - 1, y) or empty(x, y + 1) or empty(x, y - 1))]
    for x, y in gaps:
        g[y][x] = "X"
    return g
