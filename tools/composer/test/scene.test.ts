import assert from 'node:assert/strict';
import { test } from 'node:test';
import { compareScene } from '../src/verify/scene.ts';

test('numbers match within 1e-9 relative', () => {
  assert.deepEqual(compareScene({ zoom: 2.4 }, { zoom: 2.4 * (1 + 1e-12) }), []);
  assert.equal(compareScene({ zoom: 2.4 }, { zoom: 2.4001 }).length, 1);
});

test('Swift type names, closures and nulls compare with what the port has', () => {
  const swift = { type: 'Shot', cursor: { type: 'CGPoint', x: 1, y: 2 }, look: null, body: 'function' };
  assert.deepEqual(compareScene(swift, { cursor: { x: 1, y: 2 }, look: null }), []);
});

test('a mismatch names its place in the shot', () => {
  const swift = { layers: [{ type: 'RowCat', pose: { frame: 1 } }] };
  const port = { layers: [{ type: 'RowCat', pose: { frame: 2 } }] };
  assert.deepEqual(compareScene(swift, port), [{ path: 'shot.layers[0].pose.frame', swift: 1, port: 2 }]);
});
