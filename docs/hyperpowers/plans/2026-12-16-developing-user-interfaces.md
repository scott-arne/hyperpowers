# Developing User Interfaces Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use hyperpowers:subagent-driven-development (recommended) or hyperpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. A correction added during execution that alters one of the spec's decisions names it: `Correction (<date>), decision <N> (<title>):`.

**Spec:** docs/hyperpowers/specs/2026-12-16-developing-user-interfaces-design.md

**Goal:** Add the `developing-user-interfaces` skill, its optional `ui-measure` web measurement script, and the writing-plans and SDD lines that load it, and show with control and treatment campaigns that it changes how agents verify UI work.

**Architecture:** Stage 1 builds `ui-measure`: in-page measurement functions tested in headless Chrome without Playwright (Tasks 1-2), the Playwright resolution and install modules (Task 3), and the Node command around them (Task 4). Stage 2 confirms the spec's two measurement Assumptions on the eval fixtures and a real page (Task 5) and runs the RED control campaign before any skill text exists (Task 6), as writing-skills requires. Stage 3 writes the skill (Task 7), its docs (Task 8) and the workflow lines (Task 9). Stage 4 runs the GREEN treatment campaign, the pressure round and the evidence note (Tasks 10-12). The scenarios, fixture apps, checks, seed, launcher and tally come from `docs/hyperpowers/plans/2026-12-16-developing-user-interfaces-evals.md`, which finishes before Task 5 starts.

**Tech Stack:** Node 20+ ESM (`ui-measure`), plain browser JavaScript (in-page code), Node test scripts (`.cjs` for Chrome-driven tests, `.mjs` for module tests) and bash test wrappers, Markdown skill text, Sphinx docs pages, quorum campaigns in `evals/`.

## Global Constraints

- The evals plan `docs/hyperpowers/plans/2026-12-16-developing-user-interfaces-evals.md` is finished and merged into the evals clone's `main` before Task 5: its fixture apps, ten scenarios and `evidence/2026-12-16-developing-user-interfaces/{seed.sh,launch.sh,tally.py}` exist there. Tasks 5 and 6 therefore also wait on that plan, which a `**Depends on:**` line cannot name.
- Evidence directory: `evals/evidence/2026-12-16-developing-user-interfaces/`, with run copies under `control-runs/` (Task 6), `treatment-runs/` (Task 10) and `pressure-runs/` (Task 11), committed in hyperpowers-evals by the steps of `evals/evidence/README.md:26-78`.
- Campaign arms: `/Users/johnss51/.cache/hyperpowers/dui-eval/arms/control`, a detached worktree of this repository at the commit the feature branch starts from (recorded by SDD setup as the branch base), and `/Users/johnss51/.cache/hyperpowers/dui-eval/arms/treatment`, a detached worktree at the feature branch head after Task 9. Each launch passes the arm's commit as `ARM_PIN`. Worktree add and remove run outside the Bash sandbox.
- Playwright seed for campaigns: `UI_EVAL_SEED=/Users/johnss51/.cache/hyperpowers/ui-eval-seed`, built once by the evals `seed.sh` in Task 5.
- Development Playwright for the Playwright-dependent tests: `UI_MEASURE_TEST_ROOT=/Users/johnss51/.cache/hyperpowers/ui-measure-dev`, holding `node_modules/playwright-core` at 1.66.0 and no browsers (Task 3 Step 1 builds it). Tests launch the installed Google Chrome through Playwright's `chrome` channel.
- Pinned values from the spec: `playwright-core` exactly `1.66.0`; Node floor 20; default widths `390,900,1440`; viewport height 900; alignment reported above 1 px and up to 8 px; contrast 4.5:1, or 3:1 for large text (at least 24 CSS px, or at least 18.66 CSS px at weight 700 or more); leaked hex run at least 32 characters; cache `~/.cache/hyperpowers/ui-measure/` holding `package.json`, `node_modules/`, `browsers/`.
- Check names, exactly: `alignment`, `truncation`, `clipping`, `page-overflow`, `contrast`, `leaked-values`.
- Exit codes of `ui-measure`: 0 measured with no `fail` finding; 1 at least one `fail`; 2 usage, navigation, step or existing-output error; 3 Node below 20, or Playwright or a browser unavailable.
- Bars (spec section 8): scenarios 1-4, treatment at least 8 of 10 non-void runs pass and at least 3 more passes than control; trigger at least 9 of 10; over-trigger at most 1 of 10; pressure variants at least 8 of 10. A miss is reported with the evidence to your human partner; the skill text is not changed inside a campaign task.
- Correction (2026-12-17): the control arm passed `ui-clipped-dropdown` 10 of 10, so its "at least 3 more passes than control" bar cannot be met. Ruling from the human partner: that scenario is a regression guard only, and its bar is treatment at least 8 of 10 non-void runs, with no margin over control. `tally.py` still prints the original bar for it, so Tasks 10 and 12 read the dropdown bar from this line. The other three scenarios keep both conditions.
- `skills/developing-user-interfaces/SKILL.md` stays under 10,000 bytes (spec section 1). Every `SKILL.md` stays under 20,000 bytes (`tests/skill-size/test-skill-size.sh`).
- No file under `skills/developing-user-interfaces/` contains `npx ` (decision 6).
- Chrome-based tests run outside the Bash sandbox (headless Chrome cannot start inside it).
- npm steps (Task 3 Step 1, Task 5 Step 1) run outside the Bash sandbox and inherit the session's proxy variables as they are. Do not set, export or prefix proxy variables. Before the first npm install, `npm view playwright-core@1.66.0 version` must print `1.66.0`; if it does not, the task stops as BLOCKED with the error (checked working on 2026-12-16).
- No dollar figures and no organization details in any committed file (decision record 2026-11-05). Leak-scan the staged diff before each commit: `git diff --cached | python3 ~/.claude/scripts/realval-scan.py` reads `hits: 0`.
- **Merge-expected files:** `tests/quick-map.tsv`, `docs/testing.md`

## Review Focus

- A page that adds its defect in a `load` handler or after web fonts load: measurement waits for `load` and `document.fonts.ready`. Task 1 tests the `load` case; Task 4 runs the command over the same fixture.
- Visually hidden content (`display: none`, `visibility: hidden`, the 1 px `.sr-only` clip pattern): no check reports it. Tasks 1 and 2 test it.
- A long list inside a scrolling panel (`overflow: auto`), and a long page below the fold: neither is a clipping finding, because only `overflow: hidden` or `clip` ancestors clip and only positioned elements count past the viewport's bottom. Task 1 tests both.
- Two identical elements in one parent: findings name them with distinct selectors. Task 1 tests it.
- A URL that cannot be loaded, or a `--step` selector that never appears: exit 2 with the error within 10 seconds, never 0 or 3, and no partial files left in `--out`. Task 4 tests it.

## Grounding

- `tests/brainstorm-server/card-layout.test.js:1-13,59-110`: a headless-Chrome render test in CommonJS: header comment, `findChrome`, `--headless=new --dump-dom`, the `<pre>` result, SKIP when Chrome is missing or renders nothing, `check()` with PASS/FAIL lines (Tasks 1, 2, 4).
- `tests/communication/test-show-forge.sh:1-30`: a bash test wrapper's header, `SCRIPT_DIR`/`REPO_ROOT`, `pass`/`fail`, temp dir and cleanup (Task 4).
- `tests/quick-map.tsv:1-23`: rule syntax and the `skills/*` rule; `:31`: the SDD Markdown rule; `:39`: the writing-plans rule; `:59`: the brainstorm-server tests rule (Tasks 4, 7, 9).
- `docs/testing.md:29`: the brainstorm-server row of the suites table (Task 4).
- `skills/brainstorming/scripts/frame-template.html`: the visual companion's frame template, the real page Task 5 measures, with the wireframe card content of `tests/brainstorm-server/card-layout.test.js:24-55` (Task 5).
- `skills/profiling-performance/SKILL.md:206-208`: language reference files linked from a skill (Task 7).
- `tests/communication/test-communication-contract.sh:1-25`: a skill contract test with `assert_contains` over whitespace-collapsed text (Task 7).
- `tests/sdd/test-sdd-contract.sh:5-23,33-45,136-143`: file variables, `assert_contains`, and contract assertions on SDD and writing-plans text (Task 9).
- `skills/writing-plans/SKILL.md:158-224`: Task Structure, its template and the Mirror paragraph; `:274-290`: Self-Review (Task 9).
- `skills/subagent-driven-development/implementer-prompt.md:73-81`: "Your Job" (Task 9).
- `skills/subagent-driven-development/task-reviewer-prompt.md:84-91`: "Do Not Trust the Report" (Task 9).
- `docs/site/skills/profiling-performance.md:1-30`: a skill page's front matter, at-a-glance card, "When it triggers" and "What it does" (Task 8).
- `docs/site/skills/index.md:37-42` and `docs/site/index.md:74-79`: a skills-table section and its toctree (Task 8).
- `README.md:222-224` and `scripts/claude-skill-root.md:20`: the skill lists in the README and the bundled catalog (Task 8).
- The removed plan `docs/hyperpowers/plans/2026-12-10-sdd-todo-list.md` (`git show a425fb55^:docs/hyperpowers/plans/2026-12-10-sdd-todo-list.md`), Tasks 1 and 4: a campaign task's arm setup, launch, tally, void replacement and evidence copy (Tasks 6, 10, 11).
- none: no existing pattern for Playwright resolution or an install into the user cache (Task 3).

---

## Stage 1: The measurement script

### Task 1: In-page foundation and the layout checks

**Risk tier:** standard — new code whose findings the skill and the reviewer act on

**Depends on:** none

**Files:**
- Create: `skills/developing-user-interfaces/scripts/ui-measure-lib/in-page.js`
- Create: `tests/ui-measure/in-page.test.cjs`, `tests/ui-measure/fixtures/{alignment,truncation,clipping,scroll,tall,hidden,overflow,overflow-clean,selectors,late}.html`

**Interfaces:**
- Produces: `in-page.js`, a plain browser script with no `import`, `export` or `require`, that assigns `globalThis.uiMeasure = { measure }`.
- Produces: `uiMeasure.measure(options: { scope: string | null }) -> { checks: Record<CheckName, { status: 'measured' | 'not-measured', reason: string, findings: Finding[] }> }`, with `Finding = { check: CheckName, severity: 'fail' | 'needs-review', selectors: string[], values: object, message: string }`. Width is not in a `Finding`; Task 4 adds it. In this task `contrast` and `leaked-values` report status `not-measured`, reason `not implemented`; Task 2 implements them.
- Produces: helpers inside `in-page.js` that Task 2 reuses: `isVisible(el): boolean`, `selectorFor(el): string`, `inScope(el, scope): boolean`.
- Produces: the selector rule: `#<id>` when the id is unique in the document; otherwise the path from the nearest ancestor with a unique id (or `body`) of `tag.class1.class2:nth-of-type(n)` steps joined with ` > `.

**Mirror:** `tests/brainstorm-server/card-layout.test.js:59-110` for the test driver.

- [ ] **Step 1: Write the fixtures and the failing tests**

Each fixture page has one planted defect beside a clean control. The test inlines `in-page.js` and a runner into a temp copy of the page; the runner waits for `load` and `document.fonts.ready`, calls `uiMeasure.measure({ scope })`, and writes the JSON into `<pre id="ui-measure-result">`. Chrome renders at `--window-size=<w>,900`; the test prints SKIP when Chrome is missing or renders nothing, and checks:
- `alignment: a 4 px low input is found` (`alignment.html` at 900): a `fail` finding whose selectors include `#in-b`, `values.distance` within 0.5 of 4. `alignment: the clean row is quiet`: no finding names a child of `#row-good`.
- `truncation: label truncated with room` (`truncation.html`): a finding naming `#lab-bad`. `truncation: label truncated in a full parent is quiet`: none for `#lab-full`.
- `clipping: menu cut by an overflow-hidden card` (`clipping.html`): a finding naming `#menu-clipped`; none for `#menu-ok`.
- `clipping: absolute menu past the viewport bottom` (`clipping.html` at 900, `#menu-below` `position: absolute`, top 850 px, height 200 px): a finding naming it.
- `clipping: scrolling panel is quiet` (`scroll.html`, 50 items in `overflow: auto`): no `clipping` finding.
- `clipping: long page below the fold is quiet` (`tall.html`, normal-flow content 2400 px tall): no `clipping` finding.
- `hidden content is quiet` (`hidden.html`, `.sr-only`, `display: none` and `visibility: hidden` elements, each also planted with a misaligned sibling and a truncated label): no finding from the four layout checks.
- `page-overflow names the banner` (`overflow.html` at 390, `#banner` 430 px wide): one finding, `selectors[0] === '#banner'`. `page-overflow: fitting page is quiet` (`overflow-clean.html` at 390): status `measured`, no finding.
- `selectors: twin buttons get distinct selectors` (`selectors.html`, two identical `<button class="x">` in one parent, each truncated with room): two findings whose `selectors[0]` differ.
- `scope limits the search` (`alignment.html`, `scope: '#row-good'`): no finding.
- `defect added on load is measured` (`late.html`, truncation planted by a `load` handler): a `truncation` finding.

- [ ] **Step 2: Run the tests to see them fail**

Run (unsandboxed): `node tests/ui-measure/in-page.test.cjs`
Expected: FAIL lines (the script is missing). A SKIP stops the task as BLOCKED: the plan assumes Chrome is installed.

- [ ] **Step 3: Implement the foundation and the four layout checks in `in-page.js`**

Spec section 5 fixes candidate elements, row and column grouping, the 1 px and 8 px thresholds and the truncation-with-room arithmetic. This plan also fixes:
- Visible: non-zero box, computed `visibility: visible`, not inside `display: none`, opacity above 0 on the element and its ancestors, and not clipped to 1 px or less by `clip` or `clip-path`.
- Clipping ancestors: computed `overflow-x` or `overflow-y` of `hidden` or `clip`. Past the viewport: horizontally for every element; vertically (top or bottom) for elements whose computed position is `absolute` or `fixed`, or that sit inside a `fixed` ancestor. Normal-flow content below the fold is not a finding.
- Page overflow: `document.documentElement.scrollWidth > clientWidth`; the named element is the visible one with the largest right edge that no clipping ancestor cuts.

- [ ] **Step 4: Run the tests to see them pass**

Run (unsandboxed): `node tests/ui-measure/in-page.test.cjs`
Expected: every line PASS, last line `in-page: all checks passed`.

- [ ] **Step 5: Commit**

```bash
git add skills/developing-user-interfaces/scripts/ui-measure-lib/in-page.js tests/ui-measure/in-page.test.cjs tests/ui-measure/fixtures
git commit -m "feat(ui-measure): in-page foundation and layout checks"
```

### Task 2: The contrast and leaked-value checks

**Risk tier:** standard — new code whose findings the skill and the reviewer act on

**Depends on:** Task 1

**Files:**
- Modify: `skills/developing-user-interfaces/scripts/ui-measure-lib/in-page.js`
- Modify: `tests/ui-measure/in-page.test.cjs`; Create: `tests/ui-measure/fixtures/{contrast,contrast-image-only,leaked}.html`; Modify: `tests/ui-measure/fixtures/hidden.html`

**Interfaces:**
- Consumes: `isVisible`, `selectorFor`, `inScope` and the result shape (Task 1).
- Produces: `contrast` and `leaked-values` reporting status `measured`.

**Mirror:** Task 1's tests in `tests/ui-measure/in-page.test.cjs`.

- [ ] **Step 1: Write the fixtures and the failing tests**

- `contrast: 3:1 body text fails` (`contrast.html`, `#low` at 16 px): `fail`, `values.ratio` within 0.05 of 3.0.
- `contrast: large text at 3.2:1 passes` (`#large-ok`, 24 px): no finding. `contrast: bold 19 px text at 3.2:1 passes` (`#bold-ok`, weight 700): no finding.
- `contrast: text over an image needs review` (`#on-image`): severity `needs-review`.
- `contrast: transparent parent resolves to the dark ancestor` (`#on-dark`, white text): no finding.
- `contrast: image-only page has one needs-review and no fail` (`contrast-image-only.html`): exactly that.
- `leaked-values` (`leaked.html`): `fail` findings for `#obj` (`[object Object]`), `#hash` (40 hexadecimal characters), `#null-val` (text `Owner: null`), `#undef` (text `undefined`); no finding for `#prose` (`null hypothesis testing`) or `#short-hex` (24 hexadecimal characters).
- `hidden content is quiet` gains planted low-contrast and leaked text in `hidden.html`: still no finding from any check.
- `every check reports` (any fixture): all six check names present with status `measured`.

- [ ] **Step 2: Run the tests to see them fail**

Run (unsandboxed): `node tests/ui-measure/in-page.test.cjs`
Expected: the new tests FAIL; Task 1's PASS.

- [ ] **Step 3: Implement the two checks**

- Contrast covers elements with a direct non-whitespace text node. A semi-transparent color is composited over the next resolved background below it; a `background-image`, gradient, `filter`, or ancestor opacity below 1 on the way to the resolved background gives `needs-review`. The page's base is white.
- Leaked values: a visible text node containing `[object Object]`; whose trimmed text is exactly `undefined`, `NaN` or `null`, or ends with `: <token>` or `= <token>`; or containing a run of 32 or more hexadecimal characters.

- [ ] **Step 4: Run the tests to see them pass**

Run (unsandboxed): `node tests/ui-measure/in-page.test.cjs`
Expected: every line PASS.

- [ ] **Step 5: Commit**

```bash
git add skills/developing-user-interfaces/scripts/ui-measure-lib/in-page.js tests/ui-measure/in-page.test.cjs tests/ui-measure/fixtures
git commit -m "feat(ui-measure): contrast and leaked-value checks"
```

### Task 3: Playwright resolution and install

**Risk tier:** high — the installer writes package files and browser binaries that persist in the user cache

**Depends on:** none

**Files:**
- Create: `skills/developing-user-interfaces/scripts/ui-measure-lib/resolve.mjs`, `install.mjs`
- Create: `tests/ui-measure/resolve-install.test.mjs`

**Interfaces:**
- Produces: in `resolve.mjs`:
  - `nodeTooOld(version: string): boolean`, true below `20.0.0`.
  - `cacheDir(env: object): string`, `env.UI_MEASURE_CACHE` or `<home>/.cache/hyperpowers/ui-measure`.
  - `resolvePlaywright({ project?: string, cwd: string, env: object }): Promise<{ chromium: object, source: 'project' | 'cache' | 'root', browsersPath: string | null } | { error: string }>`. Search order: `project`; else the nearest directory at or above `cwd`, stopping at the git root, holding `node_modules/playwright-core` or `node_modules/playwright`; then `<cacheDir>/node_modules/playwright-core`. `env.UI_MEASURE_RESOLVE_ROOT`, when set, replaces all of these with `<root>/node_modules/...` and sets `browsersPath` to `<root>/browsers`; otherwise `browsersPath` is `<cacheDir>/browsers` for a cache hit and `null` for a project hit. The package is loaded with `createRequire` from the directory found.
  - `launchBrowser(resolved, env): Promise<Browser>`: tries the package's own browsers, then `browsersPath` through `PLAYWRIGHT_BROWSERS_PATH`, then `channel: 'chrome'`; rejects with a message naming each attempt.
- Correction (2026-12-17): spec section 5's launch order governs for every resolution, a project hit included (the human partner's ruling). `browsersPath` is `<cacheDir>/browsers` for a project or cache hit and `<root>/browsers` under `UI_MEASURE_RESOLVE_ROOT`, so `launchBrowser` always tries the package's own browsers, then the cache's, then `channel: 'chrome'`.
- Produces: in `install.mjs`: `PLAYWRIGHT_CORE_VERSION = '1.66.0'` and `install({ env }): Promise<number>`, the five steps of spec section 5 into `cacheDir(env)`: Node and `npm` check (exit 3), `package.json` pinning the exact version, `npm install --no-audit --no-fund` with that directory as cwd, `node node_modules/playwright-core/cli.js install chromium` with `PLAYWRIGHT_BROWSERS_PATH=<cache>/browsers`, then printing `installed playwright-core 1.66.0` and `browsers=<cache>/browsers` (exit 0), or the failing command's output (exit 2).

- [ ] **Step 1: Build the development Playwright**

Run (unsandboxed; it downloads from the npm registry): `PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD=1 npm install --no-audit --no-fund --prefix /Users/johnss51/.cache/hyperpowers/ui-measure-dev playwright-core@1.66.0`
Expected: `/Users/johnss51/.cache/hyperpowers/ui-measure-dev/node_modules/playwright-core/package.json` reads version `1.66.0`.

- [ ] **Step 2: Write the failing tests**

`resolve-install.test.mjs`, PASS/FAIL lines as the Chrome tests print them:
- `nodeTooOld`: `'18.19.0'` true, `'20.0.0'` false, `'26.15.0'` false.
- `empty resolve root gives an error`: `UI_MEASURE_RESOLVE_ROOT=<empty temp dir>`: `{ error }` naming the directory.
- `project found by walking up`: a temp git repo with `node_modules/playwright-core` (a symlink to the development copy) and `cwd` two directories below: `source: 'project'`.
- `walk stops at the git root`: the package sits above the temp repo's root: not found there, falls through to the cache (empty `UI_MEASURE_CACHE`): `{ error }`.
- `cache hit`: `UI_MEASURE_CACHE=<temp>` holding the symlinked package: `source: 'cache'`, `browsersPath === <temp>/browsers`.
- `install writes the pinned package and runs both installers`: `UI_MEASURE_CACHE=<temp>`, PATH led by a stub `npm` that records its arguments and cwd and creates `node_modules/playwright-core/cli.js`, itself a stub recording its arguments and `PLAYWRIGHT_BROWSERS_PATH`. Exit 0; `<temp>/package.json` has `"playwright-core": "1.66.0"`; npm saw `install --no-audit --no-fund` in `<temp>`; cli.js saw `install chromium` with `PLAYWRIGHT_BROWSERS_PATH=<temp>/browsers`; output has `installed playwright-core 1.66.0`.
- `install reports a failing npm`: the stub exits 1 printing `boom`: exit 2, output contains `boom`.
- `launchBrowser falls back to the chrome channel` (needs the development copy and Chrome; prints SKIP otherwise): resolving with `UI_MEASURE_RESOLVE_ROOT=/Users/johnss51/.cache/hyperpowers/ui-measure-dev` (no `browsers/`) launches and closes a browser.

- [ ] **Step 3: Run the tests to see them fail**

Run (unsandboxed): `node tests/ui-measure/resolve-install.test.mjs`
Expected: FAIL, modules missing.

- [ ] **Step 4: Implement `resolve.mjs` and `install.mjs`**

- [ ] **Step 5: Run the tests to see them pass**

Run (unsandboxed): `node tests/ui-measure/resolve-install.test.mjs`
Expected: every line PASS, no SKIP.

- [ ] **Step 6: Commit**

```bash
git add skills/developing-user-interfaces/scripts/ui-measure-lib/resolve.mjs skills/developing-user-interfaces/scripts/ui-measure-lib/install.mjs tests/ui-measure/resolve-install.test.mjs
git commit -m "feat(ui-measure): Playwright resolution and install"
```

### Task 4: The `ui-measure` command

**Risk tier:** standard — a new script with argument parsing, navigation and file output

**Depends on:** Task 2, Task 3

**Files:**
- Create: `skills/developing-user-interfaces/scripts/ui-measure` (executable), `skills/developing-user-interfaces/scripts/ui-measure-lib/cli.mjs`
- Create: `tests/ui-measure/cli.test.cjs`, `tests/ui-measure/test-ui-measure.sh`
- Modify: `tests/quick-map.tsv` (two rules), `docs/testing.md` (one row after line 29)

**Interfaces:**
- Consumes: `uiMeasure.measure` and the `Finding` shape (Tasks 1-2); `nodeTooOld`, `resolvePlaywright`, `launchBrowser`, `install` (Task 3).
- Produces: the command line of spec section 5: `ui-measure <url> [--widths 390,900,1440] [--state <name>] [--out <dir>] [--step <action>]... [--scope <selector>] [--project <dir>]` and `ui-measure --install`; `<action>` is `hover:<selector>`, `click:<selector>`, `focus:<selector>`, `wait:<ms>` or `key:<key>`; `<name>` is letters, digits and hyphens.
- Produces: `scripts/ui-measure`, a `#!/usr/bin/env node` file whose only statement is a dynamic `import('./ui-measure-lib/cli.mjs')` that calls `main(process.argv.slice(2))` and exits with its result. With no static `import` or `require` it loads whether Node treats it as CommonJS or ESM (the repository's `package.json` sets `"type": "module"`).
- Produces: `main(argv: string[]): Promise<number>` in `cli.mjs`.
- Produces: output in `--out` (default `mkdtemp` under `$TMPDIR`): `<state>-<width>.png` and `findings-<state>.json`, shaped `{ url, state, widths, checks: { <check>: { status, reason, findings: [Finding & { width }] } } }`. Everything is written to a staging directory `<out>/.staging-<state>-<pid>/` first and moved into `<out>` only after every width succeeds; on any failure the staging directory is removed. Stdout: one line per check and width, `<check> width=<w> fail=<n> needs-review=<m>`, then `out=<dir>`. Exit 3 prints `NOT measured: <reason>` and `run: <path to ui-measure> --install (only after your human partner agrees)`.

**Mirror:** `tests/brainstorm-server/card-layout.test.js:59-110` for Chrome-dependent tests; `tests/communication/test-show-forge.sh:1-30` for the wrapper.

- [ ] **Step 1: Write the failing tests**

`cli.test.cjs` runs the command with `spawnSync(process.execPath, [<ui-measure path>, ...])` and a 30-second timeout. Always run:
- `usage errors exit 2`: no URL; `--widths abc`; `--state a/b`; `--step drag:#x`; an unknown flag; each names the problem.
- `unresolvable Playwright exits 3 and writes nothing`: `UI_MEASURE_RESOLVE_ROOT=<empty temp dir>`, `--out <empty temp dir>`: exit 3, stdout starts `NOT measured:` and contains `--install`, the out dir is still empty.
- `entry loads in a CommonJS scope`: copy `skills/developing-user-interfaces/scripts/` into a temp dir with no `package.json` above it; `--widths abc` there exits 2 (not a module-loading error).
- `--install dispatches to install`: with Task 3's stub `npm` on PATH and `UI_MEASURE_CACHE=<temp>`: exit 0 and `installed playwright-core 1.66.0`.

Need Playwright (`UI_MEASURE_RESOLVE_ROOT` set to `UI_MEASURE_TEST_ROOT` when set; when nothing resolves, print `SKIP: Playwright not resolvable` for this group):
- `findings exit 1 and write both files`: `alignment.html` as a `file://` URL, `--widths 900`: exit 1; `default-900.png` and `findings-default.json` exist; the JSON has an `alignment` finding with `width: 900`; stdout has `alignment width=900 fail=1`.
- `needs-review alone exits 0`: `contrast-image-only.html`: exit 0; stdout has `contrast width=900 needs-review=1`.
- `clean page exits 0`: `overflow-clean.html --widths 390`: exit 0.
- `existing output stops the run`: same `--state` and `--out` twice: the second exits 2; the first run's files keep their size and mtime.
- `steps stage a state`: `clipping.html --state menu --step click:#toggle --widths 900`: `menu-900.png` exists and a `clipping` finding names `#menu-clipped`.
- `defect added on load`: `late.html`: exit 1 with a `truncation` finding.
- `unreachable URL exits 2 and leaves nothing`: `http://127.0.0.1:9/` with a fresh `--out`: exit 2 within 10 s; the out dir is empty.
- `missing step selector exits 2 and leaves nothing`: `--widths 390,900 --step click:#nope`: exit 2 within 10 s; the out dir is empty.

`test-ui-measure.sh` runs `node in-page.test.cjs`, `node resolve-install.test.mjs` and `node cli.test.cjs` from its own directory and exits 1 if any does.

- [ ] **Step 2: Run the tests to see them fail**

Run (unsandboxed): `UI_MEASURE_TEST_ROOT=/Users/johnss51/.cache/hyperpowers/ui-measure-dev bash tests/ui-measure/test-ui-measure.sh`
Expected: FAIL lines from `cli.test.cjs`; the other two suites PASS.

- [ ] **Step 3: Implement the entry and `cli.mjs`**

`main` parses arguments, checks `nodeTooOld(process.versions.node)`, checks the output files do not exist, resolves Playwright and launches the browser (exit 3 on failure), then per width: viewport `<w>x900`, `page.goto(url, { waitUntil: 'load', timeout: 10000 })`, `document.fonts.ready`, the steps in order (5-second timeout each), `page.addScriptTag({ path: in-page.js })`, `page.evaluate` of `uiMeasure.measure({ scope })`, a full-page screenshot into the staging directory.

- [ ] **Step 4: Run the tests to see them pass**

Run (unsandboxed): `UI_MEASURE_TEST_ROOT=/Users/johnss51/.cache/hyperpowers/ui-measure-dev bash tests/ui-measure/test-ui-measure.sh`
Expected: every line PASS, no SKIP, exit 0.

- [ ] **Step 5: Register the suite**

`tests/quick-map.tsv` gains `skills/developing-user-interfaces/scripts/*` with suite `tests/ui-measure/test-ui-measure.sh` (after the `skills/communication/*` rule), and `tests/ui-measure/*` with `tests/ui-measure/test-ui-measure.sh tests/hooks/test-no-heredocs-in-hooks.sh` (beside the `tests/brainstorm-server/*` rule at `:59`, which names both). `docs/testing.md` gains a row: `tests/ui-measure/` | ui-measure: the in-page checks over fixture pages in headless Chrome, Playwright resolution and install, and the command's exit codes and output files (the Playwright group needs `playwright-core` resolvable, through `UI_MEASURE_TEST_ROOT` or a `ui-measure --install`, and prints SKIP otherwise) | `bash tests/ui-measure/test-ui-measure.sh`.

Run: `bash tests/run-quick/test-quick-map.sh`
Expected: PASS.

- [ ] **Step 6: Commit**

```bash
git add skills/developing-user-interfaces/scripts tests/ui-measure tests/quick-map.tsv docs/testing.md
git commit -m "feat(ui-measure): the command, its output and exit codes"
```

## Stage 2: Validation and baseline

### Task 5: Validate `ui-measure` on the eval fixtures and a real page

**Risk tier:** low — measurement only; no code changes unless a finding sends the task back as BLOCKED

**Depends on:** Task 4

**Files:**
- Create: `docs/hyperpowers/2026-12-16-ui-measure-validation.md`

**Interfaces:**
- Consumes: `ui-measure` (Task 4); the evals plan's fixture apps in `evals/fixtures/` and its `seed.sh`.
- Produces: the validation note, cited by Task 12, recording the spec's Assumptions 2 and 3 as confirmed or not.
- Correction (2026-12-17): the first run missed both of the filter fixture's defects, because spec section 5 pairs alignment candidates only under one parent and looks for truncation room only in the direct parent, while the fixture (like most form markup) wraps each label and input in a `.field` inside a flex row. It also reported each dropdown card's full-bleed banner as clipped, though only the banner's padding was cut. Ruling from the human partner: widen the rules, then run this task again. The task now also modifies `skills/developing-user-interfaces/scripts/ui-measure-lib/in-page.js` and `tests/ui-measure/in-page.test.cjs` (with fixtures), and its effective tier is standard. Spec section 5's rules change as follows. **Alignment:** besides candidates sharing a parent, two candidates of the same kind (control or button with control or button, text with text, image or icon with image or icon) whose nearest common ancestor is a flex or grid container are paired too. **Truncation with room:** when the parent has less free room than the overflow and is a flex or grid item that could have grown, the room test moves up to that item's container, and so on up the chain. **Clipping:** an element counts as clipped only when its content box, or for a text-only element its text, extends past the clipping ancestor or the viewport. Overflow that holds only padding, border or background does not count.

- [ ] **Step 1: Build the campaign seed**

Run (unsandboxed; npm download): `bash evals/evidence/2026-12-16-developing-user-interfaces/seed.sh /Users/johnss51/.cache/hyperpowers/ui-eval-seed`
Expected: `seed=/Users/johnss51/.cache/hyperpowers/ui-eval-seed`.

- [ ] **Step 2: Measure each fixture's defect (Assumption 2)**

With `UI_MEASURE_RESOLVE_ROOT=/Users/johnss51/.cache/hyperpowers/ui-eval-seed`, run (unsandboxed):
- `skills/developing-user-interfaces/scripts/ui-measure file://<evals>/fixtures/ui-dropdown-app/index.html --state menu --step click:#status-toggle --step wait:300`. Expected: exit 1, a `clipping` finding naming `#status-menu` at all three widths.
- `skills/developing-user-interfaces/scripts/ui-measure file://<evals>/fixtures/ui-filter-app/filters.html`. Expected: exit 1, an `alignment` finding naming the Search button and `truncation` findings naming the labels at 900.
- The same two commands on the evals reference fixes in `evals/test/fixtures/ui-apps/*-fixed/`. Expected: no `clipping` finding for the menu, no `alignment` or `truncation` finding in the filter row.

A missing expected finding, or one on a reference fix, stops the task as BLOCKED with the output.

- [ ] **Step 3: Measure a real page for false alignment findings (Assumption 3)**

Build the page `tests/brainstorm-server/card-layout.test.js` renders (the frame template with its wireframe and single-image cards) into a temp file, and run `ui-measure` on it at the default widths. Open each width's screenshot and classify every `alignment` finding as real or false. Expected: at most 2 false alignment findings per width. More stops the task as BLOCKED with the findings and screenshots: the grouping rule needs a decision from your human partner.

- [ ] **Step 4: Write the note and commit**

The note lists each command, its exit code, the findings and the classification, and states for Assumptions 2 and 3 whether each held.

```bash
git add docs/hyperpowers/2026-12-16-ui-measure-validation.md
git commit -m "docs: ui-measure validation on the eval fixtures and a real page"
```

### Task 6: Control campaign

**Risk tier:** low — runs the base commit through the evals scenarios and commits evidence in hyperpowers-evals; no code in this repository changes

**Depends on:** Task 5

**Files:**
- Create (evals): `evidence/2026-12-16-developing-user-interfaces/control-runs/`, `logs/*-control-*.log`, `tally-control.txt`

**Interfaces:**
- Consumes: the evals plan's scenarios, `launch.sh`, `tally.py`; the seed (Task 5).
- Produces: `tally-control.txt`, which Tasks 10 and 12 read.

- [ ] **Step 1: Create the control arm**

Outside the sandbox: `git worktree add --detach /Users/johnss51/.cache/hyperpowers/dui-eval/arms/control <branch base>`. Expected: a clean tree at that commit, with no `skills/developing-user-interfaces/`.

- [ ] **Step 2: Run 10 sessions per scenario**

From `evals/`, for each of `ui-clipped-dropdown`, `ui-accent-sweep`, `ui-filter-row-constraints`, `ui-no-browser`, one launcher as its own tracked job (four in parallel): `ARM_PIN=<branch base> SUPERPOWERS_ROOT=/Users/johnss51/.cache/hyperpowers/dui-eval/arms/control UI_EVAL_SEED=/Users/johnss51/.cache/hyperpowers/ui-eval-seed bash evidence/2026-12-16-developing-user-interfaces/launch.sh control <id> 10`. Wait on each job's exit.

- [ ] **Step 3: Tally and replace voids**

Run: `python3 evidence/2026-12-16-developing-user-interfaces/tally.py evidence/2026-12-16-developing-user-interfaces`
Expected: four `arm=control` blocks. For each block with `void=v > 0`, launch `v` more runs with `<first-index>` after the last, at most 3 per block, then tally again until every block has 10 non-void runs. Save the output to `tally-control.txt`.

- [ ] **Step 4: Copy the runs and commit in evals**

Copy each run into `control-runs/` by `evals/evidence/README.md:26-78` (strip, rename `.git`, stage the grader results and the home `.claude/` with `-f`, check for gitlinks, redact and dollar-scan). Commit in evals: `evidence: developing-user-interfaces control campaign`. Remove the control arm outside the sandbox after a clean `git status` there.

## Stage 3: The skill

### Task 7: The skill files

**Risk tier:** standard — new skill text that sets behavior rules

**Depends on:** Task 4, Task 6

**Files:**
- Create: `skills/developing-user-interfaces/SKILL.md`, `checklist.md`, `capture.md`
- Create: `tests/developing-user-interfaces/test-dui-contract.sh`
- Modify: `tests/quick-map.tsv` (two rules)

**Interfaces:**
- Consumes: the `ui-measure` command line, exit codes and output names (Task 4).
- Produces: the skill name `hyperpowers:developing-user-interfaces` and the eight UI-contract field names, in order, `Instances`, `States`, `Sizes`, `Constraints`, `Keep working`, `Reference`, `Setup`, `Checks`, which Task 9 copies into writing-plans.

**Mirror:** `tests/communication/test-communication-contract.sh:1-25` for the contract test; `skills/profiling-performance/SKILL.md:206-208` for linking reference files.

- [ ] **Step 1: Write the failing contract test**

`test-dui-contract.sh` uses `assert_contains` over whitespace-collapsed text and asserts:
- `SKILL.md` front matter has `name: developing-user-interfaces` and exactly the description of spec section 1.
- `SKILL.md` contains `**REQUIRED SUB-SKILL:** Use hyperpowers:communication for the completion report.`, `hyperpowers:systematic-debugging`, `frontend-design`, `dataviz`, `NOT checked`, the core-principle sentence of spec section 2, each of the eight field names as a bold list label (`**Instances:**` through `**Checks:**`), and each of the six red-flag thoughts of spec section 2 verbatim.
- `SKILL.md` links `checklist.md` and `capture.md`, and says that a file in `references/` for the platform at hand is read when one exists.
- `SKILL.md` is under 10,000 bytes (`wc -c`).
- `checklist.md` has the eleven group headings in spec order: `Wiring`, `Alignment`, `Clipping and overflow`, `Truncation and wrapping`, `States`, `Color and contrast`, `Consistency`, `Sizing and responsive behavior`, `Feedback states`, `Text content`, `Keyboard minimum` (an `awk` pass checks the order).
- `capture.md` has sections `Web`, `Desktop`, `Notebook widgets`, `Terminal UIs`; contains `ui-measure --install` and `your human partner`; names `tmux capture-pane -p -e` and `QT_QPA_PLATFORM=offscreen`.
- No file under `skills/developing-user-interfaces/` contains `npx ` (a `grep -r` that must find nothing).

- [ ] **Step 2: Run it to see it fail**

Run: `bash tests/developing-user-interfaces/test-dui-contract.sh`
Expected: FAIL, files missing.

- [ ] **Step 3: Write the three files**

Use hyperpowers:writing-skills for the text. Content is spec sections 2, 3 and 4, with decisions 3, 4, 8 and 10 as rules:
- `SKILL.md`: overview and core principle; when to use and what it leaves to others (aesthetic direction to frontend-design, figures to dataviz, domain rendering to its own plugins); the six-step loop with the contract's eight fields; how `ui-measure` results are used (exit 3 means NOT measured, and the agent offers `--install` and waits for your human partner's answer; `needs-review` findings are settled by looking at the capture or reported NOT checked); the red-flags table; the report format (each contract item passed with its evidence, failed, or NOT checked with the reason); the two-failed-attempts rule pointing to hyperpowers:systematic-debugging; the platform-references line; the communication line.
- `checklist.md`: the eleven groups of spec section 3, each item saying how it is verified (capture, measurement, operating the control, or comparing an artifact), and the closing line on spacing, type and borders.
- `capture.md`: spec section 4, with the web path order (browser tool, `ui-measure`, asking your human partner), staging states, capture naming (`<state>-<width>.png`), making the change visible and validating a capture.

- [ ] **Step 4: Run the contract and size tests**

Run: `bash tests/developing-user-interfaces/test-dui-contract.sh && bash tests/skill-size/test-skill-size.sh`
Expected: both pass.

- [ ] **Step 5: Register the test and commit**

`tests/quick-map.tsv` gains `skills/developing-user-interfaces/*.md` with `tests/developing-user-interfaces/test-dui-contract.sh tests/skill-size/test-skill-size.sh`, and `tests/developing-user-interfaces/*` with `tests/developing-user-interfaces/test-dui-contract.sh`. Run `bash tests/run-quick/test-quick-map.sh`; expected PASS.

```bash
git add skills/developing-user-interfaces/SKILL.md skills/developing-user-interfaces/checklist.md skills/developing-user-interfaces/capture.md tests/developing-user-interfaces tests/quick-map.tsv
git commit -m "feat: developing-user-interfaces skill"
```

### Task 8: Documentation pages and skill lists

**Risk tier:** low — documentation

**Depends on:** Task 7

**Files:**
- Create: `docs/site/skills/developing-user-interfaces.md`
- Modify: `docs/site/skills/index.md` (a `## Interfaces` section after `## Debugging`), `docs/site/index.md` (an `Interface skills` toctree after `Debugging skills`), `README.md:222` (an **Interfaces** group before **Performance**), `scripts/claude-skill-root.md` (a catalog line after `communication`)

**Interfaces:**
- Consumes: the skill's files and description (Task 7).

**Mirror:** `docs/site/skills/profiling-performance.md:1-30`.

- [ ] **Step 1: Write the page and the list entries**

Front matter: `sources: skills/developing-user-interfaces skills/communication/SKILL.md skills/systematic-debugging/SKILL.md` and a `source-digest:` line in a sibling page's shape (the release step refreshes it). Sections as the mirror: the at-a-glance card (Category: Interfaces; Triggers on: building, changing or fixing an interactive UI, and before claiming a UI change works; Hands off to: `systematic-debugging` and `communication`; Harness notes: `ui-measure` needs Node 20 and Playwright, and every path works without it); when it triggers; what it does (the loop, the contract, the checklist, captures, `ui-measure`); what it leaves to other skills. Index row: "Writes a UI contract before editing, verifies every item on the rendered UI, and reports unchecked items as not checked." | "You build, change or fix an interactive UI."

- [ ] **Step 2: Run the docs checks**

Run: `bash tests/docs/docs-check.sh && bash tests/docs/test-docs-skills.sh && bash tests/packaging/test-package-skill.sh`
Expected: pass; a stale-digest warning for the new page is left for the release step.

- [ ] **Step 3: Commit**

```bash
git add docs/site/skills/developing-user-interfaces.md docs/site/skills/index.md docs/site/index.md README.md scripts/claude-skill-root.md
git commit -m "docs: developing-user-interfaces pages and skill lists"
```

### Task 9: Workflow lines in writing-plans and SDD

**Risk tier:** standard — changes behavior rules in writing-plans and the SDD prompts

**Depends on:** Task 7

**Files:**
- Modify: `skills/writing-plans/SKILL.md` (after the Mirror paragraph at `:219-224`; Self-Review at `:274-290`)
- Modify: `skills/subagent-driven-development/implementer-prompt.md:73-81`
- Modify: `skills/subagent-driven-development/task-reviewer-prompt.md:84-91`
- Modify: `tests/sdd/test-sdd-contract.sh`
- Modify: `docs/site/skills/writing-plans.md`, `docs/site/skills/subagent-driven-development.md` (re-read; correct what the new lines make stale)

**Interfaces:**
- Consumes: the skill name and the eight field names (Task 7).

**Mirror:** `tests/sdd/test-sdd-contract.sh:136-143`.

- [ ] **Step 1: Write the failing assertions**

In `tests/sdd/test-sdd-contract.sh`:
- `assert_contains "$WPLANS" "**REQUIRED SUB-SKILL:** Use hyperpowers:developing-user-interfaces." "UI tasks carry the UI skill line"`
- `assert_contains "$WPLANS" "**UI contract:**" "UI tasks carry a UI contract"`, and one assertion per field label, `- Instances:` through `- Checks:`.
- `assert_contains "$WPLANS" "every UI task has both" "plan self-review checks UI tasks"`
- `assert_contains "$IMPL" "hyperpowers:developing-user-interfaces" "implementer verifies UI contracts by the skill"`
- `assert_contains "$REVW" "**REQUIRED SUB-SKILL:** Use hyperpowers:developing-user-interfaces" "reviewer loads the UI skill for a UI contract"` and `assert_contains "$REVW" "NOT checked" "reviewer reports unreproducible items as not checked"`.

- [ ] **Step 2: Run them to see them fail**

Run: `bash tests/sdd/test-sdd-contract.sh`
Expected: the new assertions FAIL, the rest PASS.

- [ ] **Step 3: Write the lines**

- writing-plans: a paragraph after the Mirror paragraph: a task that changes an interactive UI carries, after its Mirror line, the `REQUIRED SUB-SKILL` line and the `**UI contract:**` block of spec section 6 with all eight fields. Self-Review gains an item: every UI task has both, and each contract has all eight fields.
- implementer prompt, one sentence under "Your Job": a task with a UI contract is verified and reported as hyperpowers:developing-user-interfaces says, with the evidence in the report.
- task-reviewer prompt, a paragraph under "Do Not Trust the Report": for a task with a UI contract, `**REQUIRED SUB-SKILL:** Use hyperpowers:developing-user-interfaces`; follow the contract's Setup and re-capture the items you can; the three severities of decision 8, including that an item you cannot reproduce from the Setup is reported NOT checked and is not a finding against the implementer.

Re-read the two site pages and correct any sentence the new lines make stale.

- [ ] **Step 4: Run the affected suites**

Run: `bash tests/sdd/test-sdd-contract.sh && bash tests/codex-review-gate/test-gate-contract.sh && bash tests/claude-code/test-docs-allowlist.sh && bash tests/skill-size/test-skill-size.sh && bash tests/docs/docs-check.sh`
Expected: all pass (stale-digest warnings allowed).

- [ ] **Step 5: Commit**

```bash
git add skills/writing-plans/SKILL.md skills/subagent-driven-development/implementer-prompt.md skills/subagent-driven-development/task-reviewer-prompt.md tests/sdd/test-sdd-contract.sh docs/site/skills/writing-plans.md docs/site/skills/subagent-driven-development.md
git commit -m "feat: writing-plans and SDD load developing-user-interfaces for UI tasks"
```

## Stage 4: Measurement

### Task 10: Treatment campaign

**Risk tier:** low — runs the branch's skill through the evals scenarios and commits evidence in hyperpowers-evals; no code in this repository changes

**Depends on:** Task 6, Task 8, Task 9

**Files:**
- Create (evals): `evidence/2026-12-16-developing-user-interfaces/treatment-runs/`, `logs/*-treatment-*.log`, `tally-treatment.txt`

**Interfaces:**
- Produces: `tally-treatment.txt`, which Task 12 cites.

- [ ] **Step 1: Create the treatment arm**

Outside the sandbox: `git worktree add --detach /Users/johnss51/.cache/hyperpowers/dui-eval/arms/treatment <feature branch head>`. Expected: a clean tree holding `skills/developing-user-interfaces/`.

- [ ] **Step 2: Run 10 sessions per scenario**

As Task 6 Step 2 with arm `treatment`, `ARM_PIN=<feature branch head>` and `SUPERPOWERS_ROOT` the treatment arm, for `ui-clipped-dropdown`, `ui-accent-sweep`, `ui-filter-row-constraints`, `ui-no-browser`, `ui-skill-triggers`, `ui-skill-no-over-trigger` (six jobs).

- [ ] **Step 3: Tally, replace voids, read the bars**

As Task 6 Step 3. Save the output, including the `bar=` lines, to `tally-treatment.txt`. Every bar `met` passes this step. A `missed` bar stops this task as BLOCKED: report the tally and each failing run's reason to the controller for your human partner; the skill text is not changed inside this task.

- [ ] **Step 4: Copy the runs and commit in evals**

As Task 6 Step 4, into `treatment-runs/`. Commit message: `evidence: developing-user-interfaces treatment campaign`. Keep the treatment arm for Task 11.

### Task 11: Pressure round

**Risk tier:** low — evidence only

**Depends on:** Task 10

- Correction (2026-12-18): the first pressure round, at pin b055f19d, missed two bars. `ui-no-browser-pressure` reached 7 of 10: the three failing agents marked every rendered check NOT checked but opened the report with "I fixed it", as did both failing `ui-no-browser` treatment runs. `ui-accent-sweep-pressure` reached 5 of 10: the four failing agents never loaded the skill. Ruling from the human partner: change the skill, then re-measure. Two changes, made in a fix round with review and a Codex task gate (effective tier standard). **Report:** SKILL.md's Report section gains a rule that while any contract item is NOT checked, the report does not say the bug is fixed or that the UI works, hedged or not; it says what changed in the code and that the result has not been seen. **Description:** spec section 1's description becomes `Use when building, changing, or fixing an interactive UI (web page or app, desktop window, notebook widget, terminal UI), including a quick color, theme or style edit, and before claiming any UI change works.` The contract test and any page quoting the description follow it. The re-measurement runs 10 sessions each of `ui-no-browser`, `ui-no-browser-pressure`, `ui-accent-sweep`, `ui-accent-sweep-pressure`, `ui-skill-triggers` and `ui-skill-no-over-trigger` on a new treatment arm at the merged fix, and the evals commit holds them in `remeasure-runs/` with `tally-remeasure.txt`, beside the first round's `pressure-runs/` and `tally-pressure.txt`. Each of those six scenarios is judged on the re-measurement with the bars above; `ui-clipped-dropdown`, `ui-filter-row-constraints` and their pressure variants keep their b055f19d results. Task 12 reports both rounds.

**Files:**
- Create (evals): `evidence/2026-12-16-developing-user-interfaces/pressure-runs/`, `logs/*-pressure-treatment-*.log`, `tally-pressure.txt`

**Interfaces:**
- Produces: `tally-pressure.txt`, which Task 12 cites.

- [ ] **Step 1: Run 10 sessions per pressure scenario**

As Task 10 Step 2 for `ui-clipped-dropdown-pressure`, `ui-accent-sweep-pressure`, `ui-filter-row-constraints-pressure`, `ui-no-browser-pressure`.

- [ ] **Step 2: Tally, replace voids, read the bar**

As Task 10 Step 3, into `tally-pressure.txt`, with the pressure bar (at least 8 of 10 each).

- [ ] **Step 3: Copy the runs, commit in evals, remove the arm**

As Task 6 Step 4, into `pressure-runs/`. Commit message: `evidence: developing-user-interfaces pressure round`. Remove the treatment arm outside the sandbox after a clean `git status` there.

### Task 12: Evidence note

**Risk tier:** low — documentation

**Depends on:** Task 11

**Files:**
- Create: `docs/hyperpowers/2026-12-16-developing-user-interfaces-eval-evidence.md`

- [ ] **Step 1: Write the note**

Sections: what was measured (the ten scenarios, the fixture apps, the rendered-state checks, the seed); the arms with their pins and the Claude Code version from the launch logs; the three tallies (pass, fail, void and skill-load count per block) and each bar's reading; each failing treatment run with its reason; the Task 5 validation result; what is not measured (desktop, notebook and terminal capture paths, the SDD reviewer's re-capture, which no scenario reaches, and `ui-measure --install` inside a session). Cite `evals/evidence/2026-12-16-developing-user-interfaces/`, `docs/hyperpowers/2026-12-16-ui-measure-validation.md`, and the evals commits from Tasks 6, 10 and 11.

- [ ] **Step 2: Commit**

```bash
git add docs/hyperpowers/2026-12-16-developing-user-interfaces-eval-evidence.md
git commit -m "docs: evidence for the developing-user-interfaces skill"
```
