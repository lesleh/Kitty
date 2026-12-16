// The coats video, from tools/video/2026-12-02-coats.swift. The four coats, one at a time, ending on a mystery cat
// and "which colour next?". Its shots reuse the cursor video's, moved in time.

import { type Video } from '../engine/frame.ts';
import {
  clamp01,
  clipFrame,
  clipFrameEvery,
  easeIn,
  easeOut,
  hop,
  int,
  key,
  path,
  point,
  punch,
  ramp,
  shake,
  type Key,
} from '../engine/maths.ts';
import { faceOffset, home } from '../engine/settings.ts';
import {
  camera,
  eyes,
  gaze,
  named,
  pose,
  rowCat,
  shot,
  swatClip,
  swatHitsAfter,
  swish,
  type Coat,
  type Pose,
  type Shot,
} from '../engine/shot.ts';
import { Cue, pat, pounce, purr, zoomies } from './cursor.ts';

const duration = 20;
const Music = { breakdown: 13.0, drop: 14.0 } as const;

/** When things happen in the coat showcase. */
const CoatCue = {
  /** The row of cats bats the cursor along, one swat a beat. The first lands on the first frame. */
  swats: [0.0, 0.5, 1.0, 1.5],
  ginger: 2.0,
  calico: 4.0,
  black: 7.0,
  tabby: 10.0,
  lightsOut: Music.breakdown,
  reveal: Music.drop,
  guesses: 16.0,
  mysterySwat: 17.0,
  outro: 18.0,
} as const;

/** The four coats in a row along the Dock, each window's left edge, spaced so the row fills the frame. */
const row: readonly { coat: Coat; x: number }[] = [
  { coat: 'ginger', x: 30 },
  { coat: 'calico', x: 130 },
  { coat: 'black', x: 230 },
  { coat: 'brownTabby', x: 330 },
];
/** A wide shot of the row, with the cats high enough that the Dock shows above TikTok's caption. */
const rowCamera = Object.freeze(camera({ x: home + faceOffset.x, zoom: 1.15, feet: 1450, below: 100 }));
/** Where the cursor rests beside each cat in the row, waiting to be swatted. */
const rests = row.map((cat) => Object.freeze(point(cat.x + faceOffset.x + 50, 668)));

/** The whole row, each cat posed by `posed`, given its place in the row and its window's left edge. */
function rowShot(posed: (i: number, x: number) => Pose): Shot {
  const s = shot();
  const cats = row.map((cat, i) => rowCat(cat.coat, cat.x, posed(i, cat.x)));
  s.coat = cats[0]!.coat;
  s.catX = cats[0]!.x;
  s.pose = cats[0]!.pose;
  for (const cat of cats.slice(1)) s.layers.push(cat);
  s.camera = { ...rowCamera };
  return s;
}

const swat = (t: number, at: number) => clipFrame(swatClip[0], swatClip[1], t - at + swatHitsAfter);

/** 0 to 2 s. The row bats the cursor along like a pinball, left to right, one swat a beat. */
function domino(t: number): Shot {
  const keys: Key[] = [key(0, rests[0]!.x, rests[0]!.y)];
  CoatCue.swats.slice(0, -1).forEach((hit, i) => {
    keys.push(
      key(hit + 0.02, rests[i]!.x, rests[i]!.y),
      key(hit + 0.18, rests[i]!.x + 50, 596, easeOut),
      key(hit + 0.32, rests[i + 1]!.x, rests[i + 1]!.y, easeIn),
    );
  });
  const last = CoatCue.swats[3];
  keys.push(key(last + 0.02, rests[3]!.x, rests[3]!.y), key(last + 0.25, 560, 560, easeOut));
  const cursor = path(keys, t);
  const s = rowShot((i, x) => {
    const frame = swat(t, CoatCue.swats[i]!);
    if (frame !== null) return pose({ animation: 'swat-right', frame });
    return pose({ eyes: eyes(cursor, x) });
  });
  s.cursor = cursor;
  for (const hit of CoatCue.swats) {
    s.camera.zoom += punch(t, hit, 0.04);
    s.shake += shake(t, hit, 10);
  }
  return s;
}

/** 4 to 7 s. The calico looks at the camera, then washes, from the app's grooming clip. */
function calicoGroom(t: number): Shot {
  const s = shot();
  s.coat = 'calico';
  const frame = clipFrameEvery([0, 1, 0, 1, 0, 1, 2, 3, 2, 3, 2], 0.22, t - CoatCue.calico - 0.5);
  if (frame !== null) {
    s.pose = pose({ animation: 'groom', frame });
  } else {
    s.pose.eyes = gaze(0, 0);
  }
  s.camera.zoom = ramp(t, CoatCue.calico, CoatCue.black, 2.6, 2.9) + punch(t, CoatCue.calico, 0.08);
  return s;
}

/** 13 to 14 s. Lights out: the whole row asleep, while the music builds. */
function lightsOut(t: number): Shot {
  const s = rowShot((i) => {
    const breath = int(Math.max(0, t - CoatCue.lightsOut + i * 0.13) / 0.5) % 2;
    return pose({ animation: 'sleep', frame: breath, effects: ['sleep'], effectsRise: breath });
  });
  s.night = 0.42;
  s.camera.zoom = ramp(t, CoatCue.lightsOut, CoatCue.reveal, 1.15, 1.2);
  return s;
}

/** 14 to 18 s. On the drop, the mystery cat hops in, then swats the cursor like the rest. */
function mystery(t: number): Shot {
  const s = shot();
  s.mystery = true;
  const since = t - CoatCue.reveal;
  const enter = CoatCue.mysterySwat - 0.7;
  if (t >= enter) {
    s.cursor = path(
      [key(enter, 470, 600), key(16.75, 306, 668, easeOut), key(17.02, 306, 668), key(17.25, 440, 560, easeOut)],
      t,
    );
  }
  const blinking = t >= 15.3 && t < 15.45;
  s.pose = pose({ eyes: blinking ? named('closed') : eyes(s.cursor, home), lift: hop(since, 6) });
  const frame = swat(t, CoatCue.mysterySwat);
  if (frame !== null) s.pose = pose({ animation: 'swat-right', frame });
  s.night = 0.42 * (1 - clamp01(since / 0.15));
  s.flash = 0.45 * Math.exp(-since * 10);
  s.camera.zoom =
    ramp(t, CoatCue.reveal, CoatCue.outro, 2.4, 2.6) +
    punch(t, CoatCue.reveal, 0.15) +
    punch(t, CoatCue.mysterySwat, 0.1);
  s.shake = shake(t, CoatCue.reveal, 14) + shake(t, CoatCue.mysterySwat, 16);
  return s;
}

/** 18 to 20 s. The row again, blinking and swishing their tails, and the loop restarts on the first cat's hit. */
function coatsOutro(t: number): Shot {
  const enter = 19.3;
  const cursor = t >= enter ? path([key(enter, -20, 640), key(19.75, rests[0]!.x, rests[0]!.y, easeOut)], t) : null;
  const s = rowShot((i, x) => {
    if (i === 0) {
      const frame = swat(t, duration);
      if (frame !== null) return pose({ animation: 'swat-right', frame });
    }
    const blink = CoatCue.outro + 0.6 + i * 0.3;
    const p = pose({ eyes: t >= blink && t < blink + 0.15 ? named('closed') : eyes(cursor, x) });
    const frame = clipFrameEvery(swish, 0.18, t - CoatCue.outro - 0.3 - i * 0.35);
    if (frame !== null) p.frame = frame;
    return p;
  });
  s.cursor = cursor;
  return s;
}

function coatsScene(t: number): Shot {
  if (t < CoatCue.ginger) return domino(t);
  if (t < CoatCue.calico) return zoomies(t - CoatCue.ginger + Cue.zoomies);
  if (t < CoatCue.black) return calicoGroom(t);
  if (t < CoatCue.tabby) {
    const s = pounce(t - CoatCue.black + 6.0);
    s.coat = 'black';
    return s;
  }
  if (t < CoatCue.lightsOut) {
    const moved = t - CoatCue.tabby + 3.0;
    const s = moved < 4.5 ? pat(moved) : purr(moved);
    s.coat = 'brownTabby';
    return s;
  }
  if (t < CoatCue.reveal) return lightsOut(t);
  if (t < CoatCue.outro) return mystery(t);
  return coatsOutro(t);
}

export const coats: Video = {
  name: 'coats',
  length: duration,
  scene: coatsScene,
  captions: [
    [0.0, 'I made *4 cats*\nfor my Mac'],
    [CoatCue.ginger, 'the ginger:\n*one brain cell*'],
    [CoatCue.calico, 'the calico:\n*high maintenance*'],
    [CoatCue.black, 'the black cat:\n*certified void*'],
    [CoatCue.tabby, 'the tabby:\n*needs constant pats*'],
    [CoatCue.lightsOut, "but there's room\nfor *one more*..."],
    [CoatCue.reveal, 'which colour\nshould be *next*?'],
    [CoatCue.guesses, 'grey? tuxedo?\n*siamese?*'],
    [CoatCue.outro, "tell me your\n*cat's colour*\n~I'll draw it next"],
  ],
};
