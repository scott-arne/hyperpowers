/**
 * Tests for the ui-measure command: its usage errors, exit codes, output
 * files and summary lines.
 *
 * The first group needs no browser. The second measures fixture pages
 * through Playwright, resolved from `UI_MEASURE_TEST_ROOT` when it is set;
 * it prints SKIP when nothing resolves or no browser starts (in a sandbox,
 * for one), which the command reports as exit 3.
 */

const { spawnSync } = require('child_process');
const fs = require('fs');
const os = require('os');
const path = require('path');

const REPO_ROOT = path.join(__dirname, '../..');
const SCRIPTS = path.join(REPO_ROOT, 'skills/developing-user-interfaces/scripts');
const UI_MEASURE = path.join(SCRIPTS, 'ui-measure');
const FIXTURES = path.join(__dirname, 'fixtures');

const temps = [];
const tmp = () => {
  const d = fs.realpathSync(fs.mkdtempSync(path.join(os.tmpdir(), 'uim-t4-')));
  temps.push(d);
  return d;
};
const fixture = (name) => `file://${path.join(FIXTURES, name)}`;

let failed = 0;
function report(name, ok, detail = '') {
  console.log(`${ok ? 'PASS' : 'FAIL'}: ${name}${ok ? '' : ` ${detail}`}`);
  if (!ok) failed += 1;
}

// A resolve root or cache from the caller's shell must not leak into a test
// that sets its own.
function baseEnv() {
  const env = { ...process.env };
  delete env.UI_MEASURE_RESOLVE_ROOT;
  delete env.UI_MEASURE_CACHE;
  return env;
}

function run(args, { env = baseEnv(), entry = UI_MEASURE } = {}) {
  const started = Date.now();
  const r = spawnSync(process.execPath, [entry, ...args], { encoding: 'utf8', env, timeout: 30000 });
  return { code: r.status, out: r.stdout || '', err: r.stderr || '', ms: Date.now() - started };
}
const show = (r) => JSON.stringify({ code: r.code, out: r.out.slice(0, 600), err: r.err.slice(0, 600), ms: r.ms });
const isEmpty = (dir) => fs.readdirSync(dir).length === 0;
const readJson = (file) => (fs.existsSync(file) ? JSON.parse(fs.readFileSync(file, 'utf8')) : null);

console.log('ui-measure: the command');

for (const [label, args, mention] of [
  ['no URL', ['--widths', '900'], 'URL'],
  ['--widths abc', [fixture('alignment.html'), '--widths', 'abc'], '--widths'],
  ['--state a/b', [fixture('alignment.html'), '--state', 'a/b'], '--state'],
  ['--step drag:#x', [fixture('alignment.html'), '--step', 'drag:#x'], 'drag:#x'],
  ['an unknown flag', [fixture('alignment.html'), '--bogus'], '--bogus'],
]) {
  const r = run(args);
  report(`usage errors exit 2: ${label}`, r.code === 2 && r.err.includes(mention), show(r));
}

{
  const root = tmp();
  const out = tmp();
  const env = { ...baseEnv(), UI_MEASURE_RESOLVE_ROOT: root };
  const r = run([fixture('alignment.html'), '--out', out], { env });
  report('unresolvable Playwright exits 3 and writes nothing',
    r.code === 3 && r.out.startsWith('NOT measured:') && r.out.includes('--install') && isEmpty(out), show(r));
}

{
  const copy = path.join(tmp(), 'scripts');
  fs.cpSync(SCRIPTS, copy, { recursive: true });
  const r = run([fixture('alignment.html'), '--widths', 'abc'], { entry: path.join(copy, 'ui-measure') });
  report('entry loads in a CommonJS scope', r.code === 2 && r.err.includes('--widths'), show(r));
}

{
  const stubs = tmp();
  const npm = path.join(stubs, 'npm');
  fs.writeFileSync(npm, [
    '#!/bin/sh',
    'if [ "$1" = "--version" ]; then echo 10.0.0; exit 0; fi',
    'mkdir -p node_modules/playwright-core',
    'echo "// stub" > node_modules/playwright-core/cli.js',
    '',
  ].join('\n'));
  fs.chmodSync(npm, 0o755);
  const env = { ...baseEnv(), PATH: `${stubs}:${process.env.PATH}`, UI_MEASURE_CACHE: tmp() };
  const r = run(['--install'], { env });
  report('--install dispatches to install', r.code === 0 && r.out.includes('installed playwright-core 1.66.0'), show(r));
}

// The Playwright group.
const pwEnv = baseEnv();
if (process.env.UI_MEASURE_TEST_ROOT) pwEnv.UI_MEASURE_RESOLVE_ROOT = process.env.UI_MEASURE_TEST_ROOT;
const measure = (args) => run(args, { env: pwEnv });

const probeOut = tmp();
const probe = measure([fixture('overflow-clean.html'), '--widths', '390', '--out', probeOut]);
if (probe.code === 3) {
  console.log(`SKIP: Playwright not resolvable (${probe.out.split('\n')[0]})`);
} else {
  report('clean page exits 0', probe.code === 0 && fs.existsSync(path.join(probeOut, 'default-390.png')), show(probe));

  {
    const out = tmp();
    const r = measure([fixture('alignment.html'), '--widths', '900', '--out', out]);
    const json = readJson(path.join(out, 'findings-default.json'));
    const fails = json ? json.checks.alignment.findings.filter((f) => f.width === 900 && f.severity === 'fail').length : 0;
    // The fixture plants more than one misaligned pair; the summary must
    // count what the JSON holds.
    report('findings exit 1 and write both files',
      r.code === 1 && fs.existsSync(path.join(out, 'default-900.png')) && fails >= 1
        && json.url === fixture('alignment.html') && json.state === 'default'
        && JSON.stringify(json.widths) === '[900]'
        && new RegExp(`^alignment width=900 fail=${fails} needs-review=0$`, 'm').test(r.out)
        && r.out.trimEnd().endsWith(`out=${out}`), show(r));
  }

  {
    const out = tmp();
    const r = measure([fixture('contrast-image-only.html'), '--widths', '900', '--out', out]);
    report('needs-review alone exits 0',
      r.code === 0 && /^contrast width=900 fail=0 needs-review=1$/m.test(r.out), show(r));
  }

  {
    const out = tmp();
    const args = [fixture('overflow-clean.html'), '--widths', '390', '--state', 'again', '--out', out];
    const first = measure(args);
    const files = ['again-390.png', 'findings-again.json'].map((f) => path.join(out, f));
    const stamp = () => files.map((f) => (fs.existsSync(f) ? `${fs.statSync(f).size}:${fs.statSync(f).mtimeMs}` : 'missing'));
    const before = stamp();
    const second = measure(args);
    const after = stamp();
    report('existing output stops the run',
      first.code === 0 && second.code === 2 && second.err.includes('again-390.png')
        && !before.includes('missing') && JSON.stringify(before) === JSON.stringify(after),
      `${show(second)} ${JSON.stringify({ before, after })}`);
  }

  {
    const out = tmp();
    const r = measure([fixture('clipping.html'), '--state', 'menu', '--step', 'click:#toggle', '--widths', '900', '--out', out]);
    const json = readJson(path.join(out, 'findings-menu.json'));
    const hit = json && json.checks.clipping.findings.some((f) => f.selectors.includes('#menu-clipped'));
    report('steps stage a state', fs.existsSync(path.join(out, 'menu-900.png')) && !!hit, show(r));
  }

  {
    const out = tmp();
    const r = measure([fixture('late.html'), '--widths', '900', '--out', out]);
    const json = readJson(path.join(out, 'findings-default.json'));
    const hit = json && json.checks.truncation.findings.some((f) => f.selectors.includes('#lab-late'));
    report('defect added on load', r.code === 1 && !!hit, show(r));
  }

  {
    const out = tmp();
    const r = measure(['http://127.0.0.1:9/', '--widths', '900', '--out', out]);
    report('unreachable URL exits 2 and leaves nothing', r.code === 2 && r.ms < 10000 && isEmpty(out), show(r));
  }

  {
    const out = tmp();
    const r = measure([fixture('alignment.html'), '--widths', '390,900', '--step', 'click:#nope', '--out', out]);
    report('missing step selector exits 2 and leaves nothing',
      r.code === 2 && r.ms < 10000 && isEmpty(out) && r.err.includes('click:#nope'), show(r));
  }
}

for (const d of temps) fs.rmSync(d, { recursive: true, force: true });
process.exit(failed ? 1 : 0);
