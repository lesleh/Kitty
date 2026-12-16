// Every ported video, by the name its Swift script passes.

import { type Video } from '../engine/frame.ts';
import { coats } from './coats.ts';
import { testcard } from './testcard.ts';

export const videos: Record<string, Video> = { coats, testcard };
