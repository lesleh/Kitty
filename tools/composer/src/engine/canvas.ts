// What the port needs from canvas beyond its own API: Core Graphics' transparency layers.

export type Ctx = CanvasRenderingContext2D | OffscreenCanvasRenderingContext2D;

const pool: OffscreenCanvas[] = [];
let nesting = 0;

/**
 * Core Graphics' `beginTransparencyLayer`: `body` draws into a clear layer with full alpha, no shadow and normal
 * blending, then the layer goes onto `ctx` as one image, with `ctx`'s alpha, shadow and blend mode.
 */
export function transparencyLayer(ctx: Ctx, body: (layer: Ctx) => void): void {
  const { width, height } = ctx.canvas;
  let canvas = pool[nesting];
  if (!canvas || canvas.width !== width || canvas.height !== height) {
    canvas = new OffscreenCanvas(width, height);
    pool[nesting] = canvas;
  }
  const layer = canvas.getContext('2d')!;
  layer.reset();
  layer.setTransform(ctx.getTransform());
  layer.imageSmoothingEnabled = ctx.imageSmoothingEnabled;
  layer.imageSmoothingQuality = ctx.imageSmoothingQuality;
  layer.fillStyle = ctx.fillStyle;
  layer.strokeStyle = ctx.strokeStyle;
  layer.lineWidth = ctx.lineWidth;
  layer.lineJoin = ctx.lineJoin;
  layer.lineCap = ctx.lineCap;
  nesting++;
  try {
    body(layer);
  } finally {
    nesting--;
  }
  ctx.save();
  ctx.setTransform(1, 0, 0, 1, 0, 0);
  ctx.drawImage(canvas, 0, 0);
  ctx.restore();
}

/** Core Graphics' shadow: its offset is in device pixels with y up, so a negative height falls down the frame. */
export function setShadow(ctx: Ctx, dx: number, dy: number, blur: number, colour: string): void {
  ctx.shadowOffsetX = dx;
  ctx.shadowOffsetY = -dy;
  ctx.shadowBlur = blur;
  ctx.shadowColor = colour;
}

/** Core Graphics floors caption text's origin to a whole pixel in its y-up space: down and left on screen. */
export function snapTextOrigin(ctx: Ctx): void {
  const m = ctx.getTransform();
  ctx.setTransform(m.a, m.b, m.c, m.d, Math.floor(m.e), Math.ceil(m.f));
}
