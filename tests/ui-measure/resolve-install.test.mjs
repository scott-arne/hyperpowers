// Tests for ui-measure's Playwright resolution and one-time install.
// The npm and cli.js used by the install tests are stubs: nothing downloads.
import { mkdtempSync, mkdirSync, writeFileSync, readFileSync, symlinkSync, chmodSync, existsSync, rmSync, realpathSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const lib = join(here, '..', '..', 'skills', 'developing-user-interfaces', 'scripts', 'ui-measure-lib');
const DEV = process.env.UI_MEASURE_TEST_ROOT || '/Users/johnss51/.cache/hyperpowers/ui-measure-dev';
const DEV_PKG = join(DEV, 'node_modules', 'playwright-core');

const { nodeTooOld, resolvePlaywright, launchBrowser } = await import(join(lib, 'resolve.mjs'));
const { install, PLAYWRIGHT_CORE_VERSION } = await import(join(lib, 'install.mjs'));

const temps = [];
const tmp = () => { const d = realpathSync(mkdtempSync(join(tmpdir(), 'uim-t3-'))); temps.push(d); return d; };
let failed = 0;
const report = (name, ok, detail = '') => {
  console.log(`${ok ? 'PASS' : 'FAIL'}: ${name}${ok ? '' : ` ${detail}`}`);
  if (!ok) failed += 1;
};
const link = (nodeModules) => { mkdirSync(nodeModules, { recursive: true }); symlinkSync(DEV_PKG, join(nodeModules, 'playwright-core')); };

report('nodeTooOld 18.19.0', nodeTooOld('18.19.0') === true);
report('nodeTooOld 20.0.0', nodeTooOld('20.0.0') === false);
report('nodeTooOld 26.15.0', nodeTooOld('26.15.0') === false);

{
  const empty = tmp();
  const r = await resolvePlaywright({ cwd: empty, env: { UI_MEASURE_RESOLVE_ROOT: empty } });
  report('empty resolve root gives an error', typeof r.error === 'string' && r.error.includes(empty), JSON.stringify(r));
}

{
  const repo = tmp();
  mkdirSync(join(repo, '.git'));
  link(join(repo, 'node_modules'));
  const deep = join(repo, 'a', 'b');
  mkdirSync(deep, { recursive: true });
  const pcache = tmp();
  process.env.UI_MEASURE_CACHE_EXPECT = pcache;
  const r = await resolvePlaywright({ cwd: deep, env: { UI_MEASURE_CACHE: pcache } });
  report('project found by walking up', r.source === 'project' && r.browsersPath === join(process.env.UI_MEASURE_CACHE_EXPECT, 'browsers') && !!r.chromium, JSON.stringify(r));
}

{
  const outer = tmp();
  link(join(outer, 'node_modules'));
  const repo = join(outer, 'repo');
  mkdirSync(join(repo, '.git'), { recursive: true });
  const r = await resolvePlaywright({ cwd: repo, env: { UI_MEASURE_CACHE: tmp() } });
  report('walk stops at the git root', typeof r.error === 'string', JSON.stringify(r));
}

{
  const cache = tmp();
  link(join(cache, 'node_modules'));
  const bare = tmp();
  mkdirSync(join(bare, '.git'));
  const r = await resolvePlaywright({ cwd: bare, env: { UI_MEASURE_CACHE: cache } });
  report('cache hit', r.source === 'cache' && r.browsersPath === join(cache, 'browsers'), JSON.stringify(r));
}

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
  report('project hit tries own, cache browsers, then chrome', r.source === 'project' && a >= 0 && b > a && c > b, msg);
}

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
  const want = ['project:default:', `cache:default:${join(cache, 'browsers')}`, 'project:chrome:'];
  report('project hit loads the cache playwright-core for cached browsers',
    r.source === 'project' && JSON.stringify(seq) === JSON.stringify(want), JSON.stringify(seq));
  const a = msg.indexOf("the package's own browsers");
  const b = msg.indexOf(`browsers in ${join(cache, 'browsers')}`);
  const c = msg.indexOf('channel chrome');
  report('project hit failure names all three attempts', a >= 0 && b > a && c > b, msg);
}

{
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
    msg.includes('the cache has no loadable playwright-core') && JSON.stringify(seq) === JSON.stringify(['project:default:', 'project:chrome:']), JSON.stringify({ msg, seq }));
}

{
  const proj = tmp();
  mkdirSync(join(proj, '.git'));
  mkdirSync(join(proj, 'node_modules', 'playwright-core'), { recursive: true });
  const r1 = await resolvePlaywright({ cwd: proj, env: { UI_MEASURE_CACHE: tmp() } });
  let ok1 = false;
  try { ok1 = typeof r1.error === 'string' && r1.error.includes(join(proj, 'node_modules', 'playwright-core')); } catch { /* stays false */ }
  report('broken project package gives an error, not a throw', ok1, JSON.stringify(r1));
  const cache = tmp();
  link(join(cache, 'node_modules'));
  const r2 = await resolvePlaywright({ cwd: proj, env: { UI_MEASURE_CACHE: cache } });
  report('broken project package falls through to the cache', r2.source === 'cache', JSON.stringify(r2));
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

if (existsSync(DEV_PKG) && existsSync('/Applications/Google Chrome.app')) {
  let ok = false; let detail = '';
  try {
    const env = { UI_MEASURE_RESOLVE_ROOT: DEV };
    const r = await resolvePlaywright({ cwd: tmp(), env });
    const browser = await launchBrowser(r, env);
    const page = await browser.newPage();
    await page.setContent('<p>ok</p>');
    ok = (await page.textContent('p')) === 'ok';
    await browser.close();
  } catch (e) { detail = e.message; }
  report('launchBrowser falls back to the chrome channel', ok, detail);
} else {
  console.log('SKIP: launchBrowser falls back to the chrome channel (needs the development copy and Chrome)');
}

for (const d of temps) rmSync(d, { recursive: true, force: true });
process.exit(failed ? 1 : 0);
