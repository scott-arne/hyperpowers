# ui-measure Off-Screen Clipping and Exit Contract Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use hyperpowers:subagent-driven-development (recommended) or hyperpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. A correction added during execution that alters one of the spec's decisions names it: `Correction (<date>), decision <N> (<title>):`.

**Spec:** docs/hyperpowers/specs/2026-12-18-ui-measure-offscreen-and-exit-design.md

**Goal:** Stop ui-measure's clipping check from failing skip links, visually hidden blocks and positioned content below the fold, while a menu that opens off screen still fails, and make exit 0 or 1 always mean every check was measured.

**Architecture:** `in-page.js` gains scroll-aware bounds with an in-flow page end, a wholly-off-screen classification with two in-page exemptions, a `focusTarget` hint, and an `onScreen` entry point. `cli.mjs` runs the in-page source in a private scope, validates the six checks with an exported `validateChecks`, and after each width's screenshot probes `focusTarget` findings by forcing focus pseudo-classes through CDP. A third task closes the script-only minors.

**Tech Stack:** Node 20+ (ESM in `ui-measure-lib/`, CommonJS and ESM tests), Playwright `playwright-core` 1.66.0 with Chromium, Chrome DevTools Protocol (`DOM`, `CSS.forcePseudoState`), headless Chrome for the in-page tests.

## Global Constraints

- No change to `skills/developing-user-interfaces/SKILL.md`, `capture.md`, `checklist.md` or `docs/site/`. The exit-code table stays: 0 measured with no fail, 1 measured with a fail, 2 usage/navigation/step/scope/measuring/output error with nothing written, 3 NOT measured (Node, Playwright or browser unavailable).
- The findings JSON keeps its shape: per check `status`, `reason`, `findings[]`; `status` is always `measured` after this work. Written findings never carry `focusTarget`.
- `PLAYWRIGHT_CORE_VERSION` stays `1.66.0`.
- New fail message sentence, exact text: `it is wholly off screen; if it is hidden on purpose, hide it with inert, aria-hidden="true" or visibility:hidden`.
- New missing-check error, exact text: `measuring failed at width <w>: the page code returned no result for <check>`.
- The Playwright group of `tests/ui-measure/cli.test.cjs` and the Chrome-based `in-page.test.cjs` run outside the Bash sandbox, the Playwright group with `UI_MEASURE_TEST_ROOT=/Users/johnss51/.cache/hyperpowers/ui-measure-dev`. A SKIP line from either is not a pass: rerun unsandboxed.
- No live eval runs, so no evidence directory.
- Commit messages carry no Co-Authored-By line and no AI attribution. Before each commit: `git diff --cached | python3 ~/.claude/scripts/realval-scan.py` reports `hits: 0`.
- The 6.28.1 release (vrzn, docs digests, tag, plugin-install) happens after the branch merges, not as a task.
- **Merge-expected files:** none

## Review Focus

- A page with no visible in-flow element (only positioned content): `flowEnd` is `-Infinity`, the bottom bound falls back to the viewport bottom, and positioned content past the first screen fails as before. Task 1 tests it.
- `html, body { height: 100% }` with in-flow content taller than the body: the in-flow elements' own rects set `flowEnd`, so a positioned element inside the page's real length is quiet. Task 1 tests it.
- `--scope` narrower than the page: `flowEnd` comes from all visible elements, so a scoped positioned element inside the page's length is still quiet. Task 1 tests it.
- A candidate whose only focusable-looking descendant has `tabindex="-1"`: no `focusTarget`, so it stays a fail without a probe. Task 1 tests it.
- Several widths in one run: each width's fresh page is probed on its own; the off-screen result is the same at 390 and 900. Task 2 tests it.

## Grounding

- In-page module shape (one IIFE, helpers shared, only `uiMeasure` published): `skills/developing-user-interfaces/scripts/ui-measure-lib/in-page.js:22-25,1133-1156`.
- The clipping check being changed, its `covered` set and finding shape: `in-page.js:703-743`.
- Containing chain and its `fixed` flag, root/body propagation: `in-page.js:156-177`.
- The 1 px tolerance to reuse: `in-page.js:192-205` (`sidesPast`).
- Content rect used for every clipping comparison: `in-page.js:216-240` (`contentRect`).
- Visibility filter (sliver clip already excluded): `in-page.js:86-98`.
- Unique selectors for findings: `in-page.js:122-138` (`selectorFor`).
- CLI error classes and the label-wrapping `attempt`: `cli.mjs:27-30,89-95`.
- Per-width page flow (navigation, steps, scope, measure, screenshot into staging): `cli.mjs:108-138`.
- The fallback and summary branches to remove: `cli.mjs:140` (`entryFor`), `cli.mjs:181-198` (`summarize`).
- Staging, publish and output-directory cleanup: `cli.mjs:201-251`.
- In-page test runner and render helper: `tests/ui-measure/in-page.test.cjs:54-76,82-111`; clipping checks to mirror: `tests/ui-measure/in-page.test.cjs:297-306`.
- CLI test helpers and usage-error table: `tests/ui-measure/cli.test.cjs:30-34,45-49,72-82`; Playwright group setup: `tests/ui-measure/cli.test.cjs:116-122`; an inline page written to a temp file: `tests/ui-measure/cli.test.cjs:249-278`.
- Install test shape with a stub PATH: `tests/ui-measure/resolve-install.test.mjs:80-92,118-125`.
- Error handling convention: a failure after the browser starts is a `RunError` mapped to exit 2 (`cli.mjs:27-30`, `cli.mjs:281-289`).
- Naming: camelCase functions, kebab-case fixture files under `tests/ui-measure/fixtures/`.

---

### Task 1: Scroll-aware bounds, off-screen exemptions and onScreen in the page code

**Risk tier:** standard — changes which findings a measuring script reports, across several helpers

**Depends on:** none

**Files:**
- Modify: `skills/developing-user-interfaces/scripts/ui-measure-lib/in-page.js` (`checkClipping`, `measure`, new helpers, `uiMeasure` gains `onScreen`)
- Create: `tests/ui-measure/fixtures/offscreen.html`, `offscreen-noscroll.html`, `offscreen-scrolled.html`, `offscreen-noflow.html`, `offscreen-fullheight.html`
- Modify: `tests/ui-measure/in-page.test.cjs` (runner reports `onScreen`; new checks)
- Modify: `skills/developing-user-interfaces/scripts/ui-measure-lib/cli.mjs` (`measureWidth` strips `focusTarget`), `tests/ui-measure/cli.test.cjs` (one test)

**Interfaces:**
- Produces: `uiMeasure.measure({ scope })` unchanged in shape; a clipping finding for a wholly off-screen element may carry `values.focusTarget: string` (a `selectorFor` selector). `uiMeasure.onScreen(selectors: string[]): (boolean|null)[]`, same length and order; `null` when the selector matches nothing; throws when `querySelector` rejects the selector. Task 2 relies on both.

**Mirror:** `tests/ui-measure/in-page.test.cjs:297-306` for check shape; `in-page.js:703-743` for finding shape.

- [ ] **Step 1: Write the fixtures**

`offscreen.html` (body margin 0, at least 2400 px tall through `#main`, a relative in-flow wrapper `height: 2400px`). Every element below that sits above the top edge uses short link text, no padding, and a `left` of at most 240 px, so it lies inside the width at both 390 and 900 and only its vertical position decides:
- `#skip`: `<a href="#main">`, absolute, `top:-40px; left:0`, `.skip:focus { top:0 }`.
- `#skip-fv`: `<a href="#main">`, absolute, `top:-40px; left:60px`, rule `:focus-visible { top:0 }` only.
- `#skip-box`: a `div`, absolute, `top:-60px; left:120px`, `#skip-box:focus-within { top:0 }`, holding `<a id="skip-box-link" href="#main">`.
- `#outer` (an in-flow `nav`) holding `#outer-skip`: a `div`, absolute, `top:-60px; left:180px`, with `<a id="outer-skip-link" href="#main">`, rule `#outer:focus-within #outer-skip { top:0 }`.
- `#vh`: `<h2>`, absolute, `left:-9999px`.
- `#drawer`: `nav`, fixed, `left:0; width:280px; height:100vh; transform:translateX(-100%)`, holding a link.
- `#drawer-r`: same on the right, `right:0; transform:translateX(100%)`, holding a link.
- `#drawer-inert`: same as `#drawer` with the `inert` attribute.
- `#drawer-hidden`: same as `#drawer` inside a `div aria-hidden="true"`.
- `#trigger`: a `div`, absolute, `top:100px; left:0` in `#main`, holding `#menu-button` (a `button`) and `#menu`: `ul`, absolute, `top:0; right:100%; width:160px`, plain `li` items (not focusable).
- `#notab`: a `div`, absolute, `top:-60px; left:240px`, holding `<span tabindex="-1">x</span>`, with `#notab:focus-within { top:0 }`.
- `#badge`: `span`, absolute, `top:1500px; left:20px` inside the 2400 px wrapper.

`offscreen-noscroll.html`: `html { overflow:hidden }`, a 2400 px in-flow block, and `#low` absolute at `top:1500px`.
`offscreen-scrolled.html`: 3000 px of in-flow content, `#above` absolute at `top:100px`, `#near-end` absolute at `top:2800px; height:40px`, and a `load` listener registered before the runner that calls `scrollTo(0, 300)`. Correction (2026-12-18, human partner): 300, not 1200, so `#above` sits about 200 px above the viewport, closer than one viewport, and only the scroll-aware top bound keeps it quiet.
`offscreen-noflow.html`: no in-flow visible content; `#only` absolute at `top:1200px`.
`offscreen-fullheight.html`: `html, body { height:100%; margin:0 }`, an in-flow `section` 2400 px tall, `#deep` absolute at `top:1800px` inside a relative wrapper in that section.

- [ ] **Step 2: Extend the test runner**

`runner(scope)` becomes `runner(scope, probe)`; when `probe` (an array of selectors) is non-empty it adds `onScreen: uiMeasure.onScreen(probe)` to the reported object. `render` and `renderChecked` take and key on `probe` (default `[]`). Existing calls are unchanged.

- [ ] **Step 3: Write the failing checks**

In `in-page.test.cjs`, a new block `in-page: off-screen elements`, all at width 900 unless stated:

```js
check('off-screen: hidden heading, badge, inert and aria-hidden drawers are quiet', () => {
  const list = findings(measure('offscreen.html', 900), 'clipping');
  for (const id of ['#vh', '#badge', '#drawer-inert', '#drawer-hidden'])
    assert(!list.some(f => namesWithin(f, id)), `${id}: ${show(list)}`);
});
check('off-screen: skip links and focus-within boxes fail with a focusTarget', () => {
  const list = findings(measure('offscreen.html', 900), 'clipping');
  const want = { '#skip': '#skip', '#skip-fv': '#skip-fv', '#skip-box': '#skip-box-link', '#outer-skip': '#outer-skip-link' };
  for (const [id, target] of Object.entries(want)) {
    const hit = list.find(f => f.selectors[0] === id);
    assert(hit && hit.severity === 'fail', `${id}: ${show(list)}`);
    assert.strictEqual(hit.values.focusTarget, target);
    assert(hit.message.endsWith('it is wholly off screen; if it is hidden on purpose, hide it with inert, aria-hidden="true" or visibility:hidden'), hit.message);
  }
});
check('off-screen: drawers carry their link as focusTarget, the menu and #notab carry none', () => {
  const list = findings(measure('offscreen.html', 900), 'clipping');
  for (const id of ['#drawer', '#drawer-r']) assert.match(list.find(f => f.selectors[0] === id).values.focusTarget, /^#drawer(-r)? > a/);
  for (const id of ['#menu', '#notab']) {
    const hit = list.find(f => f.selectors[0] === id);
    assert(hit && !('focusTarget' in hit.values), `${id}: ${show(list)}`);
  }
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
```

The existing `clipping: absolute menu past the viewport bottom` (`#menu-below`) and `clipping: long page below the fold is quiet` checks stay unchanged and must keep passing.

- [ ] **Step 4: Run the suite and watch the new checks fail**

Run (unsandboxed): `node tests/ui-measure/in-page.test.cjs`
Expected: the new `off-screen:` checks FAIL (the badge, heading and drawers are reported; `onScreen` is not a function); every existing check PASSES.

- [ ] **Step 5: Implement in `in-page.js`**

- `verticalBounds(fixed: boolean, pageFlowEnd: number): { top: number, bottom: number }`: for a fixed chain or a viewport that does not scroll vertically, `{ top: 0, bottom: clientHeight }`; otherwise `{ top: -scrollY, bottom: Math.max(clientHeight - scrollY, pageFlowEnd) }`. The viewport scrolls vertically when the computed `overflow-y` of the root, or of `body` when it propagates (the same propagation test `containingChain` uses), is not `hidden` or `clip`.
- `flowEnd(visible: Element[]): number`: the largest `getBoundingClientRect().bottom` over every element of `visible` (the full visible list `measure()` builds, never the scoped one; `onScreen` builds the same list) whose computed `position` is not `absolute`/`fixed` and that has no `absolute`/`fixed` ancestor; `-Infinity` when there is none. `measure()` computes `const pageFlowEnd = flowEnd(visible)` once from its unscoped `visible` list and calls `checkClipping(scoped, pageFlowEnd)`; `onScreen()` builds the same visible list and computes its own `pageFlowEnd` once per call.
- `checkClipping(elements: Element[], pageFlowEnd: number)`: the viewport comparison uses the box `{ left: 0, right: clientWidth, ...verticalBounds(fixed, pageFlowEnd) }`.
- `whollyPast(rect, box, horizontal, vertical): { side: string, gap: number } | null`: on an axis being checked, the side where at most the 1 px tolerance of the rect lies inside the edge (left: `rect.right - box.left <= 1`; right: `box.right - rect.left <= 1`; top: `rect.bottom - box.top <= 1`; bottom: `box.bottom - rect.top <= 1`), and the gap from that edge to the rect's nearest side (`max(0, box.left - rect.right)` for the left, and so on). A closed drawer whose right edge sits exactly at 0 is wholly past, with gap 0.
- For a `by: viewport` finding that is wholly past: no finding when `el.closest('[inert], [aria-hidden="true"]')` is non-null, or when `gap >= clientWidth` (left/right) or `gap >= clientHeight` (top/bottom). Otherwise the message is the existing message followed by `; ` and the exact sentence from Global Constraints, and `values.focusTarget` is set when `focusTargetOf(el)` returns an element. The element joins `covered` in every case.
- `focusTargetOf(el): Element | null`: `el` when focusable, else the first focusable descendant in document order. Focusable: `tabIndex >= 0`, not `disabled`, and `closest('[inert]')` is null.
- `onScreen(selectors)`: per the Interfaces block; on screen means `sidesPast(contentRect(el), box, true, vertical)` is null, with `box` built as in `checkClipping` for that element (its own `containingChain(el).fixed`, and `vertical` true when the element or its chain is positioned).
- Publish `globalThis.uiMeasure = { measure, onScreen }`.
- In `cli.mjs` `measureWidth`, after `measure()` returns, delete `values.focusTarget` from every clipping finding, so the written JSON never carries it at this commit. Task 2 replaces this with the probe, which consumes the field and then removes it.

Correction (2026-12-18), decision 4 (The bottom bound is the end of the in-flow content, not `scrollHeight`): after the Task 1 Codex gate, `flowEnd` also skips an element that has an ancestor below `body` whose computed `overflow-x` or `overflow-y` is not `visible`; that ancestor's own rect still counts. Fixture `offscreen-innerscroll.html`: a short page (one 300 px in-flow block) holding a `height:200px; overflow:auto` box with a 3000 px child, and a `height:200px; overflow:hidden` box with a 3000 px child, plus `#menu-low` absolute at `top:1000px` (past the 900 px viewport, below the true page end); at width 900 `#menu-low` is a clipping fail.

Correction (2026-12-18, Task 1 Codex gate): an element wholly past two edges is exempt by distance when any of those edges' gaps meets its axis's threshold (width for left/right, height for top/bottom), not only the edge with the largest gap. Test: at width 390 (viewport 390x900), an element 500 px left of the viewport and 800 px above it (scrolled so the top bound applies, or in a non-scrolling viewport) produces no finding.

- [ ] **Step 5a: Pin the stripping in the CLI suite**

In `tests/ui-measure/cli.test.cjs`, Playwright group, add `off-screen findings are written without focusTarget`: `measure([fixture('offscreen.html'), '--widths', '900', '--out', out])`; expect exit 1 and no clipping finding in `findings-default.json` with a `focusTarget` key. Run it (unsandboxed, with `UI_MEASURE_TEST_ROOT`) and expect PASS.

- [ ] **Step 6: Run the suite**

Run (unsandboxed): `node tests/ui-measure/in-page.test.cjs`
Expected: every check PASSES, no SKIP.

- [ ] **Step 7: Commit**

```bash
git add skills/developing-user-interfaces/scripts/ui-measure-lib/in-page.js skills/developing-user-interfaces/scripts/ui-measure-lib/cli.mjs tests/ui-measure/in-page.test.cjs tests/ui-measure/cli.test.cjs tests/ui-measure/fixtures/offscreen*.html
git commit -m "fix(ui-measure): exempt intentionally off-screen elements from clipping"
```

### Task 2: Private-scope evaluation, validateChecks and the CDP focus probe

**Risk tier:** standard — changes the measuring script's exit contract and adds a CDP step; ui-measure's exit code is read by agents, but no approval-authority machinery consumes it

**Depends on:** Task 1

**Files:**
- Modify: `skills/developing-user-interfaces/scripts/ui-measure-lib/cli.mjs`
- Modify: `tests/ui-measure/cli.test.cjs`

**Interfaces:**
- Consumes: from Task 1, `uiMeasure.measure({ scope })`, `uiMeasure.onScreen(selectors)`, and `values.focusTarget` on clipping findings.
- Produces: `export function validateChecks(checks: object, width: number): string | null` in `cli.mjs`; returns `null` when all six of `alignment`, `truncation`, `clipping`, `page-overflow`, `contrast`, `leaked-values` are present with `status === 'measured'`, otherwise the first problem as `measuring failed at width <w>: the page code returned no result for <check>` (a check present with another status gives the same message).

**Mirror:** `tests/ui-measure/cli.test.cjs:249-278` for an inline page test; `cli.mjs:108-138` for per-width flow.

- [ ] **Step 1: Write the failing tests**

In `cli.test.cjs`, in the closing async IIFE, before `asyncTests()` and regardless of the Playwright probe (these need no browser): `const { validateChecks } = await import(path.join(SCRIPTS, 'ui-measure-lib', 'cli.mjs'));` and assert:

```js
const six = Object.fromEntries(['alignment','truncation','clipping','page-overflow','contrast','leaked-values']
  .map(n => [n, { status: 'measured', reason: '', findings: [] }]));
report('validateChecks: six measured is null', validateChecks(six, 900) === null);
const { alignment, ...five } = six;
report('validateChecks: a missing check is named',
  validateChecks(five, 900) === 'measuring failed at width 900: the page code returned no result for alignment');
report('validateChecks: a not-measured check is named',
  validateChecks({ ...six, contrast: { status: 'not-measured', reason: 'x', findings: [] } }, 390)
    === 'measuring failed at width 390: the page code returned no result for contrast');
```

Playwright group:
- Rewrite the test `a check not measured prints NOT measured, never fail=0` as `a page setter on window.uiMeasure cannot intercept measuring`: the same setter page; expect exit 0, six `^<check> width=900 fail=0 needs-review=0$` lines, no `NOT measured` in stdout, every JSON check `status: 'measured'`.
- `off-screen page: only the menu, #notab and the two drawers fail clipping`: `measure([fixture('offscreen.html'), '--widths', '390,900', '--step', 'click:#menu-button', '--out', out])`; expect exit 1; for each width, the clipping findings' first selectors sorted equal `['#drawer', '#drawer-r', '#menu', '#notab']` (the skip links, including the `:focus-visible` one after the click and the one moved by `#outer:focus-within`, are probed away); no finding in the JSON has `values.focusTarget`; the PNGs exist.
- `a scrolling focus step keeps content above and near the end quiet`: write an inline page to a temp file: 3000 px in-flow, `#above` absolute `top:100px`, `#near-end` absolute `top:2800px; height:40px`, `<input id="far">` in flow at about 1300 px (correction 2026-12-18, human partner: not 2000, so the focus scroll leaves `#above` about 300 px above the viewport, closer than one viewport, and only the scroll-aware top bound keeps it quiet); run with `--widths 900 --step focus:#far`; expect no clipping finding naming `#above` or `#near-end`.
- `a CSP page that blocks inline scripts is measured`: an inline page with `<meta http-equiv="Content-Security-Policy" content="script-src 'none'">` and `<p>Fine.</p>`; expect exit 0 and six measured lines.

- [ ] **Step 2: Run and watch them fail**

Run (unsandboxed): `UI_MEASURE_TEST_ROOT=/Users/johnss51/.cache/hyperpowers/ui-measure-dev node tests/ui-measure/cli.test.cjs`
Expected: the new tests FAIL (`validateChecks` is not exported; the setter page prints NOT measured; the skip links still fail); the rest PASS. Note the CSP result: it validates the spec's CSP assumption.

- [ ] **Step 3: Implement in `cli.mjs`**

- Read `in-page.js` once at module load into `IN_PAGE_SOURCE`. Add `inPage(page, entry: 'measure'|'onScreen', arg)` that calls `page.evaluate` with the string `((globalThis) => { ${IN_PAGE_SOURCE}\n; return globalThis.uiMeasure.${entry}(${JSON.stringify(arg)}); })({})`. Remove the `addScriptTag` call.
- Remove Task 1's unconditional `focusTarget` stripping from `measureWidth`; `probeFocus` now consumes and removes the field.
- In `measureWidth`, after `measure`, call `validateChecks(checks, width)` and throw `RunError` with its message when non-null. Then the screenshot, then `probeFocus(page, checks.clipping.findings, width)`, then return.
- `probeFocus(page, findings: object[], width: number): Promise<void>`: when no finding has `values.focusTarget`, return without opening CDP. Otherwise open `page.context().newCDPSession(page)`, `DOM.enable`, `CSS.enable`, `DOM.getDocument({ depth: -1 })`; for each finding with a `focusTarget`, resolve the target node with `DOM.querySelector` (a `nodeId` of 0 is an error), force `['focus', 'focus-visible', 'focus-within']` on it and `['focus-within']` on each ancestor up to `html` (walk with `DOM.describeNode` parents or resolve ancestors in-page as selectors; either is fine), call `inPage(page, 'onScreen', [finding.selectors[0]])`, treat `null` as an error, clear every forced state with `forcedPseudoClasses: []`, and remove the finding from the array when the result is `true`. Finally `delete f.values.focusTarget` on every remaining finding. Wrap the whole probe in `attempt(\`focus probe failed at width ${width}\`, ...)` so any error is a `RunError`. Detach the CDP session in a `finally`.
- Remove `entryFor` and the `not-measured` branch of `summarize`; `merge` reads each check directly.

- [ ] **Step 4: Run the CLI suite**

Run (unsandboxed): `UI_MEASURE_TEST_ROOT=/Users/johnss51/.cache/hyperpowers/ui-measure-dev node tests/ui-measure/cli.test.cjs`
Expected: every test PASSES, no SKIP. If the CSP test fails, delete that test and the spec's CSP assumption paragraph in §3 in this task's commit, and say so in the report.

- [ ] **Step 5: Run the whole ui-measure suite**

Run (unsandboxed): `UI_MEASURE_TEST_ROOT=/Users/johnss51/.cache/hyperpowers/ui-measure-dev bash tests/ui-measure/test-ui-measure.sh`
Expected: exit 0, no FAIL, no SKIP.

- [ ] **Step 6: Commit**

```bash
git add skills/developing-user-interfaces/scripts/ui-measure-lib/cli.mjs tests/ui-measure/cli.test.cjs
git commit -m "fix(ui-measure): measure in a private scope, validate checks, probe focus through CDP"
```

### Task 3: Script-only minors

**Risk tier:** standard — touches argument parsing and failed-run directory cleanup in the CLI

**Depends on:** Task 2

**Files:**
- Modify: `skills/developing-user-interfaces/scripts/ui-measure-lib/cli.mjs` (`parseArgs`, `measureAll`)
- Modify: `skills/developing-user-interfaces/scripts/ui-measure-lib/resolve.mjs` (`loadCachePackage`)
- Modify: `tests/ui-measure/cli.test.cjs`, `tests/ui-measure/resolve-install.test.mjs`

**Interfaces:**
- Consumes: nothing new from earlier tasks.
- Produces: nothing later tasks use.

**Mirror:** `tests/ui-measure/cli.test.cjs:72-82` (usage-error table); `tests/ui-measure/resolve-install.test.mjs:118-125` (install test).

- [ ] **Step 1: Write the failing tests**

- Add `['a single-dash option', [fixture('alignment.html'), '-x'], '-x']` to the usage-error table in `cli.test.cjs` (exit 2, stderr names `-x`). With no URL before it, `['-x alone', ['-x'], '-x']` too.
- Playwright group, `a failed run under a fresh nested --out leaves no directory`: `const base = tmp(); const out = path.join(base, 'a', 'b');` run `['http://127.0.0.1:9/', '--widths', '900', '--out', out]`; expect exit 2 and `fs.readdirSync(base)` empty.
- In `resolve-install.test.mjs`, `install with no npm on PATH exits 3 and writes nothing`: `const cache = tmp(); const env = { PATH: tmp(), UI_MEASURE_CACHE: cache };` `capture(() => install({ env }))`; expect `code === 3`, output mentions `npm`, and `existsSync(join(cache, 'package.json')) === false`.

- [ ] **Step 2: Run and watch them fail**

Run (unsandboxed): `UI_MEASURE_TEST_ROOT=/Users/johnss51/.cache/hyperpowers/ui-measure-dev bash tests/ui-measure/test-ui-measure.sh`
Expected: the `-x` cases and the nested `--out` case FAIL; the install exit-3 test PASSES already (it pins existing behavior; record that it passed on first run).

- [ ] **Step 3: Implement**

- `parseArgs`: an argument starting with `-` but not `--` throws `UsageError(\`unknown option ${arg}\`)`.
- `measureAll`: keep the path `mkdirSync(out, { recursive: true })` returns (the first directory it created). On failure, remove directories from `out` upward while each is empty, stopping after that first created directory; never remove a directory the run did not create.
- `resolve.mjs` `loadCachePackage`: use `cacheDir(env)` only; drop the `env.UI_MEASURE_RESOLVE_ROOT ||` fallback.
- `resolve-install.test.mjs`: replace `process.env.UI_MEASURE_CACHE_EXPECT` with the local `pcache` in the "project found by walking up" test.

- [ ] **Step 4: Run the whole ui-measure suite**

Run (unsandboxed): `UI_MEASURE_TEST_ROOT=/Users/johnss51/.cache/hyperpowers/ui-measure-dev bash tests/ui-measure/test-ui-measure.sh`
Expected: exit 0, no FAIL, no SKIP.

- [ ] **Step 5: Commit**

```bash
git add skills/developing-user-interfaces/scripts/ui-measure-lib/cli.mjs skills/developing-user-interfaces/scripts/ui-measure-lib/resolve.mjs tests/ui-measure/cli.test.cjs tests/ui-measure/resolve-install.test.mjs
git commit -m "fix(ui-measure): reject single-dash options, clean nested output dirs, drop a dead fallback"
```

### Task 4: BACKLOG.md and end-to-end verification

**Risk tier:** low — BACKLOG text and verification runs only; no code change

**Depends on:** Task 3

**Files:**
- Modify: `BACKLOG.md`

**Interfaces:**
- Consumes: the finished behavior of Tasks 1-3.
- Produces: nothing.

- [ ] **Step 1: Update BACKLOG.md**

Remove the entries "2026-12-17: ui-measure fails clipping for elements off screen on purpose" and "2026-12-17: ui-measure can exit 0 with a check not measured". In "2026-12-17: ui-measure minors from the developing-user-interfaces review", remove the five closed items (`-x` taken as the URL, `mkdirSync` leaving parent directories, the unreachable `UI_MEASURE_RESOLVE_ROOT` fallback in `loadCachePackage`, `UI_MEASURE_CACHE_EXPECT`, no test for install exit 3) and leave every other item word for word.

- [ ] **Step 2: Re-run the 2026-12-18 probe page through the real command**

Run (unsandboxed): `skills/developing-user-interfaces/scripts/ui-measure file:///Users/johnss51/.cache/hyperpowers/ui-offscreen-probe/page.html --widths 900 --out /Users/johnss51/.cache/hyperpowers/ui-offscreen-probe/out-task4 --project /Users/johnss51/.cache/hyperpowers/ui-measure-dev`
Expected: exit 1; `clipping width=900 fail=3 needs-review=0`; the JSON's clipping findings name `#drawer`, `#drawer-r` and `#menu` only.

- [ ] **Step 3: Run the quick check over the branch**

Run: `bash tests/run-quick.sh` (no range: it compares the merge base with `main` to the working tree)
Expected: exit 0 with no `run-quick: map doubt:` line.

- [ ] **Step 4: Commit**

```bash
git add BACKLOG.md
git commit -m "docs: close the ui-measure off-screen and exit entries in BACKLOG"
```
