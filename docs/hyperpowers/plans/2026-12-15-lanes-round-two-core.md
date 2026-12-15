# Lanes Round Two: Core Fixes Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use hyperpowers:subagent-driven-development (recommended) or hyperpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. A correction added during execution that alters one of the spec's decisions names it: `Correction (<date>), decision <N> (<title>):`.

**Spec:** docs/hyperpowers/specs/2026-12-15-lanes-round-two-design.md (§1 and §2)

**Goal:** Close the 2026-12-15 lanes minors in `sdd-state merge`, `sdd-state restart` and the lanes skill text, each with an offline test or a contract-test pin, so the live plan's campaign measures the final text.

**Architecture:** Tasks 1 and 2 change `sdd-state` (`cmd_merge`, `cmd_restart`, `start_info`) with cases in the state suites. Tasks 3 and 4 change the skill text and its contract pins in `tests/sdd/test-sdd-contract.sh`. Task 5 brings the SDD internals site page in line. Task 6 runs the offline suite. This plan finishes normally (SDD's final review and Codex final gate, merged into local `main`, no release); the live plan (`docs/hyperpowers/plans/2026-12-15-lanes-round-two-live.md`) then measures the merged `main` commit.

**Tech Stack:** bash (`sdd-state`, `sdd-common.sh`, the state suites), Markdown skill text.

## Global Constraints

- No release, version bump or tag in this plan; the live plan releases 6.27.1.
- `SKILL.md` of subagent-driven-development stays under 19,000 characters, and every step file under 17,000 (`tests/sdd/test-sdd-layout.sh:24,45`; plan time: `SKILL.md` 15,438, `lanes.md` 14,938, `fix-loop.md` 14,733, `setup.md` 10,763).
- `sdd-state` output lines that other readers parse keep their shape: `status`'s `task N:` line, `plan_task`'s `<depends> <tier> <blob>` and every refusal line stay byte-identical unless a step below changes them.
- The `status` field `worktree=` is written through `enc`, which turns a space into `%20` and leaves `%` alone, so it cannot be decoded reliably (`skills/subagent-driven-development/scripts/sdd-state:78-92`).
- A finished BACKLOG entry is removed from `BACKLOG.md` in the commit that finishes it; an entry finished in part is cut down to what is left.
- A change to a file a `docs/site/` page lists in its `sources:` re-reads that page and fixes what is stale; `source-digest:` lines stay as they are (the release refreshes them).
- No dollar figures and no organization details in any committed file (decision record 2026-11-05).
- **Merge-expected files:** `BACKLOG.md`, `tests/sdd/test-sdd-contract.sh`

## Review Focus

- A `merge` while the human partner has a clean merge pending in the controller's checkout (`MERGE_HEAD` present, `git status --short` empty): refused with `status=dirty`, the pending merge kept. Task 1 tests it.
- A conflicted `merge` whose `git merge --abort` fails: `status=error`, no `merge conflict` line, so the next call is not refused as `dirty` with no record of why. Task 1 tests it.
- A task whose first dispatch registered a worktree and whose second dispatch's report file holds no registration: `restart` refuses it (`has-work`). Task 2 tests it.
- A report file inside the workspace that is a symlink to a registration outside it: `restart` does not read it. Task 2 tests it.
- A serial run (`lanes=1`) whose task is BLOCKED at the cap: the step table sends it to `fix-loop.md` without `lanes.md`. Task 3 pins it.

## Grounding

- `skills/subagent-driven-development/scripts/sdd-state:189` (`authoritative_plan_blob`), `:325-339` (`plan_task`), `:341-394` (`start_info` and its field list), `:396-405` (`registered_worktree`), `:519-554` (`cmd_restart`), `:556-640` (`cmd_merge`: the dirty check `:592`, the conflict path `:620-626`, the error path `:627-632`, the `merge-after-update` seam `:634-636`) (Tasks 1 and 2).
- `skills/subagent-driven-development/scripts/sdd-state:634-636`: the `HYPERPOWERS_TEST_WRITER_AT` seam pattern (Task 1).
- `tests/sdd/state/test-merge.sh:9-28` (`merge_fixture`, `lane`, `merge`, `has_line`), `:107-118` (the failing-hook error case), `:119-139` (refusals and `refused`); case 4 (`:95-106`) is the conflict fixture (Task 1).
- `tests/sdd/state/test-restart.sh:10-23` (`restart_fixture`, `restart`, `tline`), `:43-61` (has-work refusals and `refused`), `:62-66` (an unregistered dispatch) (Task 2).
- `skills/subagent-driven-development/SKILL.md:68-80` (the step table; the `blocked` row is `:77`); `tests/sdd/test-sdd-contract.sh:973-981` (step-table and lane-rule pins), `:984-987` (`lanes.md` mode pins), `:999` (the answer-paragraph pin) (Task 3).
- `skills/subagent-driven-development/lanes.md:14-24` (When lanes run), `:95-109` (Dispatch lines: in-flight recovery), `:142-202` (Merging; bullets `status=error` `:163`, `status=dirty` `:172`), `:204-232` (Questions and rulings; the answer paragraph `:217-221`), `:234-256` (Failures) (Task 3).
- `skills/subagent-driven-development/setup.md:14-22` (the resume rule), `:149-166` (the lane mode conditions and `setup complete`); `tests/sdd/test-sdd-contract.sh:6,9,14,16` (`SDD_SETUP`, `SDD_FIX_LOOP`, `IMPL`, `FIXP`) (Task 4).
- `skills/subagent-driven-development/implementer-prompt.md:5-12` (the lane placeholders); `tests/sdd/test-sdd-contract.sh:1030-1031` (their pins) (Task 4).
- `skills/subagent-driven-development/fix-subagent-prompt.md:11-14,40-45`; `skills/subagent-driven-development/fix-loop.md:85-91` (lane fix rounds), `:199-214` (the integration round); `tests/sdd/test-sdd-contract.sh:1043-1044` (Task 4).
- `docs/site/advanced/sdd-internals.md:58-66` (the lanes section: worktree, merging, questions, failures) (Task 5).
- `/Users/johnss51/.cache/hyperpowers/offline-split/run-list.sh` and `tests/run-offline.sh --list`: the two-job offline run (Task 6).

---

### Task 1: `sdd-state merge` edge cases

**Risk tier:** high — writes the feature branch and a durable ledger record under the lock

**Depends on:** none

**Files:**
- Modify: `skills/subagent-driven-development/scripts/sdd-state` (`plan_task`, `cmd_merge`)
- Test: `tests/sdd/state/test-merge.sh`
- Modify: `BACKLOG.md` (remove the entry "2026-12-15: sdd-state merge edge cases")

**Interfaces:**
- Produces: `merge` answers `status=dirty` (exit 2) when the code repository has `MERGE_HEAD`, checked with the dirty check before any git change. On the conflict path, when `git merge --abort` exits non-zero, `merge` prints `sdd-state: merge --abort failed: <git's first stderr line>` on stderr and `status=error` (exit 2), and appends no `merge conflict` line. A new seam `HYPERPOWERS_TEST_WRITER_AT=merge-abort-fails` makes that abort fail. The title and the task check come from one helper shared with `plan_task`; `plan_task`'s output and every refusal line are unchanged.

**Mirror:** `tests/sdd/state/test-merge.sh:107-118` for an error case's assertions.

- [ ] **Step 1: Write the failing tests**

In `tests/sdd/state/test-merge.sh`, numbered after the existing cases:
- `a pending merge in the checkout is refused`: a merge that changes no file, so only `MERGE_HEAD` shows it. From `B`, make branch `empty` with one `git commit --allow-empty`, commit one file on `main` so the two diverge, then run `git -C "$r" merge --no-commit --no-ff empty` on `main`. Before calling `sdd-state`, assert `git -C "$r" status --porcelain --untracked-files=no` prints nothing and `git -C "$r" rev-parse -q --verify MERGE_HEAD` succeeds. Then `merge 1 --head "$h1"` exits 2 with `status=dirty`, `MERGE_HEAD` still exists, `main` is unchanged and the ledger is unchanged.
- `a failed abort after a conflict is an error`: the conflict fixture of case 4 run with `HYPERPOWERS_TEST_WRITER_AT=merge-abort-fails`; the second merge exits 2 with `status=error`, stderr contains `merge --abort failed`, and the ledger holds no `Task 2: merge conflict` line.
- `an unknown task and an unparsable plan answer as before`: `merge 9 --head "$h1"` prints `status=unknown-task task=9 tasks=5` and exits 2.

- [ ] **Step 2: Run them to see them fail**

Run: `bash tests/sdd/state/test-merge.sh`
Expected: the pending-merge and failed-abort cases FAIL; the unknown-task case passes.

- [ ] **Step 3: Implement in `sdd-state`**

Move the shared read (`authoritative_plan_blob`, `hp_plan_graph` with `--titles`, the `unknown-task` and `invalid` refusals) into one helper that `plan_task` and `cmd_merge` both call. Add the `MERGE_HEAD` test beside the dirty check, and the abort exit check (with the seam) on the conflict path.

- [ ] **Step 4: Run the state suites**

Run: `bash tests/sdd/state/test-merge.sh`, then `bash tests/sdd/test-sdd-state.sh` outside the sandbox.
Expected: every case passes.

- [ ] **Step 5: Remove the finished BACKLOG entry and commit**

Remove "2026-12-15: sdd-state merge edge cases" from `BACKLOG.md`: its untracked-file item is settled by spec decision "Untracked collisions stay an error" and Task 3's text.

```bash
git add skills/subagent-driven-development/scripts/sdd-state tests/sdd/state/test-merge.sh BACKLOG.md
git commit -m "fix(sdd-state): merge refuses a pending merge and reports a failed abort"
```

### Task 2: `sdd-state restart` reads every dispatch

**Risk tier:** high — decides whether a task that may hold lane work gets a new base

**Depends on:** Task 1

**Files:**
- Modify: `skills/subagent-driven-development/scripts/sdd-state` (`cmd_restart`)
- Test: `tests/sdd/state/test-restart.sh`
- Modify: `BACKLOG.md` (the entry "2026-12-15: sdd-state restart and test gaps")

**Interfaces:**
- Produces: `restart` answers `status=has-work task=N` (exit 2) when any implementer line of the task names a worktree, or any `dispatch` line's report file holds a registration (read through `registered_worktree`), as well as on the existing report and `head=` tests. `start_info` is unchanged.

**Mirror:** `tests/sdd/state/test-restart.sh:43-61`.

- [ ] **Step 1: Write the failing tests**

In `tests/sdd/state/test-restart.sh`, beside case 2, each using `refused`:
- `an earlier registered dispatch is refused`: a dispatch line naming `$ws/reports/task-1-report.md` holding `worktree=/w/x` and `branch=worktree-agent-x`, then a second dispatch line naming `$ws/reports/task-1-report-2.md` holding no registration: `restart 1` is refused.
- `an earlier implementer line with a worktree is refused`: `Task 1: implementer a1 (model m, session s1, worktree /w/lane1, branch worktree-agent-a1)` then `Task 1: implementer a2 (model m, session s1)`: refused.

And a new case after case 3:
- `an earlier registered dispatch with a space in its report path is refused`: as the first case, with the first report file at `$ws/reports/task 1 report.md`: refused.
- `a symlinked report file is not read`: `$ws/reports/task-1-report.md` is a symlink to a file outside the workspace holding `worktree=/w/x`; with a dispatch line naming it, `restart 1` exits 0 with `status=restarted task=1 base=$B`.

- [ ] **Step 2: Run them to see them fail**

Run: `bash tests/sdd/state/test-restart.sh`
Expected: the two refusal cases FAIL (restart answers `restarted`); the symlink case passes.

- [ ] **Step 3: Implement in `sdd-state`**

`cmd_restart` scans the task's ledger records itself, one line at a time (a ledger line cannot hold a newline, so each line is one record and needs no separator): any `Task N: implementer` line naming a worktree, or any `Task N: dispatch` line whose `report=` path (the rest of the line, as `start_info` reads it) has a registration through `registered_worktree`, is work. `start_info` stays as it is.

- [ ] **Step 4: Run the state suites**

Run: `bash tests/sdd/state/test-restart.sh`, then `bash tests/sdd/test-sdd-state.sh` outside the sandbox.
Expected: every case passes.

- [ ] **Step 5: Cut down the BACKLOG entry and commit**

The entry keeps only its last sentence, the sdd-common INT lock test that flakes under load (out of scope in the spec).

```bash
git add skills/subagent-driven-development/scripts/sdd-state tests/sdd/state/test-restart.sh BACKLOG.md
git commit -m "fix(sdd-state): restart reads every dispatch and implementer line"
```

### Task 3: The step table and `lanes.md`

**Risk tier:** standard — skill text that changes where a controller reads its next step and how it recovers a lane

**Depends on:** none

**Files:**
- Modify: `skills/subagent-driven-development/SKILL.md:77`, `skills/subagent-driven-development/lanes.md`
- Test: `tests/sdd/test-sdd-contract.sh`
- Modify: `BACKLOG.md` (remove "2026-12-15: Serial BLOCKED-at-cap now routes through lanes.md" and "2026-12-15: Lanes late-review minors")

**Interfaces:**
- Produces: these step-table rows, exactly, in place of `:77`:
  - `| a started task's newest line is \`dispatch\` (\`newest=dispatch\`), \`question\` or \`answer\`, or \`blocked\` when Setup recorded \`lanes=2\` | [lanes.md](lanes.md) |`
  - `| its newest line is \`blocked\` (\`newest=blocked\`) when Setup recorded \`lanes=1\` | [fix-loop.md](fix-loop.md) |`

- [ ] **Step 1: Change the pins first**

In `tests/sdd/test-sdd-contract.sh`: replace the `:974` pin with one `assert_contains` per new row; replace the `:999` pin's phrase with "in its lane's worktree when the task's newest implementer line names one"; add:
- `assert_not_contains "$SDD_LANES" "except that a task whose newest line is a"` (the serial exception leaves `lanes.md`);
- `assert_contains "$SDD_LANES" "from the task's newest implementer line"` and `assert_contains "$SDD_LANES" "only says the lane has one"` (recovery reads the ledger path);
- `assert_contains "$SDD_LANES" "an untracked file the merge would overwrite"` and `assert_contains "$SDD_LANES" "merge in progress"` (the Merging bullets);
- `assert_contains "$SDD_LANES" "has only its \`dispatch\` line and its registration"` (a lane in flight at a fallback).

- [ ] **Step 2: Run them to see them fail**

Run: `bash tests/sdd/test-sdd-contract.sh`
Expected: the new and changed pins FAIL.

- [ ] **Step 3: Edit the text**

- `SKILL.md:77`: the two rows above.
- `lanes.md` When lanes run (`:18-21`): "With `lanes=1` the run is serial and this file does not apply." The BLOCKED exception goes; the table row now routes it.
- `lanes.md` Dispatch lines (`:102-106`): the worktree to compare is the path in the task's newest implementer line, or the report file's registration before that line exists. Say that `status`'s `worktree=` only says the lane has one, because its value is encoded (a space as `%20`) and cannot be used as a path. The fallback clause stays true and folds into that rule.
- `lanes.md` Merging: the `status=error` bullet adds that an untracked file the merge would overwrite produces it, with git's line naming the file, and that the BLOCKED line quotes it. The `status=dirty` bullet adds a merge in progress in your session's checkout, which `git status --short` may not list: append `Task <N>: BLOCKED merge refused: merge in progress`, never abort it, and ask for a ruling.
- `lanes.md` Questions and rulings (`:217-221`): "in its lane's worktree when the task's newest implementer line names one".
- `lanes.md` Failures, No worktree: a lane still in flight when the run falls back has only its `dispatch` line and its registration, and recovery finds it from those, as Dispatch lines says.

- [ ] **Step 4: Run the pins and the layout test**

Run: `bash tests/sdd/test-sdd-contract.sh`, `bash tests/sdd/test-sdd-layout.sh`
Expected: both pass; the layout test prints `SKILL.md` and `lanes.md` under their limits.

- [ ] **Step 5: Remove the finished BACKLOG entries and commit**

```bash
git add skills/subagent-driven-development/SKILL.md skills/subagent-driven-development/lanes.md tests/sdd/test-sdd-contract.sh BACKLOG.md
git commit -m "docs(sdd): serial BLOCKED skips lanes.md; lane recovery reads the ledger path"
```

### Task 4: Setup's resume, the lane head and the integration round

**Risk tier:** standard — skill text that changes a resuming session's lane mode and what a lane dispatch resets to

**Depends on:** none

**Files:**
- Modify: `skills/subagent-driven-development/setup.md`, `implementer-prompt.md:5-12`, `fix-subagent-prompt.md`, `fix-loop.md`
- Test: `tests/sdd/test-sdd-contract.sh`
- Modify: `BACKLOG.md` (remove "2026-12-15: Lane text loose ends")

**Interfaces:**
- Produces: `[LANE_HEAD]` is "the task's `head=` in `sdd-state status`, or, before the task's first report with a commit, the `base=` that `status` prints for it (a restart's base after a restart), never the feature branch's current head; a report with no commit leaves it as it was".

- [ ] **Step 1: Change the pins first**

In `tests/sdd/test-sdd-contract.sh`: replace the `:1030` pin with the `[LANE_HEAD]` sentence above; add:
- `assert_contains "$SDD_SETUP" "takes the lane mode from its newest \`setup complete lanes=<n>\` line"` and `assert_contains "$SDD_SETUP" "after a \`lanes=1 fallback\` line"` (`SDD_SETUP`);
- `assert_contains "$SDD_FIX_LOOP" "git diff --name-only --diff-filter=U"` (the integration round's scope) and `assert_contains "$SDD_FIX_LOOP" "does not cover an integration round"` (the general lane fix text scoped);
- the same `git diff --name-only --diff-filter=U` pin on `fix-subagent-prompt.md`.

- [ ] **Step 2: Run them to see them fail**

Run: `bash tests/sdd/test-sdd-contract.sh`
Expected: the new and changed pins FAIL.

- [ ] **Step 3: Edit the text**

- `setup.md` resume paragraph (`:14-22`): a resuming session takes the lane mode from its newest `setup complete lanes=<n>` line, and runs `lanes=1` after a `lanes=1 fallback` line or on a harness that cannot run lanes (the first condition of the list after `:149`); on another harness it appends `session <sid>: lanes=1 fallback harness` before its first dispatch.
- `implementer-prompt.md:7-10`: the `[LANE_HEAD]` sentence above.
- `fix-loop.md` integration round (`:199-214`) and `fix-subagent-prompt.md`'s integration lines: the round's scope is the paths `git diff --name-only --diff-filter=U` lists in the lane's worktree after the round merges the current feature head, and the conflict as its one finding.
- `fix-loop.md` lane fix rounds (`:85-91`): this paragraph does not cover an integration round, which the integration paragraph below defines.

- [ ] **Step 4: Run the pins and the layout test**

Run: `bash tests/sdd/test-sdd-contract.sh`, `bash tests/sdd/test-sdd-layout.sh`
Expected: both pass.

- [ ] **Step 5: Remove the finished BACKLOG entry and commit**

```bash
git add skills/subagent-driven-development/setup.md skills/subagent-driven-development/implementer-prompt.md skills/subagent-driven-development/fix-subagent-prompt.md skills/subagent-driven-development/fix-loop.md tests/sdd/test-sdd-contract.sh BACKLOG.md
git commit -m "docs(sdd): resume lane mode, lane head after a restart, integration scope"
```

### Task 5: The SDD internals page

**Risk tier:** low — documentation of behaviour Tasks 1-4 define

**Depends on:** Task 2, Task 3, Task 4

**Files:**
- Modify: `docs/site/advanced/sdd-internals.md` (the lanes section, `:58-66`), and any other page whose lanes text `grep -ln "lanes" docs/site/*.md docs/site/*/*.md` finds stale

- [ ] **Step 1: Bring the pages in line**

Merging: `merge` also refuses a merge in progress in the session's checkout, and a failed abort after a conflict is an error. Failures: `restart` refuses a task when any of its dispatches registered a worktree or any implementer line named one. Recovery: the lane's worktree comes from the ledger's implementer line. Change only stale sentences; leave `source-digest:` lines alone.

- [ ] **Step 2: Check the docs**

Run: `bash tests/docs/docs-check.sh`
Expected: exit 0; stale digests print as warnings.

- [ ] **Step 3: Commit**

```bash
git add docs/site
git commit -m "docs(site): lanes round two in the SDD internals page"
```

### Task 6: Verify the core fixes

**Risk tier:** low — runs the existing checks; changes nothing

**Depends on:** Task 5

**Files:** none

- [ ] **Step 1: Regenerate the suite lists**

From this plan's worktree root (`git rev-parse --show-toplevel` prints it; call it `<root>`): `mkdir -p /Users/johnss51/.cache/hyperpowers/offline-split/round-two`, `bash tests/run-offline.sh --list > /Users/johnss51/.cache/hyperpowers/offline-split/round-two/all.txt`, then `grep -x 'tests/sdd/test-sdd-state.sh' all.txt > state.txt` and `grep -vx 'tests/sdd/test-sdd-state.sh' all.txt > rest.txt` in that directory.
Expected: `state.txt` has one line, and `rest.txt` one line fewer than `all.txt`.

- [ ] **Step 2: Run the state suite, then the rest**

Outside the sandbox, each as a tracked job, one after the other: `bash /Users/johnss51/.cache/hyperpowers/offline-split/run-list.sh <root> /Users/johnss51/.cache/hyperpowers/offline-split/round-two/state.txt /Users/johnss51/.cache/hyperpowers/offline-split/round-two/logs-state`, then `bash /Users/johnss51/.cache/hyperpowers/offline-split/run-list.sh <root> /Users/johnss51/.cache/hyperpowers/offline-split/round-two/rest.txt /Users/johnss51/.cache/hyperpowers/offline-split/round-two/logs-rest`.
Expected: both report every suite passing. A suite that fails under load and passes when rerun alone (the dispatch-guard benchmark, show-forge's positive control) counts as passing; name it in the report with both runs' output.
