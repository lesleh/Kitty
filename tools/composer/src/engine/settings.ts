// The picture's fixed sizes and places, from tools/video/picture/main.swift.

import { point } from './maths.ts';

export const videoWidth = 1080;
export const videoHeight = 1920;
export const width = videoWidth;
export const height = videoHeight;
/** Frames a second. Scenes work in seconds, so they draw the same at any rate. */
export const fps = 30;

/** The screenshot is a Retina capture: 2 pixels to a point. */
export const pixelsPerPoint = 2;
/** Points per sprite pixel, as in the app. */
export const spritePixel = 4;
/** The top edge of the Dock. The cat sits on it. */
export const ground = 755;
/** Left edge of the cat's frame when it sits at home, above the Trash. */
export const home = 180;
/** The middle of the cat's face when it sits at home. */
export const faceOffset = Object.freeze(point(64, -76));

/** A colour as Core Graphics gives it: sRGB components from 0 to 1, and alpha. */
export type Colour = readonly [number, number, number, number];

export const srgb = (r: number, g: number, b: number, a = 1): Colour => [r, g, b, a];

/**
 * `CGColor(gray:alpha:)` as Core Graphics converts it into the picture's sRGB. Its grey space has a gamma of 1.8,
 * so black and white come out unchanged and the greys in between lighter: 0.28 becomes 90, not 71.
 */
export function gray(g: number, a = 1): Colour {
  const linear = Math.pow(g, 1.8);
  const v = linear <= 0.0031308 ? 12.92 * linear : 1.055 * Math.pow(linear, 1 / 2.4) - 0.055;
  return [v, v, v, a];
}

export const withAlpha = (c: Colour, a: number): Colour => [c[0], c[1], c[2], a];

/** A colour as canvas takes it, keeping the components' full precision, for gradient stops. */
export const cssExact = (c: Colour): string => `color(srgb ${c[0]} ${c[1]} ${c[2]} / ${c[3]})`;

/**
 * A fill or stroke colour as Core Graphics blends it: rounded to 8-bit premultiplied values first. A faint flash at
 * alpha 0.002 then still lifts dark pixels by a level, as it does in the Swift picture.
 */
export function css(c: Colour): string {
  if (c[3] >= 1) return cssExact(c);
  const a = Math.round(c[3] * 255);
  if (a <= 0) return 'transparent';
  const component = (v: number) => Math.min(1, Math.round(v * c[3] * 255) / a);
  return cssExact([component(c[0]), component(c[1]), component(c[2]), a / 255]);
}

export const accent = srgb(0.96, 0.42, 0.0);
export const ink = srgb(0.07, 0.07, 0.08);
