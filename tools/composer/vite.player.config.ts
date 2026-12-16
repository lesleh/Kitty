// Builds the player bundle for the playground site into dist-player. player.sh runs it and adds the sound.

import { resolve } from 'node:path';
import { defineConfig } from 'vite';

export default defineConfig({
  // Where the playground site (lesleh.uk) serves the bundle, from its public/kitty-composer folder.
  base: '/kitty-composer/',
  build: {
    outDir: 'dist-player',
    emptyOutDir: true,
    // Every sprite stays a file, so the player fetches only the ones a video uses.
    assetsInlineLimit: 0,
    rolldownOptions: {
      input: resolve(import.meta.dirname, 'src/player/index.ts'),
      preserveEntrySignatures: 'exports-only',
      output: { entryFileNames: 'player.js' },
    },
  },
});
