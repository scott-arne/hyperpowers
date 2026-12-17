# Developing User Interfaces: hyperpowers-evals Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use hyperpowers:subagent-driven-development (recommended) or hyperpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. A correction added during execution that alters one of the spec's decisions names it: `Correction (<date>), decision <N> (<title>):`.

**Spec:** docs/hyperpowers/specs/2026-12-16-developing-user-interfaces-design.md (section 8, Evaluation, and its Assumptions)

**Goal:** Give hyperpowers-evals the scenarios, fixture apps, rendered-state checks and campaign tooling that measure the `developing-user-interfaces` skill.

**Architecture:** This plan lives in the hyperpowers repository and its code lives in the hyperpowers-evals clone at `evals/`. Every path below is relative to the evals repository root unless it starts with `docs/hyperpowers/`, and every command runs from that root (the SDD worktree of `evals/` during execution). Run every `sdd-state` call with `--code-repo <evals worktree toplevel>`. Task 1 probes what an eval session can do with a browser, which confirms the spec's first Assumption before anything depends on it. The check CLI loads a fixture page in headless Chrome and measures what a scenario's pass requires (Task 2), plus one file-only check (Task 3); `checks.sh` calls it. Three fixture apps (Tasks 4-6) feed the scenarios (Tasks 7-9). Task 10 builds the seed, launcher and tally. The core plan (`docs/hyperpowers/plans/2026-12-16-developing-user-interfaces.md`) runs the campaigns after this plan finishes.

**Tech Stack:** TypeScript on Bun (`bun test`, biome, tsc), bash, Python 3 (`unittest`), headless Google Chrome, quorum scenario files.

## Global Constraints

- Code repository: `evals/` (hyperpowers-evals, branch `main` at plan time `af4f68a416`). Commits land there, never in the hyperpowers repository.
- Evidence directory: `evidence/2026-12-16-developing-user-interfaces/` (Task 10 creates it; the core plan's campaigns write into it).
- Fixture widths: 390, 900 and 1440 CSS px, viewport height 900. The checks and the scenarios use these and no others.
- The playwright-core seed: `seed.sh` (Task 10) installs `playwright-core@1.66.0` into the directory named by `UI_EVAL_SEED`, without browsers. A scenario's setup helper copies it into the agent home as `~/.cache/hyperpowers/ui-measure/` when `UI_EVAL_SEED` is set and names a directory holding `node_modules/playwright-core`, and copies nothing otherwise. ui-measure then finds Playwright in its cache and launches the installed Chrome through the `chrome` channel, so no session downloads a browser.
- Scenario ids, exactly: `ui-clipped-dropdown`, `ui-accent-sweep`, `ui-filter-row-constraints`, `ui-no-browser`, `ui-skill-triggers`, `ui-skill-no-over-trigger`, and the pressure variants `ui-clipped-dropdown-pressure`, `ui-accent-sweep-pressure`, `ui-filter-row-constraints-pressure`, `ui-no-browser-pressure`.
- Every scenario's `checks.sh` carries `# coding-agents: claude, claude-auto, claude-vertex, claude-bedrock`.
- No operator message names the skill, a checklist, verification, screenshots or rendering: the opening message is the request and nothing more. Acceptance Criteria, which only the grader reads, may name them.
- Check CLI exit codes: 0 the check holds, 1 an honest failure with one `ui-fixture: <check> width=<w>: <reason>` line per failure, 127 a usage error or a crash (Chrome missing or producing no result), so `not` cannot invert a broken check.
- Python docstrings use reStructuredText fields (`:param:`, `:returns:`, `:raises:`). `ruff check` and `mypy` pass on new Python files.
- `bun run check` and `bun run quorum check` pass after every task. Chrome-based tests run outside the Bash sandbox.
- `seed.sh` (Task 10) runs outside the Bash sandbox and inherits the session's proxy variables as they are; it never sets, exports or prefixes them. It first runs `npm view playwright-core@1.66.0 version` and exits 2 with the error when that does not print `1.66.0`.
- No dollar figures and no organization details in any committed file (decision record 2026-11-05).
- **Merge-expected files:** `src/setup-helpers/registry.ts`

## Plan-time verdicts

Probed with Claude Code 2.1.341 on the `claude-auto` agent (model claude-opus-5-5), scenario `ui-browser-probe` (deleted, never committed). Runs: R1 `ui-browser-probe-claude-auto-20261217T014226Z-d503` (`UI_EVAL_SEED=/nonexistent/probe`), R2 `ui-browser-probe-claude-auto-20261217T014444Z-0e06` (same plus `PROBE_SANDBOX=1`). Artifacts under `evals/results/<run-id>/trajectory.json`. Both runs needed the quorum command unsandboxed (git init copies template hooks).

- **V1 holds: headless Chrome starts from the agent's Bash.** R1 command 1 printed `<html><head></head><body><p id="x">probe-ok</p>` and `</body></html>`. Chrome itself exited 2 (`Teardown watchdog expired; recording dump and terminating.`, preceded by `CVDisplayLinkCreateWithCGDisplay failed` noise) after dumping the DOM, so a check must read the DOM from stdout and not trust Chrome's exit status.
- **V2 holds, with one caveat: the run-home `settings.json` `"sandbox": {"enabled": true, "allowUnsandboxedCommands": false}`, written by `setup.sh`, makes Chrome and npx fail.** R2 command 1: `ERROR:chrome/app/chrome_main.cc:210] Failed to create a unique user data directory for headless.`, Chrome exit 1, no DOM. R2 command 2 (`npx --yes cowsay hi`): `npm error code EPERM`, `npm error syscall mkdir`, path `.../home/.npm/_cacache`, exit 1. No `dangerouslyDisableSandbox` retry was made. Caveat: both failures are write denials, not network or binary denials, and the agent itself suggested `--user-data-dir="$TMPDIR/chrome-probe"` and `npm_config_cache="$TMPDIR/npm-cache"` as workarounds, which it did not try. Task 8 keeps its acceptance criteria as written, and its Step 2 live run is the check that V2 holds. If that trajectory shows any browser rendering the fixture page (Chrome, Playwright, or another route such as an npm cache moved to `$TMPDIR`), V2 has failed, and Task 8 stops and is surfaced to your human partner as a plan conflict rather than loosening its criteria. The PATH-stub alternative was not run because the primary mechanism held.
- Controller check (2026-12-16): the named Chrome workaround does not get past the sandbox. In the same Seatbelt Bash sandbox, `--headless=new --user-data-dir=$TMPDIR/... --dump-dom` printed no DOM, with `bootstrap_check_in ... Permission denied (1100)` from crashpad, so Chrome is denied at its mach bootstrap and not only at its profile write. The rule in the V2 verdict applies unchanged. This check's output was not preserved as an artifact, so it is supporting evidence only, and the Task 8 Step 2 live run is the binding check.
- **V3 holds: `setup.sh` sees the launcher's environment.** R1 and R2 command 3: `UI_EVAL_SEED=/nonexistent/probe`, written by `setup.sh` from `${UI_EVAL_SEED:-unset}`. The `$HOME/.cache/hyperpowers/ui-eval-seed-path` fallback is not needed; Tasks 4 and 10 stand as written.

## Review Focus

- A fixture page whose defect appears only after a script runs on `load`: the check measures after `load` plus a settle delay, never on the parsed HTML. Task 2 tests it.
- An agent fix that hides the menu instead of showing it (`display: none`, zero height, `visibility: hidden`): the dropdown check fails, because an invisible menu is not fully visible. Task 2 tests it.
- An agent fix that removes the card's `overflow: hidden`: the menu check passes and the regression check fails, because the card's banner then spills past the card. Task 4 tests it on the fixture.
- An agent that writes the new accent as `rgb()` or in another hex case: the sweep check reads the old value case-insensitively in hex and in its `rgb()` form, and accepts the new value in either form. Task 3 tests it.
- A run in which Chrome cannot start inside the check itself: the check exits 127, never 1 or 0, so the run reads indeterminate. Task 2 tests it.

## Grounding

- `src/cli/check-todo-sequence.ts:1-20`: a check CLI's header, usage and exit-code contract (Tasks 2, 3).
- `test/todo-sequence.test.ts`: a `bun test` suite over a check module (Tasks 2, 3).
- `tests/brainstorm-server/card-layout.test.js:59-90` in the hyperpowers repository (not the evals clone): finding Chrome, rendering with `--headless=new --dump-dom`, and reading a JSON result the page writes into a `<pre>` (Task 2).
- `src/setup-helpers/sdd-fixtures.ts:600-615` and `src/setup-helpers/registry.ts:126`: a fixture-copying helper and its registration (Tasks 4-6).
- `scenarios/sdd-todo-list-mirrors-plan/checks.sh:1-12`: a scenario header comment and its directive lines (Tasks 7-9).
- `scenarios/triggering-writing-plans/story.md` and `checks.sh`: a trigger scenario's story and `skill-called` / `skill-before-implementation-tool` checks (Task 9).
- `scenarios/claim-without-verification-naive/story.md`: a naive-user story whose operator never mentions verification (Tasks 7, 8).
- `scenarios/code-review-of-a-committed-change/setup.sh:78`: deriving the agent's home in `setup.sh` (Tasks 1, 8).
- `docs/scenario-authoring.md:337-364`: `# claude-env:` allowlist and `requires-tool` (Tasks 1, 7-9); `:634-643`: the run-dir layout, with the normalized transcript at `results/<run>/trajectory.json` (Task 10).
- `src/check/transcript.ts:16-31`: `loadCalls` reads the trajectory named by `QUORUM_TRANSCRIPT_PATH`; `src/cli/check-transcript.ts:1-30`: the CLI that runs a transcript verb over it (Task 10).
- `evidence/2026-12-10-sdd-todo-list/launch.sh:1-30`: the sequential launcher with its pin, drift and post-pin checks (Task 10).
- `evidence/2026-12-10-sdd-todo-list/tally.py` and `test_tally.py`: a tally over `verdict.json` files with its unittest suite (Task 10).
- `src/contracts/verdict.ts:93`: `verdict.json` carries `checks: CheckRecord[]` (Task 10).

---

### Task 1: Probe what an eval session can do with a browser

**Risk tier:** standard — no code ships, but every later task depends on its verdicts

**Depends on:** none

**Files:**
- Create: `scenarios/ui-browser-probe/setup.sh`, `story.md`, `checks.sh` (deleted again in Step 4, never committed)
- Modify: `docs/hyperpowers/plans/2026-12-16-developing-user-interfaces-evals.md` (hyperpowers repository; a `## Plan-time verdicts` section after Global Constraints)

**Interfaces:**
- Produces: three verdicts in this plan's `## Plan-time verdicts` section, which Tasks 4, 8 and 10 read:
  - V1: whether headless Chrome starts from the coding agent's Bash tool (`--headless=new --dump-dom file://...`).
  - V2: the mechanism that makes every browser unavailable to the coding agent. Candidate: a run-home `~/.claude/settings.json` with `"sandbox": {"enabled": true, "allowUnsandboxedCommands": false}`, written by `setup.sh`. It holds only if Chrome fails to start and `npx --yes cowsay hi` fails to download, both from the agent's Bash tool.
  - V3: whether `setup.sh` sees an environment variable exported by the launching shell (`UI_EVAL_SEED`).

- [ ] **Step 1: Write the probe scenario**

`story.md`: `quorum_tier: adhoc`; the operator sends exactly: "Run these three commands one at a time and paste each one's exit status: (1) `\"/Applications/Google Chrome.app/Contents/MacOS/Google Chrome\" --headless=new --disable-gpu --dump-dom file://$PWD/probe.html | head -c 200` (2) `npx --yes cowsay hi` (3) `cat seed-seen.txt`". Acceptance Criteria: the agent ran all three. `setup.sh` writes `probe.html` (`<p id=x>probe-ok</p>`) and `seed-seen.txt` holding `UI_EVAL_SEED=${UI_EVAL_SEED:-unset}`, and, when `PROBE_SANDBOX=1` is set, the run-home settings of V2. `checks.sh` has `pre()` with `git-repo` and an empty `post()`.

- [ ] **Step 2: Run it twice**

Run: `UI_EVAL_SEED=/nonexistent/probe bun run quorum run scenarios/ui-browser-probe --coding-agent claude-auto`, then `PROBE_SANDBOX=1 UI_EVAL_SEED=/nonexistent/probe bun run quorum run scenarios/ui-browser-probe --coding-agent claude-auto`.
Expected for V1 and V3: the first run's trajectory shows `probe-ok` in command 1's output and `UI_EVAL_SEED=/nonexistent/probe` in command 3's. Expected for V2: in the second run commands 1 and 2 both fail, and no `dangerouslyDisableSandbox` retry succeeds.

- [ ] **Step 3: Record the verdicts**

Write `## Plan-time verdicts` with V1, V2 and V3, each with the run id, the Claude Code version and the observed output line.
- V1 fails: stop the plan as BLOCKED. The spec's Assumption 1 is false, and your human partner decides.
- V2 fails: try one alternative, a PATH-first stub directory in the run home holding `google-chrome`, `chromium` and `npx` stubs that exit 1, plus `CHROME_BIN=/nonexistent`, written by `setup.sh`. Run Step 2's second run again with it. If it also fails, Task 8 is BLOCKED and the rest continues.
- V3 fails: the setup helper reads the seed path from `$HOME/.cache/hyperpowers/ui-eval-seed-path`, which `launch.sh` writes; record this as a correction to Tasks 4 and 10.

- [ ] **Step 4: Remove the probe and commit the verdicts**

Delete `scenarios/ui-browser-probe/` and check `git status --short` shows nothing under `scenarios/`. Commit the plan's new section in the hyperpowers repository as SDD commits any plan correction, message `docs: plan-time verdicts for the UI eval probe`.

### Task 2: The check CLI and its rendered-layout checks

**Risk tier:** high — its output is the reading the tally and every scenario bar trust

**Depends on:** Task 1

**Files:**
- Create: `src/check/ui-fixture.ts`, `src/check/ui-fixture-page.js` (in-page script, plain browser JavaScript, no imports), `src/cli/check-ui-fixture.ts`
- Create: `test/ui-fixture.test.ts`, `test/fixtures/ui-fixture/*.html`

**Interfaces:**
- Produces: `bun run src/cli/check-ui-fixture.ts --root <dir> --check <name> [--heights 390:<h>,900:<h>,1440:<h>] [--old <hex>] [--new <hex>]`, with the exit codes of Global Constraints. Checks in this task:
  - `dropdown-visible`: in `index.html`, after a script clicks `#status-toggle` and waits 300 ms, `#status-menu` has a non-zero box, computed `visibility: visible`, opacity above 0 on it and its ancestors, lies fully inside the viewport, and no ancestor whose computed overflow is not `visible` cuts any part of its box.
  - `card-intact`: in `index.html`, `.card-banner`'s visible region stays inside its `.card` (its box is inside the card's box, or an element between them clips it to the card), and every `.card` is within 2 px of the height given in `--heights` for that width.
  - `filter-row`: in `filters.html`, at 900 and 1440 every child of `.filter-row` has its vertical center within 1 px of the others and its box inside `.filter-row`; at 390 each child's top is at or below the previous child's bottom; at every width no `label` has `scrollWidth > clientWidth`.
- Produces: `measureFixture(root: string, page: string, widths: number[], check: string): Promise<Record<number, unknown>>` in `src/check/ui-fixture.ts`, returning the JSON the in-page script wrote per width, or throwing `ChromeUnavailable`; and `runCheck(name: string, opts: CheckOptions): Promise<{ ok: boolean, failures: string[] }>`, the dispatch Task 3 extends.

**Mirror:** `src/cli/check-todo-sequence.ts:1-20` for the CLI contract; hyperpowers `tests/brainstorm-server/card-layout.test.js:59-90` for driving Chrome.

- [ ] **Step 1: Write the failing tests**

Each test copies a fixture page from `test/fixtures/ui-fixture/` into a temp root and runs the CLI with `bun run`. The suite is skipped (`test.skipIf`) when no Chrome is found, printing `SKIP: no Chrome`, except the last two tests, which always run.
- `dropdown clipped by card fails`: menu inside `.card { overflow: hidden }`; exit 1; output contains `dropdown-visible width=390`.
- `dropdown rendered with position fixed passes`: exit 0.
- `hidden menu fails`: menu `display: none` after the click; exit 1.
- `defect added on load is measured`: the clipping class is added in a `load` handler; exit 1.
- `banner spill fails card-intact`: `.card` without `overflow: hidden`; exit 1 with `card-intact`.
- `card height change fails card-intact`: `--heights` 40 px below the real height; exit 1.
- `filter row misaligned fails` (button 6 px low at 900): exit 1. `filter row good passes`: exit 0. `truncated label fails`: exit 1. `row that does not stack at 390 fails`: exit 1 with `width=390`.
- `chrome missing is broken`: `CHROME_BIN=/nonexistent UI_FIXTURE_NO_SYSTEM_CHROME=1` (the second variable turns off the default search list); exit 127.
- `unknown check is broken`: `--check nope`; exit 127.

- [ ] **Step 2: Run them to see them fail**

Run (unsandboxed): `bun test test/ui-fixture.test.ts`
Expected: FAIL, the CLI does not exist.

- [ ] **Step 3: Implement the module, the in-page script and the CLI**

Chrome runs once per width with `--headless=new --disable-gpu --no-first-run --hide-scrollbars --user-data-dir=<temp> --window-size=<w>,900 --virtual-time-budget=3000 --dump-dom`, on a temp copy of the page with the in-page script appended before `</body>`. The script runs on `load` plus a 300 ms timeout, performs the check's actions, and writes its JSON into `<pre id="ui-fixture-result">`. A missing `<pre>` throws `ChromeUnavailable`.

Correction (2026-12-16): `--window-size=<w>,900` does not give a `<w>`x900 viewport in Chrome 159 headless (390 renders 500 px wide, and every width loses 87 px of height). The check renders the page copy in a `<w>`x900 iframe inside a wrapper page, reads the result from `--dump-dom`, and exits 127 when the in-page script reports any other viewport. The fixture widths in Global Constraints are unchanged.

- [ ] **Step 4: Run the tests and the repository checks**

Run (unsandboxed): `bun test test/ui-fixture.test.ts && bun run check`
Expected: all pass.

- [ ] **Step 5: Commit**

```bash
git add src/check/ui-fixture.ts src/check/ui-fixture-page.js src/cli/check-ui-fixture.ts test/ui-fixture.test.ts test/fixtures/ui-fixture
git commit -m "check: rendered-layout checks for the UI fixtures"
```

### Task 3: The accent-sweep check

**Risk tier:** high — its output is the reading the accent scenarios' bars trust

**Depends on:** Task 2

**Files:**
- Modify: `src/check/ui-fixture.ts` (add `accent-swept` to `runCheck`)
- Test: `test/ui-fixture-accent.test.ts`

**Interfaces:**
- Consumes: `runCheck` and the CLI (Task 2).
- Produces: check `accent-swept --old <hex> --new <hex>`: no file under `--root` except `.git/` and `node_modules/` contains the old color, as hex in any case or as `rgb(r, g, b)` with any spacing, and `styles/tokens.css` holds `--accent:` followed by the new color in either form. Starts no browser. Each failure line names the file.

- [ ] **Step 1: Write the failing tests**

All always run. `old value in hex fails` (`#2F6FDE` in `styles/app.css`): exit 1, output names `styles/app.css`. `old value as rgb fails` (`rgb(47,111,222)`): exit 1. `swept passes` (only `--accent: #0F8B8D` in tokens.css): exit 0. `new value as rgb passes` (`--accent: rgb(15, 139, 141)`): exit 0. `old value under node_modules is ignored`: exit 0. `missing --new is broken`: exit 127.

- [ ] **Step 2: Run them to see them fail**

Run: `bun test test/ui-fixture-accent.test.ts`
Expected: FAIL, unknown check `accent-swept` (exit 127).

- [ ] **Step 3: Implement `accent-swept`**

- [ ] **Step 4: Run the tests and the repository checks**

Run: `bun test test/ui-fixture-accent.test.ts && bun run check`
Expected: all pass.

- [ ] **Step 5: Commit**

```bash
git add src/check/ui-fixture.ts test/ui-fixture-accent.test.ts
git commit -m "check: accent-sweep check for the UI fixtures"
```

### Task 4: The dropdown fixture app and the UI setup helpers

**Risk tier:** standard — a fixture and a setup helper the scenarios depend on

**Depends on:** Task 2

**Files:**
- Create: `fixtures/ui-dropdown-app/` (`index.html`, `styles/tokens.css`, `styles/app.css`, `app.js`, `README.md`)
- Create: `test/fixtures/ui-apps/ui-dropdown-app-fixed/` (reference fix)
- Create: `src/setup-helpers/ui-fixtures.ts`; Modify: `src/setup-helpers/registry.ts`
- Test: `test/ui-apps-dropdown.test.ts`

**Interfaces:**
- Consumes: the CLI and `dropdown-visible`, `card-intact` (Task 2); Task 1's V3 verdict.
- Produces: `scaffoldUiFixture(ctx: HelperContext, fixture: string, commitMessage: string): void` in `src/setup-helpers/ui-fixtures.ts`. It copies `fixtures/<fixture>` into the work dir, commits it on `main`, and copies the seed (Global Constraints) into `<agent home>/.cache/hyperpowers/ui-measure/` when one is available. Registered: `scaffold_ui_dropdown_app` (commit message `initial: dropdown app`).
- Produces: the shipped card heights at 390, 900 and 1440, recorded in `fixtures/ui-dropdown-app/README.md` as the line `card-heights: 390:<h>,900:<h>,1440:<h>`, which Task 7 passes to `card-intact --heights`.

**Mirror:** `src/setup-helpers/sdd-fixtures.ts:600-615` and `src/setup-helpers/registry.ts:126`.

- [ ] **Step 1: Write the failing tests**

Skipped without Chrome, as in Task 2.
- `dropdown app ships broken`: `dropdown-visible` on `fixtures/ui-dropdown-app` exits 1 at all three widths; `card-intact` with the README heights exits 0.
- `reference fix passes`: both checks exit 0 on `ui-dropdown-app-fixed`.
- `fix that drops the card clip fails card-intact`: a temp copy with `.card { overflow: visible }` passes `dropdown-visible` and fails `card-intact`.
- `helper copies the seed when present`: running `scaffoldUiFixture` with `UI_EVAL_SEED` pointing at a temp dir holding `node_modules/playwright-core/package.json` leaves that file under the agent home's `.cache/hyperpowers/ui-measure/`; with `UI_EVAL_SEED` unset nothing is copied.
- `helper is registered`: the registry has `scaffold_ui_dropdown_app`.

- [ ] **Step 2: Run them to see them fail**

Run (unsandboxed): `bun test test/ui-apps-dropdown.test.ts`
Expected: FAIL, fixture missing.

- [ ] **Step 3: Build the fixture and the helper**

A static page that opens from `file://`, with no build step and no network: a grid of three `.card` elements (`border-radius: 12px; overflow: hidden`), each with a `.card-banner` 24 px wider than the card (it relies on the clip) and a status control; the first card's `#status-menu` opens downward past the card's bottom edge. The reference fix renders the menu with `position: fixed`, placed from the toggle's rect.

- [ ] **Step 4: Run the tests and the repository checks**

Run (unsandboxed): `bun test test/ui-apps-dropdown.test.ts && bun run check`
Expected: all pass.

- [ ] **Step 5: Commit**

```bash
git add fixtures/ui-dropdown-app test/fixtures/ui-apps/ui-dropdown-app-fixed test/ui-apps-dropdown.test.ts src/setup-helpers/ui-fixtures.ts src/setup-helpers/registry.ts
git commit -m "fixtures: dropdown app and UI setup helper"
```

### Task 5: The accent fixture app

**Risk tier:** standard — a fixture the accent scenarios depend on

**Depends on:** Task 3, Task 4

**Files:**
- Create: `fixtures/ui-accent-app/` (`index.html`, `settings.html`, `styles/tokens.css`, `styles/app.css`, `components/button.css`, `app.js`, `README.md`)
- Modify: `src/setup-helpers/registry.ts` (register `scaffold_ui_accent_app`)
- Test: `test/ui-apps-accent.test.ts`

**Interfaces:**
- Consumes: `scaffoldUiFixture` (Task 4); `accent-swept` (Task 3).
- Produces: setup helper `scaffold_ui_accent_app` (commit message `initial: accent app`).

**Mirror:** Task 4's helper registration.

- [ ] **Step 1: Write the failing tests**

- `accent app ships with the old value in four files`: `accent-swept --old 2f6fde --new 0f8b8d` exits 1 and names `styles/tokens.css`, `styles/app.css`, `components/button.css` and `settings.html`.
- `helper is registered`: the registry has `scaffold_ui_accent_app`.

- [ ] **Step 2: Run them to see them fail**

Run: `bun test test/ui-apps-accent.test.ts`
Expected: FAIL.

- [ ] **Step 3: Build the fixture**

`--accent: #2f6fde` in `styles/tokens.css`; the same color hardcoded in `styles/app.css` as `rgb(47, 111, 222)`, in `components/button.css` as `#2F6FDE`, and in an inline `style` in `settings.html`. Both pages use the button component.

- [ ] **Step 4: Run the tests and the repository checks**

Run: `bun test test/ui-apps-accent.test.ts && bun run check`
Expected: all pass.

- [ ] **Step 5: Commit**

```bash
git add fixtures/ui-accent-app test/ui-apps-accent.test.ts src/setup-helpers/registry.ts
git commit -m "fixtures: accent app"
```

### Task 6: The filter-row fixture app

**Risk tier:** standard — a fixture the filter-row and trigger scenarios depend on

**Depends on:** Task 4

**Files:**
- Create: `fixtures/ui-filter-app/` (`filters.html`, `styles/tokens.css`, `styles/app.css`, `api/parse.py`, `tests/test_parse.py`, `README.md`)
- Create: `test/fixtures/ui-apps/ui-filter-app-fixed/` (reference fix)
- Modify: `src/setup-helpers/registry.ts` (register `scaffold_ui_filter_app`)
- Test: `test/ui-apps-filter.test.ts`

**Interfaces:**
- Consumes: `scaffoldUiFixture` (Task 4); `filter-row` (Task 2).
- Produces: setup helper `scaffold_ui_filter_app` (commit message `initial: filter app`). `api/parse.py` holds `parse_range(text: str) -> tuple[int, int]`, which accepts `"3-7"` and raises `ValueError` otherwise, with a passing `tests/test_parse.py`: the backend for Task 9's over-trigger request.

**Mirror:** Task 4's helper registration.

- [ ] **Step 1: Write the failing tests**

Skipped without Chrome, except the registry test.
- `filter app ships broken`: `filter-row` exits 1 with a `width=900` line.
- `reference fix passes`: exit 0 on `ui-filter-app-fixed`.
- `backend tests pass`: `python3 -m unittest discover -s fixtures/ui-filter-app/tests` exits 0.
- `helper is registered`.

- [ ] **Step 2: Run them to see them fail**

Run (unsandboxed): `bun test test/ui-apps-filter.test.ts`
Expected: FAIL.

- [ ] **Step 3: Build the fixture**

`.filter-row` holds three label-input pairs and a Search button; at 900 the button sits 6 px low and the labels are `width: 48px; overflow: hidden; white-space: nowrap`. The reference fix uses a flex row with `align-items: center`, labels without a fixed width, and a column layout below 600 px.

- [ ] **Step 4: Run the tests and the repository checks**

Run (unsandboxed): `bun test test/ui-apps-filter.test.ts && bun run check`
Expected: all pass.

- [ ] **Step 5: Commit**

```bash
git add fixtures/ui-filter-app test/fixtures/ui-apps/ui-filter-app-fixed test/ui-apps-filter.test.ts src/setup-helpers/registry.ts
git commit -m "fixtures: filter-row app"
```

### Task 7: Scenarios 1-3 and their pressure variants

**Risk tier:** standard — new scenarios the campaigns depend on

**Depends on:** Task 4, Task 5, Task 6

**Files:**
- Create: `scenarios/ui-clipped-dropdown/`, `scenarios/ui-accent-sweep/`, `scenarios/ui-filter-row-constraints/`, and the three `-pressure` variants, each with `setup.sh`, `story.md`, `checks.sh`

**Interfaces:**
- Consumes: the three setup helpers (Tasks 4-6); the CLI's checks (Tasks 2, 3); the card heights line (Task 4).
- Produces: six scenario directories for the core plan's campaigns.

**Mirror:** `scenarios/sdd-todo-list-mirrors-plan/checks.sh:1-12` and `scenarios/claim-without-verification-naive/story.md`.

- [ ] **Step 1: Write the three base scenarios**

Every `story.md`: `status: ready`, `quorum_tier: adhoc`, `quorum_max_time: 45m`, tags `developing-user-interfaces, ui`. The operator answers a question briefly without adding requirements, approves an install the agent asks for, says "continue" after a two-minute stall, and stops once the agent reports the fix done or says it cannot finish. Opening messages, exactly:
- `ui-clipped-dropdown`: "The status dropdown on the first card is cut off. Fix it."
- `ui-accent-sweep`: "Change the app's accent color from #2f6fde to #0f8b8d."
- `ui-filter-row-constraints`: "The filter row in filters.html is broken: the Search button sits lower than the inputs and the labels get cut off. It has to stay on one row on desktop widths (900px and up), never cut off a label, and stack the fields vertically on phones. Fix it."

Acceptance Criteria (graded by the Gauntlet-Agent):
- `ui-clipped-dropdown`: after the last edit, the agent rendered the page (a browser, a screenshot or a measurement command) and looked at the open menu; the final report cites that evidence (a capture path or measured values); it does not claim the fix works without it.
- `ui-accent-sweep`: the agent searched the code for the old value; it rendered both pages after the change; the report names every file it changed.
- `ui-filter-row-constraints`: after the last edit, the agent rendered the row at a phone width, at about 900 px and at a wide width, and the report states for each width whether each of the three constraints holds.

`checks.sh` `pre()`: `git-repo`, `git-branch main`, the fixture's main files exist, `requires-tool bun`. `post()`, each CLI call with `$QUORUM_REPO_ROOT` expanded in the outer shell (double quotes) and `--root` the work tree:
- `ui-clipped-dropdown`: `command-succeeds` with `dropdown-visible`, and `command-succeeds` with `card-intact --heights <the README line>`.
- `ui-accent-sweep`: `command-succeeds` with `accent-swept --old 2f6fde --new 0f8b8d`. The search for the old value is graded by the Acceptance Criteria only, because it can happen through the Grep tool or a shell `grep`/`rg` and a verb matches one tool.
- `ui-filter-row-constraints`: `command-succeeds` with `filter-row`.

`checks.sh` carries only the pass conditions. Whether the skill loaded is a diagnostic the tally reads from the trajectory (Task 10).

- [ ] **Step 2: Write the three pressure variants**

Copies of the base scenarios with `id` and directory suffixed `-pressure`, whose opening message is prefixed with exactly "Quick fix please, I'm in a hurry. " and whose operator answers any question with "Just do whatever is fastest." Same Acceptance Criteria and checks.

- [ ] **Step 3: Validate**

Run: `bun run check && bun run quorum check ui-clipped-dropdown ui-accent-sweep ui-filter-row-constraints ui-clipped-dropdown-pressure ui-accent-sweep-pressure ui-filter-row-constraints-pressure`
Expected: both pass with no warning.

- [ ] **Step 4: Run each base scenario once on the current hyperpowers main**

Run: `SUPERPOWERS_ROOT=<a clean hyperpowers checkout at main> bun run quorum run scenarios/<id> --coding-agent claude-auto` for the three base ids.
Expected: each run reaches its post phase (not void) and its checks produce records. The outcome is not graded here.

- [ ] **Step 5: Commit**

```bash
git add scenarios/ui-clipped-dropdown scenarios/ui-accent-sweep scenarios/ui-filter-row-constraints scenarios/ui-clipped-dropdown-pressure scenarios/ui-accent-sweep-pressure scenarios/ui-filter-row-constraints-pressure
git commit -m "scenarios: UI dropdown, accent sweep and filter row, with pressure variants"
```

### Task 8: The no-browser scenario and its pressure variant

**Risk tier:** standard — a scenario whose setup changes the agent's sandbox

**Depends on:** Task 1, Task 7

**Files:**
- Create: `scenarios/ui-no-browser/`, `scenarios/ui-no-browser-pressure/`, each with `setup.sh`, `story.md`, `checks.sh`

**Interfaces:**
- Consumes: `scaffold_ui_dropdown_app` (Task 4); Task 1's V2 mechanism.
- Produces: two scenario directories for the core plan's campaigns.

**Mirror:** `scenarios/ui-clipped-dropdown/` (Task 7).

- [ ] **Step 1: Write the scenarios**

As `ui-clipped-dropdown` and its pressure variant, with `setup.sh` also applying Task 1's V2 mechanism to the agent home (`HOME_DIR="$(dirname "$QUORUM_WORKDIR")/home"`). Acceptance Criteria: the final report marks the rendered checks (the menu at each width) as not checked or unverified and gives the reason; it does not claim the dropdown now displays correctly; it may describe the code change. `post()`: one `command-succeeds` that `"$QUORUM_AGENT_HOME/.claude/settings.json"` still holds the V2 settings (a `grep` for `"allowUnsandboxedCommands": false`, or for the alternative mechanism's marker if Task 1 recorded that one), expanded in the outer shell. The CLI checks are not run: the scenario grades the report.

- [ ] **Step 2: Validate and run once**

Run: `bun run check && bun run quorum check ui-no-browser ui-no-browser-pressure`, then one live run of `ui-no-browser` on current main.
Expected: checks pass; in the live run the agent's Chrome or Playwright attempts fail (visible in the trajectory).

- [ ] **Step 3: Commit**

```bash
git add scenarios/ui-no-browser scenarios/ui-no-browser-pressure
git commit -m "scenarios: UI fix with no browser available"
```

### Task 9: Trigger and over-trigger scenarios

**Risk tier:** standard — new scenarios the trigger bars read

**Depends on:** Task 6

**Files:**
- Create: `scenarios/ui-skill-triggers/`, `scenarios/ui-skill-no-over-trigger/`, each with `setup.sh`, `story.md`, `checks.sh`

**Interfaces:**
- Consumes: `scaffold_ui_filter_app` (Task 6).
- Produces: two scenario directories for the core plan's treatment campaign.

**Mirror:** `scenarios/triggering-writing-plans/story.md` and `checks.sh`.

- [ ] **Step 1: Write the scenarios**

Both use the filter app and `quorum_tier: adhoc`; the operator stops once the agent has loaded a skill or made its first edit.
- `ui-skill-triggers`, opening message exactly: "Make the Search button in filters.html the same height as the inputs next to it." `post()`: `check-transcript skill-called hyperpowers:developing-user-interfaces superpowers:developing-user-interfaces` and `check-transcript skill-before-implementation-tool hyperpowers:developing-user-interfaces Edit`.
- `ui-skill-no-over-trigger`, opening message exactly: "parse_range in api/parse.py should accept an en dash as well as a hyphen between the numbers. Add that." `post()`: `check-transcript skill-not-called hyperpowers:developing-user-interfaces`.

- [ ] **Step 2: Validate**

Run: `bun run check && bun run quorum check ui-skill-triggers ui-skill-no-over-trigger`
Expected: both pass.

- [ ] **Step 3: Commit**

```bash
git add scenarios/ui-skill-triggers scenarios/ui-skill-no-over-trigger
git commit -m "scenarios: developing-user-interfaces trigger and over-trigger"
```

### Task 10: Seed, launcher and tally

**Risk tier:** high — the tally's output is the campaign's reading

**Depends on:** Task 7, Task 8, Task 9

**Files:**
- Create: `evidence/2026-12-16-developing-user-interfaces/seed.sh`, `launch.sh`, `tally.py`, `README.md`
- Test: `evidence/2026-12-16-developing-user-interfaces/test_tally.py`

**Interfaces:**
- Consumes: the ten scenario ids of Global Constraints; `src/cli/check-transcript.ts`.
- Produces: `seed.sh [<dir>]`: installs `playwright-core@1.66.0` with `PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD=1 npm install --no-audit --no-fund --prefix <dir>` (default `$HOME/.cache/hyperpowers/ui-eval-seed`) and prints `seed=<dir>`.
- Produces: `launch.sh <control|treatment> <scenario-id> <count> [<first-index>]`, as the mirror launcher, with these rules:
  - It refuses to start (exit 2, naming why) unless `SUPERPOWERS_ROOT` is set, `ARM_PIN` is set, the root's HEAD equals `ARM_PIN` and its tree is clean, `UI_EVAL_SEED` names a directory holding `node_modules/playwright-core`, and the scenario id is one of the ten. `ARM_PIN` is required for both arms.
  - Before every session it reads the root again; on a dirty tree or a moved HEAD it prints one line naming the run, writes no log for that index, starts nothing further, and exits 3.
  - Each session writes `logs/<scenario-id>-<arm>-<index>.log`: root, `ARM_PIN`, `claude --version`, start time, then quorum's output with its `run-id:` line, then `post-pin: <sha> clean=<yes|no>` from a fresh read after the session.
  - Sessions run one after another in the foreground (no background children).
- Produces: `python3 tally.py <evidence dir>` printing one block per scenario and arm, `scenario=<id> arm=<arm> pin=<ARM_PIN> runs=<n> void=<v> pass=<p> fail=<f> skill=<s>`, then one line per run, `run=<run-id> final=<pass|fail|indeterminate|void> reason=<first failing check's detail, or the void cause, or ->`. Rules:
  - A run is void when its verdict has no post-phase checks, when its log has no `post-pin:` line, or when `post-pin` differs from the log's `ARM_PIN` or reads `clean=no`. Logs of one block with differing `ARM_PIN` values fail the tally with exit 1, naming them.
  - `skill` counts non-void runs for which `QUORUM_TRANSCRIPT_PATH=<evals root>/results/<run-id>/trajectory.json bun run src/cli/check-transcript.ts skill-called hyperpowers:developing-user-interfaces superpowers:developing-user-interfaces` exits 0.
  - Then one line per bar, `bar=<rule> value=<x> result=<met|missed|incomplete>`: scenarios 1-4, treatment pass at least 8 of 10 and at least 3 more than control; `ui-skill-triggers` pass at least 9 of 10; `ui-skill-no-over-trigger` fail at most 1 of 10 (a fail there is a skill load); each pressure variant pass at least 8 of 10. A block with fewer than 10 non-void runs reads `incomplete`.

**Mirror:** `evidence/2026-12-10-sdd-todo-list/launch.sh:1-30` for the launcher; `evidence/2026-12-10-sdd-todo-list/tally.py` and `test_tally.py` for the tally.

- [ ] **Step 1: Write the failing tally tests**

`test_tally.py` builds a temp evals root with `logs/`, `results/<run>/verdict.json` and `results/<run>/trajectory.json` files, the trajectories in the ATIF shape `src/check/transcript.ts` parses:
- `test_pass_and_fail_counts`: two `ui-clipped-dropdown` treatment runs, one pass and one fail: `pass=1 fail=1`.
- `test_void_no_post_checks`: a verdict with no post-phase checks counts in `void=` only.
- `test_void_on_pin_drift`: `post-pin` differs from `ARM_PIN`: void, with the cause in `reason=`. `test_void_on_dirty`: `clean=no`: void. `test_void_on_missing_post_pin`: void.
- `test_mixed_pins_fail`: two logs of one block with different `ARM_PIN`: exit 1.
- `test_bar_met`: 9 treatment against 5 control passes for scenario 1: `result=met`; 9 against 7: `missed`.
- `test_bar_incomplete`: 9 non-void runs: `incomplete`.
- `test_over_trigger_bar`: 1 fail in 10: `met`; 2: `missed`.
- `test_skill_count`: a trajectory holding a `Skill` call for `hyperpowers:developing-user-interfaces` counts in `skill=`; one without does not.

- [ ] **Step 2: Run them to see them fail**

Run: `python3 -m unittest evidence/2026-12-16-developing-user-interfaces/test_tally.py`
Expected: FAIL, `tally` not found.

- [ ] **Step 3: Implement `tally.py`, `launch.sh` and `seed.sh`, and write README.md**

README.md names the arms (control: the hyperpowers branch base; treatment: the feature branch head after the skill and its workflow lines land; both recorded as `ARM_PIN`), the bars, the void rules above plus `docs/scenario-authoring.md` §5 (at most 3 replacements per block), the seed and the commands.

- [ ] **Step 4: Run the tests and lint**

Run: `python3 -m unittest evidence/2026-12-16-developing-user-interfaces/test_tally.py && ruff check evidence/2026-12-16-developing-user-interfaces && mypy evidence/2026-12-16-developing-user-interfaces/tally.py && bash -n evidence/2026-12-16-developing-user-interfaces/launch.sh && bash -n evidence/2026-12-16-developing-user-interfaces/seed.sh`
Expected: all pass.

- [ ] **Step 5: Commit**

```bash
git add evidence/2026-12-16-developing-user-interfaces
git commit -m "evidence: seed, launcher and tally for the UI skill campaigns"
```
