// The white-box captions, in the style of TikTok's own text, ported from tools/video/picture/main.swift.
// A caption's *stars* mark words in the accent colour, and a line starting with ~ is set small.

import { setShadow, snapTextOrigin, transparencyLayer, type Ctx } from './canvas.ts';
import { systemFont, Weight } from './draw.ts';
import { clamp01, easeOutBack, lerp } from './maths.ts';
import { accent, css, gray, ink, width, type Colour } from './settings.ts';

export interface CaptionLine {
  /** The line's text in runs, alternating between its own colour and the accent. */
  runs: string[];
  font: string;
  colour: Colour;
  width: number;
  ascent: number;
  descent: number;
  small: boolean;
}

/** San Francisco's ascent and descent as fractions of the font size, as Core Text reports them. */
const ascentRatio = 0.966796875;
const descentRatio = 0.2109375;

let measurer: OffscreenCanvasRenderingContext2D | undefined;

export function layOut(text: string): CaptionLine[] {
  measurer ??= new OffscreenCanvas(1, 1).getContext('2d')!;
  return text.split('\n').map((raw) => {
    const small = raw.startsWith('~');
    const body = small ? raw.slice(1) : raw;
    const size = small ? 50 : 64;
    const font = systemFont(size, small ? Weight.semibold : Weight.black);
    measurer!.font = font;
    measurer!.fontKerning = 'normal';
    return {
      runs: body.split('*'),
      font,
      colour: small ? gray(0.28) : ink,
      width: measurer!.measureText(body.replaceAll('*', '')).width,
      ascent: size * ascentRatio,
      descent: size * descentRatio,
      small,
    };
  });
}

/**
 * Draws a line's text with its baseline at the origin. Each run is the whole line clipped to that run's span, so the
 * line keeps the kerning and spacing it has as one piece of text, as Core Text lays it out.
 */
function drawLine(ctx: Ctx, line: CaptionLine): void {
  const text = line.runs.join('');
  ctx.font = line.font;
  ctx.fontKerning = 'normal';
  let start = 0;
  let prefix = '';
  line.runs.forEach((run, i) => {
    prefix += run;
    const end = i === line.runs.length - 1 ? Infinity : ctx.measureText(prefix).width;
    if (run.length > 0) {
      ctx.save();
      ctx.beginPath();
      const left = i === 0 ? -1e4 : start;
      ctx.rect(left, -1e3, Math.min(end, 1e4) - left, 2e3);
      ctx.clip();
      ctx.fillStyle = css(i % 2 === 1 ? accent : line.colour);
      ctx.fillText(text, 0, 0);
      ctx.restore();
    }
    start = end;
  });
}

/** A caption: each line on a white rounded box, popping in. */
export function drawCaption(ctx: Ctx, lines: CaptionLine[], age: number): void {
  const top = 290;
  const padX = 30;
  const padY = 14;
  const boxHeights = lines.map((l) => l.ascent + l.descent + padY * 2);
  const middle = top + boxHeights.reduce((a, b) => a + b, 0) / 2;
  const popScale = age < 0.18 ? lerp(0.6, 1, easeOutBack(age / 0.18)) : 1;

  ctx.save();
  ctx.globalAlpha = clamp01(age / 0.05);
  ctx.translate(width / 2, middle);
  ctx.scale(popScale, popScale);
  ctx.translate(-width / 2, -middle);

  ctx.save();
  setShadow(ctx, 0, -6, 24, css(gray(0, 0.3)));
  transparencyLayer(ctx, (layer) => {
    let y = top;
    lines.forEach((line, i) => {
      const boxHeight = boxHeights[i]!;
      layer.fillStyle = css(gray(1, 1));
      layer.beginPath();
      layer.roundRect(width / 2 - line.width / 2 - padX, y, line.width + padX * 2, boxHeight, 22);
      layer.fill();
      y += boxHeight - 6;
    });
  });
  ctx.restore();

  let y = top;
  lines.forEach((line, i) => {
    const boxHeight = boxHeights[i]!;
    ctx.save();
    ctx.translate(width / 2 - line.width / 2, y + padY + line.ascent);
    snapTextOrigin(ctx);
    drawLine(ctx, line);
    ctx.restore();
    y += boxHeight - 6;
  });
  ctx.restore();
}
