/**
 * Tests for the ui-measure command: its usage errors, exit codes, output
 * files and summary lines.
 *
 * The first group needs no browser. The second measures fixture pages
 * through Playwright, resolved from `UI_MEASURE_TEST_ROOT` when it is set;
 * it prints SKIP when nothing resolves or no browser starts (in a sandbox,
 * for one), which the command reports as exit 3.
 */

const { spawn, spawnSync } = require('child_process');
const fs = require('fs');
const http = require('http');
const os = require('os');
const path = require('path');

const REPO_ROOT = path.join(__dirname, '../..');
const SCRIPTS = path.join(REPO_ROOT, 'skills/developing-user-interfaces/scripts');
const UI_MEASURE = path.join(SCRIPTS, 'ui-measure');
const FIXTURES = path.join(__dirname, 'fixtures');
const CHECK_NAMES = ['alignment', 'truncation', 'clipping', 'page-overflow', 'contrast', 'leaked-values'];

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

function run(args, { env = baseEnv(), entry = UI_MEASURE, timeout = 30000 } = {}) {
  const started = Date.now();
  const r = spawnSync(process.execPath, [entry, ...args], { encoding: 'utf8', env, timeout });
  return { code: r.status, out: r.stdout || '', err: r.stderr || '', ms: Date.now() - started };
}
// The concurrent and local-server tests need the event loop free while the
// command runs, which spawnSync would block.
function runAsync(args, { env = baseEnv() } = {}) {
  return new Promise((done) => {
    const started = Date.now();
    const child = spawn(process.execPath, [UI_MEASURE, ...args], { env });
    let out = '';
    let err = '';
    child.stdout.on('data', (d) => { out += d; });
    child.stderr.on('data', (d) => { err += d; });
    const timer = setTimeout(() => child.kill('SIGKILL'), 30000);
    child.on('close', (code) => {
      clearTimeout(timer);
      done({ code, out, err, ms: Date.now() - started });
    });
  });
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
  ['a single-dash option', [fixture('alignment.html'), '-x'], '-x'],
  ['-x alone', ['-x'], '-x'],
  ['--step wait:6000', [fixture('alignment.html'), '--step', 'wait:6000'], '5000'],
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
const measure = (args, opts = {}) => run(args, { env: pwEnv, ...opts });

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
        && r.out.trimEnd().endsWith(`out=${out}`)
        && JSON.stringify(fs.readdirSync(out).sort()) === '["default-900.png","findings-default.json"]', show(r));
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
    // The menu is hidden until the click handler on #toggle opens it, so the
    // finding appears only if the step ran before measuring.
    const hits = (out, state) => {
      const json = readJson(path.join(out, `findings-${state}.json`));
      return json ? json.checks.clipping.findings.some((f) => f.selectors.includes('#menu-clipped')) : null;
    };
    const closedOut = tmp();
    const closed = measure([fixture('menu-toggle.html'), '--state', 'closed', '--widths', '900', '--out', closedOut]);
    const openOut = tmp();
    const open = measure([fixture('menu-toggle.html'), '--state', 'menu', '--step', 'click:#toggle', '--widths', '900', '--out', openOut]);
    report('steps stage a state',
      closed.code === 0 && hits(closedOut, 'closed') === false
        && open.code === 1 && hits(openOut, 'menu') === true && fs.existsSync(path.join(openOut, 'menu-900.png')),
      `${show(closed)} ${show(open)}`);
  }

  {
    const out = tmp();
    const r = measure([fixture('alignment.html'), '--widths', '900', '--scope', '#nope', '--out', out]);
    report('a scope matching nothing exits 2 and leaves nothing',
      r.code === 2 && isEmpty(out) && r.err.includes('#nope'), show(r));
  }

  {
    const out = tmp();
    const r = measure([fixture('overflow-clean.html'), '--widths', '390', '--scope', '#banner', '--out', out]);
    report('a scope that matches measures', r.code === 0 && fs.existsSync(path.join(out, 'findings-default.json')), show(r));
  }

  {
    // Another run holds the state: nothing in the directory may change.
    const out = tmp();
    const lock = path.join(out, '.lock-busy');
    const other = path.join(out, 'findings-other.json');
    fs.writeFileSync(lock, '');
    fs.writeFileSync(other, '{"kept": true}\n');
    const r = measure([fixture('overflow-clean.html'), '--widths', '390', '--state', 'busy', '--out', out]);
    report('a reserved state exits 2 and touches nothing',
      r.code === 2 && r.err.includes('being measured by another run')
        && JSON.stringify(fs.readdirSync(out).sort()) === JSON.stringify(['.lock-busy', 'findings-other.json'])
        && fs.readFileSync(other, 'utf8') === '{"kept": true}\n',
      `${show(r)} ${JSON.stringify(fs.readdirSync(out))}`);
  }

  {
    // A lock left by a run that no longer exists is taken over, and the run
    // leaves no lock, break lock or temporary file behind.
    const out = tmp();
    const dead = spawnSync(process.execPath, ['-e', '']).pid;
    fs.writeFileSync(path.join(out, '.lock-x'), `${dead}\n`);
    const r = measure([fixture('overflow-clean.html'), '--widths', '390', '--state', 'x', '--out', out]);
    const left = fs.readdirSync(out).filter((n) => n.startsWith('.lock-x'));
    report('a lock held by a dead pid is taken over',
      (r.code === 0 || r.code === 1) && left.length === 0 && fs.existsSync(path.join(out, 'findings-x.json')),
      `${show(r)} ${JSON.stringify(fs.readdirSync(out))}`);
  }

  for (const [label, content] of [['its own pid', `${process.pid}\n`], ['nothing', ''], ['garbage', 'garbage\n']]) {
    // A live pid, or anything that is not a pid, may belong to a running run.
    const out = tmp();
    const lock = path.join(out, '.lock-x');
    fs.writeFileSync(lock, content);
    const r = measure([fixture('overflow-clean.html'), '--widths', '390', '--state', 'x', '--out', out]);
    report(`a lock holding ${label} exits 2 and is left in place`,
      r.code === 2 && r.err.includes('being measured by another run') && r.err.includes(lock)
        && fs.readFileSync(lock, 'utf8') === content,
      `${show(r)} ${JSON.stringify(fs.readdirSync(out))}`);
  }

  {
    // A break lock left by a breaker that was killed stops the takeover.
    const out = tmp();
    const lock = path.join(out, '.lock-x');
    const dead = spawnSync(process.execPath, ['-e', '']).pid;
    fs.writeFileSync(lock, `${dead}\n`);
    fs.writeFileSync(`${lock}.break`, '424242\n');
    const r = measure([fixture('overflow-clean.html'), '--widths', '390', '--state', 'x', '--out', out]);
    report('a dead-pid lock beside a break lock exits 2 naming both',
      r.code === 2 && r.err.includes('being measured by another run') && r.err.includes(`${lock} and ${lock}.break`)
        && fs.readFileSync(lock, 'utf8') === `${dead}\n` && fs.readFileSync(`${lock}.break`, 'utf8') === '424242\n',
      `${show(r)} ${JSON.stringify(fs.readdirSync(out))}`);
  }

  {
    const out = tmp();
    const lock = path.join(out, '.lock-x');
    fs.mkdirSync(lock);
    const r = measure([fixture('overflow-clean.html'), '--widths', '390', '--state', 'x', '--out', out]);
    report('a lock that is a directory exits 2 and is left in place',
      r.code === 2 && r.err.includes('being measured by another run') && fs.statSync(lock).isDirectory(),
      `${show(r)} ${JSON.stringify(fs.readdirSync(out))}`);
  }

  {
    // Another process's temporary file is not this run's to remove.
    const out = tmp();
    const stray = path.join(out, '.lock-x.12345.tmp');
    fs.writeFileSync(stray, '12345\n');
    const r = measure([fixture('overflow-clean.html'), '--widths', '390', '--state', 'x', '--out', out]);
    report('a stray temporary lock file is left alone',
      (r.code === 0 || r.code === 1) && fs.existsSync(stray) && !fs.existsSync(path.join(out, '.lock-x')),
      `${show(r)} ${JSON.stringify(fs.readdirSync(out))}`);
  }

  {
    const out = tmp();
    const r = measure([fixture('offscreen.html'), '--widths', '900', '--out', out]);
    const json = readJson(path.join(out, 'findings-default.json'));
    const clipping = json ? json.checks.clipping.findings : [];
    report('off-screen findings are written without focusTarget',
      r.code === 1 && clipping.length > 0 && !clipping.some((f) => 'focusTarget' in f.values),
      `${show(r)} ${JSON.stringify(clipping.map((f) => f.values))}`);
  }

  {
    const out = tmp();
    const r = measure([fixture('late.html'), '--widths', '900', '--out', out]);
    const json = readJson(path.join(out, 'findings-default.json'));
    const hit = json && json.checks.truncation.findings.some((f) => f.selectors.includes('#lab-late'));
    report('defect added on load', r.code === 1 && !!hit, show(r));
  }

  {
    // Storing every pair of one large grid once exhausted the page's memory
    // and failed the whole run. Pairs are now checked as they are found, so
    // the group is measured in full.
    const page = path.join(tmp(), 'large-grid.html');
    const items = Array.from({ length: 6100 }, (_, i) => `<li>Item ${i}</li>`).join('');
    fs.writeFileSync(page, `<!doctype html><title>large</title>
<ul style="display: grid; grid-template-columns: repeat(4, 1fr); list-style: none;">${items}</ul>`);
    const out = tmp();
    // The bound catches a run that stalls, not a slow host: one width took
    // about 5.3 s unloaded, and this host has run several times slower under
    // load. The spawn timeout sits above the bound so a slow run reports its
    // time instead of a killed process.
    const r = measure([`file://${page}`, '--widths', '900', '--out', out], { timeout: 90000 });
    const json = readJson(path.join(out, 'findings-default.json'));
    const alignment = json && json.checks && json.checks.alignment;
    let problem = '';
    if (r.code !== 0 && r.code !== 1) problem = `exit ${r.code}`;
    else if (r.ms >= 60000) problem = `took ${r.ms} ms, over the 60000 ms bound`;
    else if (!fs.existsSync(path.join(out, 'default-900.png'))) problem = 'no default-900.png';
    else if (!json) problem = 'no findings-default.json';
    else if (!alignment) problem = 'no alignment check in the findings JSON';
    else if (alignment.status !== 'measured') problem = `alignment is ${alignment.status}: ${alignment.reason}`;
    else if (!/^alignment width=900 fail=\d+ needs-review=\d+$/m.test(r.out) || r.out.includes('NOT measured')) {
      problem = 'stdout has no measured alignment line';
    }
    report('a large alignment group is measured in full and the run completes', problem === '',
      `${problem} ${show(r)}`);
  }

  {
    // The page tries to wrap the published measure() and drop the alignment
    // entry. The command runs the page code in a private scope, so the setter
    // never sees it and all six checks are measured.
    const page = path.join(tmp(), 'no-alignment.html');
    fs.writeFileSync(page, `<!doctype html><title>no alignment</title>
<script>
let wrapped;
Object.defineProperty(window, 'uiMeasure', {
  configurable: true,
  get() { return wrapped; },
  set(real) {
    wrapped = { measure(options) { const result = real.measure(options); delete result.checks.alignment; return result; } };
  },
});
</script>
<p>Fine.</p>`);
    const out = tmp();
    const r = measure([`file://${page}`, '--widths', '900', '--out', out]);
    const json = readJson(path.join(out, 'findings-default.json'));
    let problem = '';
    if (r.code !== 0) problem = `exit ${r.code}`;
    else if (r.out.includes('NOT measured')) problem = 'stdout says NOT measured';
    else if (!json) problem = 'no findings-default.json';
    else {
      const missing = CHECK_NAMES.filter((n) => !new RegExp(`^${n} width=900 fail=0 needs-review=0$`, 'm').test(r.out));
      const unmeasured = CHECK_NAMES.filter((n) => !json.checks[n] || json.checks[n].status !== 'measured');
      if (missing.length) problem = `no clean measured line for ${missing.join(', ')}`;
      else if (unmeasured.length) problem = `not measured in the JSON: ${unmeasured.join(', ')}`;
    }
    report('a page setter on window.uiMeasure cannot intercept measuring', problem === '', `${problem} ${show(r)}`);
  }

  {
    // An accessor on Object.prototype is inherited by any ordinary object,
    // including a scope object the command creates. One page wraps measure()
    // to erase every finding (a false clean exit 0), the other deletes a check
    // (an exit 2 with no output). The planted truncation must still be
    // reported and all six checks measured.
    const tampers = {
      'erases findings': 'for (const c of Object.values(result.checks)) c.findings = [];',
      'deletes a check': 'delete result.checks.truncation;',
    };
    for (const [label, tamper] of Object.entries(tampers)) {
      const page = path.join(tmp(), 'proto-setter.html');
      fs.writeFileSync(page, `<!doctype html><title>proto setter</title>
<script>
let wrapped;
Object.defineProperty(Object.prototype, 'uiMeasure', {
  configurable: true,
  get() { return wrapped; },
  set(real) {
    wrapped = { measure(options) { const result = real.measure(options); ${tamper} return result; }, onScreen: real.onScreen };
  },
});
</script>
<div style="display: flex; width: 600px;">
  <span id="lab-cut" style="flex: 0 0 80px; overflow: hidden; white-space: nowrap; text-overflow: ellipsis;">A label far too long to fit</span>
</div>`);
      const out = tmp();
      const r = measure([`file://${page}`, '--widths', '900', '--out', out]);
      const json = readJson(path.join(out, 'findings-default.json'));
      let problem = '';
      if (r.code !== 1) problem = `exit ${r.code}`;
      else if (!json) problem = 'no findings-default.json';
      else {
        const unmeasured = CHECK_NAMES.filter((n) => !json.checks[n] || json.checks[n].status !== 'measured');
        const fails = unmeasured.length ? 0
          : json.checks.truncation.findings.filter((f) => f.width === 900 && f.severity === 'fail').length;
        if (unmeasured.length) problem = `not measured in the JSON: ${unmeasured.join(', ')}`;
        else if (!json.checks.truncation.findings.some((f) => f.selectors.includes('#lab-cut'))) problem = 'no truncation finding for #lab-cut';
        else if (!new RegExp(`^truncation width=900 fail=${fails} needs-review=0$`, 'm').test(r.out)) {
          problem = `stdout has no truncation line with fail=${fails}`;
        }
      }
      report(`a page setter on Object.prototype.uiMeasure that ${label} cannot intercept measuring`, problem === '',
        `${problem} ${show(r)}`);
    }
  }

  {
    // The skip links come on screen under a forced focus and are probed away,
    // including the :focus-visible one after a mouse click elsewhere and the
    // one moved by #outer:focus-within. Each width is probed on its own page.
    const out = tmp();
    const r = measure([fixture('offscreen.html'), '--widths', '390,900', '--step', 'click:#menu-button', '--out', out]);
    const json = readJson(path.join(out, 'findings-default.json'));
    const expected = JSON.stringify(['#drawer', '#drawer-r', '#menu', '#notab']);
    let problem = '';
    if (r.code !== 1) problem = `exit ${r.code}`;
    else if (!json) problem = 'no findings-default.json';
    else if (!['default-390.png', 'default-900.png'].every((f) => fs.existsSync(path.join(out, f)))) problem = 'a PNG is missing';
    else {
      for (const width of [390, 900]) {
        const got = JSON.stringify(json.checks.clipping.findings.filter((f) => f.width === width).map((f) => f.selectors[0]).sort());
        if (got !== expected) problem += `width ${width} clipping is ${got}; `;
      }
      if (CHECK_NAMES.some((n) => json.checks[n].findings.some((f) => 'focusTarget' in f.values))) problem += 'a finding carries focusTarget';
    }
    report('off-screen page: only the menu, #notab and the two drawers fail clipping', problem === '', `${problem} ${show(r)}`);
  }

  {
    // Each skip link slides in by a transition a stylesheet cannot turn off
    // (inline or specific !important, a shadow :host rule) or by keyframes,
    // or is moved by its nav's :focus-within; read at the end, each is on
    // screen.
    const out = tmp();
    const r = measure([fixture('offscreen-animated.html'), '--widths', '900', '--out', out]);
    const json = readJson(path.join(out, 'findings-default.json'));
    const clipping = json ? json.checks.clipping.findings.map((f) => f.selectors[0]) : null;
    report('animated reveals and a nav:focus-within reveal pass the probe',
      (r.code === 0 || r.code === 1) && Array.isArray(clipping) && clipping.length === 0,
      `${show(r)} ${JSON.stringify(clipping)}`);
  }

  {
    // #nested's skip link is two open shadow roots deep; the probe walks the
    // target path through each root and forces focus on the link, which
    // brings the host on screen through its :host(:focus-within) rule.
    const out = tmp();
    const r = measure([fixture('offscreen-shadow.html'), '--widths', '900', '--out', out]);
    const json = readJson(path.join(out, 'findings-default.json'));
    const clipping = json ? json.checks.clipping.findings.map((f) => f.selectors[0]) : null;
    report('focus probe reaches a target inside shadow roots',
      r.code === 0 && Array.isArray(clipping) && !clipping.includes('#nested'),
      `${show(r)} ${JSON.stringify(clipping)}`);
  }

  {
    // #h's link sits in a top-level x-item of its shadow root after a nested
    // twin, so no path step can name it unambiguously. The finding goes out
    // without a focus target: the clipping fail stands and the run exits 1,
    // where a wrong path would make the probe exit 2 with no findings.
    const out = tmp();
    const r = measure([fixture('offscreen-shadow-ambiguous.html'), '--widths', '900', '--out', out]);
    const json = readJson(path.join(out, 'findings-default.json'));
    const clipping = json ? json.checks.clipping.findings : null;
    report('an ambiguous shadow target path leaves the clipping fail and exit 1',
      r.code === 1 && Array.isArray(clipping) && clipping.length === 1 && clipping[0].selectors[0] === '#h' &&
        clipping[0].severity === 'fail' && !('focusTarget' in clipping[0].values),
      `${show(r)} ${JSON.stringify(clipping)}`);
  }

  {
    // A scroll-driven animation on an ancestor, reversed, must not make the
    // settle step throw (assigning a number to its progress-based time). The
    // viewport is wider than the 3000 px the document animation parks #cand
    // away, or the clipping check would exempt it as intentionally hidden and
    // the probe would never run.
    const out = tmp();
    const r = measure([fixture('settle-scroll-driven.html'), '--widths', '3200', '--out', out]);
    report('focus probe exits 0 with a reversed scroll-driven animation', r.code === 0, show(r));
  }

  {
    // The focus step scrolls #far into view, leaving #above about 300 px over
    // the viewport, closer than one viewport, so only the scroll-aware top
    // bound keeps it quiet; #near-end sits inside the in-flow page's length.
    const page = path.join(tmp(), 'scrolled.html');
    fs.writeFileSync(page, `<!doctype html><title>scrolled</title>
<style>
  body { margin: 0; position: relative; }
  #above { position: absolute; top: 100px; left: 0; }
  #near-end { position: absolute; top: 2800px; left: 0; height: 40px; }
</style>
<div id="above">Above</div>
<div style="height: 1300px"></div>
<input id="far">
<div style="height: 1680px"></div>
<div id="near-end">Near the end</div>`);
    const out = tmp();
    const r = measure([`file://${page}`, '--widths', '900', '--step', 'focus:#far', '--out', out]);
    const json = readJson(path.join(out, 'findings-default.json'));
    const named = json ? json.checks.clipping.findings.filter((f) => f.selectors.some((s) => s === '#above' || s === '#near-end')) : [];
    report('a scrolling focus step keeps content above and near the end quiet',
      (r.code === 0 || r.code === 1) && !!json && named.length === 0, `${show(r)} ${JSON.stringify(named)}`);
  }

  {
    // addScriptTag fails on a page whose policy blocks inline scripts;
    // page.evaluate is not subject to it.
    const page = path.join(tmp(), 'csp.html');
    fs.writeFileSync(page, `<!doctype html><title>csp</title>
<meta http-equiv="Content-Security-Policy" content="script-src 'none'">
<p>Fine.</p>`);
    const out = tmp();
    const r = measure([`file://${page}`, '--widths', '900', '--out', out]);
    const missing = CHECK_NAMES.filter((n) => !new RegExp(`^${n} width=900 fail=0 needs-review=0$`, 'm').test(r.out));
    report('a CSP page that blocks inline scripts is measured', r.code === 0 && missing.length === 0, show(r));
  }

  {
    const out = tmp();
    const r = measure(['http://127.0.0.1:9/', '--widths', '900', '--out', out]);
    report('unreachable URL exits 2 and leaves nothing', r.code === 2 && r.ms < 10000 && isEmpty(out), show(r));
  }

  {
    const base = tmp();
    const out = path.join(base, 'a', 'b');
    const r = measure(['http://127.0.0.1:9/', '--widths', '900', '--out', out]);
    report('a failed run under a fresh nested --out leaves no directory',
      r.code === 2 && fs.readdirSync(base).length === 0, show(r));
  }

  {
    const out = tmp();
    const r = measure([fixture('alignment.html'), '--widths', '390,900', '--step', 'click:#nope', '--out', out]);
    report('missing step selector exits 2 and leaves nothing',
      r.code === 2 && r.ms < 10000 && isEmpty(out) && r.err.includes('click:#nope'), show(r));
  }
}

async function asyncTests() {
  {
    const server = http.createServer((req, res) => {
      const ok = req.url === '/ok';
      res.writeHead(ok ? 200 : 404, { 'content-type': 'text/html' });
      res.end(`<!doctype html><title>${ok ? 'ok' : 'missing'}</title><p>${ok ? 'Fine.' : 'Not found.'}</p>`);
    });
    await new Promise((up) => server.listen(0, '127.0.0.1', up));
    const base = `http://127.0.0.1:${server.address().port}`;
    const okOut = tmp();
    const ok = await runAsync([`${base}/ok`, '--widths', '390', '--out', okOut], { env: pwEnv });
    report('an HTTP 200 page measures', ok.code === 0 && fs.existsSync(path.join(okOut, 'findings-default.json')), show(ok));
    const out = tmp();
    const r = await runAsync([`${base}/missing`, '--widths', '390', '--out', out], { env: pwEnv });
    report('an HTTP 404 exits 2 and leaves nothing', r.code === 2 && isEmpty(out) && r.err.includes('404'), show(r));
    server.close();
  }

  {
    // A file that appears after the reservation's re-check, while a wait step
    // holds the run, makes publishing fail; the PNG already published is
    // removed again and the planted file is left as it was. The staging
    // directory appears only after the re-check, which makes this ordered.
    const out = tmp();
    const planted = path.join(out, 'findings-late.json');
    const running = runAsync([fixture('overflow-clean.html'), '--widths', '390', '--state', 'late', '--step', 'wait:4000', '--out', out], { env: pwEnv });
    let staged = false;
    for (let i = 0; i < 200 && !staged; i += 1) {
      staged = fs.readdirSync(out).some((n) => n.startsWith('.staging-late-'));
      if (!staged) await new Promise((t) => setTimeout(t, 50));
    }
    if (staged) fs.writeFileSync(planted, 'planted\n');
    const r = await running;
    report('a publish failure removes what it published',
      staged && r.code === 2 && r.err.includes('publishing')
        && JSON.stringify(fs.readdirSync(out)) === '["findings-late.json"]' && fs.readFileSync(planted, 'utf8') === 'planted\n',
      `${show(r)} ${JSON.stringify({ staged, files: fs.readdirSync(out) })}`);
  }

  {
    // Two runs of one state into one directory, with different pages: one
    // publishes and the other exits 2, whichever order they reach the
    // reservation in, and the files are all the winner's.
    const out = tmp();
    const urls = [fixture('overflow-clean.html'), fixture('alignment.html')];
    const results = await Promise.all(urls.map((url) => runAsync([url, '--widths', '390,900', '--state', 'race', '--out', out], { env: pwEnv })));
    const winners = results.map((r, i) => ({ r, i })).filter(({ r }) => r.code === 0 || r.code === 1);
    const losers = results.filter((r) => r.code === 2);
    const json = readJson(path.join(out, 'findings-race.json'));
    report('concurrent runs of one state leave one run\'s files',
      winners.length === 1 && losers.length === 1 && json && json.url === urls[winners[0].i]
        && JSON.stringify(fs.readdirSync(out).sort()) === '["findings-race.json","race-390.png","race-900.png"]',
      `${results.map(show).join(' ')} ${JSON.stringify(fs.readdirSync(out))}`);
  }
}

(async () => {
  const { reserveState, validateChecks } = await import(path.join(SCRIPTS, 'ui-measure-lib', 'cli.mjs'));
  const six = Object.fromEntries(CHECK_NAMES.map((n) => [n, { status: 'measured', reason: '', findings: [] }]));
  report('validateChecks: six measured is null', validateChecks(six, 900) === null);
  const { alignment, ...five } = six;
  report('validateChecks: a missing check is named',
    validateChecks(five, 900) === 'measuring failed at width 900: the page code returned no result for alignment');
  report('validateChecks: a not-measured check is named',
    validateChecks({ ...six, contrast: { status: 'not-measured', reason: 'x', findings: [] } }, 390)
      === 'measuring failed at width 390: the page code returned no result for contrast');

  {
    // A dead pid, no interference: taken over.
    const lock = path.join(tmp(), '.lock-x');
    fs.writeFileSync(lock, '999999\n');
    let threw = '';
    try {
      reserveState(lock, { pid: 5555, alive: (p) => p !== 999999 });
    } catch (e) { threw = e.message; }
    report('reserveState takes over a dead pid',
      threw === '' && fs.readFileSync(lock, 'utf8') === '5555\n' && !fs.existsSync(`${lock}.break`), threw);
  }

  {
    // A faster run takes it over between the read and the break: left alone.
    const lock = path.join(tmp(), '.lock-x');
    fs.writeFileSync(lock, '999999\n');
    let threw = '';
    try {
      reserveState(lock, { pid: 5555, alive: (p) => {
        if (p === 999999) { fs.writeFileSync(lock, '424242\n'); return false; }
        return true;
      } });
    } catch (e) { threw = e.message; }
    report('reserveState leaves a lock a faster run took over', threw.includes('being measured by another run')
      && !threw.includes('.break') && fs.readFileSync(lock, 'utf8') === '424242\n' && !fs.existsSync(`${lock}.break`), threw);
  }

  {
    // The pid is reused between the first liveness check and the break: the
    // lock's content is unchanged, so only the second alive() call protects it.
    const lock = path.join(tmp(), '.lock-x');
    fs.writeFileSync(lock, '999999\n');
    let threw = '';
    let calls = 0;
    try {
      reserveState(lock, { pid: 5555, alive: () => { calls += 1; return calls > 1; } });
    } catch (e) { threw = e.message; }
    report('reserveState leaves a lock whose pid was reused', threw.includes('being measured by another run')
      && fs.readFileSync(lock, 'utf8') === '999999\n' && !fs.existsSync(`${lock}.break`) && calls === 2, `${threw} calls=${calls}`);
  }

  {
    // A step-1 run wins between removal and re-create: left alone.
    const lock = path.join(tmp(), '.lock-x');
    fs.writeFileSync(lock, '999999\n');
    let threw = '';
    try {
      reserveState(lock, { pid: 5555, alive: (p) => p !== 999999,
        onBroken: () => fs.writeFileSync(lock, '434343\n') });
    } catch (e) { threw = e.message; }
    report('reserveState leaves a lock created between removal and re-create', threw.includes('being measured by another run')
      && !threw.includes('.break') && fs.readFileSync(lock, 'utf8') === '434343\n' && !fs.existsSync(`${lock}.break`), threw);
  }

  if (probe.code !== 3) await asyncTests();
  for (const d of temps) fs.rmSync(d, { recursive: true, force: true });
  process.exit(failed ? 1 : 0);
})();
