// The test card, from tools/video/picture/testcard.swift: one second that uses every way the picture draws, with
// positions that creep by a fraction of a pixel each frame. The difference between the two renderers on it is the
// baseline the checks are calibrated against.

import { type Video } from '../engine/frame.ts';
import { point, round } from '../engine/maths.ts';
import { accent, css, faceOffset, gray, ground, home, ink, srgb, type Colour } from '../engine/settings.ts';
import { camera, confetti, draw, dust, gaze, named, pop, pose, ripple, rowCat, shot, speedLines, type Shot } from '../engine/shot.ts';

/** Flat colour swatches, in video pixels: each colour the picture uses, over black and over white. */
const swatches: Colour[] = [
  accent,
  ink,
  gray(0.28, 1),
  gray(0, 0.22),
  gray(1, 0.75),
  gray(0, 0.5),
  srgb(1, 0.97, 0.9, 0.85),
  srgb(0.1, 0.1, 0.16, 1),
  srgb(0.03, 0.05, 0.2, 0.42),
];

function testCardScene(t: number): Shot {
  const n = round(t * 30);
  const creep = n * 0.137;
  const s = shot();
  // The zoom sweeps the range the videos use, from the wide row shots to the close-ups.
  s.camera = camera({ x: home + faceOffset.x + creep, zoom: 1.1 + n * 0.065, feet: 1450, below: 100 });
  s.catX = home + creep;
  if (n < 10) {
    s.pose = pose({ eyes: gaze((n % 3) - 1, 1), mouth: 'open', effects: ['heart'], lift: n % 3 });
    s.effectScale = 0.6 + n * 0.04;
  } else if (n < 20) {
    s.mystery = true;
    s.pose = pose({ eyes: named('hunting') });
  } else {
    s.pose = pose({ animation: 'sleep', frame: n % 2, flipped: true, effects: ['sleep', 'purr'], effectsRise: n % 2 });
  }
  s.layers.push(rowCat('calico', 60 + creep, pose({ animation: 'walk', frame: n % 4, flipped: n % 2 === 1 })));
  s.layers.push(speedLines());
  s.layers.push(dust(point(200 + creep, ground), (n % 15) / 30, 3));
  s.layers.push(confetti(point(300 + creep, ground - 40), n / 30, 4));
  s.layers.push(ripple(point(330 + creep, 650), (n % 12) / 30));
  s.layers.push(pop('+1 PAT', point(260 + creep, 640), (n % 24) / 30));
  s.cursor = point(330 + creep, 650 + creep);
  s.cursorPress = (n % 5) / 4;
  s.night = n % 6 === 5 ? 0.3 : 0;
  s.flash = n % 7 === 6 ? 0.2 : 0;
  draw(s, 'screen', 'swatches', (ctx) => {
    swatches.forEach((colour, i) => {
      const x = 40 + i * 110;
      ctx.fillStyle = css(gray(0, 1));
      ctx.fillRect(x, 1650, 100, 50);
      ctx.fillStyle = css(gray(1, 1));
      ctx.fillRect(x, 1700, 100, 50);
      ctx.fillStyle = css(colour);
      ctx.fillRect(x, 1650, 100, 100);
    });
  });
  return s;
}

export const testcard: Video = {
  name: 'testcard',
  length: 1,
  scene: testCardScene,
  captions: [
    [0, 'I made *4 cats*\nfor my Mac'],
    [0.5, "tell me your\n*cat's colour*\n~I'll draw it next"],
  ],
};
