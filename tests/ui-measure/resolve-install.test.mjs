// Tests for ui-measure's Playwright resolution and one-time install.
// The npm and cli.js used by the install tests are stubs: nothing downloads.
// The tests that resolve a real playwright-core take it from
// UI_MEASURE_TEST_ROOT, else from the cache `ui-measure --install` writes, and
// print SKIP when neither has one. The launch test also prints SKIP when no
// browser starts (in a sandbox, for one).
import { mkdtempSync, mkdirSync, writeFileSync, readFileSync, symlinkSync, chmodSync, existsSync, rmSync, realpathSync } from 'node:fs';
import { tmpdir, homedir } from 'node:os';
import { execFileSync } from 'node:child_process';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import { isDeepStrictEqual } from 'node:util';

const here = dirname(fileURLToPath(import.meta.url));
const lib = join(here, '..', '..', 'skills', 'developing-user-interfaces', 'scripts', 'ui-measure-lib');

const { nodeTooOld, resolvePlaywright, launchBrowser, cacheDir } = await import(join(lib, 'resolve.mjs'));
const { install, PLAYWRIGHT_CORE_VERSION } = await import(join(lib, 'install.mjs'));

const temps = [];
const tmp = () => { const d = realpathSync(mkdtempSync(join(tmpdir(), 'uim-t3-'))); temps.push(d); return d; };
let failed = 0;
const report = (name, ok, detail = '') => {
  console.log(`${ok ? 'PASS' : 'FAIL'}: ${name}${ok ? '' : ` ${detail}`}`);
  if (!ok) failed += 1;
};

const DEV = [process.env.UI_MEASURE_TEST_ROOT, cacheDir(process.env)]
  .find((root) => root && existsSync(join(root, 'node_modules', 'playwright-core')));
const DEV_PKG = DEV && join(DEV, 'node_modules', 'playwright-core');
const NO_PACKAGE = 'no playwright-core in UI_MEASURE_TEST_ROOT or the ui-measure --install cache';
const link = (nodeModules) => { mkdirSync(nodeModules, { recursive: true }); symlinkSync(DEV_PKG, join(nodeModules, 'playwright-core')); };
// Runs a test that links the real playwright-core, or prints SKIP without it.
async function withPackage(name, body) {
  if (!DEV) console.log(`SKIP: ${name}: ${NO_PACKAGE}`);
  else await body(name);
}

report('nodeTooOld 18.19.0', nodeTooOld('18.19.0') === true);
report('nodeTooOld 20.0.0', nodeTooOld('20.0.0') === false);
report('nodeTooOld 26.15.0', nodeTooOld('26.15.0') === false);

{
  const empty = tmp();
  const r = await resolvePlaywright({ cwd: empty, env: { UI_MEASURE_RESOLVE_ROOT: empty } });
  report('empty resolve root gives an error', typeof r.error === 'string' && r.error.includes(empty), JSON.stringify(r));
}

{
  const project = tmp();
  const pkg = join(project, 'node_modules', 'playwright-core');
  mkdirSync(pkg, { recursive: true });
  writeFileSync(join(pkg, 'package.json'), '{"name":"playwright-core","main":"index.js"}');
  writeFileSync(join(pkg, 'index.js'), "throw new Error('broken install');");
  const r = await resolvePlaywright({ cwd: project, project, env: { UI_MEASURE_CACHE: tmp() } });
  const lead = `${pkg} is unusable`;
  report('resolve leads with the unusable project package',
    typeof r.error === 'string' && r.error.startsWith(lead) && r.error.indexOf('playwright-core not found in') > lead.length, JSON.stringify(r));
}

// A package that is present and throws on load, as an interrupted install does.
function brokenPackage(dir) {
  const pkg = join(dir, 'node_modules', 'playwright-core');
  mkdirSync(pkg, { recursive: true });
  writeFileSync(join(pkg, 'package.json'), '{"name":"playwright-core","main":"index.js"}');
  writeFileSync(join(pkg, 'index.js'), "throw new Error('broken install');");
  return pkg;
}
const gitDir = () => { const d = tmp(); mkdirSync(join(d, '.git')); return d; };

{
  const cwd = gitDir();
  const cache = tmp();
  const cachePkg = brokenPackage(cache);
  const r = await resolvePlaywright({ cwd, env: { UI_MEASURE_CACHE: cache } });
  report('resolve names the searched project directories when only the cache package is unusable',
    typeof r.error === 'string' && r.error.startsWith(`${cachePkg} is unusable`)
    && r.error.includes(`playwright-core not found in ${cwd} and its parents up to the git root`)
    && !r.error.includes(`not found in ${join(cache, 'node_modules')}`), JSON.stringify(r));
}

{
  const cwd = gitDir();
  const project = join(cwd, 'app');
  const cache = tmp();
  const cachePkg = brokenPackage(cache);
  const r = await resolvePlaywright({ cwd, project: 'app', env: { UI_MEASURE_CACHE: cache } });
  report('resolve names the explicit project when only the cache package is unusable',
    typeof r.error === 'string' && r.error.startsWith(`${cachePkg} is unusable`)
    && r.error.endsWith(`; playwright-core not found in ${project}`), JSON.stringify(r));
}

{
  const cwd = gitDir();
  const cache = tmp();
  const projectPkg = brokenPackage(cwd);
  const cachePkg = brokenPackage(cache);
  const r = await resolvePlaywright({ cwd, env: { UI_MEASURE_CACHE: cache } });
  report('resolve with both packages unusable names both and says not found about neither',
    typeof r.error === 'string' && r.error.includes(`${projectPkg} is unusable`)
    && r.error.includes(`${cachePkg} is unusable`) && !r.error.includes('not found'), JSON.stringify(r));
}

await withPackage('project found by walking up', async (name) => {
  const repo = tmp();
  mkdirSync(join(repo, '.git'));
  link(join(repo, 'node_modules'));
  const deep = join(repo, 'a', 'b');
  mkdirSync(deep, { recursive: true });
  const pcache = tmp();
  const r = await resolvePlaywright({ cwd: deep, env: { UI_MEASURE_CACHE: pcache } });
  report(name, r.source === 'project' && r.browsersPath === join(pcache, 'browsers') && !!r.chromium, JSON.stringify(r));
});

// Without a real package the walk would find nothing anyway, so the result
// would say nothing about where it stopped.
await withPackage('walk stops at the git root', async (name) => {
  const outer = tmp();
  link(join(outer, 'node_modules'));
  const repo = join(outer, 'repo');
  mkdirSync(join(repo, '.git'), { recursive: true });
  const r = await resolvePlaywright({ cwd: repo, env: { UI_MEASURE_CACHE: tmp() } });
  report(name, typeof r.error === 'string', JSON.stringify(r));
});

await withPackage('cache hit', async (name) => {
  const cache = tmp();
  link(join(cache, 'node_modules'));
  const bare = tmp();
  mkdirSync(join(bare, '.git'));
  const r = await resolvePlaywright({ cwd: bare, env: { UI_MEASURE_CACHE: cache } });
  report(name, r.source === 'cache' && r.browsersPath === join(cache, 'browsers'), JSON.stringify(r));
});

// The stub npm records its arguments and cwd, then fakes the package files.
function stubEnv(npmBody) {
  const stubs = tmp();
  const npm = join(stubs, 'npm');
  writeFileSync(npm, `#!/bin/sh\n${npmBody}\n`);
  chmodSync(npm, 0o755);
  return { dir: stubs, env: { ...process.env, PATH: `${stubs}:${process.env.PATH}` } };
}
async function capture(fn) {
  const lines = [];
  const log = console.log; const err = console.error;
  console.log = (...a) => lines.push(a.join(' ')); console.error = (...a) => lines.push(a.join(' '));
  try { return { code: await fn(), out: lines.join('\n') }; } finally { console.log = log; console.error = err; }
}

{
  const cache = tmp();
  const { dir, env } = stubEnv(`
if [ "$1" = "--version" ]; then echo 10.0.0; exit 0; fi
echo "$@ | $PWD" > "${'$'}{STUB_DIR}/npm.log"
mkdir -p node_modules/playwright-core
cat > node_modules/playwright-core/cli.js <<'JS'
require('fs').writeFileSync(process.env.STUB_DIR + '/cli.log', process.argv.slice(2).join(' ') + ' | ' + process.env.PLAYWRIGHT_BROWSERS_PATH);
JS
`);
  env.STUB_DIR = dir;
  env.UI_MEASURE_CACHE = cache;
  const { code, out } = await capture(() => install({ env }));
  const pkg = existsSync(join(cache, 'package.json')) ? JSON.parse(readFileSync(join(cache, 'package.json'), 'utf8')) : {};
  const npmLog = existsSync(join(dir, 'npm.log')) ? readFileSync(join(dir, 'npm.log'), 'utf8').trim() : '';
  const cliLog = existsSync(join(dir, 'cli.log')) ? readFileSync(join(dir, 'cli.log'), 'utf8').trim() : '';
  const ok = code === 0
    && PLAYWRIGHT_CORE_VERSION === '1.66.0'
    && pkg.dependencies?.['playwright-core'] === '1.66.0'
    && npmLog === `install --no-audit --no-fund | ${cache}`
    && cliLog === `install chromium | ${join(cache, 'browsers')}`
    && out.includes('installed playwright-core 1.66.0');
  report('install writes the pinned package and runs both installers', ok, JSON.stringify({ code, pkg, npmLog, cliLog, out }));
}

{
  const cache = tmp();
  const { env } = stubEnv('if [ "$1" = "--version" ]; then echo 10.0.0; exit 0; fi\necho boom\nexit 1');
  env.UI_MEASURE_CACHE = cache;
  const { code, out } = await capture(() => install({ env }));
  report('install reports a failing npm', code === 2 && out.includes('boom'), JSON.stringify({ code, out }));
}

{
  const cache = tmp();
  const env = { PATH: tmp(), UI_MEASURE_CACHE: cache };
  const { code, out } = await capture(() => install({ env }));
  report('install with no npm on PATH exits 3 and writes nothing',
    code === 3 && out.includes('npm') && !existsSync(join(cache, 'package.json')), JSON.stringify({ code, out }));
}

await withPackage('project hit tries own, cache browsers, then chrome', async (name) => {
  const repo = tmp();
  mkdirSync(join(repo, '.git'));
  link(join(repo, 'node_modules'));
  const cache = tmp();
  const env = { UI_MEASURE_CACHE: cache };
  const r = await resolvePlaywright({ cwd: repo, env });
  // A stub chromium makes every attempt fail, so the message shows the order.
  const stub = { ...r, chromium: { launch: async (o) => { throw new Error(o.channel ? 'no chrome' : 'no bundled'); } } };
  let msg = '';
  try { await launchBrowser(stub, env); } catch (e) { msg = e.message; }
  const a = msg.indexOf("the package's own browsers");
  const b = msg.indexOf(`browsers in ${join(cache, 'browsers')}`);
  const c = msg.indexOf('channel chrome');
  report(name, r.source === 'project' && a >= 0 && b > a && c > b, msg);
});

// A stub playwright-core whose launch records who ran and the browsers path
// seen when the package loaded (Playwright reads it once, at load).
function stubPackage(dir, tag) {
  const pkg = join(dir, 'node_modules', 'playwright-core');
  mkdirSync(pkg, { recursive: true });
  writeFileSync(join(pkg, 'package.json'), JSON.stringify({ name: 'playwright-core', version: '0.0.0', main: 'index.js' }));
  writeFileSync(join(pkg, 'index.js'), `const seen = process.env.PLAYWRIGHT_BROWSERS_PATH || '';
exports.chromium = { launch: async (o) => {
  require('node:fs').appendFileSync(process.env.STUB_LOG, '${tag}:' + (o.channel || 'default') + ':' + seen + '\\n');
  throw new Error('${tag} stub refuses');
} };
`);
}

{
  const saved = process.env.PLAYWRIGHT_BROWSERS_PATH;
  process.env.PLAYWRIGHT_BROWSERS_PATH = '0';
  try {
    const proj = tmp();
    mkdirSync(join(proj, '.git'));
    stubPackage(proj, 'project');
    const cache = tmp();
    stubPackage(cache, 'cache');
    const log = join(tmp(), 'log');
    process.env.STUB_LOG = log;
    const env = { UI_MEASURE_CACHE: cache };
    const r = await resolvePlaywright({ cwd: proj, env });
    let msg = '';
    try { await launchBrowser(r, env); } catch (e) { msg = e.message; }
    const seq = existsSync(log) ? readFileSync(log, 'utf8').trim().split('\n') : [];
    const want = ['project:default:0', `cache:default:${join(cache, 'browsers')}`, 'project:chrome:0'];
    report('project hit loads the cache playwright-core for cached browsers',
      r.source === 'project' && JSON.stringify(seq) === JSON.stringify(want), JSON.stringify(seq));
    const a = msg.indexOf("the package's own browsers");
    const b = msg.indexOf(`browsers in ${join(cache, 'browsers')}`);
    const c = msg.indexOf('channel chrome');
    report('project hit failure names all three attempts', a >= 0 && b > a && c > b, msg);
  } finally {
    if (saved === undefined) delete process.env.PLAYWRIGHT_BROWSERS_PATH;
    else process.env.PLAYWRIGHT_BROWSERS_PATH = saved;
  }
  report('project hit loads the cache playwright-core for cached browsers restores PLAYWRIGHT_BROWSERS_PATH', process.env.PLAYWRIGHT_BROWSERS_PATH === saved);
}

{
  const saved = process.env.PLAYWRIGHT_BROWSERS_PATH;
  process.env.PLAYWRIGHT_BROWSERS_PATH = '0';
  try {
    const proj = tmp();
    mkdirSync(join(proj, '.git'));
    stubPackage(proj, 'project');
    const cache = tmp();
    const log = join(tmp(), 'log');
    process.env.STUB_LOG = log;
    const env = { UI_MEASURE_CACHE: cache };
    const r = await resolvePlaywright({ cwd: proj, env });
    let msg = '';
    try { await launchBrowser(r, env); } catch (e) { msg = e.message; }
    const seq = existsSync(log) ? readFileSync(log, 'utf8').trim().split('\n') : [];
    report('cache without playwright-core says so and goes on to chrome',
      msg.includes('the cache has no loadable playwright-core') && JSON.stringify(seq) === JSON.stringify(['project:default:0', 'project:chrome:0']), JSON.stringify({ msg, seq }));
  } finally {
    if (saved === undefined) delete process.env.PLAYWRIGHT_BROWSERS_PATH;
    else process.env.PLAYWRIGHT_BROWSERS_PATH = saved;
  }
  report('cache without playwright-core says so and goes on to chrome restores PLAYWRIGHT_BROWSERS_PATH', process.env.PLAYWRIGHT_BROWSERS_PATH === saved);
}

{
  const proj = tmp();
  mkdirSync(join(proj, '.git'));
  mkdirSync(join(proj, 'node_modules', 'playwright-core'), { recursive: true });
  const r1 = await resolvePlaywright({ cwd: proj, env: { UI_MEASURE_CACHE: tmp() } });
  let ok1 = false;
  try { ok1 = typeof r1.error === 'string' && r1.error.includes(join(proj, 'node_modules', 'playwright-core')); } catch { /* stays false */ }
  report('broken project package gives an error, not a throw', ok1, JSON.stringify(r1));
  await withPackage('broken project package falls through to the cache', async (name) => {
    const cache = tmp();
    link(join(cache, 'node_modules'));
    const r2 = await resolvePlaywright({ cwd: proj, env: { UI_MEASURE_CACHE: cache } });
    report(name, r2.source === 'cache', JSON.stringify(r2));
  });
}

{
  const cacheFile = join(tmp(), 'occupied');
  writeFileSync(cacheFile, 'x');
  const { dir, env } = stubEnv(`if [ "$1" = "--version" ]; then echo 10.0.0; exit 0; fi\necho called > "$STUB_DIR/npm.log"\nexit 0`);
  env.STUB_DIR = dir;
  env.UI_MEASURE_CACHE = cacheFile;
  let code; let out = '';
  try { ({ code, out } = await capture(() => install({ env }))); } catch (e) { out = `threw ${e.message}`; }
  report('install reports a cache that cannot be created', code === 2 && out.includes(cacheFile) && !existsSync(join(dir, 'npm.log')), JSON.stringify({ code, out }));
}

// The package's own default Chromium, launched and closed. Returns true, or the
// message of the failure. A failure here means no browser can start in this
// environment (the Bash sandbox, for one), whatever the code under test does.
async function controlLaunch(env) {
  try {
    const r = await resolvePlaywright({ cwd: tmp(), env });
    if (r.error) return r.error;
    await (await r.chromium.launch({ headless: true })).close();
    return true;
  } catch (e) { return String(e.message).split('\n')[0]; }
}

// Headless launches use the headless shell, a sibling build of the same
// revision that executablePath() does not name.
function headlessShellFor(exe) {
  const sibling = exe.replace(/chromium-(\d+)(?=[\\/])/, 'chromium_headless_shell-$1').replace(/(chromium_headless_shell-\d+)[\\/].*$/, '$1');
  // Playwright writes this file when an install finishes.
  return existsSync(join(sibling, 'INSTALLATION_COMPLETE')) ? sibling : null;
}

// The Chromium build Playwright reports for a browsers path (`0` is the
// package's own `.local-browsers`), or null when no such build exists. The
// package reads the variable once at load, so a child process asks it.
function chromiumUnder(browsersPath) {
  try {
    const exe = execFileSync(process.execPath, ['-e', 'console.log(require(process.argv[1]).chromium.executablePath())', DEV_PKG], {
      env: { ...process.env, PLAYWRIGHT_BROWSERS_PATH: browsersPath }, encoding: 'utf8',
    }).trim();
    return existsSync(exe) ? exe : headlessShellFor(exe);
  } catch { return null; }
}

// The decision a launch test makes when its target launch failed: the control
// launch tells an environment that cannot start a browser (SKIP) from code that
// broke the target launch (FAIL). Pure, so stubs pin both branches.
async function classifyLaunchFailure(control, env) {
  const result = await control(env);
  return result === true ? 'FAIL' : 'SKIP';
}

// What a live launch test says about a failed target launch.
function launchFailureLine(name, failed, message, classification) {
  if (classification === 'SKIP') return { kind: 'SKIP', line: `SKIP: ${name}: no browser can start here (${message})` };
  return { kind: 'FAIL', detail: `${failed} failed while the package browsers start: ${message}` };
}

// `PLAYWRIGHT_BROWSERS_PATH=0` means the package's own `.local-browsers`, not
// a directory named `0`.
function browsersDirectory(value, packageDir) {
  return value === '0' ? join(packageDir, '.local-browsers') : value;
}

report('target failed, control launches: FAIL', await classifyLaunchFailure(async () => true, {}) === 'FAIL');
report('target failed, control fails too: SKIP', await classifyLaunchFailure(async () => 'closed', {}) === 'SKIP');
report('browsers path 0 names the package .local-browsers', browsersDirectory('0', '/p/playwright-core') === join('/p/playwright-core', '.local-browsers'));
report('browsers path other than 0 is kept', browsersDirectory('/x/browsers', '/p') === '/x/browsers');
report('launch failure line for SKIP', isDeepStrictEqual(launchFailureLine('x', 'the chrome channel', 'boom', 'SKIP'),
  { kind: 'SKIP', line: 'SKIP: x: no browser can start here (boom)' }));
report('launch failure line for FAIL', isDeepStrictEqual(launchFailureLine('x', 'the cache browsers', 'boom', 'FAIL'),
  { kind: 'FAIL', detail: 'the cache browsers failed while the package browsers start: boom' }));
{
  const root = tmp();
  const exe = join(root, 'chromium-1259', 'chrome-mac', 'Chromium');
  const shell = join(root, 'chromium_headless_shell-1259');
  mkdirSync(shell);
  report('headless shell without INSTALLATION_COMPLETE is not used', headlessShellFor(exe) === null, String(headlessShellFor(exe)));
  writeFileSync(join(shell, 'INSTALLATION_COMPLETE'), '');
  report('headless shell with INSTALLATION_COMPLETE is used', headlessShellFor(exe) === shell, String(headlessShellFor(exe)));
}
{
  // launchBrowser reports no attempt label on success, so a stub chromium that
  // only starts for the chrome channel shows the channel attempt was the one used.
  const seen = [];
  const chrome = {};
  const chromium = { launch: async (o) => { seen.push(o.channel); if (o.channel === 'chrome') return chrome; throw new Error('own browsers missing'); } };
  const got = await launchBrowser({ chromium }, {});
  report('launchBrowser reaches the chrome channel after the package browsers fail', got === chrome && seen.join() === ',chrome', JSON.stringify(seen));
}

// A browser that cannot start is the environment, not the code under test
// (Chromium cannot start in the Bash sandbox), so it prints SKIP; a failure
// after the launch is a FAIL.
await withPackage('launchBrowser falls back to the chrome channel', async (name) => {
  if (!existsSync('/Applications/Google Chrome.app')) {
    console.log(`SKIP: ${name}: Google Chrome is not installed`);
    return;
  }
  const env = { UI_MEASURE_RESOLVE_ROOT: DEV };
  const r = await resolvePlaywright({ cwd: tmp(), env });
  let browser;
  try {
    if (r.error) throw new Error(r.error);
    browser = await launchBrowser(r, env);
  } catch (e) {
    const message = String(e.message).split('\n')[0];
    const outcome = launchFailureLine(name, 'the chrome channel', message, await classifyLaunchFailure(controlLaunch, env));
    if (outcome.kind === 'SKIP') console.log(outcome.line);
    else report(name, false, outcome.detail);
    return;
  }
  let ok = false; let detail = '';
  try {
    const page = await browser.newPage();
    await page.setContent('<p>ok</p>');
    ok = (await page.textContent('p')) === 'ok';
  } catch (e) { detail = e.message; }
  await browser.close().catch(() => {});
  report(name, ok, detail);
});

// The package's own browsers fail here on purpose, so the launch has to come
// from the cache's browsers directory, for a cache hit and for a project hit.
await withPackage('launchBrowser uses the cache browsers', async (name) => {
  const browsers = browsersDirectory(process.env.PLAYWRIGHT_BROWSERS_PATH, DEV_PKG)
    || (process.platform === 'darwin'
      ? join(homedir(), 'Library', 'Caches', 'ms-playwright')
      : join(homedir(), '.cache', 'ms-playwright'));
  if (!chromiumUnder(browsers)) {
    console.log(`SKIP: ${name}: no Chromium executable under ${browsers}`);
    return;
  }
  const cache = tmp();
  link(join(cache, 'node_modules'));
  symlinkSync(browsers, join(cache, 'browsers'));
  const project = tmp();
  link(join(project, 'node_modules'));
  const env = { UI_MEASURE_CACHE: cache };
  const reject = { launch: () => Promise.reject(new Error('no own browsers')) };
  for (const [label, source, dir] of [['cache hit', 'cache', cache], ['project hit', 'project', project]]) {
    let browser;
    try {
      browser = await launchBrowser({ chromium: reject, source, browsersPath: join(cache, 'browsers'), dir, name: 'playwright-core' }, env);
    } catch (e) {
      const message = String(e.message).split('\n')[0];
      const outcome = launchFailureLine(`${name} (${label})`, 'the cache browsers', message,
        await classifyLaunchFailure(controlLaunch, { UI_MEASURE_RESOLVE_ROOT: DEV }));
      if (outcome.kind === 'SKIP') console.log(outcome.line);
      else report(`${name} (${label})`, false, outcome.detail);
      continue;
    }
    let ok = false; let detail = '';
    try {
      const page = await browser.newPage();
      await page.setContent('<p>ok</p>');
      ok = (await page.textContent('p')) === 'ok';
    } catch (e) { detail = e.message; }
    await browser.close().catch(() => {});
    report(`${name} (${label})`, ok, detail);
  }
});

for (const d of temps) rmSync(d, { recursive: true, force: true });
process.exit(failed ? 1 : 0);
