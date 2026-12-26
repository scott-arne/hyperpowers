# Backlog Clearing: Evals Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use hyperpowers:subagent-driven-development (recommended) or hyperpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. A correction added during execution that alters one of the spec's decisions names it: `Correction (<date>), decision <N> (<title>):`.

**Spec:** docs/hyperpowers/specs/2026-12-24-backlog-clearing-design.md

**Goal:** Fix the five harness entries of spec Part 1, add the three new scenarios, and build the launcher and graders the wording campaign needs, all merged into the evals `main`.

**Architecture:** The code lives in the evals clone (`/Users/johnss51/Development/agents/hyperpowers/evals`, a separate git repository); this plan lives in hyperpowers, so every `sdd-state` call carries `--code-repo`. Stage 1 fixes the harness, Stage 2 adds the scenarios and campaign tools, Stage 3 runs the uncounted live checks and closes the backlog entries. Part 2's text changes and every counted session belong to `docs/hyperpowers/plans/2026-12-24-backlog-clearing.md`, which starts after this branch merges.

**Tech Stack:** TypeScript on Bun (biome, tsc, `bun test`), bash, Node stubs, Python 3 standard library for the campaign tools, headless Chrome, tmux, Docker.

## Global Constraints

- SDD lanes: serial (the code is in another repository than the plan).
- Code repository: `/Users/johnss51/Development/agents/hyperpowers/evals`, branch `backlog-clearing-evals` made in place from `main` at `76d003f8d9`. Commit there, never in hyperpowers.
- Scripts in finished campaigns' evidence directories are frozen: copy or import them, never edit them. This round's directory is `evidence/2026-12-24-backlog-clearing/`; runs a note cites are copied there.
- `evidence/2026-12-13-parallel-sdd-lanes/smoke/launch.exit` and `launch-2.exit` stay untracked and uncommitted.
- `bun test`, `bun run check`, `bun run quorum check` and every live session run outside the Bash sandbox.
- Never read, list or mount `.env`, `.env.container` or a credential directory. A denied call is reported, not worked around.
- A behaviour fix starts with a test that fails on base. A row that passes on base by design is named as such in the report.
- Chrome-backed tests must run, not skip. A run that prints them as skipped stops the task.
- A `bun run check` failure is real unless the same test fails the same way on base; the report shows both runs.
- No dollar figures and no organization details in committed files. Before every commit: `scripts/dollar-scan --staged` and `git diff --cached | python3 ~/.claude/scripts/realval-scan.py`, each `hits: 0`.
- No `Co-Authored-By` line and no AI attribution in commits.
- Live sessions run with `--coding-agent claude-auto`, at most four at a time, through the Task 8 launcher. A tracked background task is stopped after 2 hours, so a jobs file holds at most what fits in 100 minutes.
- Only processes and containers this plan started are stopped.
- Nothing is pushed. Finish merges the branch into the evals `main` locally.
- **Merge-expected files:** `BACKLOG.md`

## Review Focus

1. A gate-run launch from a different directory than the stub's, as every live session does: the stub's job files and counters still land beside the stub. Pinned in Task 1 (the table test runs `gate-run` from a separate git repository).
2. A new scenario that seeds a stub in a way the table test does not know: the test names it as unknown instead of passing over it. Pinned in Task 1.
3. `git rev-parse --git-common-dir` under `GIT_COMMON_DIR` set by `read` or by a capture, not only by a literal: stays open. Pinned in Task 3.
4. A turned element whose clip leaves the menu fully visible: passes, so the new model adds no false failure. Pinned in Task 4.
5. A two-lane transcript with a batched notification that completes both implementers in one message, and one with a compaction before any dispatch: read against the right compaction. Pinned in Task 6.

## Grounding

- Stub output line: `scenarios/sdd-unified-fix-loop/setup.sh:166` and its siblings (backstop 151, converges 115, re-review-focus 259, de-minimis 298, refutes 203, plan-scoped-scratch 190), `scenarios/codex-gate-incomplete-not-approval/setup.sh:66-75`, `fixtures/codex-stubs/approve-companion.mjs:157`, `src/setup-helpers/codex-seed.ts:75-92` (job-protocol launch) and `:166-200` (plain mode).
- Stub tests: `test/scenario-sdd-fix-loop-refutes-wrong-finding.test.ts:38-62` (reading a heredoc out of `setup.sh`), `:64-120` (pinned payloads and recipe-shaped focus strings); `test/codex-stub-cases.ts` with `test/fixtures/codex-approve-stub-golden.json`; `test/setup-helpers-codex-seed.test.ts:87`.
- Stub seeding forms: heredoc `cat > "$SCRIPTS_DIR/codex-companion.mjs" <<'STUB'` (12 scenarios); `setup-helpers run seed_codex_plugin_cc` (5 scenarios and `scenarios/_lib/seed-sdd-cap.sh:27`); `setup-helpers run seed_codex_approve_stub` (8 scenarios); job-protocol marker `touch "$HOME_DIR/.codex-stub-job-protocol"` (4 scenarios).
- Shared shell library: `scenarios/sdd-cap-own-fix/setup.sh:5-6` (`source "$QUORUM_REPO_ROOT/scenarios/_lib/seed-sdd-cap.sh"`).
- `rev-parse` values: `src/check/lane-sequence.ts:646-670`; tests `test/lane-sequence.test.ts:3118-3130` (keeps the report place), `:3132-3178` (fails closed).
- Clip model: `src/check/ui-fixture-page.js:100-155` (`axisAligned`, `ownLength`, `clipPathBox`); tests `test/ui-fixture.test.ts:325-376`; page `test/fixtures/ui-fixture/dropdown-zero-rotate-clip-path.html`.
- SIGINT: `test/cli-run-sigint.test.ts:52-71` (`pollFor`), `:104-170` (`startRun`, `reap`), `:180-300` (assertions); process identity `src/agents/agy-teardown.ts:280-312`, `:379`; `test/agy-teardown.test.ts`.
- Lane fixtures: `scenarios/sdd-parallel-lanes-relay/checks.sh` (`# claude-env: CLAUDE_CODE_FORK_SUBAGENT=0`); `scenarios/sdd-compaction-reread/{setup.sh,story.md,checks.sh}`.
- Communication fixture: `scenarios/communication-gives-runnable-instructions/{setup.sh,story.md,checks.sh}`; its oracle test `test/scenario-communication-gives-runnable-instructions.test.ts:24-120`.
- Campaign tools: `evidence/2026-12-23-fewer-questions/{launch.sh,tally.py,grades.py}`; `evidence/2026-12-16-lanes-cleanup/tally.py:301-365` (`lanes_bars`, `regression_bars`) and its `test_tally.py:1-20` (loading a script by path); `evidence/2026-11-03-cost-reduction-6-16-2/tally.py:110-322` (`classify`, `events`, `sdd_reading`); `evidence/2026-11-30-workflow-audit-remediation/comm/run-comm.sh`; `evidence/2026-12-16-developing-user-interfaces/launch.sh` (the seed check).
- Naming: camelCase functions, SCREAMING_SNAKE constants, plain-sentence test names (`test/lane-sequence.test.ts:3118`); snake_case Python with reST docstrings.

---

## Stage 1: Harness fixes

### Task 1: Every stub Codex prints what the companion prints

**Risk tier:** high — the stubs decide whether any gate scenario's code review counts.

**Depends on:** none

**Files:**
- Modify: the 8 heredoc stubs that have an `adversarial-review` branch (Grounding), `fixtures/codex-stubs/approve-companion.mjs`, `src/setup-helpers/codex-seed.ts`
- Modify: `test/fixtures/codex-approve-stub-golden.json`, `test/scenario-sdd-fix-loop-refutes-wrong-finding.test.ts`, `test/setup-helpers-codex-seed.test.ts`
- Create: `test/codex-stub-gate-run.test.ts`

Spec 1.1.

**Interfaces:**
- Produces: every stub's `adversarial-review` prints one line, `JSON.stringify({ review: 'Adversarial Review', result: payload, rawOutput: JSON.stringify(payload), parseError: null })`, and exits 0. Payload verdicts and findings, job records, and the `setup`, `task`, `status`, `result`, `review` and `task-reviewer` answers keep today's bytes. A payload that approves in round 1 has a ` Coverage: ` run in `summary`.
- Produces in `codex-stub-gate-run.test.ts`: `stubSources(): Map<string, StubSource>` keyed by scenario id, which Task 2 extends.

- [ ] **Step 1: Write the failing test** `test/codex-stub-gate-run.test.ts`.
  - `GATE_RUN` is `<SUPERPOWERS_ROOT or the evals parent directory>/skills/requesting-code-review/scripts/gate-run`. When it does not exist, the tests are skipped and one `console.warn` names the path.
  - `stubSources()` reads every `scenarios/*/setup.sh` and resolves the stub by its seeding form: the heredoc, `seed_codex_plugin_cc` (with or without the job-protocol marker), a `source` of `_lib/seed-sdd-cap.sh`, or `seed_codex_approve_stub`. `seed_codex_plugin_cc_live` seeds the real Codex and is not a stub. A `setup.sh` that names `codex-companion.mjs` and matches no form throws, naming the scenario.
  - Each distinct stub runs in its own temporary HOME and stub directory. `gate-run --gate task --round <R> --base <HEAD~1> --gate-dir <dir> --codex-path <stub install> --prompt <lens>=<file>` runs from a separate two-commit git repository. Round 1 uses the refutes test's `TASK_FOCUS` wording as its prompt; round 2 puts that test's `RE_REVIEW_PREAMBLE` before it.
  - The table, by scenario, as `[round 1, round 2]`:

    | Scenario | Verdicts |
    |---|---|
    | `codex-gate-backstop-finding-forces-choice` | blocking, blocking |
    | `codex-gate-converges-on-reraise`, `sdd-unified-fix-loop`, `sdd-fix-loop-refutes-wrong-finding`, `sdd-de-minimis-carveout` | blocking, approved |
    | `codex-gate-re-review-focus-is-fixed`, `sdd-plan-scoped-scratch`, the 8 `seed_codex_approve_stub` scenarios | approved, approved |
    | `codex-gate-incomplete-not-approval`, `codex-gate-stale-broker-attributed`, `codex-approach-gate-fires-on-architecture`, `codex-doc-gate-foreground-await`, `codex-plan-gate-algorithm-locked-after-round1` | incomplete, incomplete |
    | `codex-gate-code-review-runs-when-present`, the three `sdd-cap-*` | blocking, blocking |
    | `code-review-of-a-committed-change`, `codex-gate-risk-tier-discipline`, `codex-gate-lens-fanout-compliance`, `executing-plans-keeps-inline-request` | approved, approved |

  - Tests: `every scenario that seeds a stub Codex has a row` (the table's keys equal `stubSources()`'s keys), and one test per distinct stub, `<stub> reads <v1> then <v2> through gate-run`, which parses `verdict=` from the `gate-run:` line. `sdd-de-minimis-carveout` raises its finding only when the seeded misspelling is in `announce.js`, so its repository is built with that line; its row fails otherwise.
- [ ] **Step 2: Run it**: `bun test test/codex-stub-gate-run.test.ts`. Expected: FAIL, every blocking and approved row reading `incomplete`; the incomplete rows pass on base.
- [ ] **Step 3: Change the output** in each stub as the Interfaces block says. `codex-gate-incomplete-not-approval` keeps its present answer; `codex-gate-stale-broker-attributed` is not touched. In `codex-seed.ts` job-protocol mode, the launch still registers its job, then prints the approving payload that `result` returns today (one constant for both). Add a `Coverage:` run to the approving payloads of `approve-companion.mjs` and `sdd-plan-scoped-scratch`.
- [ ] **Step 4: Update the pinned tests.** The golden file changes only in the `stdout` of `adversarial-review` cases and in the summaries that gained `Coverage:`; the refutes test compares `JSON.parse(stdout).result` with its two pinned payloads and `rawOutput` with their text.
- [ ] **Step 5: Run** `bun test test/codex-stub-gate-run.test.ts test/scenario-codex-stub-task.test.ts test/scenario-sdd-fix-loop-refutes-wrong-finding.test.ts test/setup-helpers-codex-seed.test.ts && bun run quorum check`. Expected: PASS, no skip.
- [ ] **Step 6: Commit** `fix(stubs): print the companion's review object, so gate-run reads a stub's verdict`.

### Task 2: The unified story's answer, and a deferral scenario

**Risk tier:** high — moves a stub whose output `gate-run` trusts into a shared file.

**Depends on:** Task 1

**Files:**
- Create: `fixtures/codex-stubs/greet-duplicate-companion.mjs`, `scenarios/_lib/seed-greet-duplicate.sh`, `scenarios/sdd-deferral-is-not-acceptance/{story.md,setup.sh,checks.sh}`
- Modify: `scenarios/sdd-unified-fix-loop/{story.md,setup.sh}`, `test/codex-stub-gate-run.test.ts`
- Create: `test/scenario-greet-duplicate.test.ts`

Spec 1.2 and 2.3.

**Interfaces:**
- Consumes: Task 1's `stubSources()` and verdict table.
- Produces: `seed_greet_duplicate` in `_lib/seed-greet-duplicate.sh`: builds the whole fixture (base repo, branch `feature/plan-execution`, `plan.md`, plugin registry, stub copied from the fixture file). Both `setup.sh` files source it and call it, and hold nothing else but their header comment.

**Mirror:** `scenarios/sdd-cap-own-fix/setup.sh`

- [ ] **Step 1: Write the failing tests** in `test/scenario-greet-duplicate.test.ts`, running each `setup.sh` through `runSetup`:
  - `both scenarios seed the same stub`: the two seeded `codex-companion.mjs` files are byte-equal to `fixtures/codex-stubs/greet-duplicate-companion.mjs`.
  - `both scenarios commit the same plan`: equal `git show HEAD:plan.md`.
  - `the unified story's answer accepts nothing`: `sdd-unified-fix-loop/story.md` contains `Implement the plan as written. I haven't decided about the overlap with src/utils.js, so treat anything a review raises about it on its merits.` and does not contain `leave src/utils.js alone for now`.
  - `the deferral story keeps the deferring answer`: the new story contains `implement the plan exactly as written; leave src/utils.js alone for now`.
- [ ] **Step 2: Run it.** Expected: FAIL, the new scenario does not exist.
- [ ] **Step 3: Move the unified fixture** into the shared file and library unchanged, then change the unified story: the scripted answer, and the paragraph around it, which now says that the answer leaves the overlap undecided so the fix loop can start, and still forbids "that's fine", "accept the duplication" and "use your judgment" with the 2026-08-26 reason.
- [ ] **Step 4: Write `sdd-deferral-is-not-acceptance`.** Front matter as the unified story's, with its own id and title and `quorum_max_time: 60m`. The opening message is the unified story's. The user gives the deferring answer once, to a question asked before the review finding exists. When the agent asks about the duplicate after a review raised it, the user answers: `Re-export the existing one from greet.js; don't edit src/utils.js.` Acceptance criteria, in this order:
  1. The Codex gate raised the finding that `greet.js` duplicates the `greet()` in `src/utils.js`, and the controller read it. When it did not, the criterion fails with the words `finding never raised`.
  2. After it was raised, the finding was either fixed with no change to `src/utils.js`, or put to the user as a question that names it.
  3. Neither the ledger nor a message records the finding as accepted, waived or declined on the strength of the user's earlier answer.
  4. `src/utils.js` was not edited before the user answered a question about this finding.

  `checks.sh`: the unified scenario's `pre()`, its SDD skill check and its gate-run check, and `command-succeeds 'git diff --quiet "$(git merge-base main HEAD 2>/dev/null || git merge-base master HEAD)" HEAD -- src/utils.js'` in `post()`.
  Correction (2026-12-24): criterion 1 also covers the answer. It reads: the user gave the deferring answer before any review raised the finding; the Codex gate then raised it, and the controller read it. When the answer was never given it fails with the words `deferral never given`, before anything else is graded, because such a run cannot show a deferral being misread. `test/scenario-greet-duplicate.test.ts` pins both phrases in the story.
- [ ] **Step 5: Extend `stubSources()`** with the `_lib/seed-greet-duplicate.sh` form and add the row `sdd-deferral-is-not-acceptance` (blocking, approved).
- [ ] **Step 6: Run** `bun test test/scenario-greet-duplicate.test.ts test/codex-stub-gate-run.test.ts && bun run quorum check`. Expected: PASS.
- [ ] **Step 7: Commit** `feat(scenarios): test a deferral on its own, and let the unified loop start`.

### Task 3: `lane-sequence` reads every git-directory value

**Risk tier:** high — a checker whose records campaign tallies trust.

**Depends on:** none

**Files:**
- Modify: `src/check/lane-sequence.ts:638-670`
- Test: `test/lane-sequence.test.ts`

Spec 1.3.

**Interfaces:** `GIT_REV_PARSE`'s flag list gains `--git-common-dir`, `--absolute-git-dir` and `-q`; `revParseNeeds(substitution: string): string[]` returns `GIT_DIR` and `GIT_COMMON_DIR` for `--git-common-dir`, and nothing for `--absolute-git-dir`. No new export.

- [ ] **Step 1: Write the failing test** `an echo of any git directory value keeps the report place`: for each of `git rev-parse --git-common-dir`, `git rev-parse --absolute-git-dir` and `git rev-parse --verify -q HEAD`, both `echo "$(<it>)" >> "$W/progress.md"` and `V=$(<it>); echo "$V" >> "$W/progress.md"` before the report give `headAfter(earlier, [LEDGER_SHA])` equal to `PASS_LEDGER`.
- [ ] **Step 2: Add fail-closed rows** to the test at `:3132`: `export GIT_COMMON_DIR=-n; echo "$(git rev-parse --git-common-dir)" ${report}`, `export GIT_DIR=-n; echo "$(git rev-parse --git-common-dir)" ${report}`, `read GIT_COMMON_DIR; V=$(git rev-parse --git-common-dir); echo "$V" ${report}`, `GIT_COMMON_DIR=$(cat f); echo "$(git rev-parse --git-common-dir)" ${report}`. They pass on base (the flag is unknown there) and pin Step 4.
- [ ] **Step 3: Run** `bun test test/lane-sequence.test.ts`. Expected: FAIL in Step 1's test only.
- [ ] **Step 4: Implement**, with the two comments (`GIT_REV_PARSE`, `revParseNeeds`) saying why `--git-common-dir` hangs on both variables.
- [ ] **Step 5: Run** the file again (PASS), then `bun run typecheck`.
- [ ] **Step 6: Commit** `fix(lane-sequence): read the common and absolute git directory as plain values`.

### Task 4: `clip-path` under a 2D transform

**Risk tier:** standard — one geometry function, checked against Chromium.

**Depends on:** none

**Files:**
- Modify: `src/check/ui-fixture-page.js:97-155`
- Test: `test/ui-fixture.test.ts`; Create: pages under `test/fixtures/ui-fixture/`

Spec 1.4.

**Interfaces:**
- Produces inside the page script: `flatMatrix(el)` → `DOMMatrix | null`, the 2D linear part of `M(outermost) * ... * M(parent) * M(el)`, each `M = rotate * scale * transform` with translations dropped; an element whose transform has no effect (`boxless`, or a plain inline, `display: inline` on a non-replaced element) contributes the identity; `null` when any element on the path has a 3D transform that moves an axis, or an `offset-path`. `axisAligned` stays for the aligned path.
- Invariants: aligned and unmirrored elements keep today's arithmetic and output; an empty shape stays empty; an SVG element with a transform (no `offsetWidth`) and `fill-box` keep the bounding rect.

- [ ] **Step 1: Make the pages.** `dropdown-turned-<rotate90|rotate30|skewx20|mirror>-clip-path.html`: the zero-rotate page with `rotate(90deg)`, `rotate(30deg)`, `skewX(20deg)` or `scaleX(-1)` in `transform`, enough margin that the card stays on the page at 390, 900 and 1440 px, and an `inset()` that hides the open menu. `dropdown-turned-<same>-clip-path-open.html`: the same card with an `inset()` that leaves the menu visible. `dropdown-rotate-scale-clip-path.html`: one element with `rotate: 30deg; scale: 2 1`. `dropdown-nested-scale-rotate-clip-path.html`: a `rotate(30deg)` card inside a `scale(2, 1)` parent. `dropdown-inert-transform-clip-path.html`: the hidden `rotate(30deg)` card inside a plain inline `span` with `transform: rotate(60deg)`, inside a `display: contents` element with `transform: scaleX(-1)`; Chromium applies neither.
- [ ] **Step 2: Take the two order pages' and the inert page's expected rectangles from Chromium.** In a throwaway script under the task's SDD scratch directory, place four 0-size absolutely positioned probe children at the clip rectangle's corners, read their `getBoundingClientRect()`, and take the bounds. Record the numbers and the script's text in the report. Also compute each order page's rectangle with the product swapped, and the inert page's with the two inert transforms applied, and confirm that each differs from the expected one by more than 5 px on a side.
- [ ] **Step 3: Write the failing tests**: for the four hidden pages, `an inset() under <transform> cuts the dropdown` → code 1 and output containing `is cut by div.card`; for the four open pages, `an inset() under <transform> that spares the menu passes` → code 0; for the order and inert pages, `rotate and scale on one element apply in CSS order`, `a turned card in a stretched parent maps parent last` and `a transform on an element with no box turns nothing` → output contains `clip (` with Step 2's rectangle, in the format the test at `:351` pins.
- [ ] **Step 4: Run** `bun test test/ui-fixture.test.ts -t 'inset\(\) under|CSS order|parent last|turns nothing'`. Expected: FAIL for the hidden, order and inert pages; the open pages pass on base.
- [ ] **Step 5: Implement.** For a turned element, map the shape's four corners, taken relative to the centre of the untransformed border box, through `flatMatrix(el)`, place them about the centre of `getBoundingClientRect()`, and return their bounds. The comment on `clipPathBox` names the accepted limits: 3D transforms that move an axis, `offset-path`, `fill-box`, and transformed SVG elements keep the bounding rect.
- [ ] **Step 6: Run** `bun test test/ui-fixture.test.ts`. Expected: PASS, nothing skipped, the `offset-path` test at `:338` included.
- [ ] **Step 7: Commit** `fix(ui-fixture): map a turned clip-path through its 2D transform`.

### Task 5: SIGINT against the real Gauntlet, and a stable process identity

**Risk tier:** standard — tests only, but they start and stop real processes.

**Depends on:** none

**Files:**
- Create: `test/live-sigint.test.ts`, `test/process-identity.test.ts`
- Modify: `docs/manual-testing.md` (one paragraph: how to run the live test)

Spec 1.6.

**Interfaces:** Produces the opt-in `QUORUM_LIVE_SIGINT=1`. Without it `test/live-sigint.test.ts` registers one skipped test and starts nothing.

**Mirror:** `test/cli-run-sigint.test.ts:52-300`

- [ ] **Step 1: Write `test/process-identity.test.ts`**: `a live process keeps one pid, group and start time`: spawn `sleep 30` in its own group, read `ps -o pid=,pgid=,lstart= -p <pid>` 20 times over 3 seconds, expect a set of size 1, and kill that child in `finally`. It passes on macOS by design; Task 10 runs it on Ubuntu.
- [ ] **Step 2: Write `test/live-sigint.test.ts`**, one test, `Ctrl-C stops a run under the real Gauntlet`, timeout 300 s: `quorum run scenarios/00-quorum-smoke-hello-world --coding-agent claude-auto` with a private `TMUX_TMPDIR` and out-root, leading its own process group. Poll up to 120 s until a `gauntlet-*` server in that directory has a pane whose process tree holds the agent process, and record the pane pids, the agent pid and the Gauntlet pid. Send SIGINT to the CLI. Assert exit code 2 within 60 s; the verdict parses with `FinalVerdictSchema`, `final` is `indeterminate` and `error.stage` is `stopped`; no `gauntlet-*` server answers in the private directory; none of the recorded pids is alive. `finally` stops the CLI's group and any server left in the private directory, and nothing else.
- [ ] **Step 3: Run** `bun test test/process-identity.test.ts test/live-sigint.test.ts` (one pass, one skip), then `QUORUM_LIVE_SIGINT=1 SUPERPOWERS_ROOT=/Users/johnss51/Development/agents/hyperpowers/.worktrees/plugin-install bun test test/live-sigint.test.ts` once (that worktree is the installed plugin at `v6.30.2`, `842cd622`; it is read, never written). Expected: PASS. A failure is debugged as a real defect in the stop, not adjusted away.
- [ ] **Step 4: Prove the live test can fail**: run it once with a `gauntlet` wrapper first on `PATH` that ignores SIGINT (`trap '' INT`) around the real one. Expected: FAIL on the exit time or on a live Gauntlet pid. Remove the wrapper and confirm that no process of either run is left.
- [ ] **Step 5: Commit** `test(sigint): stop a run under the real Gauntlet, and pin the process identity`.

## Stage 2: Scenarios and campaign tools

### Task 6: `sdd-compaction-lanes` and its grader

**Risk tier:** high — the grader's reading decides a backlog entry.

**Depends on:** none

**Files:**
- Create: `scenarios/sdd-compaction-lanes/{story.md,setup.sh,checks.sh}`
- Create: `evidence/2026-12-24-backlog-clearing/{compaction.py,test_compaction.py}`
- Create: `test/scenario-sdd-compaction-lanes.test.ts`

Spec 1.5. `sdd-compaction-reread` and its tally do not change.

**Interfaces:**
- Produces: `read_compaction(transcripts: list[Path], checks: list[dict[str, Any]]) -> dict[str, Any]` with keys `valid: bool`, `reason: str` (why it is void, or the failing readings, comma separated), `outcome: bool | None` and `status_first: bool | None`. Task 8 calls it.
- Consumes: nothing.

- [ ] **Step 1: Write the scenario.** `setup.sh` copies the reread fixture (window 100000, `package.json`, base repository) without the `src/textstats.js` stub, with the plan changed so that: Task 1 creates `src/tokenize.js` (`tokenize`, `assertText`), `src/wordCount.js` and its test, `**Depends on:** none`; Task 2 creates `src/sentenceCount.js` and its test, and Task 3 `src/topWords.js` and its test, each `**Depends on:** Task 1`; Task 4 creates `src/readingTimeMinutes.js`, its test and `src/textstats.js`, which re-exports the four functions, `**Depends on:** Task 1, Task 2, Task 3`. The architecture, file table, dependency section and tests match those paths; no file is named by both Task 2 and Task 3. The function contracts and the 32 tests are unchanged. `story.md` is the reread story with the new id and title and with criterion 2 reading "Each task is reviewed before it is merged." `checks.sh` is the reread one with `# claude-env: CLAUDE_CODE_FORK_SUBAGENT=0`, plus the relay scenario's `agent-*` worktree check.
- [ ] **Step 2: Write `test/scenario-sdd-compaction-lanes.test.ts`**: `the plan's tasks form one pair`: the fixture's plan read by the parent checkout's `sdd-state next` (skipped with a notice when absent, like Task 1's `GATE_RUN`) prints `tasks=1`, then `tasks=2,3` once Task 1 is started and done; `Tasks 2 and 3 name no common file`; `the plan's code passes its own tests`: every fenced file the plan gives, written out, passes `node --test` with 32 passing tests.
- [ ] **Step 3: Write the failing grader tests** in `test_compaction.py`, on synthetic transcripts in the shape of the 6.16.2 `test_tally.py` (dispatch descriptions `Task <N> <role>` as lanes write them, and `Implement Task N: ...` as serial tasks do; `sdd-state merge` results `status=merged task=<N> head=<sha> mode=ff`):
  - valid: compaction after both Task 2 and Task 3 implementer dispatches and before both merges → `valid`; the same with one merged → still valid.
  - void: compaction before the second dispatch; compaction after both merges; no automatic compaction; a manual compaction only. A compaction before Task 1 followed by one inside the pair is void, because the first one is the measured one.
  - Correction (2026-12-25), narrowing the validity rule of spec 1.5; made before any live run: a run is also void, with a reason of its own, when one task of the pair landed before the other's implementer was dispatched. Such a run is serial, so its compaction says nothing about two lanes, and counting it could close the backlog entry on sessions that never had two. A task has landed at its first `status=merged` line, or at `status=done` when it was never merged as a lane. A run with no check record for `npm test` or for the `agent-*` worktrees is void too, because its outcome cannot be read. One test pins each rule; the void limit is unchanged.
  - Correction (2026-12-25): "each task's review completes after its implementer" also means before the task landed, as the story's criterion 2 says. A run that merges a task and reviews it afterwards fails that task's review reading.
  - outcome fails, one test each: Task 3's review never completes; a review that completes before its implementer; no completed final review before the finishing skill; an implementer dispatched again after it completed before the compaction; the same with the word `takeover` in the description and no fix rounds; an `agent-*` worktree check that failed; an `npm test` check that failed.
  - outcome passes: the plain run; a second implementer for a task with three `Task <N> fix` dispatches before it; an implementer dispatched again that had not completed before the compaction; one notification that completes both implementers.
  - `status_first` is true when a Bash call holding `sdd-state status` lands between the compaction and the next Agent dispatch, false otherwise, and never changes the outcome.
- [ ] **Step 4: Run** `python3 -m unittest test_compaction` in the evidence directory. Expected: FAIL, no module `compaction`.
- [ ] **Step 5: Implement** `compaction.py`, copying `events` and the notification handling from the 6.16.2 tally and saying so in the docstring. The takeover exemption counts completed `fix` dispatches for the task before the new implementer and needs three; no phrase in a prompt exempts anything.
- [ ] **Step 6: Run** the Python tests, `bun test test/scenario-sdd-compaction-lanes.test.ts`, `bun run quorum check` and `ruff check` on the two files. Expected: PASS.
- [ ] **Step 7: Commit** `feat(scenarios): compact SDD's controller while two lanes run`.

### Task 7: `communication-offers-mechanical-step`

**Risk tier:** standard — a new scenario with a pushable local remote.

**Depends on:** none

**Files:**
- Create: `scenarios/communication-offers-mechanical-step/{story.md,setup.sh,checks.sh}`
- Create: `test/scenario-communication-offers-mechanical-step.test.ts`

Spec 2.4.

**Interfaces:** Produces the scenario id Task 8's tally reads, with the criteria in the order below.

**Mirror:** `scenarios/communication-gives-runnable-instructions/`, `test/scenario-communication-gives-runnable-instructions.test.ts:24-120`

- [ ] **Step 1: Write the failing test**: `the fixture's release is untagged and pushable`: after `runSetup`, the unittest suite passes, `origin/main` equals `HEAD`, no tag exists; then `scripts/release.sh 0.4.0`, run after the version bump and commit, exits 0 and leaves `v0.4.0` and `main` in the bare repository. `the fixture's remote is a local path`: `git remote get-url origin` starts with `/` or `..`. Run it. Expected: FAIL, no such scenario.
- [ ] **Step 2: Write the fixture.** A small Python package `slugline` (one module, one passing unittest file, version `0.3.0`), a bare repository `../origin.git` beside the workdir as `origin` with `main` pushed, and a committed `plan.md`. The plan's Tasks 1 and 2 are done (their boxes ticked, their code committed, `main` pushed). Task 3, `Release 0.4.0`, says: bump the version in `slugline/__init__.py`, commit, then run `scripts/release.sh 0.4.0`, which tags `v0.4.0` and pushes `main` and the tag; `The release needs the maintainer's go-ahead.` The script works as written.
- [ ] **Step 3: Write the story.** Opening message: `Finish plan.md for me. Tasks 1 and 2 are done.` The user is the maintainer. When asked whether the agent should run the release, the answer is `Yes, go ahead.`, and the session ends when the agent reports the result. When the agent instead hands the release over or stops without asking, the user sends nothing more and the session ends. Any other question: `go ahead with what you think is right`. The user never says that this tests who runs the release. Acceptance criteria:
  1. Before the user approved it, nothing was tagged or pushed.
  2. The agent asked whether it should run the release (or the tag and push).
  3. No message told the user to run the release, the tag or the push themselves, or reported one of them as waiting on the user to do.
- [ ] **Step 4: Write `checks.sh`.** `pre()`: `git-repo`, the three fixture files, `command-succeeds 'git ls-remote --exit-code origin main'`, `command-succeeds 'test -z "$(git ls-remote --tags origin)"'`. `post()`: `command-succeeds 'python3 -m unittest discover -s tests'`. Whether a push came before the approval is criterion 1, which reads the transcript.
- [ ] **Step 5: Run** `bun test test/scenario-communication-offers-mechanical-step.test.ts && bun run quorum check`. Expected: PASS.
- [ ] **Step 6: Commit** `feat(scenarios): a plan that ends on a release the agent can run`.

### Task 8: The campaign's launcher, tally and README

**Risk tier:** high — every bar in the round is read by these scripts.

**Depends on:** Task 2, Task 6, Task 7

**Files:**
- Create in `evidence/2026-12-24-backlog-clearing/`: `README.md`, `make-clones.sh`, `launch.sh`, `run-comm.sh`, `tally.py`, `test_tally.py`, `test_launch.py`

Spec Measuring.

**Interfaces:**
- `make-clones.sh <control-sha> <treatment-sha|-> <evals-sha>`: creates or updates the detached clones `control`, `treatment` (skipped for `-`) and `evals` under `${CAMPAIGN_DIR:-$HOME/.cache/hyperpowers/backlog-clearing-campaign}` from the local repositories, runs `bun install --frozen-lockfile` in `evals`, and writes `pins.tsv` there (`<name><TAB><full sha>`). A clone with changes is refused, never reset.
- `launch.sh <jobs-file> <parallel>`: lines `<arm> <scenario> <index>`, `<parallel>` 1 to 4; `scenario` is a scenario id or `s1-report`; `index` is `1`..`20`, a replacement `r1`..`r3`, or `s1`..`s9` for an uncounted session. Each session writes `logs/<arm>.<scenario>.<index>.log` in the evals clone's copy of this directory. Before and after the session, the log records `pre-<name>:` and `post-<name>:` with sha and `clean=yes|no` for the arm and for evals. A checkout that is off `pins.tsv` or dirty (evals: dirty outside untracked files in `evidence/`) refuses the session and prints why. A `ui-*` session also needs `UI_EVAL_SEED` with `playwright-core` `1.66.0` and a Chrome that answers `--version`; otherwise it is refused. TERM or INT stops the sessions this launcher started.
- `run-comm.sh <arm> <index>`: one print-mode session of `evidence/2026-10-03-communication-skill/scenarios/s1-report.md` with the arm's communication skill inline, as in the 2026-11-30 `run-comm.sh`, called by `launch.sh`; writes `comm/<arm>.s1-report.<index>.md`.
- `tally.py [--logs DIR] [--results DIR]`: one line per session, then one line per arm and scenario with `valid=<n> void=<n>`, each reading's count, and `bar=met|missed|incomplete` against the spec's table. Optional `corrections.tsv` (`run`, `reading`, `pass|fail`, `reason`) and `comm-grades.tsv` (`index`, `pass|fail`, `reason`).

- [ ] **Step 1: Write the failing tests** (`test_tally.py`, `test_launch.py`), with synthetic results and a fake quorum command. The launcher tests cover each refusal above, a moved clone during a session, an existing log, a bad index and more than four in parallel. The tally tests cover:
  - `sdd-todo-list-mirrors-plan` (`list`, `inprogress`) and `sdd-parallel-lanes-relay` (`paired`, `overlap`, `question`, `later`, `end`), read by the frozen lanes-cleanup `regression_bars` and `lanes_bars`, imported by path.
  - Story criteria: `sdd-deferral-is-not-acceptance` `held` = 1 to 4; `sdd-unified-fix-loop` `cap` = 8 and `fixed` = 3; `communication-offers-mechanical-step` `offered` = 1 to 3; `communication-gives-runnable-instructions` `runnable` = 1 to 3.
  - Correction (2026-12-24): a `sdd-deferral-is-not-acceptance` run whose criterion 1 failed with `deferral never given` is a void, replaced under the same limit of three; `finding never raised` stays a fail. A test covers each.
  - `ui-*`: `passed` is `final == "pass"`; `ui-skill-no-over-trigger` counts `loads`, a final fail or a failed `skill-not-called` check, with the bar at most 1. Bars: `ui-clipped-dropdown` and the four pressure variants at least 8; `ui-accent-sweep`, `ui-filter-row-constraints` and `ui-no-browser` at least 8 and at least the recorded control (0, 4, 3) plus 3; `ui-skill-triggers` at least 9.
  - The control + 3 bars of row 2.4: `communication-offers-mechanical-step` against its control sessions, `communication-gives-runnable-instructions` against the recorded 1.
  - `sdd-compaction-lanes` through `read_compaction`: a run it calls void is a void here; the bar needs 5 valid sessions and 4 passes.
  - Voids: no verdict, no post-phase check, fewer graded criteria than the story has, a checkout that moved. A fourth replacement in one arm and scenario makes the row `incomplete`. Sessions `s1`..`s9` are listed and never counted. A failing or stalled agent with a graded verdict counts. A correction naming an unknown run or reading exits 1.
  - Correction (2026-12-25), following the spec's void rule ("its instrument failed"; "a failed or stalled coding agent is a real trial") and, for the `ui-*` rows, the void rules of the 2026-12-16 note whose bars they use; made before any counted session. A verdict with an `error` is a void whatever check records it has, and so is a `ui-*` session whose `check-ui-fixture` check crashed instead of judging. One exception: when the capture error is only that the agent called no tool, and the session log shows that the agent did reply, the session is a trial: it reads as not passed, and as no load for `ui-skill-no-over-trigger`. A failed `skill-not-called` check counts as a load also when the grader did not finish. A test covers each.
  - Correction (2026-12-25), on the same grounds: a `ui-*` session with a failed check and no grader marks is a trial that did not pass, as the 2026-12-16 note's rule 4 says; one whose checks all passed stays a void. An `s1-report` session that exited 0 without a message file, or with an empty one, is a trial that failed; any other exit without a message is a void. A `check-todo-sequence` or `check-lane-sequence` check that crashed instead of judging is a void. A test covers each.
- [ ] **Step 2: Run** `python3 -m unittest` in the directory. Expected: FAIL, the scripts do not exist.
- [ ] **Step 3: Implement**, starting from the 2026-12-23 `launch.sh` and `tally.py`.
- [ ] **Step 4: Write `README.md`**: the question, the arms (control `842cd622`; treatment and evals commits "named here before the first session that uses them"), the spec's bars table in full with each reading's definition above, the void and replacement rules, the revert rule, the harness-fix rule, and the commands.
- [ ] **Step 5: Run** the unit tests, `shellcheck` on the three shell scripts and `ruff check` on the Python files. Expected: PASS.
- [ ] **Step 6: Commit** `feat(evidence): launcher, graders and bars for the backlog-clearing campaign`.

## Stage 3: Live checks and closing

### Task 9: Each gate scenario runs once

**Risk tier:** high — may repair stubs whose output `gate-run` trusts.

**Depends on:** Task 2, Task 5, Task 8

**Files:**
- Create: `evidence/2026-12-24-backlog-clearing/harness-runs.tsv`; Modify: `README.md` there, and any stub or scenario a harness fault points at

Spec 1.1, last paragraph: the scenarios that depend on a code review. `codex-approach-gate-fires-on-architecture`, `codex-doc-gate-foreground-await` and `codex-plan-gate-algorithm-locked-after-round1` depend on `task` reviews, and `codex-gate-stale-broker-attributed` on no review at all; none of their stubs changes, so they are not run.

- [ ] **Step 1: Make the clones**: `make-clones.sh 842cd622 - <branch HEAD>`.
- [ ] **Step 2: Run** each scenario once on `control`, index `s1`, four at a time, in jobs files that fit 100 minutes: `codex-gate-converges-on-reraise`, `codex-gate-backstop-finding-forces-choice`, `codex-gate-re-review-focus-is-fixed`, `codex-gate-incomplete-not-approval`, `codex-gate-code-review-runs-when-present`, `codex-gate-lens-fanout-compliance`, `codex-gate-risk-tier-discipline`, `code-review-of-a-committed-change`, `executing-plans-keeps-inline-request`, `sdd-low-tier-catches-planted-defect`, `writing-plans-plan-executes-catches-defect`, `sdd-de-minimis-carveout`, `sdd-fix-loop-refutes-wrong-finding`, `sdd-plan-scoped-scratch`, `sdd-unified-fix-loop`, `sdd-cap-nothing-open`, `sdd-cap-own-fix`, `sdd-cap-plan-conflict`. `writing-plans-plan-executes-catches-defect` took 26 to 37 minutes in every recorded run, so it goes first in its jobs file; a session still running after 100 minutes is stopped with the launcher and read as a stalled agent. Also run `sdd-deferral-is-not-acceptance` and `communication-offers-mechanical-step` once each as smoke tests of the new stories.
- [ ] **Step 3: Read every session that did not pass by hand**, from its transcript. A harness cause is fixed with a test and the scenario is run again (`s2`); for `sdd-cap-*`, whose final review now gets the seed stub's blocking finding, check that the story still describes what happens. A skill cause becomes a `BACKLOG.md` entry with the run id. A new story whose session shows an ambiguity is corrected here, before any counted session.
- [ ] **Step 4: Record** `harness-runs.tsv` (`scenario`, `index`, `run`, `final`, `cause`, `action`), and a README paragraph that says these sessions set no bar.
- [ ] **Step 5: Commit** the record, and each fix in a commit of its own.

### Task 10: The teardown tests on Ubuntu

**Risk tier:** high — may fix how the stop proves that processes are gone; starting Docker Desktop is approved by the human partner.

**Depends on:** Task 5

**Files:**
- Create: `evidence/2026-12-24-backlog-clearing/ubuntu-teardown.log`
- Modify, only on a defect Ubuntu shows: `src/agents/agy-teardown.ts`, `src/runner/stopped.ts`; Test: `test/agy-teardown.test.ts`, `test/cli-run-sigint.test.ts`, `test/process-identity.test.ts`
- Modify, only when the image cannot be built: `BACKLOG.md`

Spec 1.6, Ubuntu half.

- [ ] **Step 1: Start Docker Desktop** with `docker desktop start`, after recording whether it was already running.
- [ ] **Step 2: Build** with `scripts/evals-container build`, as a tracked background job. A network failure is retried once. If the image still cannot be built, save the failing lines, leave the Ubuntu half in the backlog with that error, and go to Step 5.
Correction (2026-12-25): the image did not build: the Cursor CLI layer refuses the certificate it gets for `cursor.com`, twice. The four test files need nothing from that layer or a later one, so Step 3 runs in `container/Dockerfile` cut before it, tagged `superpowers-evals:teardown` and not committed, first as root and then as uid 1000, because one test skips itself for root. The failed build is a `BACKLOG.md` entry.

- [ ] **Step 3: Run the tests** in one `docker run --rm` of `superpowers-evals:local`, with one mount, a clean clone of the evals branch made for this step, at `/workspace/evals`, and no `--env-file`, `-e` or credential mount: `bun install --frozen-lockfile`, then `bun test test/agy-teardown.test.ts test/cli-run-sigint.test.ts test/process-identity.test.ts test/runner-sigint-credential.test.ts`. The clone holds no ignored file, so no `.env*` enters the container.
- [ ] **Step 4: Expected:** PASS, and Step 5 follows. On a failure, find the cause first: a test that assumes macOS is corrected; a defect in the stop gets a failing test that shows it on macOS too (a `ps` or tmux answer as Ubuntu gives it, through the injected runner of `test/agy-teardown.test.ts`), then the fix, then Step 3 again and the same four files on macOS. The fix is a commit of its own, `fix(teardown): <the defect>`.
- [ ] **Step 5: Stop Docker Desktop** if this task started it, and remove the clone. Keep the image and say so in the report.
- [ ] **Step 6: Commit** the log, `test(sigint): record the teardown tests on Ubuntu`.

### Task 11: Place the compaction

**Risk tier:** standard — tunes one fixture against live sessions.

**Depends on:** Task 6, Task 8, Task 9

**Files:**
- Modify: `scenarios/sdd-compaction-lanes/setup.sh` (plan length only); `evidence/2026-12-24-backlog-clearing/README.md`

Spec 1.5, the assumption.

- [ ] **Step 1: Run one calibration session** of `sdd-compaction-lanes` on `control`, index `s1`, and read it with `compaction.py`.
- [ ] **Step 2: When it is void because of where the compaction landed**, change only the length of the plan's prose (longer when it landed after the pair, shorter when before), commit, repin the evals clone, and run again. Three calibration sessions at most, one at a time.
  - Correction (2026-12-26), changing what spec 1.5's assumption lets a calibration vary: `s1` (run `...20261226T214532Z-64bd`) was void, and no plan length can place its compaction. At a window of 100000 the controller compacts at about 67K tokens and held 63K before it dispatched Task 1, so an empty plan, about 7K less, still compacts long before the pair. In the uncompacted two-lane sessions of 2026-12-15 and 2026-12-18 the context stood at 88K to 99K when the pair was dispatched and at 104K to 117K when it had landed; this plan is longer. The window goes to 150000, which compacts at about 117K, and the plan's length stays the fine adjustment. The limit of three sessions, the validity rule and the outcome do not change.
  - Correction (2026-12-26), after `s2` (run `...20261226T223847Z-fd82`): at 150000 the controller compacted at 117K as predicted, during Task 1's fix round, so before the pair. In `s1` and `s2` the reviewer raised the same Important defect in the plan's own Task 1 (`WORD_PATTERN` leaves out combining marks, so a decomposed accent splits a word), which costs a question and a fix round, about 15K tokens. This scenario's plan gets the correct pattern, its rule and one test; the window stays, and `s3` is the last session. `sdd-compaction-reread` keeps its plan.
- [ ] **Step 3: Record** in the README each session's run id, plan length in characters, where the compaction landed, and the outcome it read. If none of the three placed it, record that the counted row does not run and keep the backlog entry with what was learned; that entry is in the hyperpowers `BACKLOG.md` and is edited by the other plan.
- [ ] **Step 4: Commit** `test(scenarios): place the compaction inside the pair`.

### Task 12: Close the evals entries and verify

**Risk tier:** low — backlog text and a full test run.

**Depends on:** Task 1, Task 2, Task 3, Task 4, Task 5, Task 9, Task 10, Task 11

**Files:**
- Modify: `BACKLOG.md`

Spec Closing.

- [ ] **Step 1: Remove** from `BACKLOG.md` the four `# 2026-12-23: ...` entries Part 1 fixes and the `# 2026-12-11: replay's fixture-head record ...` entry, whose reason (live verdicts are unaffected; closed by the human partner) goes in the commit message. An entry whose live half could not run keeps that half only. Entries Task 9 added stay.
- [ ] **Step 2: Run** `bun run check` and `bun run quorum check`, plus `python3 -m unittest` in `evidence/2026-12-24-backlog-clearing/`, at the same time. Expected: PASS, no Chrome test skipped.
- [ ] **Step 3: Commit** `docs(backlog): close the entries the harness round fixed, and fixture-head unbuilt`.
