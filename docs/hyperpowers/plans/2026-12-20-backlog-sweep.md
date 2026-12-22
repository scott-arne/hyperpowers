# Backlog Sweep: Hyperpowers Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use hyperpowers:subagent-driven-development (recommended) or hyperpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. A correction added during execution that alters one of the spec's decisions names it: `Correction (<date>), decision <N> (<title>):`.

**Spec:** docs/hyperpowers/specs/2026-12-20-backlog-sweep-design.md

**Goal:** Fix the ui-measure defects and test gaps (spec Part 1), add the Codex review model setting (Part 2), fix the other hyperpowers tests (Part 3), and leave `BACKLOG.md` holding only open work (closing stage).

**Architecture:** Stage 1 changes `ui-measure` (`in-page.js`, `cli.mjs`, `resolve.mjs`) and its tests, one defect per task, then measures `measure()`'s cost. Stage 2 adds two environment variables to `gate-run`. Stage 3 makes three test fixtures portable and tightens one contract pin. Stage 4 rewrites `BACKLOG.md` and runs the full checks. The 6.29.0 release follows Finish (Global Constraints).

**Tech Stack:** Plain JavaScript run in Chromium (in-page), Node ESM/CJS test scripts, Playwright via `UI_MEASURE_TEST_ROOT`; bash.

## Global Constraints

- SDD lanes: serial
- Runs after the evals plan (`docs/hyperpowers/plans/2026-12-20-backlog-sweep-evals.md`) has merged into the evals main; Task 14 reads the evals main.
- The ui-measure group runs unsandboxed with `UI_MEASURE_TEST_ROOT=/Users/johnss51/.cache/hyperpowers/ui-measure-dev`: `UI_MEASURE_TEST_ROOT=/Users/johnss51/.cache/hyperpowers/ui-measure-dev bash tests/ui-measure/test-ui-measure.sh`. A new test that prints SKIP there is a failure of the task.
- Per task: `tests/run-quick.sh <task base>..<head>` must pass (it fails on a map doubt).
- Git writes inside the worktree (commit, rm) run with the sandbox off.
- No skill text changes (`skills/*/SKILL.md` and the skills' other `.md` files are untouched); scripts under `skills/*/scripts/` do change.
- Tasks 1 to 7 and Task 11, which change shipped scripts, each add one bullet under a `## Unreleased` heading at the top of `CHANGELOG.md` (Task 1 creates the heading above `## 6.28.2 (2026-12-19)`), in the existing `- **Bold lead sentence.** detail` form. Test-only, measurement, documentation and verification tasks add none.
- Before every commit: `git diff --cached | python3 ~/.claude/scripts/realval-scan.py` → `hits: 0`; no dollar figures; no `Co-Authored-By` line or AI attribution.
- Nothing is pushed.
- Release (after Finish merges into main, run by the controller, not a task): `/Users/johnss51/Applications/micromamba/envs/main/bin/vrzn bump minor -y` (6.29.0), turn `## Unreleased` into `## 6.29.0 (<date>)`, `bash tests/docs/docs-check.sh --refresh`, then `bash tests/docs/docs-check.sh --release` must pass, commit `chore: release 6.29.0`, `git tag v6.29.0 <sha>`, then `git -C .worktrees/plugin-install checkout v6.29.0` (sandbox off).
- **Merge-expected files:** `CHANGELOG.md`, `BACKLOG.md`

## Review Focus

1. Text that is displaced but inside the same in-flow block as a painting static `::before` on an unrelated element far away: no review, because the host boxes do not overlap the text. Pinned in Task 1 (`contrast: a displaced caption away from the pseudo block is measured`).
2. A focus probe on a page with both a running document animation and a scroll-driven one in the target's chain: the document animation still settles and is restored. Pinned in Task 2.
3. An absolute `::before` icon with a percentage `width`: the box falls back to the containing block (review kept), never a computed box from a non-pixel value. Pinned in Task 4.
4. A form grid whose fields wrap to a second row with identical wrapper markup: misaligned fields are still found. Pinned in Task 5.
5. `HYPERPOWERS_CODEX_REVIEW_MODEL` set to an empty string: behaves as unset (no flag, no settings line). Pinned in Task 11.

## Grounding

- Selector builder: `skills/developing-user-interfaces/scripts/ui-measure-lib/in-page.js:118-137` (`selectorFor`); containing block test `:143-146` (`formsContainingBlock`); focus target `:346-358` (`isFocusable`, `focusTargetOf`); `hasLineText` `:366-380`.
- Alignment pairing: `in-page.js:416-476` (`forEachAlignmentPair`), `:478-` (`checkAlignment`).
- Off-screen focus target in findings: `in-page.js:806-850` (`checkClipping`, `values.focusTarget = selectorFor(target)` at `:844-845`).
- Contrast layers: `in-page.js:994-1009` (`pseudoBox`), `:1023-1028` (`ESCAPING_PAINT`, `paintCanEscape`), `:1030-1071` (`imagePaint`), `:1075-1111` (`ownTextRects`, `overlaps`, `imageUnderlay`).
- Settle: `in-page.js:1314-1361` (`onScreen`), `:1363-1381` (`seekToEnd`); export `:1383`.
- CLI focus probe: `skills/developing-user-interfaces/scripts/ui-measure-lib/cli.mjs:90-96` (`attempt`), `:130-171` (`probeFocus`, `DOM.getDocument` at `:150`, `DOM.querySelector` at `:155`, error text `the focus target ${target} matches no element` at `:156`); exit 2 for `RunError` at `:442-444`.
- Resolve error: `skills/developing-user-interfaces/scripts/ui-measure-lib/resolve.mjs:37-49` (`tryLoad`, problems text `:45`), `:55-75` (`resolvePlaywright`, message `:72-74`).
- In-page test shape: `tests/ui-measure/in-page.test.cjs:134-150` (`measure`, `findings`, `names`, `show`, `check`), contrast `:485-503`, alignment `:162-168`, focus target `:568-580`, flowend `:312-324`; fixtures flat in `tests/ui-measure/fixtures/*.html`.
- Settle test shape: `tests/ui-measure/settle.test.mjs:40-87` (`animate`, `assertSameState`, `check`), `:91-100`; fixture `tests/ui-measure/fixtures/settle-state.html`.
- CLI test shape: `tests/ui-measure/cli.test.cjs:32-50` (`report`, `baseEnv`, `run`), focus probe `:403-436`.
- Resolve/launch tests: `tests/ui-measure/resolve-install.test.mjs:21-35` (`report`, `withPackage`), `:233-294` (launch tests).
- gate-run: `skills/requesting-code-review/scripts/gate-run:45-72` (`USAGE`, `usage_error`, parse loop), `:85-118`, `:284-322` (`finish`, heading `:296`), `:335-349` (task call `:338`), `:366-367` (adversarial-review call).
- gate-run tests: `tests/codex-review-gate/test-gate-run.sh:27-31` (`pass`, `fail`, `expect`, `expect_rc`), fake companion `:36-118` (exact argv matching at `:66`, `:73`), `:134-161` (`newcase`, `run_gr`, test 1).
- Broker fixtures: `tests/hooks/test-broker-janitor.sh:25-50`; `tests/codex-review-gate/test-broker-health.sh:49-52` (plain-file fixture) and `:102-119` (real `node net` listener, the pattern to copy); probe `skills/requesting-code-review/scripts/broker-health:57-105`.
- Preflight PATH: `tests/codex-review-gate/test-codex-preflight.sh:124-150`; `skills/requesting-code-review/scripts/codex-preflight:76-92` (`run_limited`).
- SDD contract pin: `tests/sdd/test-sdd-contract.sh:1256-1265` (`assert_contains` at `:33`); paragraph `skills/subagent-driven-development/task-reviewer-prompt.md:93-103`.
- Changelog form: `CHANGELOG.md:5-11`.

---

## Stage 1: ui-measure

### Task 1: Static pseudo-element layers for displaced text

**Risk tier:** standard — changes a contrast verdict rule.

**Depends on:** none

**Files:**
- Modify: `skills/developing-user-interfaces/scripts/ui-measure-lib/in-page.js:1030-1111`
- Create: `tests/ui-measure/fixtures/contrast-displaced.html`
- Test: `tests/ui-measure/in-page.test.cjs`
- Modify: `CHANGELOG.md`

Spec Part 1.1 and the Decisions entry **A painting static pseudo-element is a layer again, consulted only for displaced text**.

**Interfaces:**
- Produces: `imagePaint()` layers gain `flow: true` for a painting static pseudo-element outside a grid host with `paintCanEscape(pcs)` false (previously skipped). `function displacedFrom(el, host)` returns true when `el` or an ancestor of `el` strictly below the nearest common ancestor of `el` and `host` has computed `position` `absolute`, `fixed` or `sticky`; or `position: relative` with a non-zero `top`, `right`, `bottom` or `left`; or any of `transform`, `translate`, `rotate`, `scale`, `offsetPath` not `'none'`; or a negative margin. `imageUnderlay(el, layers)` skips a `flow` layer unless `displacedFrom(el, layer.host)`.
- Consumes: nothing from other tasks.

**Mirror:** `tests/ui-measure/in-page.test.cjs:485-503`

- [ ] **Step 1: Write the fixture and failing tests.** `contrast-displaced.html` holds: `#dark-block` (a `div` whose `::before` is a static `display: block; height: 80px; background: #111` block) containing `#caption`, `position: absolute; top: 10px; color: #222`; `#card` (`position: relative`, no offsets) whose `::before` is the same block and which holds an in-flow `p#card-text` with `color: #222`; a far-away `#far` caption, `position: absolute; top: 2000px; color: #222`, inside a third painting block's sibling. Tests:
  - `contrast: an absolute caption over an in-flow ::before block goes to review`: the finding naming `#caption` has severity `needs-review` and `values.reason` matching `/a color layer in #dark-block::before/`.
  - `contrast: in-flow text inside a relative card is not displaced`: no `needs-review` finding names `#card-text` with a reason matching `/::before/`.
  - `contrast: a displaced caption away from the pseudo block is measured`: no finding for `#far` has a reason matching `/::before/`.
  - The three existing `contrast-pseudo.html` tests at `:485-503` keep passing.

- [ ] **Step 2: Run the group and see the first test fail**

Run: `UI_MEASURE_TEST_ROOT=/Users/johnss51/.cache/hyperpowers/ui-measure-dev node tests/ui-measure/in-page.test.cjs` (unsandboxed)
Expected: `FAIL: contrast: an absolute caption over an in-flow ::before block goes to review`.

- [ ] **Step 3: Implement** the Interfaces block, and update the comments above `imagePaint`, `pseudoBox` and `imageUnderlay` to say that static pseudo-elements count for displaced text only.

- [ ] **Step 4: Run the group**

Run: `UI_MEASURE_TEST_ROOT=/Users/johnss51/.cache/hyperpowers/ui-measure-dev bash tests/ui-measure/test-ui-measure.sh` (unsandboxed)
Expected: every line `PASS` (no `FAIL`, no `SKIP` in in-page).

- [ ] **Step 5: Commit** with a `CHANGELOG.md` `## Unreleased` heading and bullet.

```bash
git add skills/developing-user-interfaces/scripts/ui-measure-lib/in-page.js tests/ui-measure CHANGELOG.md
git commit -m "fix(ui-measure): put displaced text over an in-flow pseudo-element block under review"
```

### Task 2: Settle skips scroll-driven animations

**Risk tier:** standard — changes the focus probe's settle step.

**Depends on:** Task 1

**Files:**
- Modify: `in-page.js:1332-1381`
- Create: `tests/ui-measure/fixtures/settle-scroll-driven.html`
- Test: `tests/ui-measure/settle.test.mjs`, `tests/ui-measure/cli.test.cjs`
- Modify: `CHANGELOG.md`

Spec Part 1.2.

**Interfaces:**
- Produces: `seekToEnd(el)` skips an animation whose `timeline` is not an instance of `DocumentTimeline`; `onScreen` declares `moved` before its `try`, assigns it inside, and restores whatever it holds in `finally`.

**Mirror:** `tests/ui-measure/settle.test.mjs:91-100`

- [ ] **Step 1: Write the fixture and failing tests.** The fixture holds `#cand` inside an ancestor with an `animation-timeline: scroll()` animation whose `playbackRate` a script sets to `-1`, and inside a second ancestor with a running, long (60 s) document-timeline animation from `transform: translateX(-3000px)` to `none`, so `#cand` is off screen until that animation ends. Tests:
  - settle: `settle: a reversed scroll-driven animation is left alone while the document animation settles`: `animate(page, 'settle-scroll-driven.html', ['#cand'], true)` does not throw, `out.onScreen` is `[true]` (only a settled document animation brings `#cand` on screen), and `assertSameState(out.after, out.before)` holds.
  - settle: `settle: without settling the candidate is off screen`: the same call with `settle` false → `out.onScreen` is `[false]` (proves the fixture needs the seek).
  - cli: `focus probe exits 0 with a reversed scroll-driven animation`: run the CLI on the fixture at 900 → exit code 0.

- [ ] **Step 2: Run and see them fail**

Run: `UI_MEASURE_TEST_ROOT=/Users/johnss51/.cache/hyperpowers/ui-measure-dev node tests/ui-measure/settle.test.mjs` and `... node tests/ui-measure/cli.test.cjs` (unsandboxed)
Expected: FAIL (a thrown `TypeError` or exit 2 with `focus probe failed`).

- [ ] **Step 3: Implement** the Interfaces block.

- [ ] **Step 4: Run the group** (command as in Task 1 Step 4). Expected: all PASS, no SKIP in settle or cli.

- [ ] **Step 5: Commit**

```bash
git add skills/developing-user-interfaces/scripts/ui-measure-lib/in-page.js tests/ui-measure CHANGELOG.md
git commit -m "fix(ui-measure): skip scroll-driven animations when settling the focus probe"
```

### Task 3: Inherited text-shadow on an empty pseudo-element

**Risk tier:** standard — changes a contrast verdict rule (removes review only).

**Depends on:** Task 2

**Files:**
- Modify: `in-page.js:1011-1028`
- Modify: `tests/ui-measure/fixtures/contrast-pseudo.html`
- Test: `tests/ui-measure/in-page.test.cjs`
- Modify: `CHANGELOG.md`

Spec Part 1.3.

**Interfaces:**
- Produces: `paintCanEscape(pcs)` counts `textShadow` only when `pcs.content` is a quoted string of length at least one character between its quotes; the other properties are unchanged.

**Mirror:** `tests/ui-measure/in-page.test.cjs:485-488`

- [ ] **Step 1: Add `#inherit-btn`** to `contrast-pseudo.html`: a button with `text-shadow: 2px 2px 0 #000` whose `::before` is `content: ''; display: inline-block; width: 16px; height: 16px; background: #333`. Test `contrast: an empty ::before with an inherited text-shadow does not put its label under review`: no finding names `#inherit-btn`. The existing `#tshadow-btn` case (content `'x'`) still expects review.

- [ ] **Step 2: Run and see it fail** (in-page command as in Task 1 Step 2). Expected: FAIL for the new test.

- [ ] **Step 3: Implement.**

- [ ] **Step 4: Run the group.** Expected: all PASS.

- [ ] **Step 5: Commit**

```bash
git add skills/developing-user-interfaces/scripts/ui-measure-lib/in-page.js tests/ui-measure CHANGELOG.md
git commit -m "fix(ui-measure): ignore an inherited text-shadow on a pseudo-element with no text"
```

### Task 4: Exact box for a sized absolute pseudo-element

**Risk tier:** standard — changes a contrast verdict rule.

**Depends on:** Task 3

**Files:**
- Modify: `in-page.js:985-1009`
- Create: `tests/ui-measure/fixtures/contrast-abs-icon.html`
- Test: `tests/ui-measure/in-page.test.cjs`
- Modify: `CHANGELOG.md`

Spec Part 1.4.

**Interfaces:**
- Produces: `function authoredPx(host, pseudo, props)` returns true when every readable stylesheet rule whose `selectorText`, with a trailing `::before`/`::after` (or `:before`/`:after`) for this `pseudo` removed, matches `host` declares each of `props` either not at all or as a `px` length (`/^-?\d+(\.\d+)?px$/`); it returns false on any other value, on `calc(`/`var(`, or when a sheet's `cssRules` throws. `pseudoBox(host, cs, pseudo)` (new third parameter; callers pass `'::before'` or `'::after'`) for `absolute`/`fixed` computes the border box only when `authoredPx(host, pseudo, ['width', 'height', <the insets it uses>])` holds, and otherwise as the spec's Part 1.4 says (size per `box-sizing`, origin from the containing block's padding box and the single set inset per axis, margins included), and returns today's containing-block box when any needed value is `auto` or not `px`, when an axis has neither or both insets, or when `paintCanEscape(cs)` holds.
- Assumption: Chromium's computed `width`/`height` on a positioned pseudo-element follow `box-sizing` (border-box size under `border-box`, content-box size under `content-box`), validate via this task's `#cb-content` and `#cb-border` tests, before Step 3.

**Mirror:** `tests/ui-measure/in-page.test.cjs:485-503`

- [ ] **Step 1: Write the fixture and failing tests.** Buttons (`position: relative; padding: 8px 8px 8px 40px`, label text dark on light), each with an absolute `::before` of `width: 16px; height: 16px; padding: 2px; border: 1px solid #000; background: #333`:
  - `#cb-content` (`box-sizing: content-box`, `left: 8px; top: 8px`) and `#cb-border` (`box-sizing: border-box`, same insets): `contrast: a sized absolute ::before icon leaves its label measured` → no finding for either with a reason matching `/::before/`.
  - `#cb-right` (`right: 8px; bottom: 8px`, the label padded on the right instead): same expectation.
  - `#cb-reach` (`left: 30px; width: 60px`, so the icon covers the label start): `contrast: a sized icon that reaches the label still puts it under review` → one `needs-review` finding.
  - `#cb-percent` (`width: 50%`): `contrast: a percentage-sized icon keeps the containing-block box` → one `needs-review` finding (Chromium computes the width in px, so only the authored-rule check catches it).
  - `#cb-calc` (`width: calc(10px + 6px)`): same expectation.
  - `#cb-both` (`direction: rtl`, `left: 8px; right: 8px; width: 16px`): `contrast: an icon with both horizontal insets keeps the containing-block box` → one `needs-review` finding.

- [ ] **Step 2: Run and see them fail.** Expected: FAIL for `#cb-content`, `#cb-border`, `#cb-right`; the review tests (`#cb-reach`, `#cb-percent`, `#cb-calc`, `#cb-both`) pass on the base and must still pass after Step 3. If `#cb-border` still fails after Step 3 while `#cb-content` passes, the Assumption is false: stop and report.

- [ ] **Step 3: Implement.**

- [ ] **Step 4: Run the group.** Expected: all PASS.

- [ ] **Step 5: Commit**

```bash
git add skills/developing-user-interfaces/scripts/ui-measure-lib/in-page.js tests/ui-measure CHANGELOG.md
git commit -m "fix(ui-measure): place a sized absolute pseudo-element by its own box"
```

### Task 5: Cross-wrapper alignment pairs need the same tag path

**Risk tier:** standard — changes an alignment verdict rule.

**Depends on:** Task 4

**Files:**
- Modify: `in-page.js:416-476`
- Create: `tests/ui-measure/fixtures/alignment-card-grid.html`
- Test: `tests/ui-measure/in-page.test.cjs`
- Modify: `CHANGELOG.md`

Spec Part 1.5 and the Decisions entry **Cross-wrapper alignment pairs need the same tag path**.

Correction (2026-12-21), decision 6 (Cross-wrapper alignment pairs need the same tag path): the full tag path breaks the existing test `alignment: a button 3 px below inputs in .field wrappers is found` (99727e8a), whose bare submit button has path `button` beside inputs with path `div>input`. Your human partner chose the own-tag rule instead: two candidates paired through `byContainer` pair only when their own tags match, with `input`, `select`, `textarea` and `button` counting as one tag; the wrapper path above the candidate is ignored. Read `path` below as that normalized own tag. The existing test stays as it is and must pass.

**Interfaces:**
- Produces: in `forEachAlignmentPair`, each `byContainer` member also records `path`, the `localName`s from the container's child down to the candidate joined by `>`; a cross-wrapper pair is visited only when both members' `path` values are equal. The `byParent` group is unchanged.

**Mirror:** `tests/ui-measure/in-page.test.cjs:162-168`

- [ ] **Step 1: Write the fixture and tests.** A `display: grid; grid-template-columns: repeat(auto-fill, minmax(300px, 1fr))` container of three `div.card` children, each holding an `h3` and a `p` with different left padding (`h3` 16px, `p` 20px); and a flex form row of three `div.field` wrappers each holding `label` + `input`, the second `input` 4px lower. Tests at width 390:
  - `alignment: stacked cards do not pair a heading with a paragraph`: no finding names both an `h3` and a `p`.
  - `alignment: a low input in a wrapped form row is still found`: one `fail` finding names the second input.

- [ ] **Step 2: Run and see the first test fail.**

- [ ] **Step 3: Implement**, updating the comment above `forEachAlignmentPair`.

- [ ] **Step 4: Run the group.** Expected: all PASS, including the existing alignment tests.

- [ ] **Step 5: Commit**

```bash
git add skills/developing-user-interfaces/scripts/ui-measure-lib/in-page.js tests/ui-measure CHANGELOG.md
git commit -m "fix(ui-measure): pair cross-wrapper alignment candidates only by matching markup"
```

### Task 6: Focus targets inside open shadow roots

**Risk tier:** standard — changes the page-to-CLI focus target contract.

**Depends on:** Task 5

**Files:**
- Modify: `in-page.js:104-137,346-358,806-850`
- Modify: `cli.mjs:143-171`
- Create: `skills/developing-user-interfaces/scripts/ui-measure-lib/target-path.mjs`, `tests/ui-measure/target-path.test.mjs` (add it to `tests/ui-measure/test-ui-measure.sh` beside the other suites)
- Create: `tests/ui-measure/fixtures/offscreen-shadow.html`
- Test: `tests/ui-measure/in-page.test.cjs`, `tests/ui-measure/cli.test.cjs`
- Modify: `CHANGELOG.md`

Spec Part 1.6.

**Interfaces:**
- Produces: `focusTargetOf(el)` searches in flat-tree preorder (an element's open `shadowRoot` before its light children, recursively). `values.focusTarget` is a string selector for a light-DOM target, and an array of strings for a target inside shadow roots: `[hostSelectorInDocument, selectorWithinShadowRoot1, ..., targetSelectorWithinLastRoot]`. `selectorFor(el, root = document)` and `idIsUnique(id, root = document)` become root-aware: uniqueness is tested with `root.querySelectorAll`, and the step chain stops at `root` (for a `ShadowRoot`, at its top-level children, with no `body` prefix). Each path item is built with the root that contains its element (`el.getRootNode()`); existing calls keep the `document` default. New module `skills/developing-user-interfaces/scripts/ui-measure-lib/target-path.mjs` exports `async function resolveTargetPath(send, root, target): Promise<number>`: `send(method, params)` is a CDP sender, `root` the node from `DOM.getDocument({ depth: -1, pierce: true })`, `target` a string or an array. For a string it returns `DOM.querySelector({ nodeId: root.nodeId, selector })`'s `nodeId`. For an array it queries item 0 from `root`, then each later item from the previous node's `shadowRoots[0].nodeId` (read with `DOM.describeNode({ nodeId, depth: 1, pierce: true })`). A zero `nodeId` or a missing shadow root throws `Error('the focus target ' + label + ' matches no element')`, `label` being the string or the items joined by `' >>> '`. `probeFocus` calls it in place of its own `DOM.querySelector`, so `attempt` turns the throw into exit 2 with `focus probe failed at width <w>: ...` as today.

**Mirror:** `tests/ui-measure/in-page.test.cjs:568-580`, `tests/ui-measure/cli.test.cjs:403-422`

- [ ] **Step 1: Write the fixture and failing tests.** `offscreen-shadow.html` defines a custom element `x-skip` with an open shadow root holding a nested `x-inner` (open root holding `a#go` that slides on screen on `:focus`), placed wholly off screen as `#nested`; and a host `#first`, off screen, with a light-DOM child `button#light` slotted into its open shadow root, which itself holds `button#inner` before the `<slot>`. Tests:
  - in-page `off-screen: a target inside nested shadow roots is a path`: the finding for `#nested` has `values.focusTarget` deep-equal to `['#nested', 'x-inner', 'a#go']` (use the selectors `selectorFor` actually builds; assert length 3, item 0 `'#nested'`, last item ends with `#go`).
  - in-page `off-screen: shadow ids are unique within their own root`: the fixture gives the document an element `#go` too (on screen, unrelated) → the `#nested` path's last item still ends in `#go` and resolves inside the inner root, and the document-level `#go` keeps its plain `#go` selector in any finding that names it.
  - in-page `off-screen: the shadow root is searched before light children`: the finding for `#first` has `values.focusTarget` of length 2, item 0 `'#first'` and item 1 ending in `#inner` (not `#light`).
  - `target-path.test.mjs` (plain node, no browser), with a fake `send` that serves a fixed node tree: `a string target resolves`, `a two-step path resolves through shadowRoots[0]`, `a missing inner step throws the matches-no-element message` (message equals `the focus target #first >>> #gone matches no element`), `a host without a shadow root throws the same way`.
  - cli `focus probe reaches a target inside shadow roots`: the CLI on the fixture at 900 exits 0 and its findings file holds no clipping finding for `#nested`.

- [ ] **Step 2: Run and see them fail.**

- [ ] **Step 3: Implement.**

- [ ] **Step 4: Run the group.** Expected: all PASS, including the existing focus target tests (light-DOM targets stay strings).

- [ ] **Step 5: Commit**

```bash
git add skills/developing-user-interfaces/scripts/ui-measure-lib tests/ui-measure CHANGELOG.md
git commit -m "fix(ui-measure): find focus targets inside open shadow roots"
```

### Task 7: Resolve error order and the cache-browsers launch test

**Risk tier:** standard — error text and a test's pass/fail rule.

**Depends on:** none

**Files:**
- Modify: `skills/developing-user-interfaces/scripts/ui-measure-lib/resolve.mjs:55-75`
- Test: `tests/ui-measure/resolve-install.test.mjs:21-35,233-294`
- Modify: `CHANGELOG.md`

Spec Part 1.7, Part 1.9 and the Decisions entry **The cache-browsers launch test tells the sandbox from a defect by a control launch**.

**Interfaces:**
- Produces: when `problems` is non-empty, `resolvePlaywright`'s error is `${problems.join('; ')}; playwright-core not found in ${cache}/node_modules` followed by the existing install hint; with no problems it is unchanged.
- Produces (test): `async function controlLaunch(env)` in `resolve-install.test.mjs` launches the package's own default Chromium (`chromium.launch()` from the resolved package) and closes it; returns `true` or the error message. `function chromiumUnder(browsersPath)` returns the executable path Playwright reports (`chromium.executablePath()` with `PLAYWRIGHT_BROWSERS_PATH` set to the path, `0` meaning the package's `.local-browsers`) when that file exists, else `null`.

**Mirror:** `tests/ui-measure/resolve-install.test.mjs:260-294`

- [ ] **Step 1: Write the failing tests.**
  - `resolve leads with the unusable project package`: a project dir whose `node_modules/playwright-core` throws on require, an empty cache → `r.error` starts with `<project>/node_modules/playwright-core is unusable` and contains `playwright-core not found in` after it.
  - In `launchBrowser uses the cache browsers`: replace the `chromium*` directory guard with `chromiumUnder(browsers)` (SKIP `no Chromium executable under <path>` when null); on a launch failure, call `controlLaunch`: when it also fails, print `SKIP: <name> (<label>): no browser can start here (<message>)`; when it succeeds, `report(name + ' (' + label + ')', false, 'the cache browsers failed while the package browsers start: ' + message)`.
  - Apply the same control to `launchBrowser falls back to the chrome channel`.

- [ ] **Step 2: Run and see the resolve test fail**

Run: `UI_MEASURE_TEST_ROOT=/Users/johnss51/.cache/hyperpowers/ui-measure-dev node tests/ui-measure/resolve-install.test.mjs` (unsandboxed)
Expected: `FAIL: resolve leads with the unusable project package`; the launch tests PASS (Chromium starts unsandboxed).

- [ ] **Step 3: Implement** the error order.

- [ ] **Step 4: Run it unsandboxed and sandboxed.** Unsandboxed: all PASS. Sandboxed (the same command without `UI_MEASURE_TEST_ROOT` change, sandbox on): the launch tests print `SKIP: ... no browser can start here`, not FAIL.

- [ ] **Step 5: Commit**

```bash
git add skills/developing-user-interfaces/scripts/ui-measure-lib/resolve.mjs tests/ui-measure/resolve-install.test.mjs CHANGELOG.md
git commit -m "fix(ui-measure): lead the resolve error with the unusable package, and fail a cache launch the sandbox does not explain"
```

### Task 8: Three coverage tests

**Risk tier:** low — test-only.

**Depends on:** Task 6

**Files:**
- Create: `tests/ui-measure/fixtures/settle-paused.html`, `tests/ui-measure/fixtures/flowend-body-tall.html`, `tests/ui-measure/fixtures/contrast-offset-path.html`
- Test: `tests/ui-measure/settle.test.mjs`, `tests/ui-measure/in-page.test.cjs`

Spec Part 1.10.

**Mirror:** `tests/ui-measure/settle.test.mjs:91-100`, `tests/ui-measure/in-page.test.cjs:312-316`

- [ ] **Step 1: Write the tests.**
  - settle `settle: a paused animation alone is not moved`: `settle-paused.html` gives `#cand`'s parent only a paused `transform: translateX(-2000px)` animation at its start → `out.onScreen` is `[false]` and `assertSameState(out.after, out.before)`.
  - in-page `flowend: a body taller than the viewport seeds the page end`: `flowend-body-tall.html` is `flowend-body.html` with `body { height: 1500px }` and `#past` at top 1400px → no fail finding for `#past`; with `#past` at top 1700px (a second element `#beyond`) → one fail finding for `#beyond`.
  - in-page `contrast: a static ::before with offset-path puts its label under review`: `contrast-offset-path.html` holds a button whose static `::before` sets `offset-path: path('M0,0 L40,0')` → one `needs-review` finding.

- [ ] **Step 2: Run the group.** Expected: all PASS. For each new test, break its fixture once (remove the pause, set body height back to 100vh, remove `offset-path`), see it FAIL, and restore.

- [ ] **Step 3: Commit**

```bash
git add tests/ui-measure
git commit -m "test(ui-measure): cover the paused filter, a tall body page end and offset-path"
```

### Task 9: Measure the cost of imagePaint and hasLineText

**Risk tier:** low — a measurement; nothing shipped changes.

**Depends on:** Task 1, Task 2, Task 3, Task 4, Task 5, Task 6

**Files:**
- Create (not committed): `/Users/johnss51/.cache/hyperpowers/ui-measure-cost/run.mjs`, `page.html`

Spec Part 1.8 (protocol fixed there).

- [ ] **Step 1: Write the script.** It builds `page.html` (200 `div.card`, each with 10 children and a `::before` painting `background: #eee`), copies `in-page.js` from a given commit (`git show <sha>:skills/developing-user-interfaces/scripts/ui-measure-lib/in-page.js`) and wraps `imagePaint` and `hasLineText` with `performance.now()` accumulators, loads it in one Chromium page at 1280x800 through the dev Playwright (`UI_MEASURE_TEST_ROOT`), runs `measure()` 3 times, then 15 timed times, and prints `commit=<sha> measure_ms=<median> imagePaint_ms=<median> hasLineText_ms=<median>`.

- [ ] **Step 2: Run it on the plan's base commit and on HEAD** (unsandboxed).
Expected: two lines in the format above. Put both lines in the report, with the verdict: `close` when both functions' HEAD medians are at most a quarter of HEAD's `measure_ms`, otherwise `stay`.

### Task 10: Stage 1 verification

**Risk tier:** low — runs checks; changes no code.

**Depends on:** Task 7, Task 8, Task 9

**Files:** none

- [ ] **Step 1: Run the ui-measure group unsandboxed** (Task 1 Step 4 command).
Expected: no `FAIL` and no `SKIP` line; exit 0.

- [ ] **Step 2: Run the quick check over the stage**

Run: `tests/run-quick.sh <plan base>..HEAD`
Expected: exit 0.

## Stage 2: Codex review model setting

### Task 11: gate-run reads the review model and effort

**Risk tier:** high — `gate-run` produces the round verdict other machinery trusts.

**Depends on:** none

**Files:**
- Modify: `skills/requesting-code-review/scripts/gate-run:45-118,284-322,335-367`
- Test: `tests/codex-review-gate/test-gate-run.sh`
- Modify: `README.md:45-62`, `docs/site/skills/requesting-code-review.md` (section "### The Codex gate", `:31-46`)
- Modify: `CHANGELOG.md`

Spec Part 2. The assumption that no reader parses the verdicts heading is settled: only `gate-run` writes the file and no script reads it, and no test asserts on the heading line (grounding research, 2026-12-20).

**Interfaces:**
- Produces: `gate-run` reads `HYPERPOWERS_CODEX_REVIEW_MODEL` and `HYPERPOWERS_CODEX_REVIEW_EFFORT` once, after argument parsing. A set, non-empty value that starts with `-` or contains whitespace or a control character → stderr `gate-run: invalid HYPERPOWERS_CODEX_REVIEW_MODEL: <value>` (or `_EFFORT`), exit 2, nothing launched. Document gates call `task --fresh [--model M] [--effort E] --prompt-file F`; code gates call `adversarial-review --base B [--model M] --json FOCUS`. A code gate with an effort set prints `gate-run: HYPERPOWERS_CODEX_REVIEW_EFFORT ignored: adversarial-review has no --effort` once. `finish()` writes `Review settings: model=<M|default> effort=<E|default|ignored>` on the line after the heading when either variable is set and non-empty.
- Consumes: nothing from other tasks.

**Mirror:** `tests/codex-review-gate/test-gate-run.sh:134-161`

- [ ] **Step 1: Make the fake companion record its full argv.** Change the stub so every call appends its whole argv, one line, to `$work/argv`, and accepts `--model X` and `--effort X` pairs anywhere after the subcommand before matching the existing shapes. Existing tests keep passing.

- [ ] **Step 2: Write the failing tests**:
  - `unset settings add no flags and no line`: spec gate, both lenses approve → `$work/argv` has no `--model`, and the verdicts file has no `Review settings:` line.
  - `an empty model is unset`: `HYPERPOWERS_CODEX_REVIEW_MODEL=` → same as unset.
  - `the model reaches task and adversarial-review`: `HYPERPOWERS_CODEX_REVIEW_MODEL=gpt-x` on a spec gate → every `task` line in argv holds `--model gpt-x`; on a task gate → every `adversarial-review` line holds `--model gpt-x`; verdicts line `Review settings: model=gpt-x effort=default`.
  - `effort reaches task only`: `HYPERPOWERS_CODEX_REVIEW_EFFORT=high` on a spec gate → `--effort high` on each task line, line `model=default effort=high`; on a task gate → no `--effort` in argv, stderr holds the `ignored` message exactly once, line `model=default effort=ignored`.
  - `both set`: line `Review settings: model=gpt-x effort=high` on a spec gate.
  - `a bad value launches nothing`: a loop over both variables (`HYPERPOWERS_CODEX_REVIEW_MODEL`, `HYPERPOWERS_CODEX_REVIEW_EFFORT`) and four values (`-x`, `a b`, `a<TAB>b`, `a<0x01>b`, built with `printf`) → each run exits 2, stderr holds `gate-run: invalid <that variable name>:`, and `$work/argv` is absent.

- [ ] **Step 3: Run and see them fail**

Run: `bash tests/codex-review-gate/test-gate-run.sh`
Expected: FAIL lines for the new tests; the unset and empty tests pass.

- [ ] **Step 4: Implement** the Interfaces block.

- [ ] **Step 5: Document.** README: one sentence under the Codex review gates bullet naming both variables and where to set them (Claude Code settings `env`). Site page: a short paragraph in "### The Codex gate" with both variables, the effort limit on code gates, the `Review settings:` line, and that the brainstorming approach consultation calls the companion directly and does not use them.

- [ ] **Step 6: Run the gate suites**

Run: `bash tests/codex-review-gate/test-gate-run.sh && bash tests/codex-review-gate/test-gate-contract.sh && bash tests/docs/docs-check.sh`
Expected: no FAIL; docs-check may warn about a stale digest (allowed until release).

- [ ] **Step 7: Commit**

```bash
git add skills/requesting-code-review/scripts/gate-run tests/codex-review-gate/test-gate-run.sh README.md docs/site/skills/requesting-code-review.md CHANGELOG.md
git commit -m "feat(gate-run): choose the Codex review model and effort with environment variables"
```

## Stage 3: Other tests

### Task 12: Portable broker and timeout fixtures

**Risk tier:** low — test-only.

**Depends on:** none

**Files:**
- Modify: `tests/hooks/test-broker-janitor.sh:25-50`
- Modify: `tests/codex-review-gate/test-broker-health.sh:49-52`
- Modify: `tests/codex-review-gate/test-codex-preflight.sh:124-150`

Spec Part 3. Correction (2026-12-20): the spec named a `python3` listener; these suites already start real listeners with `node -e 'require("net").createServer().listen(path)'` (`test-broker-health.sh:102-119`), so the fixtures use that instead, and the preflight test's defect is that its no-timeout PATH appends `/usr/bin:/bin`, where Linux has `timeout`.

- [ ] **Step 1: Change the fixtures.** The janitor "healthy broker untouched" case and broker-health "live socket + live pid -> healthy" start a real node listener on the socket path (killed by a `trap` on exit) instead of `touch`. The preflight no-timeout PATH becomes a directory of symlinks to exactly the tools `codex-preflight` and the test need (`node`, `bash`, `sh`, `cat`, `ps`, `sleep`, `kill`, `mkdir`, `rm`, `date`, and any other `command -v` failure the run reveals), with no system directory on it; the test asserts `command -v timeout gtimeout` finds nothing on that PATH.

- [ ] **Step 2: Run them on macOS** (unsandboxed; the listener needs the socket)

Run: `bash tests/hooks/test-broker-janitor.sh && bash tests/codex-review-gate/test-broker-health.sh && bash tests/codex-review-gate/test-codex-preflight.sh`
Expected: no FAIL.

- [ ] **Step 3: Run them on a Linux host.** Assumption: `bergen.sds.bms.com` or `inca03.pri.bms.com` has `node` and `bash` on a non-interactive PATH, validate via `ssh -o BatchMode=yes <host> 'command -v node bash'` (sandbox off), before this step. Make a unique directory with `ssh -o BatchMode=yes <host> 'mktemp -d /tmp/hp-backlog.XXXXXX'` and keep the printed path `<dir>`; copy the tree with `git archive HEAD | ssh -o BatchMode=yes <host> 'tar -x -C <dir>'`; run the three commands there with `cd <dir> &&` in one ssh call; then `ssh -o BatchMode=yes <host> 'rm -rf <dir>'` with that exact path, also after a failure.
Expected: no FAIL on Linux. If neither host has node, report it and run only the macOS check.

- [ ] **Step 4: Commit**

```bash
git add tests/hooks/test-broker-janitor.sh tests/codex-review-gate/test-broker-health.sh tests/codex-review-gate/test-codex-preflight.sh
git commit -m "test: use real listeners and a closed PATH so the broker and preflight suites run on Linux"
```

### Task 13: Pin the task reviewer's UI paragraph by its wording

**Risk tier:** low — test-only.

**Depends on:** none

**Files:**
- Modify: `tests/sdd/test-sdd-contract.sh:1256-1265`

Spec Part 3.

- [ ] **Step 1: Replace the two token assertions** with assertions on each sentence of `skills/subagent-driven-development/task-reviewer-prompt.md:93-103`, matched after joining wrapped lines (collapse runs of whitespace to one space in both the file text and the expected sentence).

- [ ] **Step 2: Run it**

Run: `bash tests/sdd/test-sdd-contract.sh`
Expected: no FAIL. Change one word of the paragraph in a scratch copy, point the assertion at it once, see it FAIL, and restore.

- [ ] **Step 3: Commit**

```bash
git add tests/sdd/test-sdd-contract.sh
git commit -m "test(sdd): pin the task reviewer's UI paragraph by its wording"
```

## Stage 4: Closing

### Task 14: Rewrite BACKLOG.md

**Risk tier:** low — documentation.

**Depends on:** Task 9, Task 10, Task 11, Task 12, Task 13

**Files:**
- Modify: `BACKLOG.md`

Spec "Closing stages" and the Inventory's `BACKLOG.md` table, which is binding for each entry.

- [ ] **Step 1: Confirm the evals fixes merged**

Run: `git -C /Users/johnss51/Development/agents/hyperpowers/evals log main --oneline | grep -c "keep the sanitized Codex directory in quarantine"`
Expected: `1`. If `0`, keep `# 2026-12-04: Evals Codex-secret cleanup follow-ups` and say so in the report.

- [ ] **Step 2: Check the vague-instructions half**

Run: `grep -rn -i "push\|deploy\|yourself" skills/*/SKILL.md skills/finishing-a-development-branch/*.md | head -40`
Decide from the output whether any skill tells the agent to carry out a plan's mechanical steps itself instead of handing them over; record the citing line or "none" in the report.

- [ ] **Step 3: Edit `BACKLOG.md` per the Inventory**: remove every fixed or closed entry; keep every "stay" entry with one added line saying what it needs (the campaign for skill text, the run or fixture for a live run, the open question for a design project); add the sdd-state growth (884 to 1,179 lines) to its entry; move the three Plan C scenario items into the brainstorming redesign entry; rewrite the 2026-12-05 entry to the do-it-yourself half only (or remove it when Step 2 found a skill that covers it); replace "Custom Codex and Antigravity review models" with `# 2026-12-20: agy as a gate reviewer` (design project; the Codex model setting shipped in 6.29.0); add the cost outcome from Task 9 (close, or a new optimization entry carrying the two measurement lines and the script path).

- [ ] **Step 4: Commit**, the message body listing each removed heading with its Inventory reason.

```bash
git add BACKLOG.md
git commit -m "docs: close fixed and settled BACKLOG.md entries and sharpen the open ones"
```

### Task 15: Final verification

**Risk tier:** low — runs checks; changes no code.

**Depends on:** Task 14

**Files:** none (re-read `docs/site/skills/developing-user-interfaces.md` and `docs/site/skills/requesting-code-review.md` and fix stale prose in a docs commit if any)

- [ ] **Step 1: Run the full offline suite** unsandboxed, started through the Bash tool's background option from the worktree root: `mkdir -p /Users/johnss51/.cache/hyperpowers/backlog-sweep && UI_MEASURE_TEST_ROOT=/Users/johnss51/.cache/hyperpowers/ui-measure-dev bash tests/run-offline.sh > /Users/johnss51/.cache/hyperpowers/backlog-sweep/offline.log 2>&1; echo $? > /Users/johnss51/.cache/hyperpowers/backlog-sweep/offline.exit`. Then block on `bash skills/finishing-a-development-branch/scripts/wait-exit /Users/johnss51/.cache/hyperpowers/backlog-sweep/offline.exit --max-ms 540000`, repeated while it prints `running`.
Expected: exit 0.

- [ ] **Step 2: Run the ui-measure group** (Task 1 Step 4 command), since the offline suite does not include it.
Expected: no FAIL, no SKIP.

- [ ] **Step 3: Docs and changelog checks**

Run: `bash tests/docs/docs-check.sh && bash tests/docs/test-changelog-version.sh`
Expected: exit 0 (stale digests warn only; `## Unreleased` above `## 6.28.2` is allowed).

- [ ] **Step 4: Scans**

Run: `evals/scripts/dollar-scan main HEAD` and `git diff main HEAD | python3 ~/.claude/scripts/realval-scan.py` and `git log --format=%B main..HEAD | python3 ~/.claude/scripts/realval-scan.py`
Expected: `hits: 0` from each.
