// Checks for onScreen's settle option, run under Playwright because they need
// real animation frames: the in-page suite's --dump-dom harness fires none, so
// a transition there stays pending and a frame wait never returns.
// Takes playwright-core from UI_MEASURE_TEST_ROOT and prints SKIP when that is
// unset, nothing resolves, or no browser starts (in a sandbox, for one).
import assert from 'node:assert';
import { readFileSync } from 'node:fs';
import { join, dirname } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const lib = join(here, '..', '..', 'skills', 'developing-user-interfaces', 'scripts', 'ui-measure-lib');
const FIXTURES = join(here, 'fixtures');
const IN_PAGE_SOURCE = readFileSync(join(lib, 'in-page.js'), 'utf8');

const { resolvePlaywright, launchBrowser } = await import(join(lib, 'resolve.mjs'));

const skip = (reason) => {
  console.log(`SKIP: settle: ${reason}`);
  process.exit(0);
};

const root = process.env.UI_MEASURE_TEST_ROOT;
if (!root) skip('UI_MEASURE_TEST_ROOT is not set');
const env = { UI_MEASURE_RESOLVE_ROOT: root };
const resolved = await resolvePlaywright({ cwd: here, env });
if (resolved.error) skip(resolved.error);
let browser;
try {
  browser = await launchBrowser(resolved, env);
} catch (e) {
  skip(`no browser started (${String(e.message).split('\n')[0]})`);
}

// Starts the fixture's animations, waits for them to run, and calls onScreen
// in the private scope cli.mjs's inPage uses. The page's state is read just
// before and just after the call in the same synchronous block, so only
// onScreen can change it in between; the two frames after it give any end
// event the call caused a chance to fire. With catchError, a throw from onScreen
// is returned as `error`, so the state it left behind can still be read.
async function animate(page, fixture, selectors, settle, catchError = false) {
  await page.setViewportSize({ width: 900, height: 900 });
  await page.goto(pathToFileURL(join(FIXTURES, fixture)).href);
  const options = settle ? JSON.stringify({ settle: true }) : 'undefined';
  return page.evaluate(`(async () => {
    const frame = () => new Promise((done) => requestAnimationFrame(() => done()));
    document.documentElement.classList.add('go');
    await frame();
    await frame();
    const before = window.uiTestState ? window.uiTestState() : null;
    window.uiTestEnds = { transitionend: 0, animationend: 0 };
    let onScreen;
    let error = null;
    try {
      onScreen = ((globalThis) => { ${IN_PAGE_SOURCE}\n; return globalThis.uiMeasure.onScreen(${JSON.stringify(selectors)}, ${options}); })({ __proto__: null });
    } catch (e) {
      if (!${catchError}) throw e;
      error = String(e.message);
    }
    const firstTimeAtThrow = window.uiTestFirstTimeAtThrow ?? null;
    const after = window.uiTestState ? window.uiTestState() : null;
    const readySame = window.uiTestReadySame ? window.uiTestReadySame() : null;
    await frame();
    await frame();
    return { before, after, readySame, onScreen, error, firstTimeAtThrow, ends: window.uiTestEnds };
  })()`);
}

// Chromium's time conversion can drift a seek-and-restore by about 1e-14 ms,
// so times (index 1 and 3 of an entry) compare within a tolerance while the
// play state, pending flag, nulls and array lengths stay exact.
function assertSameState(after, before) {
  assert.strictEqual(after.length, before.length, 'the number of animations changed');
  after.forEach((a, i) => {
    const b = before[i];
    assert.strictEqual(a.length, b.length, `animation ${i} has a different shape`);
    a.forEach((v, j) => {
      if (typeof v === 'number' && typeof b[j] === 'number') {
        assert.ok(Math.abs(v - b[j]) < 1e-6, `animation ${i} field ${j}: ${v} vs ${b[j]}`);
      } else {
        assert.strictEqual(v, b[j], `animation ${i} field ${j}`);
      }
    });
  });
}

let failed = 0;
async function check(name, body) {
  try {
    await body();
    console.log(`PASS: ${name}`);
  } catch (e) {
    failed += 1;
    console.log(`FAIL: ${name} ${String(e.message).split('\n').join(' ')}`);
  }
}

const page = await browser.newPage();
try {
  await check('settle: onScreen leaves every animation as it found it', async () => {
    const out = await animate(page, 'settle-state.html', ['#cand'], true);
    assertSameState(out.after, out.before);
    assert.deepStrictEqual(out.before.map(s => s[0]),
      ['running', 'running', 'paused', 'finished', 'running', 'finished', 'running', 'running']);
    assert.ok(out.before.every(s => s[2] === false), 'an animation was pending before the call');
    assert.strictEqual(out.readySame, true);
    assert.deepStrictEqual(out.ends, { transitionend: 0, animationend: 0 });
    assert.deepStrictEqual(out.onScreen, [true]);
  });
  await check('settle: an unrelated animation is not settled and an ancestor is, consistently', async () => {
    const settled = await animate(page, 'settle-geometry.html', ['#cand-a', '#cand-u'], true);
    assert.deepStrictEqual(settled.onScreen, [true, false]);
    const plain = await animate(page, 'settle-geometry.html', ['#cand-a', '#cand-u'], false);
    assert.deepStrictEqual(plain.onScreen, [false, false]);
  });
  await check('settle: a reversed scroll-driven animation is left alone while the document animation settles', async () => {
    const out = await animate(page, 'settle-scroll-driven.html', ['#cand'], true);
    assert.strictEqual(out.before.length, 2, 'the fixture lost an animation');
    assertSameState(out.after, out.before);
    const sd = out.before.find(s => s[4] === 'sd');
    assert.deepStrictEqual(sd.slice(5), [true, -1]);
    assert.deepStrictEqual(out.onScreen, [true]);
  });
  await check('settle: a throw part way through settling restores the animations already moved', async () => {
    const out = await animate(page, 'settle-throw.html', ['#cand'], true, true);
    // The order seekToEnd walks them in, so outer is moved before inner throws.
    assert.deepStrictEqual(out.before.map(s => s[0]), ['outer', 'inner']);
    assert.match(out.error, /planted timing failure/);
    assert.strictEqual(out.firstTimeAtThrow, 60000);
    assertSameState(out.after, out.before);
  });
  await check('settle: a paused animation alone is not moved', async () => {
    const out = await animate(page, 'settle-paused.html', ['#cand'], true);
    assert.strictEqual(out.before.length, 1, 'the fixture lost its animation');
    assert.strictEqual(out.before[0][0], 'paused');
    assertSameState(out.after, out.before);
    assert.deepStrictEqual(out.onScreen, [false]);
  });
  await check('settle: without settling the candidate is off screen', async () => {
    const out = await animate(page, 'settle-scroll-driven.html', ['#cand'], false);
    assert.deepStrictEqual(out.onScreen, [false]);
  });
} finally {
  await browser.close().catch(() => {});
}
process.exit(failed ? 1 : 0);
