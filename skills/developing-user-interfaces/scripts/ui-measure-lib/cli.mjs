// The ui-measure command line: it parses the arguments, drives the browser
// through each width and writes the screenshots and findings. The checks
// themselves run inside the page, from in-page.js.
import { existsSync, mkdirSync, mkdtempSync, renameSync, rmdirSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { install } from './install.mjs';
import { launchBrowser, nodeTooOld, resolvePlaywright } from './resolve.mjs';

const HERE = dirname(fileURLToPath(import.meta.url));
const IN_PAGE = join(HERE, 'in-page.js');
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

// Each width gets a fresh page so the steps stage the state from the same
// starting point every time.
async function measureWidth(browser, opts, width, staging) {
  const page = await browser.newPage({ viewport: { width, height: VIEWPORT_HEIGHT } });
  const at = `at width ${width}`;
  try {
    await attempt(`navigation to ${opts.url} failed ${at}`, async () => {
      await page.goto(opts.url, { waitUntil: 'load', timeout: NAVIGATION_TIMEOUT_MS });
      await page.evaluate(() => document.fonts.ready.then(() => undefined));
    });
    for (const step of opts.steps) await attempt(`step ${step.text} failed ${at}`, () => runStep(page, step));
    const { checks } = await attempt(`measuring failed ${at}`, async () => {
      await page.addScriptTag({ path: IN_PAGE });
      return page.evaluate((scope) => globalThis.uiMeasure.measure({ scope }), opts.scope);
    });
    // After measure(): the contrast check scrolls the page and restores it.
    await attempt(`the screenshot failed ${at}`,
      () => page.screenshot({ path: join(staging, `${opts.state}-${width}.png`), fullPage: true }));
    return checks;
  } finally {
    await page.close().catch(() => {});
  }
}

function merge(perWidth) {
  const checks = {};
  for (const name of CHECKS) {
    const entries = perWidth.map(({ width, checks: c }) => ({
      width,
      entry: c[name] ?? { status: 'not-measured', reason: 'the page code returned no result', findings: [] },
    }));
    const unmeasured = entries.filter(({ entry }) => entry.status !== 'measured');
    checks[name] = {
      status: unmeasured.length ? 'not-measured' : 'measured',
      reason: unmeasured.map(({ width, entry }) => `width ${width}: ${entry.reason}`).join('; '),
      findings: entries.flatMap(({ width, entry }) => entry.findings.map((f) => ({ ...f, width }))),
    };
  }
  return checks;
}

function summarize(checks, widths) {
  const lines = [];
  for (const name of CHECKS) {
    for (const width of widths) {
      const here = checks[name].findings.filter((f) => f.width === width);
      const count = (severity) => here.filter((f) => f.severity === severity).length;
      lines.push(`${name} width=${width} fail=${count('fail')} needs-review=${count('needs-review')}`);
    }
  }
  return lines;
}

// Everything is written to a staging directory first and moved into place
// only after every width succeeds, so a failed run leaves no partial state.
async function measureAll(browser, opts, names) {
  let out;
  let created = false;
  try {
    if (opts.out) {
      out = resolve(opts.out);
      created = mkdirSync(out, { recursive: true }) !== undefined;
    } else {
      out = mkdtempSync(join(tmpdir(), 'ui-measure-'));
      created = true;
    }
  } catch (err) {
    throw new RunError(`cannot create the output directory ${opts.out}: ${err.message}`);
  }
  const staging = join(out, `.staging-${opts.state}-${process.pid}`);
  let done = false;
  try {
    mkdirSync(staging);
    const perWidth = [];
    for (const width of opts.widths) perWidth.push({ width, checks: await measureWidth(browser, opts, width, staging) });
    const checks = merge(perWidth);
    const json = `findings-${opts.state}.json`;
    writeFileSync(join(staging, json), `${JSON.stringify({ url: opts.url, state: opts.state, widths: opts.widths, checks }, null, 2)}\n`);
    const taken = names.map((n) => join(out, n)).filter((f) => existsSync(f));
    if (taken.length) throw new RunError(`${taken.join(', ')} appeared while measuring; nothing was written`);
    for (const name of names) renameSync(join(staging, name), join(out, name));
    done = true;
    for (const line of summarize(checks, opts.widths)) console.log(line);
    console.log(`out=${out}`);
    return CHECKS.some((name) => checks[name].findings.some((f) => f.severity === 'fail')) ? 1 : 0;
  } finally {
    rmSync(staging, { recursive: true, force: true });
    if (!done && created) {
      try { rmdirSync(out); } catch { /* not empty: something else lives there */ }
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
