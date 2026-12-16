// Timing and maths, ported from tools/video/shared.swift and picture/main.swift.

export interface Point {
  x: number;
  y: number;
}

export type Ease = (t: number) => number;

export const point = (x: number, y: number): Point => ({ x, y });

export const clamp01 = (x: number): number => Math.min(1, Math.max(0, x));
export const lerp = (a: number, b: number, t: number): number => a + (b - a) * t;
export const lerpPoint = (a: Point, b: Point, t: number): Point => point(lerp(a.x, b.x, t), lerp(a.y, b.y, t));

/** Swift's `rounded()`: halves round away from zero, where `Math.round` rounds them up. */
export const round = (x: number): number => Math.sign(x) * Math.round(Math.abs(x));
/** Swift's `Int(x)`, which drops the fraction. */
export const int = Math.trunc;

export const easeInOut: Ease = (t) => (t < 0.5 ? 4 * t * t * t : 1 - Math.pow(-2 * t + 2, 3) / 2);
export const easeOut: Ease = (t) => 1 - Math.pow(1 - t, 3);
export const easeIn: Ease = (t) => t * t * t;
export const easeOutBack: Ease = (t) => 1 + 2.70158 * Math.pow(t - 1, 3) + 1.70158 * Math.pow(t - 1, 2);
export const linear: Ease = (t) => t;

/** A value that moves from `a` to `b` between two times. */
export const ramp = (t: number, t0: number, t1: number, a: number, b: number, ease: Ease = easeInOut): number =>
  lerp(a, b, ease(clamp01((t - t0) / (t1 - t0))));

export interface Key {
  t: number;
  p: Point;
  ease: Ease;
}

export const key = (t: number, x: number, y: number, ease: Ease = easeInOut): Key => ({ t, p: point(x, y), ease });

/** A point that moves through keyframes. Each key's easing shapes the move into it. */
export function path(keys: readonly Key[], t: number): Point {
  const first = keys[0]!;
  if (t <= first.t) return first.p;
  for (let i = 1; i < keys.length; i++) {
    const a = keys[i - 1]!;
    const b = keys[i]!;
    if (t <= b.t) return lerpPoint(a.p, b.p, b.ease((t - a.t) / (b.t - a.t)));
  }
  return keys[keys.length - 1]!.p;
}

/** The frame a clip shows `t` seconds after it starts, or null before it starts or after it ends. */
export function clipFrame(frames: readonly number[], times: readonly number[], t: number): number | null {
  if (!(t >= 0)) return null;
  let end = 0;
  for (let i = 0; i < Math.min(frames.length, times.length); i++) {
    end += times[i]!;
    if (t < end) return frames[i]!;
  }
  return null;
}

export const clipFrameEvery = (frames: readonly number[], time: number, t: number): number | null =>
  clipFrame(
    frames,
    frames.map(() => time),
    t,
  );

/** The app's pat hop: a quick rise, then a bouncy settle. In sprite pixels, whole ones like the app. */
export function hop(since: number, height = 4): number {
  if (!(since >= 0)) return 0;
  if (since < 0.12) return round(height * easeOut(since / 0.12));
  const u = since - 0.12;
  if (!(u < 0.45)) return 0;
  return round(Math.max(0, height * Math.exp(-u * 8) * Math.cos(u * 20)));
}

/** A short zoom-in on a beat, fading out. */
export const punch = (t: number, at: number, amount = 0.1): number => (t >= at ? amount * Math.exp(-(t - at) * 9) : 0);

/** Camera shake in video pixels, fading over 0.3 seconds. */
export const shake = (t: number, at: number, amount = 16): number =>
  t >= at && t < at + 0.3 ? amount * (1 - (t - at) / 0.3) : 0;

const u64 = (x: bigint): bigint => BigInt.asUintN(64, x);

/** A repeatable pseudo-random number from 0 to 1, with Swift's 64-bit wrapping arithmetic. */
export function hash(n: number): number {
  let x = u64(BigInt(n) * 2_654_435_761n + 1_013_904_223n);
  x ^= x >> 13n;
  x = u64(x * 0x5bd1_e995n);
  x ^= x >> 15n;
  return Number(x % 10_000n) / 10_000;
}
