// "Show the workings": a red outline round every sprite as it is drawn, with the sprite's name, to show the frame
// is drawn live. The outlines go on top of the finished frame, so they never change the picture underneath.

import { type Ctx } from './canvas.ts';

interface Box {
  x0: number;
  y0: number;
  x1: number;
  y1: number;
  label: string;
}

const red = '#ff3b30';
let on = false;
let boxes: Box[] = [];

export function showWorkings(show: boolean): void {
  on = show;
}

/** Notes a sprite drawn into `rect` under `ctx`'s transform, in video pixels. */
export function noteSprite(ctx: Ctx, name: string, x: number, y: number, w: number, h: number): void {
  if (!on) return;
  const m = ctx.getTransform();
  const a = m.transformPoint({ x, y });
  const b = m.transformPoint({ x: x + w, y: y + h });
  boxes.push({
    x0: Math.min(a.x, b.x),
    y0: Math.min(a.y, b.y),
    x1: Math.max(a.x, b.x),
    y1: Math.max(a.y, b.y),
    label: name,
  });
}

export function beginWorkings(): void {
  boxes = [];
}

/** Draws the outlines noted since `beginWorkings`, over the frame. Sized to read with the video shown 300 px wide. */
export function drawWorkings(ctx: Ctx): void {
  if (!on) return;
  ctx.save();
  ctx.resetTransform();
  ctx.lineWidth = 6;
  ctx.font = '600 40px ui-monospace, monospace';
  ctx.textBaseline = 'top';
  ctx.strokeStyle = red;
  ctx.fillStyle = red;
  for (const box of boxes) {
    const w = box.x1 - box.x0;
    const h = box.y1 - box.y0;
    ctx.strokeRect(box.x0, box.y0, w, h);
    // Only the bigger sprites get a name, kept inside the box so it does not run over its neighbours.
    if (w < 160 || h < 80) continue;
    ctx.save();
    ctx.beginPath();
    ctx.rect(box.x0, box.y0, w, h);
    ctx.clip();
    ctx.fillText(box.label, box.x0 + 10, box.y0 + 10);
    ctx.restore();
  }
  ctx.restore();
}
