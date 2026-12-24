// The ui-measure command line: it parses the arguments, drives the browser
// through each width and writes the screenshots and findings. The checks
// themselves run inside the page, from in-page.js.
import {
  constants, copyFileSync, existsSync, linkSync, mkdirSync, mkdtempSync, readFileSync, rmdirSync,
  rmSync, unlinkSync, writeFileSync,
} from 'node:fs';
import { tmpdir } from 'node:os';
import { basename, dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { install } from './install.mjs';
import { launchBrowser, nodeTooOld, resolvePlaywright } from './resolve.mjs';
import { documentParams, resolveTargetPath } from './target-path.mjs';

const HERE = dirname(fileURLToPath(import.meta.url));
const IN_PAGE_SOURCE = readFileSync(join(HERE, 'in-page.js'), 'utf8');
const ENTRY = resolve(HERE, '..', 'ui-measure');
const CHECKS = ['alignment', 'truncation', 'clipping', 'page-overflow', 'contrast', 'leaked-values'];
const DEFAULT_WIDTHS = [390, 900, 1440];
const VIEWPORT_HEIGHT = 900;
const NAVIGATION_TIMEOUT_MS = 10000;
const STEP_TIMEOUT_MS = 5000;
const VALUE_FLAGS = new Set(['--widths', '--state', '--out', '--step', '--scope', '--project']);
const USAGE = `usage: ui-measure <url> [--widths 390,900,1440] [--state <name>] [--out <dir>] [--step <action>]... [--scope <selector>] [--project <dir>]
       ui-measure --install
  <action>: hover:<selector> | click:<selector> | focus:<selector> | wait:<ms> | key:<key>`;

class UsageError extends Error {}
// A failure after the browser starts that is the page's or the caller's, not
// the script's: navigation, a step, measuring or writing. It maps to exit 2.
class RunError extends Error {}

function parseWidths(text) {
  if (!/^\d+(,\d+)*$/.test(text)) throw new UsageError(`--widths ${text} is not a comma-separated list of pixel widths`);
  const widths = text.split(',').map(Number);
  if (widths.includes(0)) throw new UsageError(`--widths ${text} contains a zero width`);
  if (new Set(widths).size !== widths.length) throw new UsageError(`--widths ${text} names a width twice`);
  return widths;
}

function parseStep(text) {
  const m = /^(hover|click|focus|wait|key):(.+)$/s.exec(text);
  if (!m || (m[1] === 'wait' && !/^\d+$/.test(m[2]))) {
    throw new UsageError(`--step ${text} is not hover:<selector>, click:<selector>, focus:<selector>, wait:<ms> or key:<key>`);
  }
  // Every step is bounded like the selector steps, so a mistyped wait cannot
  // hold the run for minutes.
  if (m[1] === 'wait' && Number(m[2]) > STEP_TIMEOUT_MS) {
    throw new UsageError(`--step ${text} waits longer than the ${STEP_TIMEOUT_MS} ms step limit`);
  }
  return { kind: m[1], arg: m[1] === 'wait' ? Number(m[2]) : m[2], text };
}

function parseArgs(argv) {
  if (argv.includes('--install')) {
    if (argv.length !== 1) throw new UsageError('--install takes no other arguments');
    return { install: true };
  }
  const opts = { url: null, widths: DEFAULT_WIDTHS, state: 'default', out: null, steps: [], scope: null, project: null };
  for (let i = 0; i < argv.length; i += 1) {
    const arg = argv[i];
    if (arg.startsWith('-') && !arg.startsWith('--')) throw new UsageError(`unknown option ${arg}`);
    if (!arg.startsWith('--')) {
      if (opts.url) throw new UsageError(`one URL per run; got ${opts.url} and ${arg}`);
      opts.url = arg;
      continue;
    }
    if (!VALUE_FLAGS.has(arg)) throw new UsageError(`unknown option ${arg}`);
    const value = argv[i + 1];
    if (value === undefined || value.startsWith('--')) throw new UsageError(`${arg} needs a value`);
    i += 1;
    if (arg === '--widths') opts.widths = parseWidths(value);
    else if (arg === '--state') {
      if (!/^[A-Za-z0-9-]+$/.test(value)) throw new UsageError(`--state ${value} may hold only letters, digits and hyphens`);
      opts.state = value;
    } else if (arg === '--step') opts.steps.push(parseStep(value));
    else opts[arg.slice(2)] = value;
  }
  if (!opts.url) throw new UsageError('a URL to measure is required');
  return opts;
}

function notMeasured(reason) {
  console.log(`NOT measured: ${reason}`);
  console.log(`run: ${ENTRY} --install (only after your human partner agrees)`);
  return 3;
}

// Playwright errors carry a call log after the first line; the first line
// names the cause.
async function attempt(label, fn) {
  try {
    return await fn();
  } catch (err) {
    throw new RunError(`${label}: ${String(err && err.message).split('\n')[0]}`);
  }
}

function runStep(page, { kind, arg }) {
  const options = { timeout: STEP_TIMEOUT_MS };
  if (kind === 'hover') return page.hover(arg, options);
  if (kind === 'click') return page.click(arg, options);
  if (kind === 'focus') return page.focus(arg, options);
  if (kind === 'wait') return page.waitForTimeout(arg);
  return page.keyboard.press(arg);
}

// Runs one entry of the page code in a scope of its own: the script publishes
// uiMeasure on the wrapper's globalThis parameter, not on the page's global,
// so a page setter on window.uiMeasure cannot intercept it. The parameter has
// a null prototype, set by the literal's __proto__ syntax rather than by a
// page-replaceable Object.create, so an accessor the page puts on
// Object.prototype.uiMeasure is not inherited by the write or the read.
// page.evaluate is also not subject to a policy that blocks inline scripts, as
// addScriptTag is. Each argument goes into the expression as JSON, so the
// entry gets plain data and a one-argument call reads as it always has.
function inPage(page, entry, ...args) {
  return page.evaluate(
    `((globalThis) => { ${IN_PAGE_SOURCE}\n; return globalThis.uiMeasure.${entry}(${args.map((a) => JSON.stringify(a)).join(', ')}); })({ __proto__: null })`);
}

/**
 * Returns the measuring error for the first of the six checks that the page
 * code did not return as measured at a width, or null when all six are.
 */
export function validateChecks(checks, width) {
  const missing = CHECKS.find((name) => checks?.[name]?.status !== 'measured');
  return missing ? `measuring failed at width ${width}: the page code returned no result for ${missing}` : null;
}

// A wholly off-screen element with a focusable target may be a skip link or a
// closed drawer that focusing the target brings on screen. The probe forces
// the pseudo-classes real focus would set on the target, through CDP so no
// focus handler runs, and drops each finding whose element comes on screen.
// Chromium applies focus-within to the target's ancestors from the forced
// focus, so a rule such as nav:focus-within .skip outside the element takes
// effect too (the #fw-skip and #outer-skip tests fail if that stops). The
// forced state starts the element's transitions and animations, so onScreen
// reads it with its animations settled at their end: a skip link sliding in
// would otherwise look off screen on its first frame. Settling replaces a
// stylesheet that turned transitions off, which lost to !important rules and
// shadow styles and left keyframes running. A target inside open shadow
// roots comes as a path of selectors (see target-path.mjs). focusTarget is not
// part of the findings JSON.
async function probeFocus(page, findings, width) {
  if (!findings.some((f) => f.values.focusTarget)) return;
  await attempt(`focus probe failed at width ${width}`, async () => {
    const cdp = await page.context().newCDPSession(page);
    try {
      await cdp.send('DOM.enable');
      await cdp.send('CSS.enable');
      // The whole pierced tree costs more the larger the page is, and only a
      // target path needs it, to step into each shadow root.
      const targets = findings.map((f) => f.values.focusTarget).filter(Boolean);
      const { root } = await cdp.send('DOM.getDocument', documentParams(targets));
      const kept = [];
      for (const f of findings) {
        const target = f.values.focusTarget;
        if (target) {
          const nodeId = await resolveTargetPath((method, params) => cdp.send(method, params), root, target);
          await cdp.send('CSS.forcePseudoState', { nodeId, forcedPseudoClasses: ['focus', 'focus-visible', 'focus-within'] });
          const [shown] = await inPage(page, 'onScreen', [f.selectors[0]], { settle: true });
          await cdp.send('CSS.forcePseudoState', { nodeId, forcedPseudoClasses: [] });
          if (shown === null) throw new Error(`${f.selectors[0]} matches no element`);
          if (shown) continue;
        }
        delete f.values.focusTarget;
        kept.push(f);
      }
      findings.splice(0, findings.length, ...kept);
    } finally {
      await cdp.detach().catch(() => {});
    }
  });
}

// Each width gets a fresh page so the steps stage the state from the same
// starting point every time.
async function measureWidth(browser, opts, width, staging) {
  const page = await browser.newPage({ viewport: { width, height: VIEWPORT_HEIGHT } });
  const at = `at width ${width}`;
  try {
    await attempt(`navigation to ${opts.url} failed ${at}`, async () => {
      // goto resolves for an HTTP error page too; measuring that would report
      // on the wrong page. A file:// URL has no response and passes.
      const response = await page.goto(opts.url, { waitUntil: 'load', timeout: NAVIGATION_TIMEOUT_MS });
      if (response && response.status() >= 400) throw new Error(`HTTP ${response.status()} ${response.statusText()}`.trim());
      await page.evaluate(() => document.fonts.ready.then(() => undefined));
    });
    for (const step of opts.steps) await attempt(`step ${step.text} failed ${at}`, () => runStep(page, step));
    // A scope that matches nothing filters every element out and would read
    // as a clean page. Checked after the steps, which may create it.
    if (opts.scope) {
      const found = await attempt(`--scope ${opts.scope} is not usable ${at}`,
        () => page.evaluate((scope) => document.querySelector(scope) !== null, opts.scope));
      if (!found) throw new RunError(`--scope ${opts.scope} matches no element ${at}; nothing was written`);
    }
    const checks = await attempt(`measuring failed ${at}`,
      async () => (await inPage(page, 'measure', { scope: opts.scope })).checks);
    const problem = validateChecks(checks, width);
    if (problem) throw new RunError(problem);
    // After measure(): the contrast check scrolls the page and restores it.
    await attempt(`the screenshot failed ${at}`,
      () => page.screenshot({ path: join(staging, `${opts.state}-${width}.png`), fullPage: true }));
    // After the screenshot, so a forced focus style never reaches it.
    await probeFocus(page, checks.clipping.findings, width);
    return checks;
  } finally {
    await page.close().catch(() => {});
  }
}

// validateChecks has passed every width, so each check is measured.
function merge(perWidth) {
  const checks = {};
  for (const name of CHECKS) {
    checks[name] = {
      status: 'measured',
      reason: '',
      findings: perWidth.flatMap(({ width, checks: c }) => c[name].findings.map((f) => ({ ...f, width }))),
    };
  }
  return checks;
}

// Publishes without replacing anything: a hard link fails if the target
// exists, and so does an exclusive copy on a filesystem without hard links.
// If any name fails, the names this run already published are removed again.
function publish(staging, out, names) {
  const published = [];
  try {
    for (const name of names) {
      const from = join(staging, name);
      const to = join(out, name);
      try {
        linkSync(from, to);
      } catch (err) {
        if (err.code === 'EEXIST') throw err;
        copyFileSync(from, to, constants.COPYFILE_EXCL);
      }
      published.push(to);
    }
  } catch (err) {
    for (const file of published) rmSync(file, { force: true });
    throw new RunError(`publishing into ${out} failed, so nothing was written: ${err.message}`);
  }
}

function summarize(perWidth) {
  const lines = [];
  for (const name of CHECKS) {
    for (const { width, checks: c } of perWidth) {
      const count = (severity) => c[name].findings.filter((f) => f.severity === severity).length;
      lines.push(`${name} width=${width} fail=${count('fail')} needs-review=${count('needs-review')}`);
    }
  }
  return lines;
}

// Creates path holding content, failing with EEXIST when path exists. The
// content is written to a temporary file that is then hard-linked into place,
// so a reader never sees the file empty; a filesystem without hard links
// falls back to an exclusive create, whose file is briefly empty.
function createHolding(path, content) {
  const temporary = `${path}.${process.pid}.tmp`;
  try {
    writeFileSync(temporary, content);
    try {
      linkSync(temporary, path);
    } catch (err) {
      if (err.code === 'EEXIST') throw err;
      writeFileSync(path, content, { flag: 'wx' });
    }
  } finally {
    try { unlinkSync(temporary); } catch { /* never written */ }
  }
}

function processExists(pid) {
  try {
    process.kill(pid, 0);
    return true;
  } catch (err) {
    // Only ESRCH proves the process is gone; EPERM and anything unexpected
    // read as alive, which keeps the lock.
    return err.code !== 'ESRCH';
  }
}

/**
 * Reserves a state by creating its lock, `<out>/.lock-<state>`, holding pid.
 * A lock that names a process which no longer exists is taken over, but only
 * while holding `<lock>.break` and only when the lock still names that
 * process, so a lock another run has just taken is never removed.
 *
 * @param {string} lock The lock's path.
 * @param {{pid: number, alive?: (pid: number) => boolean, onBroken?: () => void}} options
 *   `alive` reports whether a process exists; `onBroken` runs between removing
 *   a dead run's lock and creating this run's (for tests).
 * @throws {RunError} When the state is not reserved.
 */
export function reserveState(lock, { pid, alive = processExists, onBroken } = {}) {
  const out = dirname(lock);
  const state = basename(lock).slice('.lock-'.length);
  const breaker = `${lock}.break`;
  const content = `${pid}\n`;
  const busy = () => new RunError(`state ${state} is being measured by another run in ${out}; `
    + `if none is, remove ${lock}${existsSync(breaker) ? ` and ${breaker}` : ''}`);
  const cannot = (err) => new RunError(`cannot reserve state ${state} in ${out}: ${err.message}`);
  const read = () => {
    try { return readFileSync(lock, 'utf8'); } catch { return null; }
  };
  try {
    createHolding(lock, content);
    return;
  } catch (err) {
    if (err.code !== 'EEXIST') throw cannot(err);
  }
  const seen = read();
  const old = seen !== null && /^[1-9][0-9]*\n?$/.test(seen) ? Number(seen) : null;
  if (old === null || !Number.isSafeInteger(old) || alive(old)) throw busy();
  try {
    createHolding(breaker, content);
  } catch (err) {
    if (err.code === 'EEXIST') throw busy();
    throw cannot(err);
  }
  // The error is built after the break lock is released, so it names that
  // file only when another breaker, or one that was killed, holds it.
  let failure;
  try {
    // Asking again closes the window in which the pid was reused by a new run.
    if (read() !== seen || alive(old)) {
      failure = 'busy';
    } else {
      unlinkSync(lock);
      onBroken?.();
      try {
        createHolding(lock, content);
      } catch (err) {
        // A run that reached the first create since the removal holds the
        // state now, and its lock is left alone.
        failure = err.code === 'EEXIST' ? 'busy' : err;
      }
    }
  } catch (err) {
    failure = err;
  } finally {
    try { unlinkSync(breaker); } catch { /* already gone */ }
  }
  if (failure === 'busy') throw busy();
  if (failure) throw cannot(failure);
}

// Everything is written to a staging directory first and moved into place
// only after every width succeeds, so a failed run leaves no partial state.
// A reservation file held from before measuring through publication keeps two
// runs of the same state in one directory from mixing or replacing files.
async function measureAll(browser, opts, names) {
  let out;
  // The topmost directory this run created; cleanup on failure stops there.
  let created = null;
  try {
    if (opts.out) {
      out = resolve(opts.out);
      created = mkdirSync(out, { recursive: true }) ?? null;
    } else {
      out = mkdtempSync(join(tmpdir(), 'ui-measure-'));
      created = out;
    }
  } catch (err) {
    throw new RunError(`cannot create the output directory ${opts.out}: ${err.message}`);
  }
  const lock = join(out, `.lock-${opts.state}`);
  const staging = join(out, `.staging-${opts.state}-${process.pid}`);
  let locked = false;
  let done = false;
  try {
    reserveState(lock, { pid: process.pid });
    locked = true;
    // A run that finished between the first check and the reservation has
    // published by now.
    const taken = names.map((n) => join(out, n)).filter((f) => existsSync(f));
    if (taken.length) throw new RunError(`${taken.join(', ')} already exists; choose another --state or --out`);
    mkdirSync(staging);
    const perWidth = [];
    for (const width of opts.widths) perWidth.push({ width, checks: await measureWidth(browser, opts, width, staging) });
    const checks = merge(perWidth);
    const json = `findings-${opts.state}.json`;
    writeFileSync(join(staging, json), `${JSON.stringify({ url: opts.url, state: opts.state, widths: opts.widths, checks }, null, 2)}\n`);
    publish(staging, out, names);
    done = true;
    for (const line of summarize(perWidth)) console.log(line);
    console.log(`out=${out}`);
    return CHECKS.some((name) => checks[name].findings.some((f) => f.severity === 'fail')) ? 1 : 0;
  } finally {
    rmSync(staging, { recursive: true, force: true });
    if (locked) {
      try { unlinkSync(lock); } catch { /* already gone */ }
    }
    if (!done && created) {
      // Remove from out upward while empty, never above what this run created.
      for (let dir = out; ; dir = dirname(dir)) {
        try { rmdirSync(dir); } catch { break; /* not empty: something else lives there */ }
        if (dir === created) break;
      }
    }
  }
}

/** Runs ui-measure with the given arguments and resolves to its exit code. */
export async function main(argv) {
  let opts;
  try {
    opts = parseArgs(argv);
  } catch (err) {
    if (!(err instanceof UsageError)) throw err;
    console.error(`ui-measure: ${err.message}\n${USAGE}`);
    return 2;
  }
  if (opts.install) return install({ env: process.env });
  if (nodeTooOld(process.versions.node)) return notMeasured(`Node ${process.versions.node} is older than 20`);

  // The state's files are checked before anything starts, so a run never
  // overwrites an earlier one.
  const names = [...opts.widths.map((w) => `${opts.state}-${w}.png`), `findings-${opts.state}.json`];
  if (opts.out) {
    const taken = names.map((n) => join(resolve(opts.out), n)).filter((f) => existsSync(f));
    if (taken.length) {
      console.error(`ui-measure: ${taken.join(', ')} already exists; choose another --state or --out`);
      return 2;
    }
  }

  const resolved = await resolvePlaywright({ project: opts.project, cwd: process.cwd(), env: process.env });
  if (resolved.error) return notMeasured(resolved.error);
  let browser;
  try {
    browser = await launchBrowser(resolved, process.env);
  } catch (err) {
    return notMeasured(err.message);
  }
  try {
    return await measureAll(browser, opts, names);
  } catch (err) {
    if (!(err instanceof RunError)) throw err;
    console.error(`ui-measure: ${err.message}`);
    return 2;
  } finally {
    await browser.close().catch(() => {});
  }
}
