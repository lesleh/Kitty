#!/usr/bin/env node
// Reads every post's stats from TikTok Studio and publishes them, with no one there. launchd runs it daily:
// tools/stats/install.sh sets that up. SCRAPING.md explains it.
//
//   daily.mjs             scrape, then append, open a PR and merge it with publish.sh
//   daily.mjs --dry-run   scrape, then stop after the commit, with nothing pushed
//   daily.mjs --sign-in   open the browser profile it uses, to sign in to TikTok by hand
//
// It uses the Mac's own Chrome with a profile of its own, so your usual Chrome is not touched. It talks to Chrome
// through a pipe, not a port, so nothing else on the Mac or network can reach the signed-in browser.

import { execFileSync, spawn } from 'node:child_process';
import { existsSync, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { homedir, tmpdir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const chromePath = '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome';
const studio = 'https://www.tiktok.com/tiktokstudio/content';
const support = join(homedir(), 'Library', 'Application Support', 'Kitty Stats');
const profile = join(support, 'chrome-profile');
// The installed copy is outside the repo, so install.sh passes the repo's place.
const repo = process.env.KITTY_REPO ?? resolve(dirname(fileURLToPath(import.meta.url)), '../..');
const limit = 8 * 60_000;

const sleep = (ms) => new Promise((done) => setTimeout(done, ms));
const say = (text) => console.log(`${new Date().toISOString()} ${text}`);

function notify(text) {
  const script = 'on run argv\ndisplay notification (item 1 of argv) with title "TikTok stats did not run"\nend run';
  try {
    execFileSync('/usr/bin/osascript', ['-e', script, text]);
  } catch {
    // The log still says what went wrong.
  }
}

const chromeArguments = [
  `--user-data-dir=${profile}`, '--no-first-run', '--no-default-browser-check', '--window-size=1280,1000',
];

/** Starts Chrome and returns a way to send it DevTools commands. */
function startChrome() {
  const chrome = spawn(
    chromePath,
    [
      ...chromeArguments, '--remote-debugging-pipe',
      // The post list stops drawing rows in a page macOS thinks is hidden, such as behind a locked screen.
      '--disable-backgrounding-occluded-windows', '--disable-renderer-backgrounding',
      '--disable-background-timer-throttling', 'about:blank',
    ],
    { stdio: ['ignore', 'ignore', 'ignore', 'pipe', 'pipe'] },
  );
  const waiting = new Map();
  let next = 1;
  let gone = null;
  const end = (error) => {
    gone = error;
    for (const { reject } of waiting.values()) reject(error);
    waiting.clear();
  };
  chrome.on('error', end);
  chrome.on('exit', () => end(new Error('Chrome closed early. Is the sign-in window still open? Quit it first.')));
  chrome.stdio[3].on('error', end);
  let buffer = Buffer.alloc(0);
  chrome.stdio[4].on('data', (data) => {
    buffer = Buffer.concat([buffer, data]);
    for (let at = buffer.indexOf(0); at >= 0; at = buffer.indexOf(0)) {
      const message = JSON.parse(buffer.subarray(0, at).toString());
      buffer = buffer.subarray(at + 1);
      const call = waiting.get(message.id);
      if (!call) continue;
      waiting.delete(message.id);
      if (message.error) call.reject(new Error(message.error.message));
      else call.resolve(message.result);
    }
  });
  const send = (method, params = {}, sessionId) =>
    new Promise((resolve, reject) => {
      if (gone) return reject(gone);
      const id = next++;
      waiting.set(id, { resolve, reject });
      chrome.stdio[3].write(`${JSON.stringify({ id, method, params, sessionId })}\0`);
    });
  return { chrome, send };
}

async function scrape() {
  const { chrome, send } = startChrome();
  const timer = setTimeout(() => chrome.kill(), limit);
  try {
    const { targetInfos } = await send('Target.getTargets');
    const page = targetInfos.find((target) => target.type === 'page');
    const { sessionId } = await send('Target.attachToTarget', { targetId: page.targetId, flatten: true });
    const run = async (expression) => {
      const { result, exceptionDetails } = await send(
        'Runtime.evaluate', { expression, returnByValue: true }, sessionId);
      if (exceptionDetails) throw new Error(exceptionDetails.exception?.description ?? exceptionDetails.text);
      return result.value;
    };
    await send('Page.navigate', { url: studio }, sessionId);
    await sleep(8000);
    const address = await run('location.href');
    if (!address.startsWith(studio)) {
      throw new Error('Not signed in to TikTok. Run: tools/stats/daily.mjs --sign-in');
    }
    await run(readFileSync(join(repo, 'tools', 'stats', 'scrape.js'), 'utf8'));
    while (!(await run('window.tiktokStats?.done === true'))) await sleep(2000);
    return await run('window.tiktokStats');
  } finally {
    clearTimeout(timer);
    await Promise.race([send('Browser.close').catch(() => {}), sleep(5000)]);
    chrome.kill();
  }
}

function check(result) {
  if (result.error) throw new Error(result.error);
  if (result.count !== result.expected) throw new Error(`Found ${result.count} of ${result.expected} posts.`);
  if (result.skipped.length > 0) throw new Error(`TikTok refused ${result.skipped.length}: ${result.skipped[0]}`);
  if (!result.stats || !result.retention) throw new Error('TikTok sent no stats.');
}

async function main() {
  const option = process.argv[2];
  if (option && !['--dry-run', '--sign-in'].includes(option)) {
    console.error('usage: daily.mjs [--dry-run | --sign-in]');
    process.exit(2);
  }
  if (!existsSync(chromePath)) throw new Error('Google Chrome is not in /Applications.');
  mkdirSync(profile, { recursive: true, mode: 0o700 });
  if (option === '--sign-in') {
    // Without the pipe: a site can refuse a sign-in in a browser that is being driven.
    spawn(chromePath, [...chromeArguments, studio], { detached: true, stdio: 'ignore' }).unref();
    console.log('Sign in to TikTok in the window that opened. When your posts show, quit that Chrome with Cmd-Q.');
    return;
  }
  const result = await scrape();
  check(result);
  say(`read ${result.count} posts`);
  const folder = mkdtempSync(join(tmpdir(), 'kitty-stats-'));
  try {
    const files = ['stats', 'retention'].map((name) => {
      const file = join(folder, `${name}.csv`);
      writeFileSync(file, `${result[name]}\n`);
      return file;
    });
    const options = option === '--dry-run' ? ['--dry-run'] : [];
    say(execFileSync(join(repo, 'tools', 'stats', 'publish.sh'), [...options, ...files], { encoding: 'utf8' }).trim());
  } finally {
    rmSync(folder, { recursive: true, force: true });
  }
}

main().catch((error) => {
  say(`FAILED: ${error.message}`);
  if (!process.stdout.isTTY) notify(error.message.split('\n')[0]);
  process.exitCode = 1;
});
