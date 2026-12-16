// The maths helpers against the Swift originals' results, written by tools/composer/reference.sh as golden.json.
// Regenerate test/golden.json from build/composer-reference/<video>/golden.json if the Swift helpers change.

import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { test } from 'node:test';
import {
  clipFrame,
  clipFrameEvery,
  easeIn,
  easeInOut,
  easeOut,
  easeOutBack,
  hash,
  hop,
  key,
  path,
  punch,
  ramp,
  shake,
  type Ease,
} from '../src/engine/maths.ts';

const golden = JSON.parse(readFileSync(new URL('golden.json', import.meta.url), 'utf8'));

/** Within 1e-12 relative, as JavaScript and Darwin maths functions can differ in the last bit. */
function near(actual: number, expected: number, label: string) {
  const tolerance = 1e-12 * Math.max(1, Math.abs(expected));
  assert.ok(Math.abs(actual - expected) <= tolerance, `${label}: ${actual} is not ${expected}`);
}

test('hash matches Swift exactly, wrapping like 64-bit integers', () => {
  let checked = 0;
  for (const [n, expected] of golden.hash as [number, number][]) {
    // Int.max and Int.min do not survive JSON as JavaScript numbers.
    if (!Number.isSafeInteger(n)) continue;
    assert.equal(hash(n), expected, `hash(${n})`);
    checked++;
  }
  assert.equal(checked, 1052);
});

test('easings match Swift', () => {
  const easings: Record<string, Ease> = { easeInOut, easeOut, easeIn, easeOutBack };
  for (const [name, ease] of Object.entries(easings)) {
    (golden.t as number[]).forEach((t, i) => near(ease(t), golden[name][i], `${name}(${t})`));
  }
});

test('timing helpers match Swift', () => {
  const keys = [key(0, 306, 668), key(0.2, 352, 596, easeOut), key(1.5, 334, 606), key(1.75, 300, 672, easeIn)];
  (golden.times as number[]).forEach((t, i) => {
    near(ramp(t, 0.5, 1.5, 2.3, 2.6), golden.ramp[i], `ramp(${t})`);
    const p = path(keys, t);
    near(p.x, golden.path[i].x, `path(${t}).x`);
    near(p.y, golden.path[i].y, `path(${t}).y`);
    assert.equal(clipFrame([0, 1, 2, 3, 4], [0.08, 0.13, 0.08, 0.15, 0.12], t), golden.clipFrame[i], `clipFrame(${t})`);
    assert.equal(clipFrameEvery([0, 1, 0, 1, 2], 0.22, t), golden.clipFrameEvery[i], `clipFrameEvery(${t})`);
    assert.equal(hop(t), golden.hop[i], `hop(${t})`);
    assert.equal(hop(t, 6), golden.hop6[i], `hop(${t}, 6)`);
    near(punch(t, 1, 0.12), golden.punch[i], `punch(${t})`);
    near(shake(t, 1, 22), golden.shake[i], `shake(${t})`);
  });
});
