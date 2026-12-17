// Finds Playwright for ui-measure and launches a browser. Nothing here
// downloads a package: only install.mjs does, and only after a human agrees.
import { createRequire } from 'node:module';
import { existsSync } from 'node:fs';
import { homedir } from 'node:os';
import { dirname, join, resolve } from 'node:path';

const PACKAGES = ['playwright-core', 'playwright'];

/** True when the Node version is below the playwright-core floor of 20.0.0. */
export function nodeTooOld(version) {
  return Number.parseInt(String(version).replace(/^v/, ''), 10) < 20;
}

/** The ui-measure cache directory: `UI_MEASURE_CACHE` or the home default. */
export function cacheDir(env) {
  return env.UI_MEASURE_CACHE || join(homedir(), '.cache', 'hyperpowers', 'ui-measure');
}

function packageIn(dir) {
  return PACKAGES.find((name) => existsSync(join(dir, 'node_modules', name))) ?? null;
}

// The git root is the stop point so a package in an unrelated parent
// directory is never picked up by accident.
function walkUp(cwd) {
  let dir = resolve(cwd);
  for (;;) {
    const name = packageIn(dir);
    if (name) return { dir, name };
    if (existsSync(join(dir, '.git')) || dirname(dir) === dir) return null;
    dir = dirname(dir);
  }
}

function load(dir, name) {
  return createRequire(join(dir, 'noop.js'))(name);
}

function found(dir, name, source, browsersPath) {
  const { chromium } = load(dir, name);
  return { chromium, source, browsersPath, dir, name };
}

/**
 * Locates Playwright: the project, then the cache. `UI_MEASURE_RESOLVE_ROOT`
 * replaces both with one directory so tests can force a result.
 */
export async function resolvePlaywright({ project, cwd, env }) {
  const root = env.UI_MEASURE_RESOLVE_ROOT;
  if (root) {
    const name = packageIn(root);
    if (!name) return { error: `no playwright-core or playwright in ${join(root, 'node_modules')}` };
    return found(root, name, 'root', join(root, 'browsers'));
  }
  const hit = project
    ? (() => { const dir = resolve(cwd, project); const name = packageIn(dir); return name && { dir, name }; })()
    : walkUp(cwd);
  if (hit) return found(hit.dir, hit.name, 'project', null);
  const cache = cacheDir(env);
  const name = packageIn(cache);
  if (name) return found(cache, name, 'cache', join(cache, 'browsers'));
  const where = project ? resolve(cwd, project) : `${resolve(cwd)} and its parents up to the git root`;
  return { error: `playwright-core not found in ${where} or in ${join(cache, 'node_modules')}` };
}

// Playwright reads PLAYWRIGHT_BROWSERS_PATH once, when the package loads, so
// pointing it at the cache needs a fresh load of the package.
function loadWithBrowsersPath(resolved) {
  const require = createRequire(join(resolved.dir, 'noop.js'));
  const root = dirname(require.resolve(`${resolved.name}/package.json`));
  const saved = process.env.PLAYWRIGHT_BROWSERS_PATH;
  const cached = new Map();
  for (const key of Object.keys(require.cache)) {
    if (key.startsWith(root)) { cached.set(key, require.cache[key]); delete require.cache[key]; }
  }
  process.env.PLAYWRIGHT_BROWSERS_PATH = resolved.browsersPath;
  try {
    return require(resolved.name).chromium;
  } finally {
    if (saved === undefined) delete process.env.PLAYWRIGHT_BROWSERS_PATH;
    else process.env.PLAYWRIGHT_BROWSERS_PATH = saved;
    for (const key of Object.keys(require.cache)) {
      if (key.startsWith(root)) delete require.cache[key];
    }
    for (const [key, mod] of cached) require.cache[key] = mod;
  }
}

/**
 * Launches a headless browser: the package's own browsers, then the cache's
 * `browsers/`, then an installed Google Chrome. Rejects naming each attempt.
 */
export async function launchBrowser(resolved, env) {
  const failures = [];
  const attempts = [
    ['the package\'s own browsers', () => resolved.chromium.launch({ headless: true })],
  ];
  if (resolved.browsersPath) {
    attempts.push([
      `browsers in ${resolved.browsersPath}`,
      () => loadWithBrowsersPath(resolved).launch({ headless: true }),
    ]);
  }
  attempts.push(['the installed Google Chrome (channel chrome)',
    () => resolved.chromium.launch({ headless: true, channel: 'chrome' })]);
  for (const [label, attempt] of attempts) {
    try {
      return await attempt();
    } catch (err) {
      failures.push(`${label}: ${String(err.message).split('\n')[0]}`);
    }
  }
  throw new Error(`no browser could be launched. Tried ${failures.join('; ')}`);
}
