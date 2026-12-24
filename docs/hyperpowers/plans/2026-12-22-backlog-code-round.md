# Backlog Code Round: Hyperpowers Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use hyperpowers:subagent-driven-development (recommended) or hyperpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. A correction added during execution that alters one of the spec's decisions names it: `Correction (<date>), decision <N> (<title>):`.

**Spec:** docs/hyperpowers/specs/2026-12-22-backlog-code-round-design.md

**Goal:** Close the four 2026-12-22 `BACKLOG.md` entries (spec Part 2: ui-measure test gaps and behaviour follow-ups, resolve-install launch tests, gate-run test and reasons) and leave `BACKLOG.md` holding only open work.

**Architecture:** Stage 1 adds the ui-measure tests that pin working paths (Tasks 1 to 3), then makes the five ui-measure behaviour fixes one per task (Tasks 4 to 8, with the `pseudoRules` measurement and its conditional cache in Task 6), then the resolve-install test fixes (Task 9). Stage 2 changes `gate-run`'s lens reasons and steadies its case 8 test. Stage 3 trims `BACKLOG.md`, re-reads the site pages and runs every check. The 6.30.1 release follows Finish (Global Constraints).

**Tech Stack:** Plain JavaScript run in Chromium (in-page), Node ESM/CJS test scripts, Playwright via `UI_MEASURE_TEST_ROOT`; bash.

## Global Constraints

- SDD lanes: serial
- Runs after the evals plan (`docs/hyperpowers/plans/2026-12-22-backlog-code-round-evals.md`) has merged into the evals `main`; do not start Task 1 before that merge.
- The ui-measure group runs unsandboxed: `UI_MEASURE_TEST_ROOT=/Users/johnss51/.cache/hyperpowers/ui-measure-dev bash tests/ui-measure/test-ui-measure.sh`. A new test that prints SKIP there is a failure of the task. Single suites run the same way, for example `UI_MEASURE_TEST_ROOT=/Users/johnss51/.cache/hyperpowers/ui-measure-dev node tests/ui-measure/in-page.test.cjs`.
- Per task: `tests/run-quick.sh <task base>..<head>` must pass (it fails on a map doubt).
- Git writes inside the worktree (commit, rm) run with the sandbox off.
- No skill text changes: `skills/*/SKILL.md` and the skills' other `.md` files stay untouched; scripts under `skills/*/scripts/` change.
- Testing rule (spec Testing): a behaviour fix starts with a test that fails on base. Test-only items pass on base by design: Tasks 1, 2 and 3, Task 9 items 2 and 3, and the case 8 budget in Task 11. Each Task 1 to 3 assertion is shown to fail against a temporary, uncommitted break of the code it guards; the task report names each break and the FAIL line it produced, and `git diff --stat` is empty for the shipped file before the commit.
- Tasks 4 to 8 and Task 11, which change shipped scripts, each add one bullet under a `## Unreleased` heading at the top of `CHANGELOG.md` (the first of them creates the heading above `## 6.30.0 (2026-12-23)`), in the existing `- **Bold lead sentence.** detail` form. Test-only, documentation and verification tasks add none.
- Before every commit: `git diff --cached | python3 ~/.claude/scripts/realval-scan.py` → `hits: 0`; no dollar figures; no `Co-Authored-By` line or AI attribution.
- Nothing is pushed.
- Release (after Finish merges into main, run by the controller, not a task): `/Users/johnss51/Applications/micromamba/envs/main/bin/vrzn bump patch -y` (6.30.1), turn `## Unreleased` into `## 6.30.1 (<date>)`, `bash tests/docs/docs-check.sh --refresh`, then `bash tests/docs/docs-check.sh --release` must pass, commit `chore: release 6.30.1`, `git tag v6.30.1 <sha>` (lightweight), then `git -C .worktrees/plugin-install checkout v6.30.1` (sandbox off).
- **Merge-expected files:** `CHANGELOG.md`, `BACKLOG.md`

## Review Focus

1. A focus probe on a page with one light-DOM target and one shadow-path target: the document is fetched pierced, so the shadow path still resolves. Pinned in Task 8 (`documentParams` with mixed targets).
2. A `::before` with `content: no-open-quote` and an inherited text-shadow: it draws nothing, so its label stays out of review. Pinned in Task 4.
3. A Codex `task` that exits non-zero with an empty stderr, or with a stderr line longer than 200 characters holding a tab: the reason is `task exited N` with no trailing colon, or the line cut to 200 characters with no control character. Pinned in Task 11.
4. If Task 6 adds the rule cache: a stylesheet rule added between two `measure()` calls is seen by the second call. Pinned in Task 6's conditional steps.
5. A resolve where both the project package and the cache package are unusable: the error names both problems and says "not found" about neither. Pinned in Task 7.

## Grounding

- Contrast: `skills/developing-user-interfaces/scripts/ui-measure-lib/in-page.js:1505-1549` (`contrastFindings`, fail `values.ratio: round2(ratio)` at `:1541`), `:1370-1391` (`DISPLACING`, `SIDES`, `MARGINS`, `displacedFrom`), `:1404-1415` (`imageUnderlay`), `:1264-1293` (`contentDrawsText`), `:1294-1300` (`paintCanEscape`).
- Positioned pseudo-element box: `in-page.js:1076-1139` (`positionedBox`; `pseudoRules` call `:1097`, `authoredPx` call `:1107`), `:1141-1154` (`PX`, `authoredPx`), `:1156-1214` (`pseudoRules`), `:1597-1616` (`measure`).
- Alignment: `in-page.js:436-440` (`alignmentKind`), `:470-512` (`forEachAlignmentPair`; tag `:483`, comparison `:504`).
- Focus targets: `in-page.js:357-368` (`focusTargetOf`), `:375-387` (`targetPathFor`), `:842-886` (`checkClipping`; a covered parent skips its children `:848-851`, `focusTarget` `:879-881`).
- Settle: `in-page.js:1636-1668` (`onScreen`, restore loop in `finally`), `:1675-1688` (`seekToEnd`).
- CLI focus probe: `skills/developing-user-interfaces/scripts/ui-measure-lib/cli.mjs:145-174` (`probeFocus`, `DOM.getDocument` at `:153`); `ui-measure-lib/target-path.mjs:12-27` (`resolveTargetPath`).
- Resolve: `ui-measure-lib/resolve.mjs:21-23` (`packagesIn`), `:27-34` (`walkUp`), `:38-49` (`tryLoad`), `:55-77` (`resolvePlaywright`, problems message `:74`, no-problem message `:75-76`).
- In-page test shape: `tests/ui-measure/in-page.test.cjs:55-80` (`runner`, the object posted at `:67`), `:117-152` (`renderChecked`, `measure`, `findings`, `names`, `show`, `check`), contrast table `:553-569`, displaced tests `:591-608`, counter test `:540-543`, stacked cards `:214-229`, shadow tests `:750-787`; fixtures flat in `tests/ui-measure/fixtures/*.html` (`contrast-displaced.html`, `contrast-abs-icon.html:9-17`, `contrast-pseudo.html:11-17`, `alignment-card-grid.html`, `offscreen-shadow.html`).
- Settle test shape: `tests/ui-measure/settle.test.mjs:40-61` (`animate`), `:63-77` (`assertSameState`), `:79-88` (`check`), scroll-driven test `:107-112`; fixture `tests/ui-measure/fixtures/settle-scroll-driven.html` (`tracked`, `plain`, `uiTestState`).
- Offline target-path test shape: `tests/ui-measure/target-path.test.mjs:9-13` (`report`), `:28-39` (`ROOT`, `QUERIES`, `SHADOWS`, `fakeSend`), `:41-47` (`outcome`).
- Resolve/launch tests: `tests/ui-measure/resolve-install.test.mjs:22-25` (`report`), `:33-36` (`withPackage`), `:47-57` (resolve lead test), `:166-177` (`stubPackage`), `:179-196` (project-hit test), `:198-213` (cache-without test), `:246-254` (`controlLaunch`), `:258-270` (`chromiumUnder`), `:274-277` (`classifyLaunchFailure`), `:285-286` (its stub tests), `:302-327` and `:331-366` (live launch tests, failure branches `:315-316` and `:353-354`).
- gate-run: `skills/requesting-code-review/scripts/gate-run:82-91` (settings check), `:124-134` (flags), `:250-277` (`run_until`, `forget`, `stop_child`), `:315-354` (`finish`, `- reason:` at `:331`), `:366-381` (document lens loop, `task exited` at `:377`), `:399-424` (code lens launch, launch log `:400`, unseen reason `:419`).
- gate-run tests: `tests/codex-review-gate/test-gate-run.sh:29-33` (`pass`, `fail`, `expect`, `expect_rc`), fake companion `:44-125` (`--model`/`--effort` stripped at `:71`, `task` branch `:73-79`, `adversarial-review` branch `:80-95`), `:141-159` (`newcase`, `run_gr`, `lens_section`, `dead`), case 8 `:201-207`, case 9c `:279-284`.
- Throwaway cost script to copy: `/Users/johnss51/.cache/hyperpowers/ui-measure-cost/run.mjs` (not in the repo; source-rewrite instrumentation of a `git show` copy).
- Changelog form: `CHANGELOG.md:5-14`.

---

## Stage 1: ui-measure

### Task 1: Contrast test gaps

**Risk tier:** low — test-only.

**Depends on:** none

**Files:**
- Modify: `tests/ui-measure/in-page.test.cjs` (`runner` `:55-80`; tests `:553-569`, `:604-608`)
- Modify: `tests/ui-measure/fixtures/contrast-displaced.html`, `tests/ui-measure/fixtures/contrast-abs-icon.html`

Spec Part 2.1 items 1, 2 and 5.

**Interfaces:**
- Produces (test harness): the `runner` posts a `facts` field, `typeof uiTestFacts === 'function' ? uiTestFacts() : null`, read before `uiMeasure.measure` runs (beside `scrollBefore`). `renderChecked(fixture, width).facts` gives it to a test. A fixture opts in by defining `window.uiTestFacts`.

**Mirror:** `tests/ui-measure/in-page.test.cjs:553-569`

- [ ] **Step 1: `#far`.** In `contrast-displaced.html` set `#far { color: #999 }`. Replace the test `contrast: a displaced caption away from the pseudo block is measured` with one of the same name asserting: the contrast findings naming `#far` have length 1; that finding's `severity === 'fail'`, `values.ratio === 2.85`, and `values.reason === undefined`.

- [ ] **Step 2: `displacedFrom` branches.** Add to `contrast-displaced.html`, each in its own `.block` host (the existing dark `::before`) with one `<p>` placed over the host's box:
  - `#b-fixed` with `p#t-fixed` `position: fixed` and no insets (it stays at its static place inside the host);
  - `#b-sticky` with `p#t-sticky` `position: sticky; top: 0`;
  - `#b-relative` with `p#t-relative` `position: relative; top: 10px`;
  - `#b-transform` with `p#t-transform` `transform: translateY(-4px)`;
  - `#b-offset-path` with `div` wrapper `offset-path: path('M 0 0 L 10 0')` holding a static `p#t-offset-path`;
  - `#b-margin` with `p#t-margin` `margin-top: -60px`;
  - `#b-ancestor` (`position: relative`) with a `div` wrapper `position: absolute; top: 10px` holding a static `p#t-ancestor`;
  - the exclusion: `#b-own`, a host with `position: absolute` (inside a `position: relative; height: 120px` container so it overlaps nothing else), holding an in-flow `p#t-own`.
  All text `color: #222`. Define `window.uiTestFacts` returning `{ stickyOverlaps }`: whether `#t-sticky`'s `getBoundingClientRect()` overlaps `#b-sticky`'s.

  Add a table-driven test loop over `[id, host]` pairs `['#t-fixed', '#b-fixed']`, `['#t-sticky', '#b-sticky']`, `['#t-relative', '#b-relative']`, `['#t-transform', '#b-transform']`, `['#t-offset-path', '#b-offset-path']`, `['#t-margin', '#b-margin']`, `['#t-ancestor', '#b-ancestor']`, each test named `contrast: displaced text (<id>) over an in-flow ::before goes to review`: the contrast findings naming `id` have length 1, `severity === 'needs-review'`, and `values.reason` matches `new RegExp('a color layer in ' + host + '::before')`. In the `#t-sticky` test also assert `renderChecked('contrast-displaced.html', 900).facts.stickyOverlaps === true`.
  Test `contrast: text in flow inside its own absolute host is not displaced`: no finding names `#t-own` with a reason matching `/::before/`.

- [ ] **Step 3: `#cb-percent`.** In `contrast-abs-icon.html` change `#cb-percent::before` to `width: 10%`. Define `window.uiTestFacts` returning `{ percentWidth: document.getElementById('cb-percent').getBoundingClientRect().width }`. In the table at `:553-569` keep the `#cb-percent` row as it is, and add a test `contrast: the percentage icon cannot reach the label by its own box`: `facts.percentWidth < 250` (the icon's own box, 8 + 0.1 × width + 6 px, reaches the label at 40 px only from width 260 up, so below 250 only the containing-block fallback gives the review).

- [ ] **Step 4: Run the suite and see every test pass** (test-only: these paths work on base).

Run: `UI_MEASURE_TEST_ROOT=/Users/johnss51/.cache/hyperpowers/ui-measure-dev node tests/ui-measure/in-page.test.cjs` (unsandboxed)
Expected: every line `PASS`, no `SKIP`.

- [ ] **Step 5: Show each assertion catches a break.** Make each break below in `in-page.js`, run the suite, record the FAIL line(s), and restore the file (`git diff --stat` on `in-page.js` empty afterwards):
  - `contrastFindings`: skip the element with id `far` (`if (el.id === 'far') continue;` at the top of the loop) → the `#far` test fails.
  - `displacedFrom`: remove the `absolute`/`fixed`/`sticky` line → the `#t-fixed`, `#t-sticky` and `#t-ancestor` tests fail.
  - `displacedFrom`: remove the `relative` offset line → the `#t-relative` test fails.
  - `displacedFrom`: remove the `DISPLACING` line → the `#t-transform` and `#t-offset-path` tests fail.
  - `displacedFrom`: remove the `MARGINS` line → the `#t-margin` test fails.
  - `displacedFrom`: drop `&& !hostLine.has(node)` from the walk condition → the `#t-own` test fails.
  - `authoredPx`: return `true` unconditionally → the `#cb-percent` row fails.

- [ ] **Step 6: Commit**

```bash
git add tests/ui-measure/in-page.test.cjs tests/ui-measure/fixtures/contrast-displaced.html tests/ui-measure/fixtures/contrast-abs-icon.html
git commit -m "test(ui-measure): pin #far's ratio, each displacedFrom branch and the percentage icon branch"
```

### Task 2: Settle test gaps

**Risk tier:** low — test-only.

**Depends on:** none

**Files:**
- Modify: `tests/ui-measure/settle.test.mjs` (`animate` `:40-61`, test `:107-112`)
- Modify: `tests/ui-measure/fixtures/settle-scroll-driven.html`
- Create: `tests/ui-measure/fixtures/settle-throw.html`

Spec Part 2.1 items 3 and 4.

**Interfaces:**
- Produces (test): `animate(page, fixture, selectors, settle, catchError = false)`; with `catchError` true the `onScreen` call is wrapped in `try`/`catch` and the result carries `error` (the message, or `null`), and `firstTimeAtThrow` (`window.uiTestFirstTimeAtThrow ?? null`). Existing calls are unchanged.

**Mirror:** `tests/ui-measure/settle.test.mjs:107-112`

- [ ] **Step 1: Scroll-driven fixture fields.** In `settle-scroll-driven.html`, `uiTestState` appends three fields to each entry: `a.effect.target.id`, `a.timeline instanceof ScrollTimeline`, `a.playbackRate`. In the test `settle: a reversed scroll-driven animation is left alone while the document animation settles`, before the `onScreen` assertion: `const sd = out.before.find(s => s[4] === 'sd'); assert.deepStrictEqual(sd.slice(5), [true, -1]);`.

- [ ] **Step 2: The throw fixture.** `settle-throw.html`: `#outer` runs a 60 s document animation from `transform: translateX(-3000px)` to `none`; `#inner` inside it runs a 60 s opacity animation (1 to 0.9); `a#cand` sits inside `#inner`. `tracked()` returns the document's animations on `#outer` and `#inner`. `uiTestState` returns per tracked animation `[a.effect.target.id, a.playState, plain(a.currentTime), a.pending, plain(a.startTime)]`. On `load`, the script replaces `tracked()[1].effect.getComputedTiming` with a function that sets `window.uiTestFirstTimeAtThrow = plain(tracked()[0].currentTime)` and throws `new Error('planted timing failure')`.

  Test `settle: a throw part way through settling restores the animations already moved`: `const out = await animate(page, 'settle-throw.html', ['#cand'], true, true);` then `assert.deepStrictEqual(out.before.map(s => s[0]), ['outer', 'inner'])` (the order `seekToEnd` walks), `assert.match(out.error, /planted timing failure/)`, `assert.strictEqual(out.firstTimeAtThrow, 60000)` (the outer animation had been moved to its end), and `assertSameState(out.after, out.before)`.

- [ ] **Step 3: Run the suite and see every test pass.**

Run: `UI_MEASURE_TEST_ROOT=/Users/johnss51/.cache/hyperpowers/ui-measure-dev node tests/ui-measure/settle.test.mjs` (unsandboxed)
Expected: every line `PASS`, no `SKIP`.

- [ ] **Step 4: Show each assertion catches a break**, restoring each file afterwards:
  - `in-page.js` `onScreen`: empty the restore loop in `finally` → the throw test fails in `assertSameState`.
  - `settle-scroll-driven.html`: remove the `load` listener's `playbackRate = -1` → the scroll-driven test fails on `[true, -1]`.

- [ ] **Step 5: Commit**

```bash
git add tests/ui-measure/settle.test.mjs tests/ui-measure/fixtures/settle-scroll-driven.html tests/ui-measure/fixtures/settle-throw.html
git commit -m "test(ui-measure): pin the settle restore after a throw and the scroll-driven fixture's timeline"
```

### Task 3: Sibling shadow hosts

**Risk tier:** low — test-only.

**Depends on:** Task 1

**Files:**
- Modify: `tests/ui-measure/fixtures/offscreen-shadow.html`
- Test: `tests/ui-measure/in-page.test.cjs` (beside `:779-787`)

Spec Part 2.1 item 6.

**Mirror:** `tests/ui-measure/in-page.test.cjs:779-787`

- [ ] **Step 1: Fixture.** Add `<div id="pair"><x-btn id="p1"></x-btn><x-btn id="p2"></x-btn></div>`, styled `#pair { position: absolute; top: -60px; left: 400px } #pair:focus-within { top: 0 }`, and define `x-btn` as a custom element with an open shadow root holding `<button>go</button>` and `:host { display: block }`.

- [ ] **Step 2: Test** `off-screen: the first of two sibling shadow hosts gives the focus target`: the clipping finding whose `selectors[0] === '#pair'` exists, its `values.focusTarget` is an array of length 2, item 0 is `'#p1'` and item 1 matches `/button/`.

- [ ] **Step 3: Run the in-page suite** (Task 1 Step 4 command). Expected: all PASS, no SKIP.

- [ ] **Step 4: Show it catches a break**: in `focusTargetOf`, iterate `[...tree.children].reverse()` → the new test fails (item 0 `'#p2'`). Restore.

- [ ] **Step 5: Commit**

```bash
git add tests/ui-measure/in-page.test.cjs tests/ui-measure/fixtures/offscreen-shadow.html
git commit -m "test(ui-measure): pin flat-tree order across two sibling shadow hosts"
```

### Task 4: open-quote and close-quote draw text

**Risk tier:** standard — changes a contrast verdict rule.

**Depends on:** Task 3

**Files:**
- Modify: `skills/developing-user-interfaces/scripts/ui-measure-lib/in-page.js:1264-1293`
- Modify: `tests/ui-measure/fixtures/contrast-pseudo.html`
- Test: `tests/ui-measure/in-page.test.cjs` (beside `:540-543`)
- Modify: `CHANGELOG.md`

Spec Part 2.2 item 1.

**Interfaces:**
- Produces: `contentDrawsText(content)` returns true for a bare identifier `open-quote` or `close-quote` (case-insensitive), and still false for `no-open-quote` and `no-close-quote`.

**Mirror:** `tests/ui-measure/in-page.test.cjs:540-543`

- [ ] **Step 1: Fixture and failing tests.** Add `#quote-btn` and `#noquote-btn` to `contrast-pseudo.html`, both with `text-shadow: 2px 2px 0 #000`; `#quote-btn::before { content: open-quote; display: inline-block; background: #333 }`, `#noquote-btn::before { content: no-open-quote; display: inline-block; width: 16px; height: 16px; background: #333 }`. Tests:
  - `contrast: a ::before drawing a quotation mark with an inherited text-shadow still puts its label under review`: findings naming `#quote-btn` have length 1.
  - `contrast: a ::before with no-open-quote and an inherited text-shadow does not put its label under review`: findings naming `#noquote-btn` deep-equal `[]`.

- [ ] **Step 2: Run and see the first fail** (in-page command). Expected: `FAIL: contrast: a ::before drawing a quotation mark ...`; the `no-open-quote` test passes.

- [ ] **Step 3: Implement**, and add `open-quote` and `close-quote` to the comment above `contentDrawsText`.

- [ ] **Step 4: Run the group.** Expected: all PASS, no SKIP.

- [ ] **Step 5: Commit** with the `## Unreleased` heading (if absent) and a bullet.

```bash
git add skills/developing-user-interfaces/scripts/ui-measure-lib/in-page.js tests/ui-measure CHANGELOG.md
git commit -m "fix(ui-measure): count open-quote and close-quote as drawn text"
```

### Task 5: img and svg pair as one tag across wrappers

**Risk tier:** standard — changes an alignment verdict rule.

**Depends on:** Task 4

**Files:**
- Modify: `in-page.js:446-512` (the comment above `forEachAlignmentPair` and `:483`)
- Create: `tests/ui-measure/fixtures/alignment-images.html`
- Test: `tests/ui-measure/in-page.test.cjs` (beside `:214-229`)
- Modify: `CHANGELOG.md`

Spec Part 2.2 item 3 and the Decisions entry **img and svg count as one tag in cross-wrapper alignment pairs**.

**Interfaces:**
- Produces: in `forEachAlignmentPair`, a member's pairing tag is `el.localName` for kind `text` and the kind (`'control'` or `'image'`) otherwise. The `byParent` group and the other rules are unchanged.

**Mirror:** `tests/ui-measure/in-page.test.cjs:214-229`

- [ ] **Step 1: Fixture and tests.** `alignment-images.html`: a `header#hdr` with `display: flex; gap: 16px; align-items: flex-start` holding `<div><img id="logo" width="24" height="24" src="data:image/svg+xml,..."></div>` and `<div><svg id="icon" width="24" height="24" style="position: relative; top: 3px">…</svg></div>`; and a `div#cards` grid like `alignment-card-grid.html`'s (`repeat(auto-fill, minmax(300px, 1fr))`, so it stacks at 390) of two `div.card`s, the first holding an `svg` with `margin-left: 16px`, the second an `img` with `margin-left: 0` (16 px apart, outside the 1 to 8 px window). Tests at width 390:
  - `alignment: an img and an svg in different wrappers of one flex row are paired`: the alignment findings naming both `#logo` and `#icon` have length 1, `severity === 'fail'`, `values.distance === 3`.
  - `alignment: an svg and an img in stacked cards are quiet`: no alignment finding has a selector starting with `#cards`.

- [ ] **Step 2: Run and see the first fail.** Expected: `FAIL: alignment: an img and an svg in different wrappers ...`; the stacked-cards test passes.

- [ ] **Step 3: Implement**, updating the comment to say images pair by kind, as controls do.

- [ ] **Step 4: Run the group.** Expected: all PASS, including `alignment: stacked cards do not pair a heading with a paragraph`.

- [ ] **Step 5: Commit**

```bash
git add skills/developing-user-interfaces/scripts/ui-measure-lib/in-page.js tests/ui-measure CHANGELOG.md
git commit -m "fix(ui-measure): pair an img and an svg across wrappers again"
```

### Task 6: One stylesheet walk per positioned pseudo-element, then measure

**Risk tier:** standard — changes the contrast box code path; the cache, if built, changes what every positioned pseudo-element reads.

**Depends on:** Task 2, Task 5

**Files:**
- Modify: `in-page.js:1097-1154` (and `:1156-1214`, `:1597-1616` only in the conditional steps)
- Create (not committed): `/Users/johnss51/.cache/hyperpowers/ui-measure-cost/run-pseudo.mjs`, `page-pseudo.html`
- Test (conditional): `tests/ui-measure/settle.test.mjs`
- Modify: `CHANGELOG.md`

Spec Part 2.2 item 2 and the Decisions entry **The `pseudoRules` cache depends on a measurement**.

**Interfaces:**
- Produces: `authoredPx(rules, props)` takes the rule list `positionedBox` already read (`rules` an array of `CSSStyleDeclaration`, never null at the call site) and no longer calls `pseudoRules`; it returns true when every rule declares each of `props` as a `PX` length or not at all. `positionedBox` calls `authoredPx(rules, ['width', 'height', x, y])`.
- Produces (conditional, Step 6): a module-scope `ruleCache` with three states: `undefined` outside `measure()` (no caching: `pseudoRules` walks as today), `null` inside `measure()` before first use, and the filled value once filled. `measure()` sets it to `null` before its checks and back to `undefined` in a `finally`; `pseudoRules(host, pseudo)`, finding `null`, fills it with the flattened list of `{ selectorText, style }` for every `CSSStyleRule` its walk reaches (with `@media`, `@supports`, `@import` and `@layer` handled as today), or a distinct `CANNOT_TELL` marker object when today's walk would return null for a reason that does not depend on `host` or `pseudo` (a stylesheet whose rules cannot be read); the per-host checks (`host.shadowRoot`, the pseudo-name tests, `host.matches`) run on each call. Its result for every `host` and `pseudo` equals the uncached walk's.

**Mirror:** `/Users/johnss51/.cache/hyperpowers/ui-measure-cost/run.mjs` (instrumentation by source rewrite)

- [ ] **Step 1: Write the measurement script.** Copy `run.mjs` to `run-pseudo.mjs`. Its page (`page-pseudo.html`) holds 200 `div.card` (`position: relative; padding: 4px 4px 4px 32px; width: 600px`), each with 10 `span.c` children and a `::before` of `position: absolute; left: 4px; top: 4px; width: 16px; height: 16px; background: #333` (a sized absolute pseudo-element, so `positionedBox` reaches `authoredPx`). The rewrite wraps `pseudoRules` (`function pseudoRules(host, pseudo) {`) instead of `imagePaint` and `hasLineText`, the repository is passed as argv[3] (`/Users/johnss51/Development/agents/hyperpowers` or the worktree), and it prints `commit=<sha> measure_ms=<median> pseudoRules_ms=<median>` over 3 warm-up and 15 timed `measure()` runs in one Chromium page at 1280x800.

- [ ] **Step 2: Measure the base.** Run (unsandboxed) `UI_MEASURE_TEST_ROOT=/Users/johnss51/.cache/hyperpowers/ui-measure-dev node /Users/johnss51/.cache/hyperpowers/ui-measure-cost/run-pseudo.mjs <task base sha> <worktree>`. Expected: one line in that format; record it.

- [ ] **Step 3: Implement the `authoredPx` signature change**, updating the comment above `authoredPx`.

- [ ] **Step 4: Run the group.** Expected: all PASS, no SKIP (the `contrast-abs-icon.html` tests cover the behaviour).

- [ ] **Step 5: Commit the change, then measure it.** Commit (CHANGELOG bullet: one stylesheet walk per sized absolute pseudo-element instead of two), then run the Step 2 command with the new commit sha. Decision: if the new `pseudoRules_ms` is at most a quarter of the new `measure_ms`, skip Steps 6 to 8 and put both lines and the verdict `close` in the report (Task 12's commit body carries them). Otherwise continue with Step 6.

```bash
git add skills/developing-user-interfaces/scripts/ui-measure-lib/in-page.js CHANGELOG.md
git commit -m "perf(ui-measure): read a positioned pseudo-element's rules once"
```

- [ ] **Step 6 (only when Step 5 found more than a quarter): Write the failing cache test** in `settle.test.mjs` (the Playwright harness that can run script between two calls): `cache: a stylesheet rule added between two measure() calls is read by the second`. On `contrast-abs-icon.html` at 900, in one `page.evaluate` with the in-page source loaded as `animate` does: `measure()`, then append a `<style>#cb-content::before { left: 30px; width: 60px }</style>`, then `measure()` again; the first result has no contrast finding naming `#cb-content` with a reason matching `/::before/`, the second has one `needs-review` finding naming it. It passes before the cache exists; it pins that the cache does not outlive a call.

- [ ] **Step 7 (conditional): Implement the cache** per the Interfaces block, then run the group (all PASS, no SKIP).

- [ ] **Step 8 (conditional): Commit, then measure the commit.** The cost script reads code only through `git show <sha>`, so it measures committed code: commit first, then run Step 2's command with the new commit sha and put all three lines (base, after Step 5, after the cache) in the report; Task 12's commit body carries them. No commit is amended.

```bash
git add skills/developing-user-interfaces/scripts/ui-measure-lib/in-page.js tests/ui-measure/settle.test.mjs CHANGELOG.md
git commit -m "perf(ui-measure): flatten the stylesheet rules once per measure"
```

### Task 7: The resolve error names the places it searched

**Risk tier:** standard — changes user-facing error text.

**Depends on:** none

**Files:**
- Modify: `skills/developing-user-interfaces/scripts/ui-measure-lib/resolve.mjs:55-77`
- Test: `tests/ui-measure/resolve-install.test.mjs` (beside `:47-57`)
- Modify: `CHANGELOG.md`

Spec Part 2.2 item 4.

**Interfaces:**
- Produces: `resolvePlaywright` collects `missing`, the places that held no package: `` `${resolve(cwd)} and its parents up to the git root` `` when no `project` was given and `walkUp` found none; `resolve(cwd, project)` when `project` was given and `packagesIn` finds nothing there; `` join(cache, 'node_modules') `` when the cache holds no package. With problems: `` `${problems.join('; ')}; playwright-core not found in ${missing.join(' or in ')}` `` when `missing` is non-empty, else `problems.join('; ')`. With no problems the message is unchanged (`` `playwright-core not found in ${where} or in ${join(cache, 'node_modules')}` ``).

**Mirror:** `tests/ui-measure/resolve-install.test.mjs:47-57`

- [ ] **Step 1: Write the failing tests** (offline, stubs only; each uses a `tmp()` directory with a `.git` and `stubPackage`-style throwing packages written as at `:49-53`):
  - `resolve names the searched project directories when only the cache package is unusable`: cwd a `.git` dir with no `node_modules`, cache holding a `playwright-core` whose `index.js` throws → `r.error` starts with `` `${cachePkg} is unusable` ``, includes `` `playwright-core not found in ${cwd} and its parents up to the git root` ``, and does not include `` `not found in ${join(cache, 'node_modules')}` ``.
  - `resolve with both packages unusable names both and says not found about neither`: project and cache each hold a throwing package → `r.error` includes both `is unusable` problems and does not include `not found`.
  - The existing `resolve leads with the unusable project package` keeps passing unchanged (explicit project with an unusable package, empty cache: the tail names the cache).

- [ ] **Step 2: Run and see the first two fail.**

Run: `UI_MEASURE_TEST_ROOT=/Users/johnss51/.cache/hyperpowers/ui-measure-dev node tests/ui-measure/resolve-install.test.mjs` (unsandboxed)
Expected: FAIL for both new tests.

- [ ] **Step 3: Implement** the Interfaces block; keep the comment that the unusable package leads.

- [ ] **Step 4: Run the suite.** Expected: all PASS.

- [ ] **Step 5: Commit**

```bash
git add skills/developing-user-interfaces/scripts/ui-measure-lib/resolve.mjs tests/ui-measure/resolve-install.test.mjs CHANGELOG.md
git commit -m "fix(ui-measure): name the searched directories after an unusable package"
```

### Task 8: Pierce the DOM only for shadow-path targets

**Risk tier:** standard — changes the focus probe's CDP call.

**Depends on:** none

**Files:**
- Modify: `skills/developing-user-interfaces/scripts/ui-measure-lib/target-path.mjs`, `skills/developing-user-interfaces/scripts/ui-measure-lib/cli.mjs:145-174`
- Test: `tests/ui-measure/target-path.test.mjs`
- Modify: `CHANGELOG.md`

Spec Part 2.2 item 5.

**Interfaces:**
- Produces: `export function documentParams(targets)` in `target-path.mjs`: `targets` is an array of focus targets (strings or arrays); returns `{ depth: -1, pierce: true }` when any target is an array, else `{}`. `probeFocus` calls `cdp.send('DOM.getDocument', documentParams(findings.map((f) => f.values.focusTarget).filter(Boolean)))`; the comment at `:152` says why.
- Assumption: `DOM.querySelector` on the document node from an unpierced `DOM.getDocument` returns a node id that `CSS.forcePseudoState` accepts, validate via Step 4's cli Playwright tests (`animated reveals and a nav:focus-within reveal pass the probe`, `focus probe reaches a target inside shadow roots`) passing with no SKIP, before Step 5. If they fail, stop and report.

**Mirror:** `tests/ui-measure/target-path.test.mjs:48-66`

- [ ] **Step 1: Write the failing tests** in `target-path.test.mjs` (import `documentParams` beside `resolveTargetPath`):
  - `plain selector targets get the shallow document`: `documentParams(['#skip', '#menu'])` deep-equals `{}`.
  - `a shadow path target gets the pierced document`: `documentParams([['#first', '#inner']])` deep-equals `{ depth: -1, pierce: true }`.
  - `mixed targets get the pierced document`: `documentParams(['#skip', ['#first', '#inner']])` deep-equals `{ depth: -1, pierce: true }`.

- [ ] **Step 2: Run and see them fail.**

Run: `node tests/ui-measure/target-path.test.mjs`
Expected: FAIL (`documentParams` is not exported).

- [ ] **Step 3: Implement** the Interfaces block.

- [ ] **Step 4: Run the group unsandboxed.** Expected: all PASS, no SKIP; the two cli tests named in the Assumption pass.

- [ ] **Step 5: Commit**

```bash
git add skills/developing-user-interfaces/scripts/ui-measure-lib tests/ui-measure/target-path.test.mjs CHANGELOG.md
git commit -m "fix(ui-measure): fetch the pierced DOM only when a focus target is a shadow path"
```

### Task 9: resolve-install launch test fixes

**Risk tier:** low — test-only (every change is in the test file).

**Depends on:** Task 7

**Files:**
- Modify: `tests/ui-measure/resolve-install.test.mjs:178-213,258-366`

Spec Part 2.3.

**Interfaces:**
- Produces (test): `function headlessShellFor(exe)` returns the sibling `chromium_headless_shell-<rev>` directory of `exe` when that directory holds a file `INSTALLATION_COMPLETE`, else `null`; `chromiumUnder` calls it for its fallback. `function launchFailureLine(name, failed, message, classification)` returns `{ kind: 'SKIP', line: `SKIP: ${name}: no browser can start here (${message})` }` for `'SKIP'` and `{ kind: 'FAIL', detail: `${failed} failed while the package browsers start: ${message}` }` for `'FAIL'`; both live launch tests call it (`failed` is `'the chrome channel'` and `'the cache browsers'`), printing `line` or calling `report(name, false, detail)`.

**Mirror:** `tests/ui-measure/resolve-install.test.mjs:285-286`

- [ ] **Step 1: Lift the current fallback unchanged** into `headlessShellFor(exe)` (it returns the sibling path when the directory exists), and write the offline tests against temporary layouts (`<tmp>/chromium-1259/chrome-mac/Chromium` as `exe`, never created):
  - `headless shell without INSTALLATION_COMPLETE is not used`: `<tmp>/chromium_headless_shell-1259/` exists with no marker → `headlessShellFor(exe) === null`.
  - `headless shell with INSTALLATION_COMPLETE is used`: the same directory plus an empty `INSTALLATION_COMPLETE` → returns `join(tmp, 'chromium_headless_shell-1259')`.

- [ ] **Step 2: Run and see the no-marker test fail** (unsandboxed command as in Task 7 Step 2). Expected: `FAIL: headless shell without INSTALLATION_COMPLETE is not used`.

- [ ] **Step 3: Require the marker** in `headlessShellFor`, with a one-line comment that Playwright writes it when an install finishes. Run again: both pass.

- [ ] **Step 4: Host-independent stub tests.** In `project hit loads the cache playwright-core for cached browsers` and `cache without playwright-core says so and goes on to chrome`, save `process.env.PLAYWRIGHT_BROWSERS_PATH`, set it to `'0'`, and restore it (delete when it was unset) in a `finally`. Expected sequences: `['project:default:0', `cache:default:${join(cache, 'browsers')}`, 'project:chrome:0']` and `['project:default:0', 'project:chrome:0']`. Add after each block: `report('<test name> restores PLAYWRIGHT_BROWSERS_PATH', process.env.PLAYWRIGHT_BROWSERS_PATH === saved)`.

- [ ] **Step 5: The wording helper.** Add `launchFailureLine` and call it at both sites (`:315-316` and `:353-354`). Offline tests: `launch failure line for SKIP` → `launchFailureLine('x', 'the chrome channel', 'boom', 'SKIP')` deep-equals `{ kind: 'SKIP', line: 'SKIP: x: no browser can start here (boom)' }`; `launch failure line for FAIL` → `launchFailureLine('x', 'the cache browsers', 'boom', 'FAIL')` deep-equals `{ kind: 'FAIL', detail: 'the cache browsers failed while the package browsers start: boom' }`.

- [ ] **Step 6: Run the suite unsandboxed, then once with `PLAYWRIGHT_BROWSERS_PATH=0` in the environment.** Expected: all PASS both times (before Step 4 the second run failed the two stub tests). Correction (2026-12-24): with `=0`, `launchBrowser uses the cache browsers` prints SKIP, on base too, because `0` names the package's own `.local-browsers`, which `ui-measure-dev` does not have; every other test passes.

- [ ] **Step 7: Show the Step 4 and 5 tests catch a break**: drop the `finally` restore in one stub test → its `restores` check fails; change `failed while` to `fails while` in `launchFailureLine` → the FAIL-line test fails. Restore both.

- [ ] **Step 8: Commit**

```bash
git add tests/ui-measure/resolve-install.test.mjs
git commit -m "test(ui-measure): require the headless shell marker, pin the browsers path and the launch failure wording"
```

### Task 10: Stage 1 verification

**Risk tier:** low — runs checks; changes no code.

**Depends on:** Task 6, Task 8, Task 9

**Files:** none

- [ ] **Step 1: Run the ui-measure group unsandboxed** (Global Constraints command). Expected: no `FAIL` and no `SKIP` line; exit 0.

- [ ] **Step 2: Run the quick check over the stage**

Run: `tests/run-quick.sh <plan base>..HEAD`
Expected: exit 0.

## Stage 2: gate-run

### Task 11: Lens reasons name the companion's error; case 8 budget

**Risk tier:** high — `gate-run` writes the round verdicts file other machinery trusts.

**Depends on:** none

**Files:**
- Modify: `skills/requesting-code-review/scripts/gate-run:366-381,414-424`
- Test: `tests/codex-review-gate/test-gate-run.sh` (fake companion `:44-125`, case 8 `:201-207`)
- Modify: `CHANGELOG.md`

Spec Part 2.4 and the Decisions entry **gate-run names a rejected setting through the companion's own error line**.

**Interfaces:**
- Produces: `first_line FILE` in `gate-run` prints the first line of FILE that holds a non-space character, with every control character removed, cut to 200 characters; it prints nothing for a missing or blank file. A document lens whose `task` exits `rc` non-zero gets `why[i]="task exited $rc: <first_line of ${cap[i]}.stderr>"`, or `"task exited $rc"` when `first_line` prints nothing. A code lens whose launch exited before its job was seen running is reaped with `wait` to read its exit status (in place of `stop_child`, since it has exited); when that status is non-zero and `first_line` of `$gate_dir/lens-${lens[i]}-launch` prints something, the reason is `launch exited before its job was seen running: <that line>`, otherwise it stays `launch exited before its job was seen running`.

Correction (2026-12-24), decision "gate-run names a rejected setting through the companion's own error line": the first non-blank line is the error only when the companion refuses before it starts. Two rules keep the decision's purpose for a call that starts and then fails:

- `first_line` passes over the companion's progress lines, those that start with `[codex] `, except one that starts with `[codex] Codex error: `, which is how the companion reports a failed turn. A file holding only progress lines gives nothing, so the reason stays bare.
- `adversarial-review` runs with `--json`, so a launch that ran to its end leaves a JSON payload in its log. When the whole file parses as a JSON object, the text read is its `parseError` when that is a string (the companion puts the turn's failure message there), else nothing.

The new cases are numbered 28 (28, 28b, 28c, 28d) and 29 (29, 29b), because 22 to 27 were taken: read "22" and "23" below as 28 and 29. Added cases: `28e: progress lines are passed over`: `FAKE_TASK_STDERR` is `[codex] Starting Codex task thread.`, then `[codex] Thread ready (t-1).`, then `boom` -> the reason is exactly `task exited 3: boom`. `28f: a failed turn names Codex's error`: the same two progress lines, then `[codex] Codex error: model not supported`, then `[codex] Turn failed.` -> exactly `task exited 3: [codex] Codex error: model not supported`. `28g: progress alone keeps the bare reason`: the two progress lines -> exactly `task exited 3`. `29c: a launch that ends with a JSON payload names its parse error`: `FAKE_LAUNCH_ERROR` is a multi-line JSON object whose `parseError` is `usage limit reached` -> the reason is exactly `launch exited before its job was seen running: usage limit reached`; and `29d`: the same with `parseError` null -> the bare reason.

Correction 2 (2026-12-24), same decision, from a run of the real companion with a model it refuses: a failed turn printed `[codex] Codex error: Reconnecting... 1/5` to `5/5`, then `[codex] Codex error: unexpected status 403 ...`, then `[codex] Turn failed.`, and a code lens's job was seen running and then failed, so its reason was only `job status failed`. The backlog entry names a rejected model as well as a rejected effort, so both reach the reason:

- `first_line` returns the first non-blank line that does not start with `[codex] `; when there is none, the LAST line that starts with `[codex] Codex error: `; else nothing.
- A code lens whose capture `verdict-normalize` answers with the reason `job status failed` gets `job status failed: <first_line of its launch log>` when `first_line` prints something. The verdict stays `incomplete` and every other normalize reason stays as it is.

Cases: `28f` gains two `[codex] Codex error: Reconnecting... 1/5` and `2/5` lines before its `Codex error: model not supported` line, and expects the same reason as before. `30: a code lens whose job failed names the payload's parse error`: the job is seen running, ends `failed`, and its launch log is a multi-line JSON object whose `parseError` is `unexpected status 403 Forbidden` -> the reason is exactly `job status failed: unexpected status 403 Forbidden`. `30b`: the same job with no error in its launch log -> exactly `job status failed`.

Correction 3 (2026-12-24), same decision, from the final review: the companion prefixes only the first line of a Codex error, so an error printed as a pretty JSON body gave `  "error": {` on a document lens and `{` on a code lens. A block is a `[codex] Codex error: ` line with the bare lines that follow it, up to the next `[codex] ` line. `first_line` gives, in order: the first non-blank bare line outside any block, as now; else the last block; else nothing. A block, and a payload's `parseError` as a whole, is joined into one line: control characters other than newlines and tabs, and U+2028/2029, are removed as now, each run of newlines, tabs and spaces becomes one space, the ends are trimmed, and the 200-character cut comes last. Case 29e's expected text changes with it; a multi-line case is added for each lens type.

**Mirror:** `tests/codex-review-gate/test-gate-run.sh:279-284`

- [ ] **Step 1: Teach the fake companion to reject.** Before the line that strips `--model`/`--effort` (`:71`), add: when `--effort` is present and its value is not one of `none`, `minimal`, `low`, `medium`, `high`, `xhigh`, write exactly `Unsupported reasoning effort "<value>". Use one of: none, minimal, low, medium, high, xhigh.` and a newline to stderr and exit 1 (the companion 1.0.6's own text). In the `adversarial-review` branch, before registering a job: when `FAKE_LAUNCH_ERROR` is set, write its value and a newline to stderr and exit 1. In the `task` branch: when `FAKE_TASK_STDERR` is set, write its value to stderr unchanged and exit 3 (the test builds the value with `$'...'`); when `FAKE_TASK_EXIT` is set, exit with that status writing nothing.

- [ ] **Step 2: Write the failing tests** (new cases before the final summary):
  - `22: a rejected effort names itself`: `HYPERPOWERS_CODEX_REVIEW_EFFORT=bogus` on a spec gate with one lens `a=approve` → `lens_section a` holds `- reason: task exited 1: Unsupported reasoning effort "bogus". Use one of: none, minimal, low, medium, high, xhigh.` and the round line says `verdict=incomplete`.
  - `22b: a silent task failure keeps the bare reason`: `FAKE_TASK_EXIT=4` → the reason line is exactly `- reason: task exited 4`.
  - `22c: a long stderr line is cut and cleaned`: `FAKE_TASK_STDERR` set to a blank line, then a 300-character line holding a tab and an escape character, then a second line `SECOND-LINE` → the reason after `task exited 3: ` is 200 characters long, holds no control character, and the section does not contain `SECOND-LINE`.
  - `23: a code lens launch error names itself`: `FAKE_LAUNCH_ERROR='Unknown model "bad-model"'` on a task gate → `lens_section a` holds `- reason: launch exited before its job was seen running: Unknown model "bad-model"`.
  - Case 9c keeps passing (its launch exits 0, so its reason stays unchanged).

- [ ] **Step 3: Run and see them fail.**

Run: `bash tests/codex-review-gate/test-gate-run.sh`
Expected: FAIL lines for 22, 22c and 23; 22b passes.

- [ ] **Step 4: Implement** the Interfaces block.

- [ ] **Step 5: Case 8 budget.** Change case 8's `--budget 2` to `--budget 4`, and add a comment above it: a whole-second deadline can leave about one second of a two-second budget, so under load gate-run either skips the launch or forks it just before the deadline and stops it before the stub writes its pid file; both failed "the hung task process was stopped". This passes on base by design. Correction (2026-12-24): with four suites running at once, case 8 failed with `--budget 4` too (gate-run exited 1, nothing launched), so a larger constant only moves the threshold. Case 8 runs with `--budget 4`, and when the stub wrote no pid file (`$s/pid-a` is missing or empty: the task was never launched, or was stopped before it started) runs again on a `newcase` with 12, then 36. The assertions stay the four of today, against the last run, with the elapsed-time bound `budget + 26` seconds. When no run starts the stub, the case fails.

- [ ] **Step 6: Run the gate suites**

Run: `bash tests/codex-review-gate/test-gate-run.sh && bash tests/codex-review-gate/test-gate-contract.sh`
Expected: `ALL PASS` and no FAIL.

- [ ] **Step 7: Commit** with a `CHANGELOG.md` bullet (a lens whose Codex call fails names the companion's first error line, such as a rejected review effort).

```bash
git add skills/requesting-code-review/scripts/gate-run tests/codex-review-gate/test-gate-run.sh CHANGELOG.md
git commit -m "fix(gate-run): name the companion's error in a failed lens's reason"
```

## Stage 3: Closing

### Task 12: Trim BACKLOG.md and re-read the site pages

**Risk tier:** low — documentation.

**Depends on:** Task 10, Task 11

**Files:**
- Modify: `BACKLOG.md`
- Modify (only if stale): `docs/site/skills/developing-user-interfaces.md`, `docs/site/skills/requesting-code-review.md`, `docs/site/advanced/codex-gates.md`

Spec "Closing stages" and the Inventory's `BACKLOG.md` table.

- [ ] **Step 1: Remove the four entries** by their exact headings: `# 2026-12-22: ui-measure test gaps from the backlog sweep`, `# 2026-12-22: ui-measure behaviour follow-ups from the backlog sweep`, `# 2026-12-22: resolve-install launch test follow-ups`, `# 2026-12-22: gate-run test and message follow-ups`. The 16 other entries stay exactly as written.

- [ ] **Step 2: Re-read the three site pages** against this branch's changes (img and svg pairing, the resolve error tail, the pierced DOM, lens reasons) and fix any sentence the changes made false. Leave every `source-digest:` line alone.

- [ ] **Step 3: Commit**, the body listing each removed heading with its outcome (`fixed: Tasks 1 to 3`, `fixed: Tasks 4 to 8` with Task 6's measurement lines (`commit=… measure_ms=… pseudoRules_ms=…`, each line from Task 6's report) and its verdict, `fixed: Task 9`, `fixed: Task 11`).

```bash
git add BACKLOG.md docs/site
git commit -m "docs: close the four 2026-12-22 BACKLOG.md entries"
```

### Task 13: Final verification

**Risk tier:** low — runs checks; changes no code.

**Depends on:** Task 12

**Files:** none

- [ ] **Step 1: Run the full offline suite** unsandboxed. First `npm ci` in `tests/brainstorm-server/` (a new worktree has no `node_modules` there). Then start, through the Bash tool's background option from the worktree root: `rm -f /Users/johnss51/.cache/hyperpowers/backlog-code-round/offline.exit && mkdir -p /Users/johnss51/.cache/hyperpowers/backlog-code-round && UI_MEASURE_TEST_ROOT=/Users/johnss51/.cache/hyperpowers/ui-measure-dev bash tests/run-offline.sh > /Users/johnss51/.cache/hyperpowers/backlog-code-round/offline.log 2>&1; echo $? > /Users/johnss51/.cache/hyperpowers/backlog-code-round/offline.exit`, and block on `bash skills/finishing-a-development-branch/scripts/wait-exit /Users/johnss51/.cache/hyperpowers/backlog-code-round/offline.exit --max-ms 540000`, repeated while it prints `running` (the full set takes over two hours).
Expected: exit 0. A failing suite is real unless it fails the same way on the plan base; record both runs when claiming a base failure.

- [ ] **Step 2: Run the ui-measure group** (Global Constraints command), since the offline suite does not include it.
Expected: no FAIL, no SKIP.

- [ ] **Step 3: Docs and changelog checks**

Run: `bash tests/docs/docs-check.sh && bash tests/docs/test-changelog-version.sh`
Expected: exit 0 (stale digests warn only; `## Unreleased` above `## 6.30.0` is allowed).

- [ ] **Step 4: Scans**

Run: `evals/scripts/dollar-scan HEAD main` (TIP then NOT_REF: what the branch adds) and `git diff main HEAD | python3 ~/.claude/scripts/realval-scan.py` and `git log --format=%B main..HEAD | python3 ~/.claude/scripts/realval-scan.py`
Expected: `hits: 0` from each.
