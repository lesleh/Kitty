import { createReadStream, existsSync, statSync } from 'node:fs';
import { resolve } from 'node:path';
import { defineConfig, type Plugin } from 'vite';

const repo = resolve(import.meta.dirname, '../..');
const references = resolve(repo, 'build/composer-reference');

/** Serves the Swift reference output from build/composer-reference at /reference, for the verification page. */
function referenceFiles(): Plugin {
  return {
    name: 'reference-files',
    configureServer(server) {
      server.middlewares.use('/reference', (req, res, next) => {
        const file = resolve(references, decodeURIComponent((req.url ?? '').split('?')[0]!.slice(1)));
        if (!file.startsWith(references) || !existsSync(file) || !statSync(file).isFile()) return next();
        const types: Record<string, string> = { png: 'image/png', json: 'application/json', jsonl: 'text/plain' };
        res.setHeader('Content-Type', types[file.split('.').pop() ?? ''] ?? 'application/octet-stream');
        createReadStream(file).pipe(res);
      });
    },
  };
}

export default defineConfig({
  plugins: [referenceFiles()],
  server: { port: 5174, strictPort: true, fs: { allow: [repo] } },
  build: {
    rollupOptions: {
      input: { verify: resolve(import.meta.dirname, 'verify.html') },
    },
  },
});
