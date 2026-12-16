import assert from 'node:assert/strict';
import { test } from 'node:test';
import { compare, passes, type Pixels } from '../src/verify/compare.ts';

const frame = (width: number, height: number, fill: (x: number, y: number) => number): Pixels => {
  const data = new Uint8ClampedArray(width * height * 4);
  for (let y = 0; y < height; y++) {
    for (let x = 0; x < width; x++) {
      const i = (y * width + x) * 4;
      data[i] = data[i + 1] = data[i + 2] = fill(x, y);
      data[i + 3] = 255;
    }
  }
  return { data, width, height };
};

const scene = (x: number, y: number) => ((x * 7 + y * 13) % 200) + 20;

test('identical frames match exactly', () => {
  const a = frame(64, 64, scene);
  const r = compare(a, frame(64, 64, scene));
  assert.deepEqual(r.meanError, [0, 0, 0]);
  assert.equal(r.hardMisses, 0);
  assert.equal(r.badTiles, 0);
  assert.equal(r.ssim, 1);
  assert.ok(passes(r));
});

test('scattered edge noise makes no bad tiles', () => {
  const a = frame(64, 64, scene);
  // A one-pixel line of large differences, as antialiasing gives along an edge.
  const b = frame(64, 64, (x, y) => (x === 20 ? 255 - scene(x, y) : scene(x, y)));
  const r = compare(a, b);
  assert.ok(r.hardMisses > 0);
  assert.equal(r.badTiles, 0);
});

test('a moved block makes bad tiles and fails', () => {
  const a = frame(64, 64, (x, y) => (x >= 16 && x < 32 && y >= 16 && y < 32 ? 250 : 10));
  const b = frame(64, 64, (x, y) => (x >= 24 && x < 40 && y >= 16 && y < 32 ? 250 : 10));
  const r = compare(a, b);
  assert.ok(r.badTiles > 0);
  assert.deepEqual(r.badTileCorners[0], [16, 16]);
  assert.ok(!passes(r));
});
