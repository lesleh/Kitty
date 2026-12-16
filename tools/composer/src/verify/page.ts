// The verification page: draws every frame of a video with the port and checks it against the Swift reference
// frames and scene dump from reference.sh. The report is in window.verification and the page's #report, as JSON.
//
//   /verify.html?video=coats[&from=0&to=599]

import { loadAssets } from '../engine/assets.ts';
import { compose, frameCount, render } from '../engine/frame.ts';
import { fps } from '../engine/settings.ts';
import { videos } from '../videos/index.ts';
import { compare, differenceImage, passes, calibrated, type FrameResult, type Pixels } from './compare.ts';
import { compareScene, type SceneMismatch } from './scene.ts';

const params = new URLSearchParams(location.search);
const name = params.get('video') ?? 'testcard';
const video = videos[name];
const $ = <T extends HTMLElement>(id: string) => document.getElementById(id) as T;
const status = (text: string) => ($('status').textContent = text);

const canvas = (id: string, willReadFrequently = true) =>
  $<HTMLCanvasElement>(id).getContext('2d', { colorSpace: 'srgb', willReadFrequently })!;
// The port draws on an accelerated canvas, as readers' browsers do, unless ?cpu=1 asks for the software one.
const portCtx = canvas('port', params.get('cpu') === '1');
const swiftCtx = canvas('swift');
const diffCtx = canvas('diff');

async function referenceFrame(n: number): Promise<Pixels> {
  const response = await fetch(`/reference/${name}/frames/${String(n).padStart(4, '0')}.png`);
  if (!response.ok) throw new Error(`No reference frame ${n}: run tools/composer/reference.sh ${name}`);
  // Swift wrote the PNG in sRGB, so take its values as they are, with no colour conversion.
  const image = await createImageBitmap(await response.blob(), { colorSpaceConversion: 'none' });
  swiftCtx.reset();
  swiftCtx.drawImage(image, 0, 0);
  return swiftCtx.getImageData(0, 0, 1080, 1920);
}

const portFrame = (): Pixels => portCtx.getImageData(0, 0, 1080, 1920);

interface Report {
  video: string;
  frames: number;
  checked: number;
  passed: number;
  failed: number[];
  thresholds: typeof calibrated;
  worst: {
    ssim: [number, number][];
    badTiles: [number, number][];
    meanError: [number, number][];
    hardMisses: [number, number][];
  };
  scene: { framesWithMismatches: number; first: (SceneMismatch & { frame: number })[] };
  captionLayout: { swift: number[]; port: number[]; largestWidthDifference: number } | null;
  deterministic: boolean;
  results: Record<number, FrameResult>;
}

async function run(): Promise<Report> {
  if (!video) throw new Error(`No ported video called ${name}`);
  status('Loading sprites...');
  await loadAssets();
  const composition = compose(video);
  const total = frameCount(video);
  const from = Number(params.get('from') ?? 0);
  const to = Math.min(Number(params.get('to') ?? total - 1), total - 1);
  $<HTMLInputElement>('frame').max = String(total - 1);

  const swiftScenes = (await (await fetch(`/reference/${name}/scene.jsonl`)).text()).trim().split('\n').map((l) => JSON.parse(l));
  const golden = await (await fetch(`/reference/${name}/golden.json`)).json();

  const report: Report = {
    video: name,
    frames: total,
    checked: 0,
    passed: 0,
    failed: [],
    thresholds: calibrated,
    worst: { ssim: [], badTiles: [], meanError: [], hardMisses: [] },
    scene: { framesWithMismatches: 0, first: [] },
    captionLayout: null,
    deterministic: true,
    results: {},
  };

  if (swiftScenes.length !== total) {
    report.scene.first.push({ frame: -1, path: 'frame count', swift: swiftScenes.length, port: total });
  }

  const swiftWidths = (golden.captionLines as [number, number, number, boolean][][]).flat().map((l) => l[0]);
  const portWidths = composition.captions.flatMap(([, lines]) => lines.map((l) => l.width));
  report.captionLayout = {
    swift: swiftWidths,
    port: portWidths,
    largestWidthDifference: Math.max(...swiftWidths.map((w, i) => Math.abs(w - (portWidths[i] ?? Infinity)))),
  };

  for (let n = from; n <= to; n++) {
    const t = n / fps;
    status(`Checking frame ${n} of ${to}...`);
    const shot = render(portCtx, composition, t);
    const mismatches = compareScene(swiftScenes[n]?.shot, JSON.parse(JSON.stringify(shot)));
    const swiftCaption = swiftScenes[n]?.caption ?? null;
    const portCaption = composition.captions.findLastIndex(([at]) => at <= t);
    if (swiftCaption !== (portCaption < 0 ? null : portCaption)) {
      mismatches.push({ path: 'caption', swift: swiftCaption, port: portCaption });
    }
    if (mismatches.length > 0) {
      report.scene.framesWithMismatches++;
      for (const m of mismatches) if (report.scene.first.length < 30) report.scene.first.push({ frame: n, ...m });
    }
    const port = portFrame();
    if (n === from || n % 100 === 0) {
      render(portCtx, composition, t);
      const again = portFrame();
      if (!again.data.every((v, i) => v === port.data[i])) report.deterministic = false;
    }
    const result = compare(await referenceFrame(n), port);
    report.results[n] = result;
    report.checked++;
    if (passes(result) && mismatches.length === 0) report.passed++;
    else report.failed.push(n);
    await new Promise((resolve) => setTimeout(resolve));
  }

  const worst = (score: (r: FrameResult) => number, lowest = false) =>
    Object.entries(report.results)
      .map(([n, r]) => [Number(n), score(r)] as [number, number])
      .sort((a, b) => (lowest ? a[1] - b[1] : b[1] - a[1]))
      .slice(0, 10);
  report.worst = {
    ssim: worst((r) => r.ssim, true),
    badTiles: worst((r) => r.badTiles),
    meanError: worst((r) => (r.meanError[0] + r.meanError[1] + r.meanError[2]) / 3),
    hardMisses: worst((r) => r.hardMisses),
  };
  return report;
}

/** Shows frame `n` side by side, with close-ups around `focus`. */
async function show(n: number, focus = { x: 540, y: 960 }): Promise<void> {
  if (!video) return;
  const composition = compose(video);
  render(portCtx, composition, n / fps);
  const swift = await referenceFrame(n);
  const port = portFrame();
  diffCtx.putImageData(new ImageData(differenceImage(swift, port), 1080, 1920), 0, 0);
  const r = compare(swift, port);
  $('frameResult').innerHTML =
    `<span class="${passes(r) ? 'pass' : 'fail'}">${passes(r) ? 'pass' : 'fail'}</span> SSIM ${r.ssim.toFixed(5)}, ` +
    `mean error ${((r.meanError[0] + r.meanError[1] + r.meanError[2]) / 3).toFixed(3)}, ` +
    `bad tiles ${r.badTiles}, hard misses ${r.hardMisses}`;
  for (const [source, crop] of [
    ['swift', 'swiftCrop'],
    ['port', 'portCrop'],
    ['diff', 'diffCrop'],
  ] as const) {
    const ctx = $<HTMLCanvasElement>(crop).getContext('2d')!;
    ctx.imageSmoothingEnabled = false;
    ctx.drawImage($<HTMLCanvasElement>(source), focus.x - 75, focus.y - 75, 150, 150, 0, 0, 150, 150);
  }
}

function summarise(report: Report): void {
  const verdict = report.failed.length === 0 && report.deterministic;
  const frameLinks = (list: [number, number][], digits: number) =>
    list.map(([n, v]) => `<button class="frame" data-frame="${n}">${n}</button>(${v.toFixed(digits)})`).join(' ');
  $('summary').innerHTML = `
    <p class="${verdict ? 'pass' : 'fail'}">${verdict ? 'PASS' : 'FAIL'}: ${report.passed} of ${report.checked} frames pass.
      Scene mismatches in ${report.scene.framesWithMismatches} frames. Deterministic: ${report.deterministic}.
      Largest caption width difference: ${report.captionLayout?.largestWidthDifference.toFixed(3)} points.</p>
    <table>
      <tr><th>Lowest SSIM</th><td>${frameLinks(report.worst.ssim, 5)}</td></tr>
      <tr><th>Most bad tiles</th><td>${frameLinks(report.worst.badTiles, 0)}</td></tr>
      <tr><th>Highest mean error</th><td>${frameLinks(report.worst.meanError, 3)}</td></tr>
      <tr><th>Most hard misses</th><td>${frameLinks(report.worst.hardMisses, 0)}</td></tr>
    </table>`;
  for (const button of document.querySelectorAll<HTMLButtonElement>('button.frame')) {
    button.onclick = () => {
      $<HTMLInputElement>('frame').value = button.dataset.frame!;
      void show(Number(button.dataset.frame));
    };
  }
}

let focus = { x: 540, y: 960 };
$<HTMLInputElement>('frame').onchange = (e) => void show(Number((e.target as HTMLInputElement).value), focus);
for (const id of ['swift', 'port', 'diff']) {
  $<HTMLCanvasElement>(id).onclick = (e) => {
    const box = (e.target as HTMLCanvasElement).getBoundingClientRect();
    focus = { x: ((e.clientX - box.left) / box.width) * 1080, y: ((e.clientY - box.top) / box.height) * 1920 };
    void show(Number($<HTMLInputElement>('frame').value), focus);
  };
}

run()
  .then((report) => {
    const { results: _results, ...rest } = report;
    (window as unknown as { verification: Report }).verification = report;
    $('report').textContent = JSON.stringify(rest, null, 1);
    status('Done.');
    summarise(report);
    void show(report.worst.ssim[0]?.[0] ?? 0);
  })
  .catch((error: unknown) => {
    status(`Failed: ${error instanceof Error ? error.message : String(error)}`);
    console.error(error);
  });
