/**
 * Render checks for ui-measure's in-page measurement code.
 *
 * Each fixture page holds planted defects beside clean controls.
 * The test inlines `in-page.js` and a small runner into a temporary copy of
 * the page and renders it in headless Chrome inside an iframe of the given
 * width and 900 px high, because Chrome will not size a headless window below
 * 500 px. The runner posts its JSON to the host page, which writes it into
 * `<pre id="ui-measure-result">` for the dumped DOM.
 * The runner waits for `load` and `document.fonts.ready`, as the ui-measure
 * command does, so a defect a page adds on load is measured.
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
const IN_PAGE = path.join(REPO_ROOT, 'skills/developing-user-interfaces/scripts/ui-measure-lib/in-page.js');
const FIXTURES = path.join(__dirname, 'fixtures');

const CHECKS = ['alignment', 'truncation', 'clipping', 'page-overflow', 'contrast', 'leaked-values'];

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

// The runner always reports, with an `error` when measurement throws (a
// missing script, for one), so a host page without a result means Chrome did
// not render rather than that the code under test failed. It also reports
// what the page's own global `round2` returns after injection, so a test can
// see whether in-page.js replaced a page function of the same name, and the
// page's scroll offsets before and after measurement, so a test can see that
// measurement leaves the page where it found it. A fixture that defines
// `uiTestFacts` gets its return value reported as `facts`, read before
// measurement, so a test can check what the layout actually is. With a
// non-empty `probe` (an array of selectors) it also reports what
// uiMeasure.onScreen says of them.
function runner(scope, probe) {
  return `
(function () {
  function report(value) {
    parent.postMessage(JSON.stringify(value), '*');
  }
  function run() {
    document.fonts.ready.then(function () {
      try {
        var pageRound2 = typeof round2 === 'function' ? String(round2()) : null;
        var scrollBefore = [scrollX, scrollY];
        var facts = typeof uiTestFacts === 'function' ? uiTestFacts() : null;
        var result = uiMeasure.measure({ scope: ${JSON.stringify(scope)} });
        var out = { viewport: [innerWidth, innerHeight], pageRound2: pageRound2, result: result,
          scrollBefore: scrollBefore, scrollAfter: [scrollX, scrollY], facts: facts };
        var probe = ${JSON.stringify(probe)};
        if (probe.length) out.onScreen = uiMeasure.onScreen(probe);
        report(out);
      } catch (e) {
        report({ error: String((e && e.stack) || e) });
      }
    });
  }
  if (document.readyState === 'complete') run(); else window.addEventListener('load', run);
})();
`;
}

function unescapeText(s) {
  return s.replace(/&lt;/g, '<').replace(/&gt;/g, '>').replace(/&nbsp;/g, ' ').replace(/&amp;/g, '&');
}

function render(chrome, dir, fixture, width, scope, probe = []) {
  const inPage = fs.existsSync(IN_PAGE) ? fs.readFileSync(IN_PAGE, 'utf-8') : '';
  assert(!inPage.includes('</script'), 'in-page.js contains </script, which cannot be inlined');
  const html = fs.readFileSync(path.join(FIXTURES, fixture), 'utf-8');
  assert(html.includes('</body>'), `${fixture} has no </body>`);
  fs.writeFileSync(path.join(dir, fixture), html.replace('</body>',
    () => `<script>${inPage}</script>\n<script>${runner(scope, probe)}</script>\n</body>`));
  const host = path.join(dir, `host-${fixture}`);
  fs.writeFileSync(host, `<!doctype html>
<html><body style="margin: 0;">
<iframe src="${fixture}" width="${width}" height="900" style="display: block; border: 0;"></iframe>
<script>
  addEventListener('message', function (e) {
    var pre = document.createElement('pre');
    pre.id = 'ui-measure-result';
    pre.textContent = e.data;
    document.body.appendChild(pre);
  });
</script>
</body></html>
`);
  const res = spawnSync(chrome, [
    '--headless=new', '--disable-gpu', '--no-first-run', '--hide-scrollbars',
    `--user-data-dir=${path.join(dir, 'chrome')}`,
    `--window-size=${Math.max(width, 500) + 100},1000`, '--virtual-time-budget=5000',
    '--dump-dom', `file://${host}`
  ], { encoding: 'utf-8', timeout: 30000 });
  const m = /<pre id="ui-measure-result">([^<]*)<\/pre>/.exec(res.stdout || '');
  return { out: m ? JSON.parse(unescapeText(m[1])) : null, stderr: (res.stderr || '').slice(0, 200) };
}

function main() {
  const chrome = findChrome();
  if (!chrome) {
    console.log('SKIP: no Chrome found');
    return;
  }
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'ui-measure-in-page-'));
  const cache = new Map();
  function renderChecked(fixture, width, scope = null, probe = []) {
    const key = `${fixture}|${width}|${scope}|${JSON.stringify(probe)}`;
    if (!cache.has(key)) cache.set(key, render(chrome, dir, fixture, width, scope, probe));
    const { out, stderr } = cache.get(key);
    assert(out, `${fixture} did not render (${stderr})`);
    assert(!out.error, `measurement threw: ${out.error}`);
    assert.strictEqual(out.viewport[0], width, `${fixture} rendered ${out.viewport[0]} px wide, not ${width}`);
    return out;
  }
  const measure = (fixture, width, scope = null) => renderChecked(fixture, width, scope).result.checks;
  const findings = (checks, name) => checks[name].findings;
  const names = (f, selector) => f.selectors.includes(selector);
  // The element or a descendant addressed through it.
  const namesWithin = (f, id) => f.selectors.some(s => s === id || s.startsWith(id + ' '));
  const show = list => JSON.stringify(list.map(f => [f.check, f.selectors]));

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

  try {
    const first = render(chrome, dir, 'overflow-clean.html', 390, null);
    if (!first.out) {
      console.log(`SKIP: Chrome cannot start or did not render (${first.stderr})`);
      return;
    }
    cache.set('overflow-clean.html|390|null|[]', first);

    console.log('in-page: checks on planted defects and clean controls');

    check('alignment: a 4 px low input is found', () => {
      const list = findings(measure('alignment.html', 900), 'alignment');
      const hit = list.find(f => f.severity === 'fail' && names(f, '#in-b'));
      assert(hit, `no fail finding names #in-b: ${show(list)}`);
      assert(Math.abs(hit.values.distance - 4) <= 0.5, `distance ${hit.values.distance}, expected about 4`);
      assert(/ is [\d.]+px lower than #in-a in a row/.test(hit.message), `message: ${hit.message}`);
    });

    check('alignment: a 4 px shifted column input is found and worded', () => {
      const list = findings(measure('alignment.html', 900), 'alignment');
      const hit = list.find(f => f.severity === 'fail' && names(f, '#in-f'));
      assert(hit, `no fail finding names #in-f: ${show(list)}`);
      assert(/^#in-f is [\d.]+px right of #in-e in a column/.test(hit.message), `message: ${hit.message}`);
    });

    check('alignment: the clean row is quiet', () => {
      const list = findings(measure('alignment.html', 900), 'alignment');
      const clean = ['#in-c', '#in-d', '#btn-good'];
      const hits = list.filter(f => f.selectors.some(s => clean.includes(s) || s.startsWith('#row-good')));
      assert.strictEqual(hits.length, 0, `findings name a child of #row-good: ${show(hits)}`);
    });

    check('alignment: a pair found by its parent and its flex container is reported once', () => {
      const list = findings(measure('alignment.html', 900), 'alignment')
        .filter(f => names(f, '#in-a') && names(f, '#in-b'));
      assert.strictEqual(list.length, 1, `findings naming #in-a and #in-b: ${show(list)}`);
    });

    check('alignment: a button 3 px below inputs in .field wrappers is found', () => {
      const list = findings(measure('alignment-fields.html', 900), 'alignment');
      const hit = list.find(f => names(f, '#low-btn') && (names(f, '#low-a') || names(f, '#low-b')));
      assert(hit, `no finding names #low-btn and an input: ${show(list)}`);
      assert.strictEqual(hit.severity, 'fail');
      assert(Math.abs(hit.values.distance - 3) <= 0.5, `distance ${hit.values.distance}, expected about 3`);
      assert(/^#low-btn is [\d.]+px lower than #low-[ab] in a row/.test(hit.message), `message: ${hit.message}`);
      const others = list.filter(f => namesWithin(f, '#form-low') || f.selectors.some(s => s.startsWith('#low-')))
        .filter(f => !names(f, '#low-btn'));
      assert.strictEqual(others.length, 0, `findings in the row not naming the button: ${show(others)}`);
    });

    check('alignment: the aligned row of .field wrappers is quiet', () => {
      const list = findings(measure('alignment-fields.html', 900), 'alignment')
        .filter(f => f.selectors.some(s => s.startsWith('#good-') || s.startsWith('#form-good')));
      assert.strictEqual(list.length, 0, `findings in #form-good: ${show(list)}`);
    });

    check('alignment: text and a control under one flex row are not paired', () => {
      const list = findings(measure('alignment-fields.html', 900), 'alignment')
        .filter(f => names(f, '#kind-note') || names(f, '#kind-input'));
      assert.strictEqual(list.length, 0, `findings: ${show(list)}`);
    });

    check('alignment: stacked cards do not pair a heading with a paragraph', () => {
      const list = findings(measure('alignment-card-grid.html', 390), 'alignment')
        .filter(f => f.selectors.some(s => s.startsWith('#cards')));
      // A heading and the paragraph of its own card are siblings, found by
      // their parent; only a pair across two cards is the cross-wrapper case.
      const card = s => s.match(/div\.card:nth-of-type\(\d+\)/)[0];
      const mixed = list.filter(f => f.selectors.some(s => /\bh3\b/.test(s)) && f.selectors.some(s => /\bp\b/.test(s))
        && card(f.selectors[0]) !== card(f.selectors[1]));
      assert.strictEqual(mixed.length, 0, `findings pairing an h3 and a p across cards: ${show(mixed)}`);
    });

    check('alignment: a low input in a wrapped form row is still found', () => {
      const list = findings(measure('alignment-card-grid.html', 390), 'alignment')
        .filter(f => f.severity === 'fail' && names(f, '#wrap-b') && names(f, '#wrap-a'));
      assert.strictEqual(list.length, 1, `fail findings naming #wrap-a and #wrap-b: ${show(list)}`);
    });

    check('alignment: an img and an svg in different wrappers of one flex row are paired', () => {
      const list = findings(measure('alignment-images.html', 390), 'alignment')
        .filter(f => names(f, '#logo') && names(f, '#icon'));
      assert.strictEqual(list.length, 1, `findings naming #logo and #icon: ${show(list)}`);
      assert.strictEqual(list[0].severity, 'fail');
      assert.strictEqual(list[0].values.distance, 3);
    });

    check('alignment: an svg and an img in stacked cards are quiet', () => {
      const list = findings(measure('alignment-images.html', 390), 'alignment')
        .filter(f => f.selectors.some(s => s.startsWith('#cards')));
      assert.strictEqual(list.length, 0, `findings in #cards: ${show(list)}`);
    });

    check('truncation: label cut in a .field whose flex row has room is found', () => {
      const list = findings(measure('truncation-fields.html', 900), 'truncation');
      const hit = list.find(f => f.selectors[0] === '#lab-room');
      assert(hit, `no truncation finding names #lab-room: ${show(list)}`);
      assert(hit.values.room >= hit.values.overflow, `room ${hit.values.room} < overflow ${hit.values.overflow}`);
    });

    check('truncation: label cut in a .field whose flex row is full is quiet', () => {
      const list = findings(measure('truncation-fields.html', 900), 'truncation').filter(f => names(f, '#lab-full'));
      assert.strictEqual(list.length, 0, `truncation findings: ${show(list)}`);
    });

    check('truncation: label cut in a .field in an auto grid track with room is found', () => {
      const list = findings(measure('truncation-fields.html', 900), 'truncation');
      assert(list.some(f => names(f, '#lab-grid-auto')), `no truncation finding names #lab-grid-auto: ${show(list)}`);
    });

    check('truncation: label cut in a .field in a fixed grid track is quiet', () => {
      const list = findings(measure('truncation-fields.html', 900), 'truncation').filter(f => names(f, '#lab-grid-fixed'));
      assert.strictEqual(list.length, 0, `truncation findings: ${show(list)}`);
    });

    for (const [id, what] of [['#title-width', 'an explicit width'], ['#title-basis', 'flex: none and a set basis'],
      ['#title-max', 'a max-width it has reached'], ['#title-grid', 'an explicit width in an auto grid track']]) {
      check(`truncation: ellipsis in a card with ${what} is quiet`, () => {
        const list = findings(measure('truncation-fixed.html', 1440), 'truncation').filter(f => names(f, id));
        assert.strictEqual(list.length, 0, `truncation findings: ${show(list)}`);
      });
    }

    check('truncation: cut title in a card under a max-width it has not reached is found', () => {
      const list = findings(measure('truncation-fixed.html', 1440), 'truncation');
      const hit = list.find(f => f.selectors[0] === '#title-grow');
      assert(hit, `no truncation finding names #title-grow: ${show(list)}`);
      assert(hit.values.container, `finding does not name a container: ${show([hit])}`);
    });

    check('truncation: room in a wrapper and in its row that only together cover the cut is found', () => {
      const list = findings(measure('truncation-combined.html', 900), 'truncation');
      const hit = list.find(f => f.selectors[0] === '#lab-sum');
      assert(hit, `no truncation finding names #lab-sum: ${show(list)}`);
      assert(hit.values.room >= hit.values.overflow, `room ${hit.values.room} < overflow ${hit.values.overflow}`);
    });

    for (const [id, what] of [['#lab-short', 'falls short together'],
      ['#lab-capped', 'falls short once the wrapper\'s max-width caps its growth']]) {
      check(`truncation: room in a wrapper and its row that ${what} is quiet`, () => {
        const list = findings(measure('truncation-combined.html', 900), 'truncation').filter(f => names(f, id));
        assert.strictEqual(list.length, 0, `truncation findings: ${show(list)}`);
      });
    }

    check('truncation: label truncated with room', () => {
      const list = findings(measure('truncation.html', 900), 'truncation');
      assert(list.some(f => names(f, '#lab-bad')), `no finding names #lab-bad: ${show(list)}`);
    });

    check('truncation: label truncated in a full parent is quiet', () => {
      const list = findings(measure('truncation.html', 900), 'truncation');
      assert(!list.some(f => names(f, '#lab-full')), `a finding names #lab-full: ${show(list)}`);
    });

    check('truncation: child-text label with room is truncation, not clipping', () => {
      const checks = measure('truncation.html', 900);
      const cut = findings(checks, 'truncation');
      assert(cut.some(f => f.selectors[0] === '#kid-room'), `no truncation finding names #kid-room: ${show(cut)}`);
      const clipped = findings(checks, 'clipping').filter(f => namesWithin(f, '#kid-room'));
      assert.strictEqual(clipped.length, 0, `clipping findings: ${show(clipped)}`);
    });

    check('truncation: child-text label in a full parent is quiet', () => {
      const checks = measure('truncation.html', 900);
      const list = ['truncation', 'clipping'].flatMap(name => findings(checks, name))
        .filter(f => namesWithin(f, '#kid-full'));
      assert.strictEqual(list.length, 0, `findings: ${show(list)}`);
    });

    check('truncation: active line clamp with room is found', () => {
      const list = findings(measure('truncation.html', 900), 'truncation');
      assert(list.some(f => names(f, '#clamp-on')), `no truncation finding names #clamp-on: ${show(list)}`);
    });

    check('truncation: line clamp with overflow visible is quiet', () => {
      const list = findings(measure('truncation.html', 900), 'truncation').filter(f => namesWithin(f, '#clamp-off'));
      assert.strictEqual(list.length, 0, `truncation findings: ${show(list)}`);
    });

    check('clipping: menu cut by an overflow-hidden card', () => {
      const list = findings(measure('clipping.html', 900), 'clipping');
      assert(list.some(f => names(f, '#menu-clipped')), `no finding names #menu-clipped: ${show(list)}`);
      assert(!list.some(f => names(f, '#menu-ok')), `a finding names #menu-ok: ${show(list)}`);
    });

    check('clipping: absolute menu past the viewport bottom', () => {
      const list = findings(measure('clipping.html', 900), 'clipping');
      assert(list.some(f => names(f, '#menu-below')), `no finding names #menu-below: ${show(list)}`);
    });

    check('clipping: content inside a scrolling body does not lengthen the page', () => {
      const list = findings(measure('flowend-body.html', 900), 'clipping').filter(f => f.selectors[0] === '#past');
      assert.strictEqual(list.length, 1, show(list));
      assert.strictEqual(list[0].severity, 'fail');
    });
    check('flowend: a body taller than the viewport seeds the page end', () => {
      const list = findings(measure('flowend-body-tall.html', 900), 'clipping');
      assert.deepStrictEqual(list.filter(f => f.selectors[0] === '#past'), [], show(list));
      const beyond = list.filter(f => f.selectors[0] === '#beyond');
      assert.strictEqual(beyond.length, 1, show(list));
      assert.strictEqual(beyond[0].severity, 'fail');
    });
    check('clipping: a body clipped only horizontally does not end the page at its box', () => {
      const list = findings(measure('flowend-body-xclip.html', 900), 'clipping').filter(f => f.selectors[0] === '#past');
      assert.deepStrictEqual(list, []);
    });
    check("clipping: an inner scroller's own rect lengthens the page", () => {
      const list = findings(measure('flowend-scroller.html', 900), 'clipping').filter(f => f.selectors[0] === '#below');
      assert.deepStrictEqual(list, []);
    });

    // Each case wants exactly one finding: the inline child cut by the card.
    for (const [card, kid, what] of [['#card-ell', '#ell-kid', 'ellipsis'], ['#card-clamp', '#clamp-kid', 'line clamp']]) {
      check(`clipping: inline child under an inactive ${what} is cut by the card`, () => {
        const checks = measure('clipping.html', 900);
        const list = findings(checks, 'clipping').filter(f => namesWithin(f, card));
        assert.strictEqual(list.length, 1, `clipping findings: ${show(list)}`);
        assert.deepStrictEqual(list[0].selectors, [kid, card]);
        const cut = findings(checks, 'truncation').filter(f => namesWithin(f, card));
        assert.strictEqual(cut.length, 0, `truncation findings: ${show(cut)}`);
      });
    }

    for (const [card, what] of [['#card-bleed', 'text as its own children'], ['#card-bleed-kid', 'text in a child element']]) {
      check(`clipping: a full-bleed banner cut only in its padding (${what}) is quiet`, () => {
        const list = findings(measure('clipping-bleed.html', 900), 'clipping').filter(f => namesWithin(f, card));
        assert.strictEqual(list.length, 0, `clipping findings: ${show(list)}`);
      });
    }

    check('clipping: a full-bleed banner whose text passes the card is found', () => {
      const list = findings(measure('clipping-bleed.html', 900), 'clipping').filter(f => namesWithin(f, '#card-bleed-cut'));
      assert.strictEqual(list.length, 1, `clipping findings: ${show(list)}`);
      assert.deepStrictEqual(list[0].selectors, ['#bleed-cut', '#card-bleed-cut']);
      const left = list[0].values.overflow.left;
      assert(Math.abs(left - 8) <= 1, `left overflow ${left}, expected about 8 (the text, not the 12 px border box)`);
    });

    check('clipping: scrolling panel is quiet', () => {
      const list = findings(measure('scroll.html', 900), 'clipping');
      assert.strictEqual(list.length, 0, `clipping findings: ${show(list)}`);
    });

    check('clipping: scrolling list inside an overflow-hidden card is quiet', () => {
      const list = findings(measure('scroll.html', 900), 'clipping').filter(f => namesWithin(f, '#card') || namesWithin(f, '#list'));
      assert.strictEqual(list.length, 0, `clipping findings: ${show(list)}`);
    });

    check('clipping: long page below the fold is quiet', () => {
      const list = findings(measure('tall.html', 900), 'clipping');
      assert.strictEqual(list.length, 0, `clipping findings: ${show(list)}`);
    });

    check('hidden content is quiet', () => {
      const checks = measure('hidden.html', 900);
      const list = CHECKS.flatMap(name => findings(checks, name));
      assert.strictEqual(list.length, 0, `findings: ${show(list)}`);
    });

    check('page-overflow names the banner', () => {
      const list = findings(measure('overflow.html', 390), 'page-overflow');
      assert.strictEqual(list.length, 1, `page-overflow findings: ${show(list)}`);
      assert.strictEqual(list[0].selectors[0], '#banner');
    });

    check('page-overflow: fitting page is quiet', () => {
      const entry = measure('overflow-clean.html', 390)['page-overflow'];
      assert.strictEqual(entry.status, 'measured');
      assert.strictEqual(entry.findings.length, 0, `page-overflow findings: ${show(entry.findings)}`);
    });

    check('page-overflow: an in-scope element is found past a farther out-of-scope one', () => {
      const list = findings(measure('overflow-scoped.html', 390, '#inside'), 'page-overflow');
      assert.strictEqual(list.length, 1, `page-overflow findings: ${show(list)}`);
      assert.strictEqual(list[0].selectors[0], '#wide-in');
    });

    check('page-overflow: a scope holding neither wide element is quiet', () => {
      const list = findings(measure('overflow-scoped.html', 390, '#neither'), 'page-overflow');
      assert.strictEqual(list.length, 0, `page-overflow findings: ${show(list)}`);
    });

    check('page-overflow: unscoped names the furthest element', () => {
      const list = findings(measure('overflow-scoped.html', 390), 'page-overflow');
      assert.strictEqual(list.length, 1, `page-overflow findings: ${show(list)}`);
      assert.strictEqual(list[0].selectors[0], '#wide-out');
    });

    check('page globals with helper names neither break injection nor change', () => {
      const out = renderChecked('globals.html', 900);
      const list = findings(out.result.checks, 'truncation');
      assert(list.some(f => names(f, '#lab-bad')), `no truncation finding names #lab-bad: ${show(list)}`);
      assert.strictEqual(out.pageRound2, 'page', `the page's round2() returned ${out.pageRound2}`);
    });

    check('selectors: twin buttons get distinct selectors', () => {
      const list = findings(measure('selectors.html', 900), 'truncation');
      assert.strictEqual(list.length, 2, `truncation findings: ${show(list)}`);
      assert.notStrictEqual(list[0].selectors[0], list[1].selectors[0]);
    });

    check('scope limits the search', () => {
      const checks = measure('alignment.html', 900, '#row-good');
      const list = Object.keys(checks).flatMap(name => findings(checks, name));
      assert.strictEqual(list.length, 0, `findings: ${show(list)}`);
    });

    check('defect added on load is measured', () => {
      const list = findings(measure('late.html', 900), 'truncation');
      assert(list.some(f => names(f, '#lab-late')), `no truncation finding names #lab-late: ${show(list)}`);
    });

    check('contrast: 3:1 body text fails', () => {
      const list = findings(measure('contrast.html', 900), 'contrast');
      const hit = list.find(f => names(f, '#low'));
      assert(hit, `no finding names #low: ${show(list)}`);
      assert.strictEqual(hit.severity, 'fail');
      assert(Math.abs(hit.values.ratio - 3.0) <= 0.05, `ratio ${hit.values.ratio}, expected about 3.0`);
    });

    for (const [id, what] of [['#large-ok', 'large text at 3.2:1'], ['#bold-ok', 'bold 19 px text at 3.2:1']]) {
      check(`contrast: ${what} passes`, () => {
        const list = findings(measure('contrast.html', 900), 'contrast').filter(f => namesWithin(f, id));
        assert.strictEqual(list.length, 0, `contrast findings: ${show(list)}`);
      });
    }

    check('contrast: text over an image needs review', () => {
      const list = findings(measure('contrast.html', 900), 'contrast').filter(f => names(f, '#on-image'));
      assert.strictEqual(list.length, 1, `contrast findings: ${show(list)}`);
      assert.strictEqual(list[0].severity, 'needs-review');
    });

    for (const [id, what] of [['#hero', 'positioned sibling image'], ['#over-overlay', 'positioned opaque overlay']]) {
      check(`contrast: text over a ${what} needs review`, () => {
        const list = findings(measure('contrast.html', 900), 'contrast').filter(f => names(f, id));
        assert.strictEqual(list.length, 1, `contrast findings: ${show(list)}`);
        assert.strictEqual(list[0].severity, 'needs-review', `got ${JSON.stringify(list[0].values)}`);
      });
    }

    for (const [id, what] of [['#hero-below', 'below the fold'], ['#hero-right', 'below and right of the viewport']]) {
      check(`contrast: text over a positioned sibling image ${what} needs review`, () => {
        const list = findings(measure('contrast-below-fold.html', 900), 'contrast').filter(f => names(f, id));
        assert.strictEqual(list.length, 1, `contrast findings: ${show(list)}`);
        assert.strictEqual(list[0].severity, 'needs-review', `got ${JSON.stringify(list[0].values)}`);
      });
    }

    for (const [id, what] of [
      ['#pseudo-hero', "an ancestor's ::before background image"],
      ['#quiet-hero', 'a pointer-events: none image'],
      ['#partial', 'an image under only part of the line'],
      ['#scrim-hero', "an ancestor's ::before translucent color scrim"],
      ['#layer-card', "a pointer-events: none sibling's ::before color layer"]
    ]) {
      check(`contrast: text over ${what} needs review`, () => {
        const list = findings(measure('contrast-underlay.html', 900), 'contrast').filter(f => names(f, id));
        assert.strictEqual(list.length, 1, `contrast findings: ${show(list)}`);
        assert.strictEqual(list[0].severity, 'needs-review', `got ${JSON.stringify(list[0].values)}`);
      });
    }

    check('contrast: a button label beside its icon is measured and passes', () => {
      const checks = measure('contrast-underlay.html', 900);
      assert.strictEqual(checks.contrast.status, 'measured');
      const list = findings(checks, 'contrast').filter(f => namesWithin(f, '#icon-button'));
      assert.strictEqual(list.length, 0, `contrast findings: ${show(list)}`);
    });

    check('contrast: a static ::before icon does not put its label under review', () => {
      const list = findings(measure('contrast-pseudo.html', 900), 'contrast').filter(f => names(f, '#icon-btn'));
      assert.deepStrictEqual(list, []);
    });

    check('contrast: a static ::before whose paint leaves its box still puts its label under review', () => {
      for (const id of ['#shadow-btn', '#margin-btn', '#tshadow-btn', '#outline-btn']) {
        const list = findings(measure('contrast-pseudo.html', 900), 'contrast').filter(f => names(f, id));
        assert.strictEqual(list.length, 1, show(list));
        assert.strictEqual(list[0].severity, 'needs-review');
      }
    });

    check('contrast: a static ::before with offset-path puts its label under review', () => {
      const list = findings(measure('contrast-offset-path.html', 900), 'contrast').filter(f => names(f, '#path-btn'));
      assert.strictEqual(list.length, 1, show(list));
      assert.strictEqual(list[0].severity, 'needs-review');
    });

    check('contrast: an empty ::before with an inherited text-shadow does not put its label under review', () => {
      const list = findings(measure('contrast-pseudo.html', 900), 'contrast').filter(f => names(f, '#inherit-btn'));
      assert.deepStrictEqual(list, []);
    });

    check('contrast: a ::before with empty content and alternative text does not put its label under review', () => {
      for (const id of ['#alt-btn', '#multi-btn']) {
        const list = findings(measure('contrast-pseudo.html', 900), 'contrast').filter(f => names(f, id));
        assert.deepStrictEqual(list, [], id);
      }
    });

    check('contrast: a ::before drawing a counter with an inherited text-shadow still puts its label under review', () => {
      const list = findings(measure('contrast-pseudo.html', 900), 'contrast').filter(f => names(f, '#counter-btn'));
      assert.strictEqual(list.length, 1, show(list));
    });

    check('contrast: a ::before drawing a quotation mark with an inherited text-shadow still puts its label under review', () => {
      const list = findings(measure('contrast-pseudo.html', 900), 'contrast').filter(f => names(f, '#quote-btn'));
      assert.strictEqual(list.length, 1, show(list));
    });

    check('contrast: a ::before with no-open-quote and an inherited text-shadow does not put its label under review', () => {
      const list = findings(measure('contrast-pseudo.html', 900), 'contrast').filter(f => names(f, '#noquote-btn'));
      assert.deepStrictEqual(list, []);
    });

    check('contrast: a ::before with close-quote and an inherited text-shadow still puts its label under review', () => {
      const list = findings(measure('contrast-pseudo.html', 900), 'contrast').filter(f => names(f, '#closequote-btn'));
      assert.strictEqual(list.length, 1, show(list));
    });

    check('contrast: a ::before with no-close-quote and an inherited text-shadow does not put its label under review', () => {
      const list = findings(measure('contrast-pseudo.html', 900), 'contrast').filter(f => names(f, '#noclosequote-btn'));
      assert.deepStrictEqual(list, []);
    });

    check('contrast: a sized absolute ::before icon leaves its label measured', () => {
      for (const id of ['#cb-content', '#cb-border', '#cb-right']) {
        const list = findings(measure('contrast-abs-icon.html', 900), 'contrast')
          .filter(f => names(f, id) && /::before/.test(f.values.reason || ''));
        assert.deepStrictEqual(list, [], id);
      }
    });

    for (const [id, what] of [
      ['#cb-reach', 'a sized icon that reaches the label still puts it under review'],
      ['#cb-percent', 'a percentage-sized icon keeps the containing-block box'],
      ['#cb-calc', 'a calc()-sized icon keeps the containing-block box'],
      ['#cb-both', 'an icon with both horizontal insets keeps the containing-block box'],
      ['#cb-anim', 'an icon whose animation supplies the opposing inset keeps the containing-block box'],
      ['#cb-script', 'an icon under a script animation keeps the containing-block box'],
      ['#cb-path', 'an icon under a motion-path ancestor keeps the containing-block box']
    ]) {
      check(`contrast: ${what}`, () => {
        const list = findings(measure('contrast-abs-icon.html', 900), 'contrast').filter(f => names(f, id));
        assert.strictEqual(list.length, 1, show(list));
        assert.strictEqual(list[0].severity, 'needs-review');
        assert.match(list[0].values.reason, new RegExp(`${id}::before`));
      });
    }

    // The icon's own box, 8 + 0.1 * width + 6 px from the button's left edge,
    // reaches the label at 40 px only from width 260 up.
    check('contrast: the percentage icon cannot reach the label by its own box', () => {
      const { facts } = renderChecked('contrast-abs-icon.html', 900);
      assert(facts.percentWidth < 250, `#cb-percent is ${facts.percentWidth} px wide`);
    });

    // The same 16px width and left inset: the content-box icon adds 6px of
    // padding and border and reaches the label 40px in, the border-box one
    // stops 3px short of it.
    check('contrast: box-sizing decides whether a sized icon reaches the label', () => {
      const checks = measure('contrast-abs-icon.html', 900);
      const reach = findings(checks, 'contrast').filter(f => names(f, '#cb-content-edge'));
      assert.strictEqual(reach.length, 1, show(reach));
      assert.strictEqual(reach[0].severity, 'needs-review');
      assert.match(reach[0].values.reason, /#cb-content-edge::before/);
      const clear = findings(checks, 'contrast')
        .filter(f => names(f, '#cb-border-edge') && /::before/.test(f.values.reason || ''));
      assert.deepStrictEqual(clear, []);
    });

    check('contrast: a grid-stacked ::before scrim still puts text under review', () => {
      const list = findings(measure('contrast-pseudo.html', 900), 'contrast').filter(f => names(f, '#grid-text'));
      assert.strictEqual(list.length, 1, show(list));
      assert.strictEqual(list[0].severity, 'needs-review');
      assert.match(list[0].values.reason, /a color layer in #grid-hero::before/);
    });

    check('contrast: an absolute caption over an in-flow ::before block goes to review', () => {
      const list = findings(measure('contrast-displaced.html', 900), 'contrast').filter(f => names(f, '#caption'));
      assert.strictEqual(list.length, 1, show(list));
      assert.strictEqual(list[0].severity, 'needs-review');
      assert.match(list[0].values.reason, /a color layer in #dark-block::before/);
    });

    check('contrast: in-flow text inside a relative card is not displaced', () => {
      const list = findings(measure('contrast-displaced.html', 900), 'contrast')
        .filter(f => names(f, '#card-text') && f.severity === 'needs-review' && /::before/.test(f.values.reason));
      assert.deepStrictEqual(list, []);
    });

    check('contrast: a displaced caption away from the pseudo block is measured', () => {
      const list = findings(measure('contrast-displaced.html', 900), 'contrast').filter(f => names(f, '#far'));
      assert.strictEqual(list.length, 1, show(list));
      assert.strictEqual(list[0].severity, 'fail');
      assert.strictEqual(list[0].values.ratio, 2.85);
      assert.strictEqual(list[0].values.reason, undefined);
    });

    for (const [id, host] of [
      ['#t-fixed', '#b-fixed'],
      ['#t-sticky', '#b-sticky'],
      ['#t-relative', '#b-relative'],
      ['#t-transform', '#b-transform'],
      ['#t-offset-path', '#b-offset-path'],
      ['#t-margin', '#b-margin'],
      ['#t-ancestor', '#b-ancestor']
    ]) {
      check(`contrast: displaced text (${id}) over an in-flow ::before goes to review`, () => {
        if (id === '#t-sticky') {
          assert.strictEqual(renderChecked('contrast-displaced.html', 900).facts.stickyOverlaps, true);
        }
        const list = findings(measure('contrast-displaced.html', 900), 'contrast').filter(f => names(f, id));
        assert.strictEqual(list.length, 1, show(list));
        assert.strictEqual(list[0].severity, 'needs-review');
        assert.match(list[0].values.reason, new RegExp(`a color layer in ${host}::before`));
      });
    }

    check('contrast: text in flow inside its own absolute host is not displaced', () => {
      const list = findings(measure('contrast-displaced.html', 900), 'contrast')
        .filter(f => names(f, '#t-own') && /::before/.test(f.values.reason || ''));
      assert.deepStrictEqual(list, []);
    });

    check('contrast: opacity and filter are review, rgba composites', () => {
      const list = findings(measure('contrast-layers.html', 900), 'contrast');
      const by = id => list.find(f => names(f, id));
      assert.strictEqual(by('#op-text').values.reason, 'text under opacity below 1');
      assert.strictEqual(by('#filter-text').values.reason, 'text under a filter');
      assert.strictEqual(by('#rgba-text').severity, 'fail');
      assert.strictEqual(by('#rgba-text').values.background, 'rgb(128, 128, 255)');
    });

    check('contrast: plain low-contrast text below the fold still fails', () => {
      const list = findings(measure('contrast-below-fold.html', 900), 'contrast').filter(f => names(f, '#low-below'));
      assert.strictEqual(list.length, 1, `contrast findings: ${show(list)}`);
      assert.strictEqual(list[0].severity, 'fail', `got ${JSON.stringify(list[0].values)}`);
      assert(Math.abs(list[0].values.ratio - 3.0) <= 0.05, `ratio ${list[0].values.ratio}, expected about 3.0`);
    });

    check('measurement leaves the scroll position where it was', () => {
      const out = renderChecked('contrast-below-fold.html', 900);
      assert.deepStrictEqual(out.scrollAfter, out.scrollBefore);
    });

    check('contrast: transparent parent resolves to the dark ancestor', () => {
      const list = findings(measure('contrast.html', 900), 'contrast').filter(f => namesWithin(f, '#on-dark'));
      assert.strictEqual(list.length, 0, `contrast findings: ${show(list)}`);
    });

    check('contrast: image-only page has one needs-review and no fail', () => {
      const list = findings(measure('contrast-image-only.html', 900), 'contrast');
      assert.strictEqual(list.length, 1, `contrast findings: ${show(list)}`);
      assert.strictEqual(list[0].severity, 'needs-review');
    });

    check('leaked-values: planted values fail', () => {
      const list = findings(measure('leaked.html', 900), 'leaked-values');
      for (const id of ['#obj', '#hash', '#null-val', '#undef']) {
        const hit = list.find(f => names(f, id));
        assert(hit, `no finding names ${id}: ${show(list)}`);
        assert.strictEqual(hit.severity, 'fail');
      }
    });

    check('leaked-values: prose null and a short hex run are quiet', () => {
      const list = findings(measure('leaked.html', 900), 'leaked-values')
        .filter(f => namesWithin(f, '#prose') || namesWithin(f, '#short-hex'));
      assert.strictEqual(list.length, 0, `leaked-values findings: ${show(list)}`);
    });

    check('every check reports', () => {
      const checks = measure('alignment.html', 900);
      assert.deepStrictEqual(Object.keys(checks).sort(), [...CHECKS].sort());
      for (const name of CHECKS) assert.strictEqual(checks[name].status, 'measured', `${name}: ${checks[name].status}`);
    });

    console.log('in-page: off-screen elements');

    check('off-screen: hidden heading, badge, inert and aria-hidden drawers are quiet', () => {
      const list = findings(measure('offscreen.html', 900), 'clipping');
      for (const id of ['#vh', '#badge', '#drawer-inert', '#drawer-hidden'])
        assert(!list.some(f => namesWithin(f, id)), `${id}: ${show(list)}`);
    });

    const OFF_SCREEN = 'it is wholly off screen; if it is hidden on purpose, hide it with inert, aria-hidden="true" or visibility:hidden';

    check('off-screen: skip links and focus-within boxes fail with a focusTarget', () => {
      const list = findings(measure('offscreen.html', 900), 'clipping');
      const want = {
        '#skip': '#skip', '#skip-fv': '#skip-fv', '#skip-box': '#skip-box-link', '#outer-skip': '#outer-skip-link',
        '#skip-tf': '#skip-tf', '#skip-top': '#skip-top'
      };
      for (const [id, target] of Object.entries(want)) {
        const hit = list.find(f => f.selectors[0] === id);
        assert(hit && hit.severity === 'fail', `${id}: ${show(list)}`);
        assert.strictEqual(hit.values.focusTarget, target);
        assert(hit.message.endsWith(OFF_SCREEN), hit.message);
      }
    });

    check('off-screen: drawers carry their link as focusTarget, the menu and #notab carry none', () => {
      const list = findings(measure('offscreen.html', 900), 'clipping');
      for (const id of ['#drawer', '#drawer-r']) assert.match(list.find(f => f.selectors[0] === id).values.focusTarget, /^#drawer(-r)? > a/);
      for (const id of ['#drawer', '#drawer-r', '#menu']) {
        const hit = list.find(f => f.selectors[0] === id);
        assert(hit && hit.message.endsWith(OFF_SCREEN), `${id}: ${show(list)}`);
      }
      for (const id of ['#menu', '#notab']) {
        const hit = list.find(f => f.selectors[0] === id);
        assert(hit && !('focusTarget' in hit.values), `${id}: ${show(list)}`);
      }
    });

    check('off-screen: a message names the page for a document bound and the viewport for a viewport bound', () => {
      const list = findings(measure('offscreen.html', 900), 'clipping');
      const skip = list.find(f => f.selectors[0] === '#skip');
      assert(skip && /^#skip extends past the page \([\d.]+px past the top\); /.test(skip.message), show(list));
      const drawer = list.find(f => f.selectors[0] === '#drawer');
      assert(drawer && /^#drawer extends past the \d+x\d+ viewport \([\d.]+px past the left\); /.test(drawer.message), show(list));
      const low = findings(measure('offscreen-noscroll.html', 900), 'clipping').find(f => f.selectors[0] === '#low');
      assert(low && /^#low extends past the \d+x\d+ viewport \([\d.]+px past the bottom\)/.test(low.message), low && low.message);
    });

    check('off-screen: onScreen reports the skip link off screen and an absent selector as null', () => {
      const out = renderChecked('offscreen.html', 900, null, ['#skip', '#main', '#nope']);
      assert.deepStrictEqual(out.onScreen, [false, true, null]);
    });

    check('off-screen: a page that does not scroll still fails positioned content below the first screen', () => {
      const list = findings(measure('offscreen-noscroll.html', 900), 'clipping');
      assert(list.some(f => f.selectors[0] === '#low'), show(list));
    });

    check('off-screen: after a scroll, content above the viewport and near the end is quiet', () => {
      const list = findings(measure('offscreen-scrolled.html', 900), 'clipping');
      assert(!list.some(f => ['#above', '#near-end'].includes(f.selectors[0])), show(list));
    });

    check('off-screen: with no in-flow content the bound is the first screen', () => {
      const list = findings(measure('offscreen-noflow.html', 900), 'clipping');
      assert(list.some(f => f.selectors[0] === '#only'), show(list));
    });

    check('off-screen: a 100% body with taller in-flow content is quiet', () => {
      assert.strictEqual(findings(measure('offscreen-fullheight.html', 900), 'clipping').length, 0);
    });

    check('off-screen: a scope holding only the badge is quiet', () => {
      assert.strictEqual(findings(measure('offscreen.html', 900, '#badge'), 'clipping').length, 0);
    });

    check('off-screen: tall content inside a scroller or an overflow-hidden box does not lengthen the page', () => {
      const list = findings(measure('offscreen-innerscroll.html', 900), 'clipping');
      const hit = list.find(f => f.selectors[0] === '#menu-low');
      assert(hit && hit.severity === 'fail', show(list));
    });

    check('off-screen: past two edges, one edge far enough away exempts it', () => {
      const list = findings(measure('offscreen-twoedge.html', 390), 'clipping');
      assert(!list.some(f => f.selectors[0] === '#far'), show(list));
      assert(list.some(f => f.selectors[0] === '#near'), show(list));
    });

    check('off-screen: a target inside nested shadow roots is a path', () => {
      const list = findings(measure('offscreen-shadow.html', 900), 'clipping');
      const hit = list.find(f => f.selectors[0] === '#nested');
      assert(hit, show(list));
      assert.deepStrictEqual(hit.values.focusTarget, ['#nested', 'x-inner:nth-of-type(1)', '#go']);
    });

    // The shadow link and the document link share the id #go: each is unique
    // within its own root, so each keeps the plain #go selector. The
    // document link's gradient gives it a contrast finding that names it.
    check('off-screen: shadow ids are unique within their own root', () => {
      const checks = measure('offscreen-shadow.html', 900);
      const path = findings(checks, 'clipping').find(f => f.selectors[0] === '#nested').values.focusTarget;
      assert.strictEqual(path.length, 3, JSON.stringify(path));
      assert(path[2].endsWith('#go'), JSON.stringify(path));
      const doc = findings(checks, 'contrast').filter(f => f.values.reason === 'text over a background image or gradient');
      assert.deepStrictEqual(doc.map(f => f.selectors), [['#go']], show(doc));
    });

    // A top-level step inside a shadow root is not anchored to the top level,
    // so a nested twin earlier in tree order would answer it; such a path is
    // dropped rather than handed to the probe.
    check('off-screen: a shadow path a nested twin would answer gives no focus target', () => {
      const list = findings(measure('offscreen-shadow-ambiguous.html', 900), 'clipping');
      const hit = list.find(f => f.selectors[0] === '#h');
      assert(hit && hit.severity === 'fail', show(list));
      assert(!('focusTarget' in hit.values), show([hit]));
    });

    check('off-screen: the shadow root is searched before light children', () => {
      const list = findings(measure('offscreen-shadow.html', 900), 'clipping');
      const hit = list.find(f => f.selectors[0] === '#first');
      assert(hit, show(list));
      const path = hit.values.focusTarget;
      assert(Array.isArray(path) && path.length === 2, JSON.stringify(path));
      assert.strictEqual(path[0], '#first');
      assert(path[1].endsWith('#inner'), JSON.stringify(path));
    });

    check('off-screen: the first of two sibling shadow hosts gives the focus target', () => {
      const list = findings(measure('offscreen-shadow.html', 900), 'clipping');
      const hit = list.find(f => f.selectors[0] === '#pair');
      assert(hit, show(list));
      const path = hit.values.focusTarget;
      assert(Array.isArray(path) && path.length === 2, JSON.stringify(path));
      assert.strictEqual(path[0], '#p1');
      assert(/button/.test(path[1]), JSON.stringify(path));
    });

    check('body text: contrast and leaked values check text directly in body', () => {
      const checks = measure('body-text.html', 900);
      const low = findings(checks, 'contrast').filter(f => names(f, 'body'));
      assert.strictEqual(low.length, 1, show(low));
      assert.strictEqual(low[0].severity, 'fail');
      const leaked = findings(checks, 'leaked-values').filter(f => names(f, 'body'));
      assert.deepStrictEqual(leaked.map(f => f.values.kind), ['missing value']);
    });

    check('body text: a scope below body leaves body out', () => {
      const checks = measure('body-text.html', 900, '#inner');
      assert.deepStrictEqual(findings(checks, 'contrast').filter(f => names(f, 'body')), []);
      assert.deepStrictEqual(findings(checks, 'leaked-values').filter(f => names(f, 'body')), []);
    });
  } finally {
    fs.rmSync(dir, { recursive: true, force: true });
  }

  if (failed) {
    console.log(`in-page: ${failed} check(s) failed`);
    process.exit(1);
  }
  console.log('in-page: all checks passed');
}

main();
