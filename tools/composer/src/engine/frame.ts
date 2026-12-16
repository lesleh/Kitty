// The camera and the whole frame, ported from tools/video/picture/main.swift.

import { desktop, type Image } from './assets.ts';
import { type Ctx } from './canvas.ts';
import { drawCaption, layOut, type CaptionLine } from './captions.ts';
import { drawCat, drawCursor, drawImage, drawLayer, shotSprites } from './draw.ts';
import { int, point, type Point } from './maths.ts';
import { css, cssExact, fps, gray, ground, height, pixelsPerPoint, srgb, width } from './settings.ts';
import { layerKind, type Camera, type Depth, type Layer, type Shot } from './shot.ts';
import { beginWorkings, drawWorkings } from './workings.ts';

export interface Video {
  /** The name its Swift script passes. */
  name: string;
  /** The video's length in seconds. */
  length: number;
  /** Everything drawn at `t` seconds in. */
  scene(t: number): Shot;
  /** Each caption and when it comes up. The first is there from frame 0. */
  captions: readonly (readonly [number, string])[];
}

/** The number of frames, as Swift counts them: the fraction of a frame at the end is dropped. */
export const frameCount = (video: Video): number => int(video.length * fps);

export interface Size {
  width: number;
  height: number;
}

/** The 9:16 crop of the desktop the camera moves over, from its left edge, in points. */
export function screenSize(image: Image = desktop()): Size {
  const screenHeight = image.height / pixelsPerPoint;
  return { width: (screenHeight * width) / height, height: screenHeight };
}

/** What the inspector can switch off. Everything is drawn by default. */
export interface Visibility {
  /** Layers to leave out, by `layerKind`. A layer's index changes from frame to frame, but its kind does not. */
  hiddenLayers?: ReadonlySet<string>;
  desktop?: boolean;
  cat?: boolean;
  cursor?: boolean;
  captions?: boolean;
  /** The night tint, vignette and flash over the whole frame. */
  grade?: boolean;
  /** Moves the shot's camera, for looking around a frame. */
  camera?: (camera: Camera) => Camera;
}

/** Where the shot's camera looks: video pixels per point, and the desktop point in the middle of the frame. */
export function cameraView(s: Shot, t: number, screen: Size): { scale: number; centre: Point } {
  const scale = (width / screen.width) * s.camera.zoom;
  const halfW = width / 2 / scale;
  const halfH = height / 2 / scale;
  const wobble = s.shake / scale;
  const cx = Math.min(Math.max(s.camera.x + wobble * Math.sin(t * 83), halfW), screen.width - halfW);
  const cameraY = s.camera.middle ?? ground - (s.camera.feet - height / 2) / scale;
  const cy = Math.min(Math.max(cameraY + wobble * Math.cos(t * 71), halfH), screen.height + s.camera.below - halfH);
  return { scale, centre: point(cx, cy) };
}

/** Water from beside the Dock, stretched under the bottom of the screenshot and darkened towards the edge. */
function drawWaterBelow(ctx: Ctx, image: Image, screen: Size, depth: number): void {
  ctx.drawImage(image, 640, 1540, 500, 144, 0, screen.height - 2, screen.width, depth + 4);
  const shade = ctx.createLinearGradient(0, screen.height, 0, screen.height + depth);
  shade.addColorStop(0, cssExact(gray(0, 0)));
  shade.addColorStop(1, cssExact(gray(0, 0.7)));
  ctx.fillStyle = shade;
  ctx.fillRect(-1e4, screen.height, 2e4, depth);
}

function drawWorld(ctx: Ctx, s: Shot, t: number, screen: Size, visible: Visibility): void {
  const layers = (depth: Depth) =>
    s.layers.forEach((layer: Layer) => {
      if (layer.depth === depth && !visible.hiddenLayers?.has(layerKind(layer))) drawLayer(ctx, layer, s, t);
    });
  const view = cameraView(s, t, screen);
  ctx.save();
  ctx.translate(width / 2, height / 2);
  ctx.scale(view.scale, view.scale);
  ctx.translate(-view.centre.x, -view.centre.y);
  ctx.imageSmoothingEnabled = true;
  ctx.imageSmoothingQuality = 'high';
  if (visible.desktop !== false) {
    const image = desktop();
    if (s.camera.below > 0) drawWaterBelow(ctx, image, screen, s.camera.below);
    drawImage(ctx, image, { x: 0, y: 0, w: image.width / pixelsPerPoint, h: image.height / pixelsPerPoint });
  }
  layers('desktop');
  layers('cats');
  if (!s.catHidden && visible.cat !== false) {
    drawCat(ctx, s.coat, s.catX, s.pose, t, {
      effectScale: s.effectScale,
      mystery: s.mystery,
      questionMark: s.questionMark,
    });
  }
  layers('front');
  layers('clicks');
  if (s.cursor && visible.cursor !== false) drawCursor(ctx, s.cursor, s.cursorPress);
  ctx.restore();
}

/** Draws the whole of a shot but the captions, in video pixels. */
function drawFrame(ctx: Ctx, s: Shot, t: number, screen: Size, visible: Visibility): void {
  ctx.fillStyle = css(gray(0, 1));
  ctx.fillRect(0, 0, width, height);
  drawWorld(ctx, s, t, screen, visible);
  const grade = visible.grade !== false;
  if (s.night > 0 && grade) {
    ctx.fillStyle = css(srgb(0.03, 0.05, 0.2, s.night));
    ctx.fillRect(0, 0, width, height);
  }
  if (grade) {
    const vignette = ctx.createRadialGradient(width / 2, height / 2, 0, width / 2, height / 2, 1150);
    vignette.addColorStop(0.5, cssExact(gray(0, 0)));
    vignette.addColorStop(1, cssExact(gray(0, 0.32)));
    ctx.fillStyle = vignette;
    ctx.fillRect(0, 0, width, height);
  }
  s.layers.forEach((layer) => {
    if (layer.depth === 'screen' && !visible.hiddenLayers?.has(layerKind(layer))) drawLayer(ctx, layer, s, t);
  });
  if (s.flash > 0 && grade) {
    ctx.fillStyle = css(gray(1, s.flash));
    ctx.fillRect(0, 0, width, height);
  }
}

/** A video ready to draw, with its captions laid out once. */
export interface Composition {
  video: Video;
  captions: (readonly [number, CaptionLine[]])[];
}

export const compose = (video: Video): Composition => ({
  video,
  captions: video.captions.map(([at, text]) => [at, layOut(text)] as const),
});

/** The index of the caption on screen at `t`, or null before the first. */
export function captionAt(c: Composition, t: number): number | null {
  for (let i = c.captions.length - 1; i >= 0; i--) if (c.captions[i]![0] <= t) return i;
  return null;
}

/** Every sprite the video draws, so a player can load only those. */
export function spritesFor(c: Composition): Set<string> {
  const names = new Set<string>();
  for (let n = 0; n < frameCount(c.video); n++) for (const name of shotSprites(c.video.scene(n / fps))) names.add(name);
  return names;
}

/** Draws the video's frame at `t`, captions and all, and returns the shot it drew. */
export function render(ctx: Ctx, c: Composition, t: number, visible: Visibility = {}, s = c.video.scene(t)): Shot {
  ctx.reset();
  if (s.look !== null) throw new Error('The film look is not ported yet');
  beginWorkings();
  const drawn = visible.camera ? { ...s, camera: visible.camera({ ...s.camera }) } : s;
  drawFrame(ctx, drawn, t, screenSize(), visible);
  const index = captionAt(c, t);
  if (index !== null && visible.captions !== false) {
    const [at, lines] = c.captions[index]!;
    // The first caption is there from frame 0, which TikTok uses as the cover by default.
    drawCaption(ctx, lines, at === 0 ? 1 : t - at);
  }
  drawWorkings(ctx);
  return s;
}
