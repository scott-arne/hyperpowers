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

// Every package name present under dir/node_modules, in search order.
function packagesIn(dir) {
  return PACKAGES.filter((name) => existsSync(join(dir, 'node_modules', name)));
}

// The git root is the stop point so a package in an unrelated parent
// directory is never picked up by accident.
function walkUp(cwd) {
  let dir = resolve(cwd);
  for (;;) {
    if (packagesIn(dir).length) return dir;
    if (existsSync(join(dir, '.git')) || dirname(dir) === dir) return null;
    dir = dirname(dir);
  }
}

// A directory can exist without being loadable (an interrupted install), so
// each candidate is loaded here and a failure is recorded, not thrown.
function tryLoad(dir, source, browsersPath, problems) {
  for (const name of packagesIn(dir)) {
    try {
      const { chromium } = createRequire(join(dir, 'noop.js'))(name);
      if (!chromium) throw new Error('the package exports no chromium');
      return { chromium, source, browsersPath, dir, name };
    } catch (err) {
      problems.push(`${join(dir, 'node_modules', name)} is unusable (${String(err.message).split('\n')[0]})`);
    }
  }
  return null;
}

/**
 * Locates Playwright: the project, then the cache. `UI_MEASURE_RESOLVE_ROOT`
 * replaces both with one directory so tests can force a result.
 */
export async function resolvePlaywright({ project, cwd, env }) {
  const problems = [];
  const root = env.UI_MEASURE_RESOLVE_ROOT;
  if (root) {
    const hit = tryLoad(root, 'root', join(root, 'browsers'), problems);
    if (hit) return hit;
    return { error: problems.length ? problems.join('; ') : `no playwright-core or playwright in ${join(root, 'node_modules')}` };
  }
  const cache = cacheDir(env);
  const cacheBrowsers = join(cache, 'browsers');
  const projectDir = project ? resolve(cwd, project) : walkUp(cwd);
  // The places that held no package; one that held an unusable package is not
  // among them, since "not found" there would be false.
  const missing = [];
  if (!projectDir) missing.push(`${resolve(cwd)} and its parents up to the git root`);
  else if (!packagesIn(projectDir).length) missing.push(projectDir);
  if (!packagesIn(cache).length) missing.push(join(cache, 'node_modules'));
  if (projectDir) {
    const hit = tryLoad(projectDir, 'project', cacheBrowsers, problems);
    if (hit) return hit;
  }
  const hit = tryLoad(cache, 'cache', cacheBrowsers, problems);
  if (hit) return hit;
  // An unusable package is the cause, so it leads; a leading "not found" would
  // hide it behind a message that reads as a missing install.
  if (problems.length) {
    const tail = missing.length ? [`playwright-core not found in ${missing.join(' or in ')}`] : [];
    return { error: [...problems, ...tail].join('; ') };
  }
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

// The cache's browsers are installed by the cache's pinned playwright-core, and
// a package finds browsers by its own revision, so a project hit loads that
// pinned package here instead of reusing the project's.
function loadCachePackage(resolved, env) {
  if (resolved.source !== 'project') return loadWithBrowsersPath(resolved);
  const dir = cacheDir(env);
  if (!existsSync(join(dir, 'node_modules', 'playwright-core'))) {
    throw new Error(`the cache has no loadable playwright-core in ${join(dir, 'node_modules')}`);
  }
  return loadWithBrowsersPath({ dir, name: 'playwright-core', browsersPath: resolved.browsersPath });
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
      () => loadCachePackage(resolved, env).launch({ headless: true }),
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
