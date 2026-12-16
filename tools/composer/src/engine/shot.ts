// What a frame shows, as plain data: the shot, the cat's pose, the camera and the layers. Ported from
// tools/video/picture/main.swift. Swift's structs copy on assignment, so code here copies before it changes a
// shared value, and the shared ones are frozen so a missed copy fails loudly.

import { type Ctx } from './canvas.ts';
import { type Point } from './maths.ts';
import { accent, faceOffset, ground, home, type Colour } from './settings.ts';

export type Coat = 'ginger' | 'calico' | 'black' | 'sphynx' | 'brownTabby';

/** Each coat's name in the app's asset names. */
export const coatAsset: Record<Coat, string> = {
  ginger: 'ginger',
  calico: 'calico',
  black: 'black',
  sphynx: 'sphynx',
  brownTabby: 'brown-tabby',
};

/** Where the cat looks: a step left, middle or right and up, middle or down, or a named pair of eyes. */
export type Eyes = { gaze: [number, number] } | { named: string };
export const gaze = (x: number, y: number): Eyes => ({ gaze: [x, y] });
export const named = (name: string): Eyes => ({ named: name });

/** One drawing of the cat, as the app's `Pose` describes it. */
export interface Pose {
  animation: string;
  frame: number;
  flipped: boolean;
  eyes: Eyes | null;
  mouth: string | null;
  effects: string[];
  effectsRise: number;
  offsetX: number;
  /** Sprite pixels above the ground. */
  lift: number;
  /** A sprite to draw in place of the coat's own frame. */
  sprite: string | null;
}

export const pose = (fields: Partial<Pose> = {}): Pose => ({
  animation: 'sit',
  frame: 0,
  flipped: false,
  eyes: null,
  mouth: null,
  effects: [],
  effectsRise: 0,
  offsetX: 0,
  lift: 0,
  sprite: null,
  ...fields,
});

export interface Camera {
  x: number;
  zoom: number;
  /** Where the cat's feet sit on screen, in video pixels. */
  feet: number;
  /** Points of extra water allowed below the screenshot, so the cat can sit higher in the frame. */
  below: number;
  /** A height on the desktop, in points, to put in the middle of the frame instead of placing the feet. */
  middle: number | null;
}

export const camera = (fields: Partial<Camera> & Pick<Camera, 'x' | 'zoom'>): Camera => ({
  feet: 1540,
  below: 0,
  middle: null,
  ...fields,
});

/** The opening and ending put the cat higher, so the Dock shows above TikTok's caption and username. */
export const opening = Object.freeze(camera({ x: home + faceOffset.x, zoom: 2.3, feet: 1350, below: 30 }));

/** How far back a layer is drawn. Layers at the same depth draw in the order they were added. */
export type Depth = 'desktop' | 'cats' | 'front' | 'clicks' | 'screen';

/** Another cat in the shot, for shots of the whole row. */
export interface RowCat {
  type: 'RowCat';
  depth: 'cats';
  coat: Coat;
  x: number;
  pose: Pose;
}
/** A ripple spreading from a click. */
export interface Ripple {
  type: 'Ripple';
  depth: 'clicks';
  at: Point;
  age: number;
}
/** Chunky pixel streaks trailing the running main cat. */
export interface SpeedLines {
  type: 'SpeedLines';
  depth: 'desktop';
}
/** A puff of pixel dust that flies up and out, then falls and fades. */
export interface Dust {
  type: 'Dust';
  depth: 'desktop';
  at: Point;
  age: number;
  seed: number;
}
/** Pixel confetti that bursts up and out, then falls and fades. */
export interface Confetti {
  type: 'Confetti';
  depth: 'front';
  at: Point;
  age: number;
  seed: number;
}
/** Text that pops off a hit: it springs in, rises and fades. */
export interface Pop {
  type: 'Pop';
  depth: 'front';
  text: string;
  at: Point;
  age: number;
  size: number;
  colour: Colour;
}
/** A video's own drawing, at a depth. The name is for the inspector. */
export interface Drawing {
  type: 'Drawing';
  depth: Depth;
  name: string;
  body: (ctx: Ctx) => void;
}

export type Layer = RowCat | Ripple | SpeedLines | Dust | Confetti | Pop | Drawing;

/** What the inspector calls a layer, the same in every frame: a drawing's name, or the layer's type. */
export const layerKind = (layer: Layer): string => (layer.type === 'Drawing' ? layer.name : layer.type);

export const rowCat = (coat: Coat, x: number, p: Pose): RowCat => ({ type: 'RowCat', depth: 'cats', coat, x, pose: p });
export const ripple = (at: Point, age: number): Ripple => ({ type: 'Ripple', depth: 'clicks', at, age });
export const speedLines = (): SpeedLines => ({ type: 'SpeedLines', depth: 'desktop' });
export const dust = (at: Point, age: number, seed: number): Dust => ({ type: 'Dust', depth: 'desktop', at, age, seed });
export const confetti = (at: Point, age: number, seed: number): Confetti => ({
  type: 'Confetti',
  depth: 'front',
  at,
  age,
  seed,
});
export const pop = (text: string, at: Point, age: number, size = 20, colour: Colour = accent): Pop => ({
  type: 'Pop',
  depth: 'front',
  text,
  at,
  age,
  size,
  colour,
});

/** Everything drawn in one frame. */
export interface Shot {
  coat: Coat;
  catX: number;
  pose: Pose;
  effectScale: number;
  /** The main cat is a dark shape with glowing eyes and a question mark: the next coat, still a secret. */
  mystery: boolean;
  /** Whether a mystery cat has its question mark. */
  questionMark: boolean;
  /** Whether the main cat is out of sight. */
  catHidden: boolean;
  cursor: Point | null;
  cursorPress: number;
  camera: Camera;
  shake: number;
  flash: number;
  night: number;
  /** The film look. The port does not draw it yet, so a shot with one fails to render. */
  look: null;
  layers: Layer[];
}

export const shot = (): Shot => ({
  coat: 'ginger',
  catX: home,
  pose: pose(),
  effectScale: 1,
  mystery: false,
  questionMark: true,
  catHidden: false,
  cursor: null,
  cursorPress: 0,
  camera: camera({ x: home + faceOffset.x, zoom: 2.4 }),
  shake: 0,
  flash: 0,
  night: 0,
  look: null,
  layers: [],
});

/** Adds a video's own drawing at `depth`. */
export function draw(s: Shot, depth: Depth, name: string, body: (ctx: Ctx) => void): void {
  s.layers.push({ type: 'Drawing', depth, name, body });
}

export const swatClip: readonly [readonly number[], readonly number[]] = [
  [0, 1, 2, 3, 4],
  [0.08, 0.13, 0.08, 0.15, 0.12],
];
/** The paw hits at the start of the swipe frame, this long into the swat. */
export const swatHitsAfter = 0.21;
export const swish = Object.freeze([1, 0, 2, 0]);

export function clicks(times: readonly number[], at: Point, t: number, s: Shot): void {
  for (const click of times) {
    if (!(t >= click)) continue;
    const age = t - click;
    if (age < 0.1) s.cursorPress = 1 - age / 0.1;
    if (age < 0.4) s.layers.push(ripple(at, age));
  }
}

/** Where the cat looks, as the app decides it: wide pupils when the cursor is close, else towards it. */
export function eyes(cursor: Point | null, catX: number): Eyes {
  if (!cursor) return gaze(0, 0);
  const dx = cursor.x - (catX + faceOffset.x);
  const dy = cursor.y - (ground + faceOffset.y);
  if (Math.hypot(dx, dy) < 150) return named('hunting');
  const step = (v: number) => (v > 40 ? 1 : v < -40 ? -1 : 0);
  return gaze(step(dx), step(dy));
}
