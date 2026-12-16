// The shots the coats video reuses from the cursor video, tools/video/2026-12-01-cursor.swift.

import { clamp01, clipFrameEvery, easeOut, hop, int, key, lerp, path, point, punch, ramp, shake, easeOutBack } from '../engine/maths.ts';
import { ground, home } from '../engine/settings.ts';
import { camera, clicks, dust, eyes, named, pose, shot, speedLines, type Shot } from '../engine/shot.ts';

/** When things happen, in seconds from the start. */
export const Cue = {
  swats: [0.0, 2.0],
  glimpses: [0.5, 0.75, 1.0, 1.25],
  story: 1.5,
  /** Clicks on the cat's head. The last one starts the purr. */
  pats: [3.5, 4.5, 4.75, 5.0],
  /** The crouch before the pounce, shifting side to side every 0.12 seconds, 6 times. */
  wiggle: 6.88,
  leap: 7.6,
  landing: 8.5,
  zoomies: 9.0,
  groom: 11.0,
} as const;

const headPat = point(238, 646);

/** 3 to 4.5 s. One pat: a hop, a silent meow and a heart. */
export function pat(t: number): Shot {
  const s = shot();
  s.cursor = path([key(3.0, 318, 640), key(3.25, headPat.x, headPat.y, easeOut)], t);
  clicks([Cue.pats[0]], headPat, t, s);
  if (t < Cue.pats[0]) {
    s.pose.eyes = eyes(s.cursor, home);
  } else {
    const since = t - Cue.pats[0];
    s.pose = pose({ eyes: named('happy'), mouth: since < 0.6 ? 'open' : null, effects: ['heart'], lift: hop(since) });
    s.effectScale = easeOutBack(clamp01(since / 0.2));
  }
  s.camera.zoom = ramp(t, 3.0, 4.5, 2.4, 2.65) + punch(t, 3.5, 0.06);
  return s;
}

/** 4.5 to 6 s. Three quick pats and the cat purrs, shivering a pixel side to side. */
export function purr(t: number): Shot {
  const s = shot();
  const pats = Cue.pats.slice(1);
  s.cursor = headPat;
  clicks(pats, headPat, t, s);
  const last = pats.findLast((p) => p <= t) ?? pats[0]!;
  const since = t - last;
  if (t < 5.0) {
    s.pose = pose({ eyes: named('happy'), mouth: since < 0.2 ? 'open' : null, effects: ['heart'], lift: hop(since) });
  } else {
    s.pose = pose({ eyes: named('happy'), effects: ['purr'], offsetX: int(t * 20) % 2, lift: hop(since) });
    s.effectScale = easeOutBack(clamp01(since / 0.2));
  }
  s.camera.zoom = 2.65 + (t >= 5.0 ? 0.3 * easeOut(clamp01((t - 5.0) / 0.25)) : 0) + punch(t, 4.75, 0.05);
  return s;
}

const landedX = 60.0;

/** 6 to 9 s. A parked cursor: the cat crouches, wiggles and pounces, in slow motion. */
export function pounce(t: number): Shot {
  const s = shot();
  s.cursor = path([key(6.0, 10, 590), key(6.4, 94, 690, easeOut), key(Cue.landing, 94, 690), key(8.75, 30, 600, easeOut)], t);
  const lean = ramp(t, Cue.leap, Cue.landing, 0, 1);
  s.camera = camera({ x: lerp(169, 128, lean), zoom: lerp(1.7, 2.1, lean) + punch(t, Cue.landing, 0.16) });
  if (t < 6.6) {
    s.pose.eyes = eyes(s.cursor, home);
  } else if (t < Cue.wiggle) {
    s.pose.eyes = named('hunting');
  } else if (t < Cue.leap) {
    s.pose = pose({ animation: 'crouch', frame: clipFrameEvery([0, 1, 0, 1, 0, 1], 0.12, t - Cue.wiggle) ?? 1 });
  } else if (t < Cue.landing) {
    // Fast take-off and landing, slow in the middle.
    const u = (t - Cue.leap) / (Cue.landing - Cue.leap);
    const progress = 0.4 * u + 0.6 * (0.5 + 4 * Math.pow(u - 0.5, 3));
    s.catX = lerp(home, landedX, progress);
    s.pose = pose({ animation: 'leap', flipped: true, lift: Math.sin(Math.PI * progress) * 6 });
  } else {
    s.catX = landedX;
    s.pose.eyes = eyes(s.cursor, landedX);
  }
  s.shake = shake(t, Cue.landing, 26);
  s.flash = t >= Cue.landing ? 0.35 * Math.exp(-(t - Cue.landing) * 12) : 0;
  if (t >= Cue.leap) s.layers.push(dust(point(home + 64, ground), t - Cue.leap, 1));
  if (t >= Cue.landing) s.layers.push(dust(point(landedX + 64, ground), t - Cue.landing, 2));
  return s;
}

/** 9 to 11 s. Zoomies along the Dock, with the camera chasing. */
export function zoomies(t: number): Shot {
  const s = shot();
  const u = t - Cue.zoomies;
  s.catX = -30 + 205 * u;
  s.pose = pose({ animation: 'walk', frame: int(u / 0.07) % 4 });
  s.camera = camera({ x: s.catX + 64 + 25, zoom: 1.8 });
  s.layers.push(speedLines());
  for (let step = 0; step < 8; step++) {
    if (!(u >= step * 0.28)) continue;
    const start = step * 0.28;
    s.layers.push(dust(point(-30 + 205 * start + 40, ground), u - start, 10 + step));
  }
  return s;
}
