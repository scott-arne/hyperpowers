# ui-measure Follow-ups Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use hyperpowers:subagent-driven-development (recommended) or hyperpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. A correction added during execution that alters one of the spec's decisions names it: `Correction (<date>), decision <N> (<title>):`.

**Spec:** docs/hyperpowers/specs/2026-12-19-ui-measure-followups-design.md

**Goal:** Fix the focus probe's animated reveals, the page end under a scrolling `body`, unchecked `<body>` text, static pseudo-element over-reports and SIGKILL locks in `ui-measure`, and add the missing tests, for a 6.28.2 patch release.

**Architecture:** `in-page.js` gains a settle option on `onScreen` that seeks the running animations of an element and its ancestors to their end and restores them in the same call; `cli.mjs`'s probe uses it instead of an inspector stylesheet. The page end, body text and pseudo-element changes stay inside `in-page.js`'s existing checks. The lock moves into an exported `reserveState` helper in `cli.mjs`.

**Tech Stack:** Node 20+ ES modules (`cli.mjs`, `resolve.mjs`), browser JavaScript (`in-page.js`, run inside the page), CommonJS and ESM test scripts driven by `tests/ui-measure/test-ui-measure.sh`, Playwright (`playwright-core`) and headless Chrome.

## Global Constraints

- No change to `skills/developing-user-interfaces/SKILL.md`, `capture.md`, `checklist.md` or any `docs/site/` page (spec, Out of scope). `docs/site/skills/developing-user-interfaces.md` was re-read on 2026-12-19 and says nothing about locks, the probe, pseudo-elements or `body`.
- The findings JSON shape, the exit codes and the stdout summary lines do not change.
- Exit 2 messages that exist today keep their exact wording; the lock error only gains the `.break` path when that file exists.
- The Playwright groups run unsandboxed with `UI_MEASURE_TEST_ROOT=/Users/johnss51/.cache/hyperpowers/ui-measure-dev`. A SKIP from the Playwright group, or from the cached-Chromium launch test, is not a pass. The in-page suite needs headless Chrome and also runs unsandboxed.
- Per-task check: `tests/run-quick.sh <base>..<head>` (it fails on a path no rule in `tests/quick-map.tsv` matches; every file this plan touches is mapped).
- Commit messages carry no attribution or Co-Authored-By lines. Before each commit, `git diff --cached | python3 ~/.claude/scripts/realval-scan.py` prints `hits: 0`.
- Animations in in-page fixtures last 60 s, not the spec's 10 s: the in-page harness renders with `--virtual-time-budget=5000`, so virtual time can jump up to 5 s before the runner reports.
- The release (6.28.2 through `/Users/johnss51/Applications/micromamba/envs/main/bin/vrzn bump patch -y`, `bash tests/docs/docs-check.sh --refresh` then `--release`, `chore: release 6.28.2`, lightweight tag `v6.28.2`, `.worktrees/plugin-install` checked out at the tag) happens on `main` after finish, not in a task. Nothing is pushed.
- `<scratch>` in a step is the SDD workspace's scratch directory for this plan, never a path inside the repository.
- **Merge-expected files:** `tests/ui-measure/in-page.test.cjs`, `tests/ui-measure/cli.test.cjs`

## Review Focus

- A running animation with a null effect (`new Animation(null, document.timeline).play()`) or a reversed one (`playbackRate` -1) in the probed element's chain: `onScreen` with settle must not throw and must leave the animation as it found it. Test in Task 1.
- A `@keyframes` reveal with an `animation-delay`, which is running but still in its before phase when the probe reads it: it must pass like the undelayed one. Test in Task 2.
- A `.lock-<state>` path that is a directory: the run exits 2 with today's message and removes nothing. Test in Task 6.
- A stray `.lock-<state>.<pid>.tmp` left by a run killed between writing and linking: the next run still reserves the state and measures. Test in Task 6.

## Grounding

- In-page check registration and test shape: `tests/ui-measure/in-page.test.cjs:142-160` (`check(name, fn)`), `:518-565` (off-screen checks, `renderChecked(fixture, width, scope, probe)` and the `onScreen` probe assertion at `:562-565`).
- In-page runner that reports `onScreen`: `tests/ui-measure/in-page.test.cjs:55-80`; `render` and its cache key: `:86-140`.
- CLI tests: `report(name, ok, detail)` at `tests/ui-measure/cli.test.cjs:32-35`; a measured run read through `findings-default.json` at `:215-223`; the reserved-state test at `:200-213`; the off-screen probe test at `:343-363`; direct imports from `cli.mjs` (`validateChecks`) at `:480-489`.
- Resolve tests: `withPackage(name, body)` and `link(nodeModules)` at `tests/ui-measure/resolve-install.test.mjs:25-35`; a launch test that SKIPs when no browser starts at `:230-256`.
- `onScreen` today: `skills/developing-user-interfaces/scripts/ui-measure-lib/in-page.js:1280-1298`; `flowEnd`: `:215-240`; `measure()`: `:1263-1278`; `imagePaint` and `pseudoBox`: `:980-1041`.
- `inPage`, `probeFocus` and the lock in `measureAll`: `skills/developing-user-interfaces/scripts/ui-measure-lib/cli.mjs:107-118`, `:129-189`, `:293-304`.
- Error class for exit 2: `RunError` at `cli.mjs:30`; errors that name a path and the fix: `cli.mjs:302-303`.
- Fixture page style: `tests/ui-measure/fixtures/offscreen.html` (planted cases beside controls, ids for every probed element).
- Naming: functions are `lowerCamelCase` in both the CLI and in-page code (`validateChecks`, `containingChain`).

---

## Stage 1: ui-measure follow-ups

### Task 1: `onScreen` settles the element's animations

**Risk tier:** standard — page-side measuring code other tasks build on

**Depends on:** none

**Files:**
- Modify: `skills/developing-user-interfaces/scripts/ui-measure-lib/in-page.js` (`onScreen` and its comment, `:1280-1298`)
- Modify: `skills/developing-user-interfaces/scripts/ui-measure-lib/cli.mjs` (`inPage`, `:107-118`)
- Create: `tests/ui-measure/settle.test.mjs`
- Modify: `tests/ui-measure/test-ui-measure.sh` (run `settle.test.mjs` with the other suites)
- Create: `tests/ui-measure/fixtures/settle-state.html`
- Create: `tests/ui-measure/fixtures/settle-geometry.html`

**Interfaces:**
- Produces: `uiMeasure.onScreen(selectors: string[], options?: { settle?: boolean }): (boolean | null)[]`. Without `options.settle` it behaves exactly as today. With it, for each selector, after finding the element: keep the animations from `document.getAnimations()` whose `effect` is non-null, whose `effect.target` is the element or an ancestor in its `parentElement` chain up to `html` (a pseudo-element's animation reports its host as `effect.target`, with `effect.pseudoElement` set, so it needs no lookup), whose `playState` is `'running'`, whose `currentTime` is not `null`, and whose target time is finite (target time: `effect.getComputedTiming().endTime` when `playbackRate >= 0`, else `0`). Record each kept animation's `currentTime` and assign it the target time, with no `pause()` or `play()`; then compute `flowEnd(visibleElements())`, `containingChain`, `verticalBounds` and `contentRect` for this element; then in a `finally` assign each kept animation its recorded `currentTime`.

Correction (2026-12-19), spec Design §1 (the seek and restore steps): the animations are seeked and restored by assigning `currentTime` alone, not by `pause()`, a seek and `play()`. `play()` leaves an animation pending with a new `ready` promise, which the page can observe (Codex plan review round 1). A probe on 2026-12-19 (`/Users/johnss51/.cache/hyperpowers/ui-focus-anim-probe/probe2.cjs`) showed the direct assignment reads the element at its end (top 0, `playState` `finished` mid-call) and restores the same `startTime`, `pending` false and the same `ready` promise, with no `finish` or `transitionend` event. The spec's decision 1 (seek inside the page, restore in the same call) is unchanged.

Correction (2026-12-19), spec Design §1 (the restore step): the `finally` assigns each kept animation its recorded `startTime` when that was non-null and its `playbackRate` is not 0, and its recorded `currentTime` otherwise (with rate 0, setting `startTime` leaves the seeked hold time in place; Codex task review round 1); still a plain assignment with no `pause()` or `play()`. Restoring `currentTime` alone made the browser recompute `startTime` from the timeline time one rounding step off (12.9 read back as 12.899999999999999), and the state check failed in 2 of 5 runs; with the `startTime` restore it passed 10 of 10 (Task 1 implementer, 2026-12-19). Seeking still assigns `currentTime`. The spec's decision 1 is unchanged.
- Produces: `inPage(page, entry, ...args)` in `cli.mjs` (module-private): the expression passes `args.map((a) => JSON.stringify(a)).join(', ')` to `globalThis.uiMeasure.<entry>(...)`. One-argument calls build the same expression text as today.

**Mirror:** `tests/ui-measure/resolve-install.test.mjs:25-35` (`DEV` from `UI_MEASURE_TEST_ROOT`, SKIP without it) and `:230-256` (a launch that SKIPs when no browser starts); `skills/developing-user-interfaces/scripts/ui-measure-lib/cli.mjs:115-118` (the private-scope expression that runs `in-page.js`).

Correction (2026-12-19), spec Design §7 (where the settle tests run): the settle checks run under Playwright in a new `tests/ui-measure/settle.test.mjs`, not in the in-page runner. The in-page harness (`--dump-dom`, `--virtual-time-budget=5000`, an iframe) fires no animation frames, so transitions stay pending and a frame wait never returns (Task 1 implementer probes, 2026-12-19). The in-page runner is left unchanged. No spec decision changes.

- [ ] **Step 1: Write the harness in `settle.test.mjs`**

An ES module printing `PASS: <name>` / `FAIL: <name> <detail>` lines and exiting 1 on any FAIL, like `resolve-install.test.mjs`. It resolves Playwright with `resolvePlaywright({ cwd, env: { UI_MEASURE_RESOLVE_ROOT: process.env.UI_MEASURE_TEST_ROOT } })` and `launchBrowser` from `ui-measure-lib/resolve.mjs`, and prints `SKIP: settle: <reason>` and exits 0 when `UI_MEASURE_TEST_ROOT` is unset, nothing resolves, or no browser starts. A helper `animate(page, fixture, selectors, settle)` opens a 900x900 page on `file://<fixtures>/<fixture>`, then evaluates one string expression that: adds class `go` to `document.documentElement`; awaits two `requestAnimationFrame` callbacks; in one synchronous block records `before = window.uiTestState ? window.uiTestState() : null`, sets `window.uiTestEnds = { transitionend: 0, animationend: 0 }`, runs `in-page.js` in the same private scope `cli.mjs`'s `inPage` uses and calls `uiMeasure.onScreen(selectors, settle ? { settle: true } : undefined)`, records `after` the same way, and reads `readySame = window.uiTestReadySame ? window.uiTestReadySame() : null`; awaits two more frames; and returns `{ before, after, readySame, onScreen, ends: window.uiTestEnds }`. Add `settle.test.mjs` to the suite loop in `test-ui-measure.sh`.

- [ ] **Step 2: Write `settle-state.html`**

Nested elements `#finished > #paused > #k-run > #cand`, each a block, none positioned. `#cand` is `position: absolute; top: -40px` and holds text, with `transition: top 60s linear` and `.go #cand { top: 0 }`. `@keyframes grow` animates only `opacity` from 1 to 0.9, so no ancestor animation moves `#cand`. `#k-run` gets `.go #k-run { animation: grow 60s linear }`. `#paused` has `animation: grow 60s linear paused`. `#finished` has `animation: grow 1ms forwards`. `.go #k-run::after { content: ''; animation: grow 60s linear }`. A script on load starts `new Animation(null, document.timeline).play()` and `document.getElementById('k-run').animate([{ opacity: 1 }, { opacity: 0.9 }], 60000)`, calls `.reverse()` on the second, and keeps both in variables. `window.uiTestState()` returns `[playState, currentTime, pending, startTime]` for, in order: `#cand`'s `CSSTransition`, the `CSSAnimation`s of `#k-run`, `#paused` and `#finished` (found in `document.getAnimations()` by `effect.target`, `effect.pseudoElement === null` and `instanceof`), the reversed animation, the null-effect animation (both by variable), and `#k-run`'s `::after` `CSSAnimation` (`effect.pseudoElement === '::after'`). Its first call stores each of those animations' `ready` promise; `window.uiTestReadySame()` returns whether every one is still the same object. Capture-phase listeners on `document` increment `window.uiTestEnds.transitionend` and `.animationend` when the object exists.

- [ ] **Step 3: Write `settle-geometry.html`**

`body { margin: 0 }`. An in-flow `#wrap` (`position: relative; height: 100px`) with `.go #wrap { animation: tall 60s linear forwards }` (`forwards`, so the settled end holds 2000px; with no fill mode the end reads the base 100px), keyframes from `height: 100px` to `height: 2000px`. Inside it `#cand-a`: `position: absolute; top: 1500px; height: 20px`, holding text. Directly in `body`, `#cand-u`: `position: absolute; top: 1500px; height: 20px`, holding text.

- [ ] **Step 4: Write the failing checks**

```js
check('settle: onScreen leaves every animation as it found it', async () => {
  const out = await animate(page, 'settle-state.html', ['#cand'], true);
  assert.deepStrictEqual(out.after, out.before);
  assert.deepStrictEqual(out.before.map(s => s[0]),
    ['running', 'running', 'paused', 'finished', 'running', 'finished', 'running']);
  assert.ok(out.before.every(s => s[2] === false), 'an animation was pending before the call');
  assert.strictEqual(out.readySame, true);
  assert.deepStrictEqual(out.ends, { transitionend: 0, animationend: 0 });
  assert.deepStrictEqual(out.onScreen, [true]);
});
check('settle: an unrelated animation is not settled and an ancestor is, consistently', async () => {
  const settled = await animate(page, 'settle-geometry.html', ['#cand-a', '#cand-u'], true);
  assert.deepStrictEqual(settled.onScreen, [true, false]);
  const plain = await animate(page, 'settle-geometry.html', ['#cand-a', '#cand-u'], false);
  assert.deepStrictEqual(plain.onScreen, [false, false]);
});
```

- [ ] **Step 5: Run to verify they fail**

Run: `UI_MEASURE_TEST_ROOT=/Users/johnss51/.cache/hyperpowers/ui-measure-dev node tests/ui-measure/settle.test.mjs` (unsandboxed)
Expected: both `settle:` checks FAIL (the first on `onScreen` `[false]`, the second on `[false, false]`); no SKIP.

- [ ] **Step 6: Implement `onScreen`'s settle option in `in-page.js` and `inPage(page, entry, ...args)` in `cli.mjs`**

Per the Interfaces block. Without `settle`, `flowEnd` is computed once before the loop as today. Update the comment above `onScreen` (what settle touches and why the restore happens in the same call) and the one above `inPage`.

- [ ] **Step 7: Run the whole in-page suite and the CLI suite**

Run: `UI_MEASURE_TEST_ROOT=/Users/johnss51/.cache/hyperpowers/ui-measure-dev bash tests/ui-measure/test-ui-measure.sh` (unsandboxed)
Expected: no FAIL lines, both `PASS: settle:` lines, exit 0.

- [ ] **Step 8: Commit**

```bash
git add skills/developing-user-interfaces/scripts/ui-measure-lib/in-page.js skills/developing-user-interfaces/scripts/ui-measure-lib/cli.mjs tests/ui-measure/settle.test.mjs tests/ui-measure/test-ui-measure.sh tests/ui-measure/fixtures/settle-state.html tests/ui-measure/fixtures/settle-geometry.html
git commit -m "feat(ui-measure): settle an element's animations in onScreen"
```

### Task 2: The focus probe settles animations instead of disabling transitions

**Risk tier:** standard — changes which clipping findings the CLI writes

**Depends on:** Task 1

**Files:**
- Modify: `skills/developing-user-interfaces/scripts/ui-measure-lib/cli.mjs` (`probeFocus` and its comment, `:129-189`)
- Modify: `tests/ui-measure/cli.test.cjs` (new test in the Playwright group)
- Create: `tests/ui-measure/fixtures/offscreen-animated.html`

**Interfaces:**
- Consumes: `uiMeasure.onScreen(selectors, { settle: true })` and `inPage(page, entry, ...args)` from Task 1.

**Mirror:** `tests/ui-measure/cli.test.cjs:343-363`, a probe test asserting the exact clipping selectors per width.

- [ ] **Step 1: Write `offscreen-animated.html`**

Each case is an `<a href="#">` with an id, wholly above the viewport until focused, as in `offscreen.html`:
- `#skip-inline`: `position: absolute; top: -40px; left: 0`; `#skip-inline:focus { top: 0 }`; inline `style="transition: top .4s !important"`.
- `#skip-specific`: same geometry at `left: 120px`; `html body a#skip-specific { transition: top .4s !important }`.
- `<x-skip id="shadow-skip"><a href="#">shadow</a></x-skip>`: a custom element whose open shadow root holds `<slot>` and `<style>:host { position: absolute; top: -45px; left: 240px; display: block; transition: top .4s !important } :host(:focus-within) { top: 0 }</style>`.
- `#skip-kf-fwd`: `top: -60px; left: 360px`; `:focus { animation: drop .5s forwards }`, `@keyframes drop { from { top: -60px } to { top: 0 } }`.
- `#skip-kf-none`: `top: -60px; left: 480px`; `:focus { top: 0; animation: drop .5s }`.
- `#skip-kf-delay`: `top: -60px; left: 600px`; `:focus { animation: drop .5s .3s both }`.
- `<nav id="fw-nav"><a id="fw-skip" href="#">skip</a></nav>`: `#fw-skip { position: absolute; top: -50px; left: 720px; transition: top .3s }`, `#fw-nav:focus-within #fw-skip { top: 0 }`.
- One in-flow `<main>` paragraph so the page has content.

- [ ] **Step 2: Write the failing CLI test**

```js
{
  const out = tmp();
  const r = measure([fixture('offscreen-animated.html'), '--widths', '900', '--out', out]);
  const json = readJson(path.join(out, 'findings-default.json'));
  const clipping = json ? json.checks.clipping.findings.map((f) => f.selectors[0]) : null;
  report('animated reveals and a nav:focus-within reveal pass the probe',
    (r.code === 0 || r.code === 1) && Array.isArray(clipping) && clipping.length === 0,
    `${show(r)} ${JSON.stringify(clipping)}`);
}
```

- [ ] **Step 3: Run to verify it fails**

Run: `UI_MEASURE_TEST_ROOT=/Users/johnss51/.cache/hyperpowers/ui-measure-dev node tests/ui-measure/cli.test.cjs 2>&1 | grep -E 'animated reveals|off-screen'` (unsandboxed)
Expected: `FAIL: animated reveals ...` listing at least `#skip-inline`, `#skip-specific`, `#shadow-skip`, `#skip-kf-fwd`; the existing off-screen tests PASS.

- [ ] **Step 4: Change `probeFocus` in `cli.mjs`**

Remove the `Page.getFrameTree`, `CSS.createStyleSheet` and `CSS.setStyleSheetText` calls, the parent map and the ancestor loop. Read the root with `DOM.getDocument` at its default depth. Force `['focus', 'focus-visible', 'focus-within']` on the focus target only, read with `inPage(page, 'onScreen', [f.selectors[0]], { settle: true })`, and clear the target's forced states before checking the result. Error handling, the `null` result error and the `focusTarget` removal stay as they are. Rewrite the comment above `probeFocus`: Chromium applies `:focus-within` to the target's ancestors from the forced `:focus` (the `#fw-skip` and `#outer-skip` tests fail if it stops), and settling replaces the transition sheet, which lost to `!important` and shadow styles.

- [ ] **Step 5: Run the ui-measure suites**

Run: `UI_MEASURE_TEST_ROOT=/Users/johnss51/.cache/hyperpowers/ui-measure-dev bash tests/ui-measure/test-ui-measure.sh` (unsandboxed)
Expected: no FAIL lines; `PASS: animated reveals and a nav:focus-within reveal pass the probe`; `PASS: off-screen page: only the menu, #notab and the two drawers fail clipping`.

- [ ] **Step 6: Commit**

```bash
git add skills/developing-user-interfaces/scripts/ui-measure-lib/cli.mjs tests/ui-measure/cli.test.cjs tests/ui-measure/fixtures/offscreen-animated.html
git commit -m "fix(ui-measure): judge animated focus reveals at their end"
```

### Task 3: The page end treats a scrolling `body` as a clipping box

**Risk tier:** standard — changes clipping results

**Depends on:** Task 1

**Files:**
- Modify: `skills/developing-user-interfaces/scripts/ui-measure-lib/in-page.js` (`flowEnd` and its comment, `:215-240`)
- Modify: `tests/ui-measure/in-page.test.cjs`
- Create: `tests/ui-measure/fixtures/flowend-body.html`
- Create: `tests/ui-measure/fixtures/flowend-scroller.html`

**Mirror:** `tests/ui-measure/in-page.test.cjs:307-312`, a clipping check for an absolute element past the bottom.

- [ ] **Step 1: Write the fixtures**

`flowend-body.html`: `html { overflow: auto }`, `body { margin: 0; height: 100vh; overflow: auto }`, an in-flow `<div style="height: 3000px">` with a paragraph, and `#past` (`position: absolute; top: 1200px; left: 0; width: 200px; height: 20px`) holding text, directly in `body`.
`flowend-scroller.html`: `body { margin: 0 }`, an in-flow `#scroller` (`height: 1500px; overflow: auto`) holding `<div style="height: 3000px">` with a paragraph, and `#below` (`position: absolute; top: 1200px; left: 0; width: 200px; height: 20px`) holding text, directly in `body`.

- [ ] **Step 2: Write the failing checks**

```js
check('clipping: content inside a scrolling body does not lengthen the page', () => {
  const list = findings(measure('flowend-body.html', 900), 'clipping').filter(f => f.selectors[0] === '#past');
  assert.strictEqual(list.length, 1, show(list));
  assert.strictEqual(list[0].severity, 'fail');
});
check("clipping: an inner scroller's own rect lengthens the page", () => {
  const list = findings(measure('flowend-scroller.html', 900), 'clipping').filter(f => f.selectors[0] === '#below');
  assert.deepStrictEqual(list, []);
});
```

- [ ] **Step 3: Run to verify**

Run: `node tests/ui-measure/in-page.test.cjs 2>&1 | grep 'lengthen'` (unsandboxed)
Expected: the scrolling-body check FAILs; the inner-scroller check PASSes already (it pins existing behavior, so no failing run is expected for it).

- [ ] **Step 4: Implement `bodyClips` in `flowEnd`**

`bodyClips` is `!bodyOverflowPropagates()` and `document.body`'s computed `overflowX` or `overflowY` is not `visible`. When true, the ancestor walk treats `body` like any other clipping box and `document.body.getBoundingClientRect().bottom` counts toward the end. When false, nothing changes. Update the comment above `flowEnd`.

Correction (2026-12-19), spec Design §2 (page end): `bodyClips` tests `document.body`'s computed `overflowY` alone, not either axis. `flowEnd` is a vertical bound, and `overflow-x: clip` with `overflow-y: visible` leaves vertical overflow visible, so a full-height `body` clipped only horizontally would cut the page end at its box and report visible content as clipped (Codex task review round 1). `overflow-x: hidden` still counts: it computes `overflowY` to `auto`. The existing either-axis test for other ancestors is unchanged.

- [ ] **Step 5: Run the ui-measure suites**

Run: `UI_MEASURE_TEST_ROOT=/Users/johnss51/.cache/hyperpowers/ui-measure-dev bash tests/ui-measure/test-ui-measure.sh` (unsandboxed)
Expected: no FAIL lines.

- [ ] **Step 6: Commit**

```bash
git add skills/developing-user-interfaces/scripts/ui-measure-lib/in-page.js tests/ui-measure/in-page.test.cjs tests/ui-measure/fixtures/flowend-body.html tests/ui-measure/fixtures/flowend-scroller.html
git commit -m "fix(ui-measure): end the page at a scrolling body's box"
```

### Task 4: Contrast and leaked values check text directly in `<body>`

**Risk tier:** standard — adds findings to two checks

**Depends on:** Task 3

**Files:**
- Modify: `skills/developing-user-interfaces/scripts/ui-measure-lib/in-page.js` (`measure()`, `:1263-1278`)
- Modify: `tests/ui-measure/in-page.test.cjs`
- Create: `tests/ui-measure/fixtures/body-text.html`

**Mirror:** `tests/ui-measure/in-page.test.cjs:413-420`, a contrast fail check.

- [ ] **Step 1: Write `body-text.html`**

`body { margin: 0; background: #fff; color: #999; font-size: 16px }`. Body children in order: the text node `Low contrast body text`, `<p id="inner" style="color: #000">Readable</p>`, the text node `undefined`.

- [ ] **Step 2: Write the failing checks**

```js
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
```

- [ ] **Step 3: Run to verify the first fails**

Run: `node tests/ui-measure/in-page.test.cjs 2>&1 | grep 'body text:'` (unsandboxed)
Expected: the first check FAILs, the scope check PASSes.

- [ ] **Step 4: Pass `body` to the two text checks in `measure()`**

`const textual = inScope(document.body, scope) && isVisible(document.body) && hasOwnText(document.body) ? [document.body, ...scoped] : scoped;` goes to `checkContrast` and `checkLeakedValues`; the other four checks keep `scoped`.

- [ ] **Step 5: Run the ui-measure suites**

Run: `UI_MEASURE_TEST_ROOT=/Users/johnss51/.cache/hyperpowers/ui-measure-dev bash tests/ui-measure/test-ui-measure.sh` (unsandboxed)
Expected: no FAIL lines.

- [ ] **Step 6: Commit**

```bash
git add skills/developing-user-interfaces/scripts/ui-measure-lib/in-page.js tests/ui-measure/in-page.test.cjs tests/ui-measure/fixtures/body-text.html
git commit -m "fix(ui-measure): check text placed directly in body"
```

### Task 5: Static pseudo-elements outside a grid are not contrast layers

**Risk tier:** standard — changes contrast results

**Depends on:** Task 4

**Files:**
- Modify: `skills/developing-user-interfaces/scripts/ui-measure-lib/in-page.js` (`imagePaint`, and the comments above it and `pseudoBox`, `:980-1041`)
- Modify: `tests/ui-measure/in-page.test.cjs`
- Create: `tests/ui-measure/fixtures/contrast-pseudo.html`
- Create: `tests/ui-measure/fixtures/contrast-layers.html`

**Mirror:** `tests/ui-measure/in-page.test.cjs:443-460`, contrast needs-review checks over `contrast-underlay.html` (its `#scrim-hero` already covers the absolute `inset: 0` scrim the spec names).

- [ ] **Step 1: Write the fixtures**

`contrast-pseudo.html`, white page, black text:
- `<button id="icon-btn">Save</button>` with `#icon-btn::before { content: ''; display: inline-block; width: 16px; height: 16px; background: #333 }`.
- `<div id="grid-hero">` with `display: grid` and `#grid-hero::before { content: ''; grid-area: 1 / 1; background: rgba(0, 0, 0, .6) }`, holding `<p id="grid-text" style="grid-area: 1 / 1; color: #fff">Over the scrim</p>`.

`contrast-layers.html`, white page:
- `<div style="opacity: .5"><p id="op-text" style="color: #000">Faded</p></div>`.
- `<div style="filter: blur(1px)"><p id="filter-text" style="color: #000">Blurred</p></div>`.
- `<div style="background: rgb(0, 0, 255)"><p id="rgba-text" style="background: rgba(255, 255, 255, .5); color: #6666cc">Composited</p></div>`.

- [ ] **Step 2: Write the checks**

```js
check('contrast: a static ::before icon does not put its label under review', () => {
  const list = findings(measure('contrast-pseudo.html', 900), 'contrast').filter(f => names(f, '#icon-btn'));
  assert.deepStrictEqual(list, []);
});
check('contrast: a grid-stacked ::before scrim still puts text under review', () => {
  const list = findings(measure('contrast-pseudo.html', 900), 'contrast').filter(f => names(f, '#grid-text'));
  assert.strictEqual(list.length, 1, show(list));
  assert.strictEqual(list[0].severity, 'needs-review');
  assert.match(list[0].values.reason, /a color layer in #grid-hero::before/);
});
check('contrast: opacity and filter are review, rgba composites', () => {
  const list = findings(measure('contrast-layers.html', 900), 'contrast');
  const by = id => list.find(f => names(f, id));
  assert.strictEqual(by('#op-text').values.reason, 'text under opacity below 1');
  assert.strictEqual(by('#filter-text').values.reason, 'text under a filter');
  assert.strictEqual(by('#rgba-text').severity, 'fail');
  assert.strictEqual(by('#rgba-text').values.background, 'rgb(128, 128, 255)');
});
```

- [ ] **Step 3: Run to verify**

Run: `node tests/ui-measure/in-page.test.cjs 2>&1 | grep 'contrast: a static\|contrast: a grid\|contrast: opacity'` (unsandboxed)
Expected: the static-icon check FAILs; the grid-scrim and opacity checks PASS (they pin existing behavior).

- [ ] **Step 4: Skip static pseudo-elements in `imagePaint`**

A `::before`/`::after` whose computed `position` is `static` adds no layer unless the host's computed `display` is `grid` or `inline-grid`. Update the comment above `imagePaint` (why static ones are skipped and why grid hosts are not) and the `pseudoBox` comment (its button-icon example now applies only to a positioned icon).

Correction (2026-12-19), spec Design §2 (static pseudo-elements): the skip also leaves a static pseudo-element in as a layer when its paint can leave its layout box: a computed `box-shadow`, `text-shadow`, `filter`, `transform`, `translate`, `rotate`, `scale`, `offset-path` or `border-image-source` other than `none`, an `outline-style` other than `none`, or a negative margin on any side (the list was completed after Codex task review round 3 found `text-shadow` missing; your human partner approved one round past the cap). Those can put the pseudo-element's paint under adjacent text, and skipping them would measure the text against the ancestor background and pass it falsely (Codex task review round 1). Keeping them errs toward needs-review, which is the behavior before this task.

- [ ] **Step 5: Run the ui-measure suites**

Run: `UI_MEASURE_TEST_ROOT=/Users/johnss51/.cache/hyperpowers/ui-measure-dev bash tests/ui-measure/test-ui-measure.sh` (unsandboxed)
Expected: no FAIL lines, including the existing `contrast-underlay.html` checks.

- [ ] **Step 6: Commit**

```bash
git add skills/developing-user-interfaces/scripts/ui-measure-lib/in-page.js tests/ui-measure/in-page.test.cjs tests/ui-measure/fixtures/contrast-pseudo.html tests/ui-measure/fixtures/contrast-layers.html
git commit -m "fix(ui-measure): stop reviewing text beside a static pseudo-element"
```

### Task 6: A lock held by a dead run is taken over

**Risk tier:** high — locking that keeps concurrent runs from mixing files

**Depends on:** Task 2

**Files:**
- Modify: `skills/developing-user-interfaces/scripts/ui-measure-lib/cli.mjs` (new `createHolding` and exported `reserveState`; `measureAll`'s reservation, `:293-304`)
- Modify: `tests/ui-measure/cli.test.cjs`

**Interfaces:**
- Produces: `export function reserveState(lock: string, { pid: number, alive?: (pid: number) => boolean, onBroken?: () => void }): void`. Returns when the state is reserved (the lock then holds `${pid}\n`); throws `RunError` otherwise. Default `alive`: `process.kill(pid, 0)` succeeds or throws `EPERM` → true; throws `ESRCH` → false. The state and directory in its message come from the lock path (`.lock-<state>` in `<out>`).
- Module-private: `createHolding(path: string, content: string): void`: writes `content` to `${path}.${process.pid}.tmp`, `linkSync`s it to `path`, removes the temporary file in a `finally`; `EEXIST` from `linkSync` propagates; any other `linkSync` error falls back to `writeFileSync(path, content, { flag: 'wx' })`.

Behavior (spec §3): create the lock holding `${pid}\n`; on `EEXIST` read it; if it holds a positive integer `old` with `alive(old)` false, create `${lock}.break` holding `${pid}\n`, re-read the lock, and only if it still holds exactly `old` and `alive(old)` is still false (asked again under the break lock, so a pid reused by a new run in between is not removed; added after the Task 6 review): remove it, call `onBroken?.()`, create the lock holding `${pid}\n`; remove `${lock}.break` in a `finally`. In every other case (empty, unreadable or non-pid content, a live pid, a changed lock, an existing `.break`, `EEXIST` on the re-create) throw `RunError` with `state <state> is being measured by another run in <out>; if none is, remove <lock>`, adding ` and <lock>.break` when that file exists. Other errors from creating the lock keep the `cannot reserve state <state> in <out>: <message>` wording.

**Mirror:** `tests/ui-measure/cli.test.cjs:480-489` (direct import tests) and `:200-213` (reserved-state test).

- [ ] **Step 1: Write the failing direct tests**

In the import block beside `validateChecks`, import `reserveState`; in a fresh `tmp()` directory with `lock = path.join(dir, '.lock-x')`:

```js
// a dead pid, no interference: taken over
fs.writeFileSync(lock, '999999\n');
reserveState(lock, { pid: 5555, alive: (p) => p !== 999999 });
report('reserveState takes over a dead pid', fs.readFileSync(lock, 'utf8') === '5555\n'
  && !fs.existsSync(`${lock}.break`));

// a faster run takes it over between the read and the break: left alone
fs.writeFileSync(lock, '999999\n');
let threw = '';
try {
  reserveState(lock, { pid: 5555, alive: (p) => {
    if (p === 999999) { fs.writeFileSync(lock, '424242\n'); return false; }
    return true;
  } });
} catch (e) { threw = e.message; }
report('reserveState leaves a lock a faster run took over', threw.includes('being measured by another run')
  && fs.readFileSync(lock, 'utf8') === '424242\n' && !fs.existsSync(`${lock}.break`));

// a step-1 run wins between removal and re-create: left alone
fs.writeFileSync(lock, '999999\n');
threw = '';
try {
  reserveState(lock, { pid: 5555, alive: (p) => p !== 999999,
    onBroken: () => fs.writeFileSync(lock, '434343\n') });
} catch (e) { threw = e.message; }
report('reserveState leaves a lock created between removal and re-create', threw.includes('being measured by another run')
  && fs.readFileSync(lock, 'utf8') === '434343\n' && !fs.existsSync(`${lock}.break`));
```

Each case starts from a directory holding only the lock it writes (remove leftovers between cases).

- [ ] **Step 2: Write the failing command tests (Playwright group)**

Beside the reserved-state test, each in its own `tmp()` `--out`, running `overflow-clean.html` at `--widths 390 --state x`:
- A dead pid: `const dead = spawnSync(process.execPath, ['-e', '']).pid;` written as `${dead}\n` to `.lock-x`. Assert exit 0 or 1, and `fs.readdirSync(out)` has no entry starting with `.lock-x` (no lock, `.break` or `.tmp` left).
- `${process.pid}\n`, an empty lock, and `garbage\n`: each exits 2, stderr includes `being measured by another run` and the lock path, and the lock's content is unchanged.
- A dead pid beside an existing `.lock-x.break`: exits 2, stderr includes both paths, both files remain.
- `.lock-x` as a directory: exits 2 with `being measured by another run`, and the directory remains.
- A stray `.lock-x.12345.tmp` and no lock: exits 0 or 1, and the stray file is still there.

- [ ] **Step 3: Run to verify they fail**

Run: `UI_MEASURE_TEST_ROOT=/Users/johnss51/.cache/hyperpowers/ui-measure-dev node tests/ui-measure/cli.test.cjs 2>&1 | grep -iE 'reserveState|lock|dead'` (unsandboxed)
Expected: the import fails or the `reserveState` reports FAIL; the dead-pid command test FAILs with exit 2.

- [ ] **Step 4: Implement `createHolding` and `reserveState`, and call `reserveState(lock, { pid: process.pid })` from `measureAll`**

`measureAll` sets `locked = true` after `reserveState` returns; its `finally` removes the lock as today.

- [ ] **Step 5: Run the ui-measure suites**

Run: `UI_MEASURE_TEST_ROOT=/Users/johnss51/.cache/hyperpowers/ui-measure-dev bash tests/ui-measure/test-ui-measure.sh` (unsandboxed)
Expected: no FAIL lines, including `a reserved state exits 2 and touches nothing` and `concurrent runs of one state leave one run's files`.

- [ ] **Step 6: Commit**

```bash
git add skills/developing-user-interfaces/scripts/ui-measure-lib/cli.mjs tests/ui-measure/cli.test.cjs
git commit -m "fix(ui-measure): take over a lock whose run no longer exists"
```

### Task 7: An automated launch from the cache's Chromium

**Risk tier:** low — test-only change

**Depends on:** none

**Files:**
- Modify: `tests/ui-measure/resolve-install.test.mjs`

**Mirror:** `tests/ui-measure/resolve-install.test.mjs:230-256`, a launch test inside `withPackage` that SKIPs when no browser starts.

- [ ] **Step 1: Write the test**

`await withPackage('launchBrowser uses the cache browsers', async (name) => { ... })`. The browser directory is `process.env.PLAYWRIGHT_BROWSERS_PATH`, else `join(homedir(), 'Library', 'Caches', 'ms-playwright')` on darwin and `join(homedir(), '.cache', 'ms-playwright')` elsewhere; print `SKIP: <name>: no Chromium in <dir>` when it has no entry starting with `chromium`. Build `cache = tmp()` with `link(join(cache, 'node_modules'))` and `symlinkSync(<browser dir>, join(cache, 'browsers'))`, and `project = tmp()` with `link(join(project, 'node_modules'))`. With `env = { UI_MEASURE_CACHE: cache }` and `const reject = { launch: () => Promise.reject(new Error('no own browsers')) }`, call `launchBrowser` with `{ chromium: reject, source: 'cache', browsersPath: join(cache, 'browsers'), dir: cache, name: 'playwright-core' }` and with `{ chromium: reject, source: 'project', browsersPath: join(cache, 'browsers'), dir: project, name: 'playwright-core' }`. For each, open a page, `setContent('<p>ok</p>')`, and require `textContent('p') === 'ok'`; close the browser. Report one PASS line per source: `launchBrowser uses the cache browsers (cache hit)` and `(project hit)`. A launch that throws prints SKIP with the first error line, as at `:244-246`.

- [ ] **Step 2: Run it**

Run: `UI_MEASURE_TEST_ROOT=/Users/johnss51/.cache/hyperpowers/ui-measure-dev node tests/ui-measure/resolve-install.test.mjs 2>&1 | grep 'cache browsers'` (unsandboxed)
Expected: `PASS: launchBrowser uses the cache browsers (cache hit)` and `PASS: launchBrowser uses the cache browsers (project hit)`. A SKIP on this host is a task failure to report, not a pass.

- [ ] **Step 3: Check it can fail**

Temporarily point the cache's `browsers` link at an empty directory and rerun; expected: SKIP or FAIL, not PASS. Restore the test.

- [ ] **Step 4: Commit**

```bash
git add tests/ui-measure/resolve-install.test.mjs
git commit -m "test(ui-measure): launch Chromium from the cache's browsers"
```

### Task 8: Validation note and BACKLOG

**Risk tier:** low — documentation only

**Depends on:** Task 2, Task 3, Task 4, Task 5, Task 6, Task 7

**Files:**
- Modify: `docs/hyperpowers/2026-12-16-ui-measure-validation.md` (one sentence near the top)
- Modify: `BACKLOG.md` (the "2026-12-18: ui-measure off-screen and exit follow-ups" and "2026-12-17: ui-measure minors from the developing-user-interfaces review" entries)

- [ ] **Step 1: Add the note's sentence**

After the opening paragraph: the `scratch-t5` paths this note cites were in an SDD workspace that has since been deleted, so the commands are kept but their outputs cannot be re-checked.

- [ ] **Step 2: Edit BACKLOG.md**

Per spec §6. The 2026-12-18 entry keeps only: SKILL.md's exit 2 bullet omits measuring errors (skill text, needs an eval); a page that patches built-ins (out of scope); and a new sentence: a wholly off-screen custom element whose only focusable content is in its shadow root gets no focus target (`focusTargetOf` and `DOM.querySelector` do not enter shadow roots) and stays a clipping fail. Its Source line gains `docs/hyperpowers/specs/2026-12-19-ui-measure-followups-design.md`. The 2026-12-17 entry keeps only: the error text order, the `hasLineText` and `imagePaint` cost, the limits documented in comments (plain-colour `pointer-events: none` overlays, listeners added after `measure()`, the `pseudoBox` approximation), absolute pseudo-elements on the text's own host still judged through the host's box, and wrapped-grid text pairs in alignment.

- [ ] **Step 3: Commit**

```bash
git add docs/hyperpowers/2026-12-16-ui-measure-validation.md BACKLOG.md
git commit -m "docs: close the ui-measure follow-ups in BACKLOG"
```

- [ ] **Step 4: Run the quick check over the commit**

Run: `bash tests/run-quick.sh <task base>..HEAD`
Expected: exit 0, no map doubt.

### Task 9: Verify the round

**Risk tier:** low — runs checks, changes no file

**Depends on:** Task 8

**Files:** none

- [ ] **Step 1: The ui-measure suites with Playwright**

Run: `UI_MEASURE_TEST_ROOT=/Users/johnss51/.cache/hyperpowers/ui-measure-dev bash tests/ui-measure/test-ui-measure.sh > <scratch>/ui.log 2>&1; echo $?` (unsandboxed)
Expected: `0`; `grep -c '^FAIL' <scratch>/ui.log` is `0`; `grep '^SKIP' <scratch>/ui.log` prints nothing; both `launchBrowser uses the cache browsers` lines are PASS.

- [ ] **Step 2: The 2026-12-18 probe page**

Run: `skills/developing-user-interfaces/scripts/ui-measure file:///Users/johnss51/.cache/hyperpowers/ui-offscreen-probe/page.html --widths 900 --out <scratch>/probe` with `UI_MEASURE_RESOLVE_ROOT=/Users/johnss51/.cache/hyperpowers/ui-measure-dev` (unsandboxed)
Expected: exit 1; the clipping findings in `findings-default.json` are exactly `#drawer`, `#drawer-r` and `#menu`.

- [ ] **Step 3: The offline suite**

Run `bash tests/run-offline.sh > <scratch>/offline.log 2>&1; echo $? > <scratch>/offline.exit` unsandboxed as a tracked background job, and wait with `skills/finishing-a-development-branch/scripts/wait-exit <scratch>/offline.exit --max-ms 540000`, repeated while it prints `running`.
Expected: exit 0. A failure that also fails on `main` at 83ca3d71 is reported as pre-existing, with its log lines.
