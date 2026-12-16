// The composer as the playground site's player loads it: a ported video, drawn live at any time.

import { loadAssets } from '../engine/assets.ts';
import { type Ctx } from '../engine/canvas.ts';
import { cameraView, compose, frameCount, render, screenSize, spritesFor, type Visibility } from '../engine/frame.ts';
import { type Point } from '../engine/maths.ts';
import { fps, height, width } from '../engine/settings.ts';
import { layerKind, type Camera, type Shot } from '../engine/shot.ts';
import { showWorkings } from '../engine/workings.ts';
import { videos } from '../videos/index.ts';

export { fps, height, layerKind, showWorkings, width };
export type { Camera, Layer, Shot } from '../engine/shot.ts';
export type { Visibility };

export interface OpenVideo {
  name: string;
  frames: number;
  /** The video's sound, which player.sh writes beside this file. */
  sound: string;
  /** Everything the frame at `t` seconds draws. */
  shot(t: number): Shot;
  /** Draws the frame at `t` seconds into a canvas the size of the video, and returns its shot. */
  draw(ctx: Ctx, t: number, visible?: Visibility): Shot;
  /** Where the camera at `t` looks, with any of its fields changed: video pixels per point, and the middle point. */
  view(t: number, change?: Partial<Camera>): { scale: number; centre: Point };
}

// A variable, so Vite does not try to bundle the sound as an asset.
const here = import.meta.url;

/** Loads the sprites a video uses, then returns it ready to draw. */
export async function openVideo(name: string): Promise<OpenVideo> {
  const video = videos[name];
  if (!video) throw new Error(`No ported video is called ${name}`);
  const composition = compose(video);
  await loadAssets(spritesFor(composition));
  return {
    name,
    frames: frameCount(video),
    sound: new URL(`sound/${name}.m4a`, here).href,
    shot: (t) => video.scene(t),
    draw: (ctx, t, visible) => render(ctx, composition, t, visible),
    view: (t, change = {}) => {
      const s = video.scene(t);
      return cameraView({ ...s, camera: { ...s.camera, ...change } }, t, screenSize());
    },
  };
}
