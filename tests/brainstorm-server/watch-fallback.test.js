/**
 * The server falls back to reading its screen directory on a timer when
 * fs.watch fails.
 *
 * Claude Code's Bash sandbox refuses fs.watch on macOS (EMFILE, Task 5's
 * probe), and the server opens the browser and pushes reloads only when it
 * sees a screen arrive or change. A --require preload makes fs.watch fail the
 * same way here. Needs no npm packages.
 */
const { spawn } = require('child_process');
const fs = require('fs');
const os = require('os');
const path = require('path');

const SERVER_PATH = path.join(__dirname, '../../skills/brainstorming/scripts/server.cjs');
const TEST_DIR = fs.mkdtempSync(path.join(os.tmpdir(), 'brainstorm-watch-fallback-'));
const CONTENT_DIR = path.join(TEST_DIR, 'content');
const PRELOAD = path.join(TEST_DIR, 'fail-watch.cjs');

fs.writeFileSync(PRELOAD, [
  "const fs = require('fs');",
  "const { EventEmitter } = require('events');",
  'fs.watch = function () {',
  '  const w = new EventEmitter();',
  '  w.close = () => {};',
  '  setImmediate(() => {',
  "    const err = new Error('EMFILE: too many open files, watch');",
  "    err.code = 'EMFILE';",
  "    w.emit('error', err);",
  '  });',
  '  return w;',
  '};',
  '',
].join('\n'));

const sleep = (ms) => new Promise((resolve) => setTimeout(resolve, ms));

async function waitFor(read, needle, ms) {
  const end = Date.now() + ms;
  while (Date.now() < end) {
    if (read().includes(needle)) return true;
    await sleep(50);
  }
  return false;
}

async function main() {
  let out = '';
  let err = '';
  // BRAINSTORM_OPEN empty: the server must not open a browser during a test.
  const server = spawn('node', ['--require', PRELOAD, SERVER_PATH], {
    env: { ...process.env, BRAINSTORM_DIR: TEST_DIR, BRAINSTORM_OPEN: '' },
  });
  server.stdout.on('data', (d) => { out += d.toString(); });
  server.stderr.on('data', (d) => { err += d.toString(); });
  const failures = [];
  try {
    if (!(await waitFor(() => out, 'server-started', 5000))) {
      throw new Error(`server did not start; stderr: ${err}`);
    }
    // Without the preload's failure the cases below would pass on the watcher.
    if (!(await waitFor(() => err, 'fs.watch error', 2000))) {
      throw new Error('the preload did not make fs.watch fail');
    }
    fs.writeFileSync(path.join(CONTENT_DIR, 'a.html'), '<h2>One</h2>');
    if (await waitFor(() => out, 'screen-added', 3000)) {
      console.log('  PASS: a new screen is announced after fs.watch fails');
    } else {
      failures.push('a new screen is announced after fs.watch fails');
    }
    await sleep(50);
    fs.writeFileSync(path.join(CONTENT_DIR, 'a.html'), '<h2>Two</h2>');
    if (await waitFor(() => out, 'screen-updated', 3000)) {
      console.log('  PASS: a changed screen is announced after fs.watch fails');
    } else {
      failures.push('a changed screen is announced after fs.watch fails');
    }
  } finally {
    server.kill();
    await sleep(100);
    fs.rmSync(TEST_DIR, { recursive: true, force: true });
  }
  for (const f of failures) console.log(`  FAIL: ${f}`);
  console.log(`\n--- Results: ${2 - failures.length} passed, ${failures.length} failed ---`);
  if (failures.length) process.exitCode = 1;
}

main().catch((e) => {
  console.error('Test failed:', e.message);
  process.exit(1);
});
