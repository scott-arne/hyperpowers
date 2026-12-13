/**
 * Render check for the frame template's card mockups.
 *
 * The visual companion guide tells the agent to put a mockup inside
 * `.card-image`. A wireframe there is several stacked blocks with small inline
 * heights, and the template once laid them out in one centred row and let
 * `.placeholder`'s page-sized padding override their heights. This test loads
 * the real template with a wireframe card in headless Chrome and measures
 * where the blocks land, which a string check on the CSS cannot show.
 *
 * Needs a headless Chrome; prints SKIP when none is found or it cannot start
 * (in a sandbox, for one).
 */

const { spawnSync } = require('child_process');
const fs = require('fs');
const os = require('os');
const path = require('path');
const assert = require('assert');

const REPO_ROOT = path.join(__dirname, '../..');
const TEMPLATE = path.join(REPO_ROOT, 'skills/brainstorming/scripts/frame-template.html');

const CONTENT = `
<div class="cards">
  <div class="card" data-choice="a">
    <div class="card-image" id="wire">
      <div class="placeholder" id="header" style="height: 18px;">Header</div>
      <div id="row" style="display: flex; gap: 4px;">
        <div class="placeholder" id="left" style="flex: 1; height: 60px;">Left pane</div>
        <div class="placeholder" id="right" style="flex: 2; height: 60px;">Right pane</div>
      </div>
      <div class="placeholder" id="bar" style="height: 14px;">Bar</div>
      <div class="placeholder" id="footer" style="height: 14px;">Footer</div>
    </div>
    <div class="card-body"><h3>Split</h3></div>
  </div>
  <div class="card" data-choice="b">
    <div class="card-image" id="single"><div class="placeholder" id="lone">Image</div></div>
    <div class="card-body"><h3>Single</h3></div>
  </div>
</div>
<script>
  window.addEventListener('load', () => {
    const box = id => {
      const r = document.getElementById(id).getBoundingClientRect();
      return { top: r.top, bottom: r.bottom, left: r.left, right: r.right, width: r.width, height: r.height };
    };
    const out = {};
    for (const id of ['wire', 'header', 'row', 'left', 'right', 'bar', 'footer', 'single', 'lone']) out[id] = box(id);
    const pre = document.createElement('pre');
    pre.id = 'layout-result';
    pre.textContent = JSON.stringify(out);
    document.body.appendChild(pre);
  });
</script>
`;

function findChrome() {
  const candidates = [
    process.env.CHROME_BIN,
    '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',
    'google-chrome',
    'chromium',
    'chromium-browser'
  ].filter(Boolean);
  for (const c of candidates) {
    if (path.isAbsolute(c)) {
      if (fs.existsSync(c)) return c;
    } else if (spawnSync('sh', ['-c', `command -v "${c}"`]).status === 0) {
      return c;
    }
  }
  return null;
}

function render(chrome, dir) {
  const page = path.join(dir, 'page.html');
  const template = fs.readFileSync(TEMPLATE, 'utf-8');
  assert(template.includes('<!-- CONTENT -->'), 'template has no CONTENT marker');
  fs.writeFileSync(page, template.replace('<!-- CONTENT -->', CONTENT));
  const res = spawnSync(chrome, [
    '--headless=new', '--disable-gpu', '--no-first-run', '--hide-scrollbars',
    `--user-data-dir=${path.join(dir, 'chrome')}`,
    '--window-size=1100,800', '--virtual-time-budget=5000',
    '--dump-dom', `file://${page}`
  ], { encoding: 'utf-8', timeout: 30000 });
  const m = /<pre id="layout-result">([^<]*)<\/pre>/.exec(res.stdout || '');
  return { layout: m ? JSON.parse(m[1]) : null, stderr: (res.stderr || '').slice(0, 200) };
}

const NEAR = 1.5;

function main() {
  const chrome = findChrome();
  if (!chrome) {
    console.log('SKIP: no Chrome found');
    return;
  }
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'card-layout-'));
  let result;
  try {
    result = render(chrome, dir);
  } finally {
    fs.rmSync(dir, { recursive: true, force: true });
  }
  if (!result.layout) {
    console.log(`SKIP: Chrome cannot start or did not render (${result.stderr})`);
    return;
  }
  const L = result.layout;
  let failed = 0;
  function check(name, fn) {
    try {
      fn();
      console.log(`  PASS: ${name}`);
    } catch (e) {
      failed++;
      console.log(`  FAIL: ${name}\n    ${e.message}`);
    }
  }

  console.log('card-layout: a wireframe inside .card-image');

  check('stacked blocks run top to bottom', () => {
    const order = ['header', 'row', 'bar', 'footer'];
    for (let i = 1; i < order.length; i++) {
      const prev = L[order[i - 1]];
      const cur = L[order[i]];
      assert(cur.top >= prev.bottom - NEAR,
        `${order[i]} top ${cur.top} is above ${order[i - 1]} bottom ${prev.bottom}`);
    }
  });

  check('every block stays inside the card image', () => {
    for (const id of ['header', 'row', 'left', 'right', 'bar', 'footer']) {
      const b = L[id];
      assert(b.left >= L.wire.left - NEAR && b.right <= L.wire.right + NEAR,
        `${id} spans ${b.left}..${b.right}, image spans ${L.wire.left}..${L.wire.right}`);
      assert(b.bottom <= L.wire.bottom + NEAR,
        `${id} bottom ${b.bottom} is below image bottom ${L.wire.bottom}`);
    }
  });

  check('full-width blocks take the image width', () => {
    for (const id of ['header', 'row', 'bar', 'footer']) {
      assert(L[id].width >= L.wire.width * 0.9,
        `${id} is ${L[id].width}px wide in a ${L.wire.width}px image`);
    }
  });

  check('inline heights are kept', () => {
    for (const [id, h] of [['header', 18], ['left', 60], ['right', 60], ['bar', 14], ['footer', 14]]) {
      assert(Math.abs(L[id].height - h) <= NEAR, `${id} is ${L[id].height}px high, inline height ${h}px`);
    }
  });

  check('a nested flex row still lays its panes side by side', () => {
    assert(Math.abs(L.left.top - L.right.top) <= NEAR, `panes start at ${L.left.top} and ${L.right.top}`);
    assert(L.left.right <= L.right.left + NEAR, `left pane ends at ${L.left.right}, right starts at ${L.right.left}`);
    assert(L.right.width > L.left.width, 'flex: 2 pane is not wider than flex: 1 pane');
  });

  console.log('card-layout: a single block inside .card-image');

  check('a lone block fills the card image', () => {
    assert(L.lone.width >= L.single.width * 0.9, `lone block is ${L.lone.width}px wide in ${L.single.width}px`);
    assert(L.lone.height >= L.single.height * 0.8, `lone block is ${L.lone.height}px high in ${L.single.height}px`);
  });

  if (failed) {
    console.log(`card-layout: ${failed} check(s) failed`);
    process.exit(1);
  }
  console.log('card-layout: all checks passed');
}

main();
