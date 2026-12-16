// Drawing the cats, the cursor and the layers, ported from tools/video/picture/main.swift. Everything here draws
// in desktop points with y going down, through the camera that frame.ts sets up.

import { hasSprite, sprite, type Image } from './assets.ts';
import { setShadow, transparencyLayer, type Ctx } from './canvas.ts';
import { clamp01, easeOut, easeOutBack, hash, lerp, round, type Point } from './maths.ts';
import { accent, css, gray, ground, spritePixel, srgb, withAlpha } from './settings.ts';
import { coatAsset, type Coat, type Confetti, type Dust, type Eyes, type Layer, type Pop, type Pose, type Shot } from './shot.ts';
import { noteSprite } from './workings.ts';

interface Rect {
  x: number;
  y: number;
  w: number;
  h: number;
}

/** Draws an image with its top-left corner at the rect's origin, mirrored left to right if `flipped`. */
export function drawImage(ctx: Ctx, image: Image, r: Rect, flipped = false): void {
  if (!flipped) {
    ctx.drawImage(image, r.x, r.y, r.w, r.h);
    return;
  }
  ctx.save();
  ctx.translate(r.x + r.w, r.y);
  ctx.scale(-1, 1);
  ctx.drawImage(image, 0, 0, r.w, r.h);
  ctx.restore();
}

export function drawSprite(ctx: Ctx, name: string, x: number, y: number, flipped = false, scale = 1): void {
  const image = sprite(name);
  const w = image.width * spritePixel;
  const h = image.height * spritePixel;
  // Scale about the sprite's middle, for the pop-in of effects.
  const rect = { x: x + (w * (1 - scale)) / 2, y: y + (h * (1 - scale)) / 2, w: w * scale, h: h * scale };
  // Sprites are pixel art, so never smooth them, whatever the caller last set.
  ctx.save();
  ctx.imageSmoothingEnabled = false;
  drawImage(ctx, image, rect, flipped);
  ctx.restore();
  noteSprite(ctx, name, rect.x, rect.y, rect.w, rect.h);
}

/** This coat's own version of an eye or mouth image where the art has one, or else the shared one. */
export function face(coat: Coat, name: string): string {
  const own = `cat-${coatAsset[coat]}-${name}`;
  return hasSprite(own) ? own : `cat-${name}`;
}

/** The columns of each animation's bottom row that get a ground shadow, from CatArt.swift. */
const shadows: Record<string, [number, number]> = {
  sit: [6, 30],
  'swat-left': [6, 30],
  'swat-right': [6, 30],
  groom: [6, 30],
  knead: [6, 30],
  crouch: [6, 30],
  sleep: [2, 31],
  walk: [3, 27],
  stretch: [3, 29],
  leap: [3, 29],
};

/** Effects by name, placed on the app's window grid: 10 rows above the 32-pixel frame. */
const effectPlaces: Record<string, [string, number, number][]> = {
  heart: [['cat-effect-heart-0', 13, 2]],
  purr: [['cat-effect-purr-0', 22, 5]],
  sleep: [
    ['cat-effect-sleep-0', 15, 13],
    ['cat-effect-sleep-1', 20, 5],
  ],
};

/** A question mark in sprite pixels, for the mystery cat. */
const questionMarkPixels = ['.###.', '#...#', '....#', '...#.', '..#..', '.....', '..#..'];

const bodySprite = (coat: Coat, p: Pose): string => p.sprite ?? `cat-${coatAsset[coat]}-${p.animation}-${p.frame}`;

function eyesSprite(coat: Coat, eyes: Eyes): string {
  if ('named' in eyes) return face(coat, `eyes-${eyes.named}`);
  const [gx, gy] = eyes.gaze;
  return face(coat, `eyes-open-${['left', 'middle', 'right'][gx + 1]}-${['up', 'middle', 'down'][gy + 1]}`);
}

/** Every sprite a cat in this pose draws, so a player can load only those. */
export function catSprites(coat: Coat, p: Pose, mystery = false): string[] {
  const names = [bodySprite(coat, p)];
  if (p.eyes) names.push(eyesSprite(coat, p.eyes));
  if (p.mouth !== null && !mystery) names.push(face(coat, `mouth-${p.mouth}`));
  for (const effect of p.effects) for (const [name] of effectPlaces[effect] ?? []) names.push(name);
  return names;
}

/** Every sprite a shot draws. */
export function shotSprites(s: Shot): string[] {
  const names = s.catHidden ? [] : catSprites(s.coat, s.pose, s.mystery);
  for (const layer of s.layers) if (layer.type === 'RowCat') names.push(...catSprites(layer.coat, layer.pose));
  return names;
}

export interface CatOptions {
  effectScale?: number;
  mystery?: boolean;
  questionMark?: boolean;
}

/** A cat, drawn as the app's PoseRenderer draws it, with `catX` the left edge of its window. */
export function drawCat(ctx: Ctx, coat: Coat, catX: number, p: Pose, t: number, options: CatOptions = {}): void {
  const { effectScale = 1, mystery = false, questionMark = true } = options;
  const px = spritePixel;
  const frameTop = ground - 32 * px;
  const x = catX + p.offsetX * px;
  ctx.imageSmoothingEnabled = false;

  const shadow = shadows[p.animation];
  if (shadow) {
    const [lower, upper] = shadow;
    const left = p.flipped ? 32 - upper : lower;
    ctx.fillStyle = css(gray(0, 0.22));
    ctx.fillRect(x + left * px, frameTop + 31 * px, (upper - lower) * px, px);
  }

  const y = frameTop - p.lift * px;
  const body = bodySprite(coat, p);
  if (mystery) {
    ctx.save();
    transparencyLayer(ctx, (layer) => {
      drawSprite(layer, body, x, y, p.flipped);
      layer.globalCompositeOperation = 'source-atop';
      layer.fillStyle = css(srgb(0.1, 0.1, 0.16));
      layer.fillRect(x, y, 32 * px, 32 * px);
    });
    ctx.restore();
    const bob = round(Math.sin(t * 5) * 1.2) * px;
    if (questionMark) {
      questionMarkPixels.forEach((line, row) => {
        [...line].forEach((pixel, column) => {
          if (pixel !== '#') return;
          const sx = catX + (13.5 + column) * px;
          const sy = frameTop - 9 * px + row * px + bob;
          ctx.fillStyle = css(gray(0, 0.5));
          ctx.fillRect(sx + px / 2, sy + px / 2, px, px);
          ctx.fillStyle = css(gray(1, 1));
          ctx.fillRect(sx, sy, px, px);
        });
      });
    }
  } else {
    drawSprite(ctx, body, x, y, p.flipped);
  }

  if (p.eyes) {
    const name = eyesSprite(coat, p.eyes);
    for (const eyeX of [9, 18]) drawSprite(ctx, name, x + eyeX * px, y + 10 * px);
  }
  if (p.mouth !== null && !mystery) {
    drawSprite(ctx, face(coat, `mouth-${p.mouth}`), x + 13 * px, y + 15 * px);
  }
  const windowTop = frameTop - 10 * px;
  for (const effect of p.effects) {
    for (const [name, ex, ey] of effectPlaces[effect] ?? []) {
      drawSprite(ctx, name, catX + ex * px, windowTop + (ey - p.effectsRise) * px, false, effectScale);
    }
  }
}

/** Core Text's weights on San Francisco's weight axis. CSS's usual 900 and 600 set narrower text. */
export const Weight = { semibold: 590, black: 1000 } as const;

/** The system font at a size and weight, as canvas takes it. */
export const systemFont = (size: number, weight: number): string => `${weight} ${size}px system-ui`;

export function drawPop(ctx: Ctx, p: Pop): void {
  if (!(p.age < 0.8)) return;
  ctx.save();
  ctx.font = systemFont(p.size, Weight.black);
  ctx.fontKerning = 'normal';
  const textWidth = ctx.measureText(p.text).width;
  const scale = p.age < 0.15 ? lerp(0.4, 1, easeOutBack(p.age / 0.15)) : 1;
  const rise = 34 * easeOut(clamp01(p.age / 0.8));
  ctx.globalAlpha = clamp01((0.8 - p.age) / 0.25);
  ctx.translate(p.at.x + 10, p.at.y - 34 - rise);
  ctx.scale(scale, scale);
  ctx.translate(-textWidth / 2, 0);
  // Core Text's stroke width of -7 fills the glyphs and strokes them 7% of the font size wide.
  ctx.fillStyle = css(p.colour);
  ctx.fillText(p.text, 0, 0);
  ctx.strokeStyle = css(gray(1, 1));
  ctx.lineWidth = p.size * 0.07;
  ctx.strokeText(p.text, 0, 0);
  ctx.restore();
}

const cursorOutline: [number, number][] = [
  [0, 0],
  [0, 17],
  [4, 13.2],
  [6.6, 19.3],
  [9.2, 18.2],
  [6.6, 12.2],
  [12, 12.2],
];

/** The macOS arrow pointer, tip at `point`, in screen points. */
export function drawCursor(ctx: Ctx, at: Point, press: number): void {
  const arrow = new Path2D();
  cursorOutline.forEach(([x, y], i) => (i === 0 ? arrow.moveTo(x, y) : arrow.lineTo(x, y)));
  arrow.closePath();
  ctx.save();
  ctx.translate(at.x, at.y);
  const squeeze = 1 - 0.15 * press;
  ctx.scale(squeeze, squeeze);
  setShadow(ctx, 0, -4, 10, css(gray(0, 0.45)));
  transparencyLayer(ctx, (layer) => {
    layer.lineJoin = 'round';
    layer.lineWidth = 2.4;
    layer.strokeStyle = css(gray(1, 1));
    layer.stroke(arrow);
    layer.fillStyle = css(gray(0, 1));
    layer.fill(arrow);
  });
  ctx.restore();
}

export function drawRipple(ctx: Ctx, at: Point, age: number): void {
  const u = age / 0.4;
  const r = lerp(4, 24, easeOut(u));
  ctx.beginPath();
  ctx.ellipse(at.x, at.y, r, r, 0, 0, Math.PI * 2);
  ctx.fillStyle = css(gray(1, 0.28 * (1 - u)));
  ctx.fill();
  ctx.strokeStyle = css(gray(1, 0.95 * (1 - u)));
  ctx.lineWidth = 2.5;
  ctx.stroke();
}

const confettiColours = [
  accent,
  srgb(0.93, 0.75, 0.67),
  srgb(0.5, 0.84, 0.75),
  gray(1, 1),
  srgb(0.97, 0.63, 0.69),
];

export function drawConfetti(ctx: Ctx, burst: Confetti): void {
  if (!(burst.age < 1.4)) return;
  const fade = clamp01((1.4 - burst.age) / 0.4);
  for (let i = 0; i < 36; i++) {
    const angle = -Math.PI * (0.1 + 0.8 * hash(burst.seed * 41 + i));
    const speed = 160 + 260 * hash(burst.seed * 23 + i);
    const x = burst.at.x + Math.cos(angle) * speed * burst.age;
    const y = burst.at.y + Math.sin(angle) * speed * burst.age + 380 * burst.age * burst.age;
    ctx.fillStyle = css(withAlpha(confettiColours[i % confettiColours.length]!, fade));
    ctx.fillRect(x, Math.min(y, ground - 4), spritePixel, spritePixel);
  }
}

export function drawSpeedLines(ctx: Ctx, catX: number, t: number): void {
  ctx.fillStyle = css(gray(1, 0.75));
  const snap = (v: number) => round(v / spritePixel) * spritePixel;
  for (let i = 0; i < 7; i++) {
    const length = 28 + 12 * Math.floor(hash(i) * 5);
    const travel = (t * 520 + i * 41) % 150;
    const x = catX + 8 - travel - length;
    const y = ground - 24 - i * 13;
    ctx.fillRect(snap(x), snap(y), snap(length), spritePixel);
  }
}

export function drawDust(ctx: Ctx, burst: Dust): void {
  if (!(burst.age < 0.5)) return;
  const fade = 1 - burst.age / 0.5;
  for (let i = 0; i < 9; i++) {
    const angle = Math.PI * (1.1 + 0.8 * hash(burst.seed * 31 + i));
    const speed = 60 + 90 * hash(burst.seed * 17 + i);
    const x = burst.at.x + Math.cos(angle) * speed * burst.age;
    const y = burst.at.y - 2 + Math.sin(angle) * speed * burst.age * 0.6 + 160 * burst.age * burst.age;
    ctx.fillStyle = css(srgb(1, 0.97, 0.9, 0.85 * fade));
    ctx.fillRect(x - 2, Math.min(y, ground - 4), spritePixel, spritePixel);
  }
}

/** Draws one of a shot's layers, `t` seconds into the video. */
export function drawLayer(ctx: Ctx, layer: Layer, s: Shot, t: number): void {
  switch (layer.type) {
    case 'RowCat':
      return drawCat(ctx, layer.coat, layer.x, layer.pose, t);
    case 'Ripple':
      return drawRipple(ctx, layer.at, layer.age);
    case 'SpeedLines':
      return drawSpeedLines(ctx, s.catX, t);
    case 'Dust':
      return drawDust(ctx, layer);
    case 'Confetti':
      return drawConfetti(ctx, layer);
    case 'Pop':
      return drawPop(ctx, layer);
    case 'Drawing':
      return layer.body(ctx);
  }
}
