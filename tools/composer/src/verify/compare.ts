// The pixel check: how far one frame is from another, in ways that tell edge noise from real differences.

/** A frame's pixels, as `getImageData` gives them: RGBA, 8 bits a channel, rows top to bottom. */
export interface Pixels {
  data: Uint8ClampedArray | Uint8Array;
  width: number;
  height: number;
}

export interface Thresholds {
  /** A pixel is a hard miss when any channel differs by more than this. */
  hardMiss: number;
  /** The side of a tile, in pixels. */
  tile: number;
  /** A tile is bad when more than this share of its pixels are hard misses. */
  badTileShare: number;
  /** A frame fails if it has more bad tiles than this. */
  maxBadTiles: number;
  /** A frame fails if its SSIM is below this. */
  minSsim: number;
  /** A frame fails if its mean absolute error, over all three colour channels, is above this. */
  maxMeanError: number;
}

/**
 * Set just past the test card's worst frames (4 bad tiles, SSIM 0.9943, mean error 0.61), which is the difference
 * Core Graphics and Chrome's canvas make on their own. Loosen them only for a renderer difference the test card shows.
 */
export const calibrated: Thresholds = {
  hardMiss: 24,
  tile: 16,
  badTileShare: 0.25,
  maxBadTiles: 4,
  minSsim: 0.994,
  maxMeanError: 0.65,
};

export interface FrameResult {
  meanError: [number, number, number];
  hardMisses: number;
  badTiles: number;
  /** The top-left corners of the bad tiles, in pixels, up to 50. */
  badTileCorners: [number, number][];
  ssim: number;
}

/** Compares two frames of the same size. */
export function compare(a: Pixels, b: Pixels, thresholds: Thresholds = calibrated): FrameResult {
  if (a.width !== b.width || a.height !== b.height) throw new Error('The frames are different sizes');
  const { width, height } = a;
  const { tile, hardMiss } = thresholds;
  const tilesX = Math.ceil(width / tile);
  const tileMisses = new Uint32Array(tilesX * Math.ceil(height / tile));
  const sums = [0, 0, 0];
  let hardMisses = 0;
  for (let y = 0; y < height; y++) {
    for (let x = 0; x < width; x++) {
      const i = (y * width + x) * 4;
      let worst = 0;
      for (let c = 0; c < 3; c++) {
        const d = Math.abs(a.data[i + c]! - b.data[i + c]!);
        sums[c]! += d;
        if (d > worst) worst = d;
      }
      if (worst > hardMiss) {
        hardMisses++;
        tileMisses[Math.floor(y / tile) * tilesX + Math.floor(x / tile)]!++;
      }
    }
  }
  const badTileCorners: [number, number][] = [];
  let badTiles = 0;
  tileMisses.forEach((misses, i) => {
    const tx = (i % tilesX) * tile;
    const ty = Math.floor(i / tilesX) * tile;
    const area = (Math.min(tile, width - tx)) * (Math.min(tile, height - ty));
    if (misses / area > thresholds.badTileShare) {
      badTiles++;
      if (badTileCorners.length < 50) badTileCorners.push([tx, ty]);
    }
  });
  const n = width * height;
  return {
    meanError: [sums[0]! / n, sums[1]! / n, sums[2]! / n],
    hardMisses,
    badTiles,
    badTileCorners,
    ssim: ssim(a, b),
  };
}

export function passes(r: FrameResult, thresholds: Thresholds = calibrated): boolean {
  const mean = (r.meanError[0] + r.meanError[1] + r.meanError[2]) / 3;
  return r.badTiles <= thresholds.maxBadTiles && r.ssim >= thresholds.minSsim && mean <= thresholds.maxMeanError;
}

const luma = (p: Pixels): Float32Array => {
  const out = new Float32Array(p.width * p.height);
  for (let i = 0; i < out.length; i++) {
    out[i] = 0.299 * p.data[i * 4]! + 0.587 * p.data[i * 4 + 1]! + 0.114 * p.data[i * 4 + 2]!;
  }
  return out;
};

/** Mean SSIM of the luminance, over 8x8 windows every 4 pixels. */
export function ssim(a: Pixels, b: Pixels): number {
  const { width, height } = a;
  const la = luma(a);
  const lb = luma(b);
  const c1 = (0.01 * 255) ** 2;
  const c2 = (0.03 * 255) ** 2;
  let total = 0;
  let windows = 0;
  for (let y = 0; y + 8 <= height; y += 4) {
    for (let x = 0; x + 8 <= width; x += 4) {
      let sa = 0;
      let sb = 0;
      let saa = 0;
      let sbb = 0;
      let sab = 0;
      for (let dy = 0; dy < 8; dy++) {
        let i = (y + dy) * width + x;
        for (let dx = 0; dx < 8; dx++, i++) {
          const va = la[i]!;
          const vb = lb[i]!;
          sa += va;
          sb += vb;
          saa += va * va;
          sbb += vb * vb;
          sab += va * vb;
        }
      }
      const ma = sa / 64;
      const mb = sb / 64;
      const va = saa / 64 - ma * ma;
      const vb = sbb / 64 - mb * mb;
      const cov = sab / 64 - ma * mb;
      total += ((2 * ma * mb + c1) * (2 * cov + c2)) / ((ma * ma + mb * mb + c1) * (va + vb + c2));
      windows++;
    }
  }
  return total / windows;
}

/** The difference between two frames, amplified so small differences show: black is a match. */
export function differenceImage(a: Pixels, b: Pixels, gain = 8): Uint8ClampedArray<ArrayBuffer> {
  const out = new Uint8ClampedArray(a.data.length);
  for (let i = 0; i < out.length; i += 4) {
    out[i] = Math.abs(a.data[i]! - b.data[i]!) * gain;
    out[i + 1] = Math.abs(a.data[i + 1]! - b.data[i + 1]!) * gain;
    out[i + 2] = Math.abs(a.data[i + 2]! - b.data[i + 2]!) * gain;
    out[i + 3] = 255;
  }
  return out;
}
