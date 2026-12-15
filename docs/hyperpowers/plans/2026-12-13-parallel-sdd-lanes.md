# Parallel SDD Lanes Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use hyperpowers:subagent-driven-development (recommended) or hyperpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. A correction added during execution that alters one of the spec's decisions names it: `Correction (<date>), decision <N> (<title>):`.

**Spec:** docs/hyperpowers/specs/2026-12-13-parallel-sdd-lanes-design.md

**Goal:** An SDD controller on Claude Code runs up to two independent tasks' whole pipelines side by side, each in its own Claude Code worktree, merges each into the feature branch on approval, asks the human partner's questions beside the other lane's dispatch, and recovers both lanes after a compaction; shown by a 10-session campaign and a 10-session regression rerun.

**Architecture:** Stage 1 extends `sdd-state`: `status` gains `head=`, `worktree=` and the new `newest=` kinds (Task 1), a new `merge` subcommand (Task 2) and a new `restart` subcommand (Task 3); Task 4 checks that two per-task Codex rounds can run at once from two worktrees. Stage 2 writes the skill text: a new step file `lanes.md` and the `SKILL.md` changes (Task 5), Setup, the task loop and the implementer prompt (Task 6), the fix loop, completion and Finish (Task 7), the site pages (Task 8). Stage 3 measures it with the scenario, check, launcher and tally built by `docs/hyperpowers/plans/2026-12-13-parallel-sdd-lanes-evals.md`, which finishes before this plan starts.

**Tech Stack:** bash (`sdd-state`, `sdd-common.sh`, the state suites), Markdown skill text, quorum campaigns in `evals/`.

## Global Constraints

- The evals plan `docs/hyperpowers/plans/2026-12-13-parallel-sdd-lanes-evals.md` is finished and merged into the evals clone's `main` before this plan starts: `scenarios/sdd-parallel-lanes`, `src/cli/check-lane-sequence.ts` and `evidence/2026-12-13-parallel-sdd-lanes/{launch.sh,tally.py}` exist there.
- Lane dispatch descriptions: every Agent call of a lane has `description` `Task <N> <role>`, role one of `implementer`, `review`, `fix`, `re-review`, `integration` (the evals check reads this).
- Lane mode line: Setup's last ledger line is `session <sid>: setup complete lanes=2` or `session <sid>: setup complete lanes=1`; the fallback line is `session <sid>: lanes=1 fallback <reason>`; the opt-out line in a plan's Global Constraints is exactly `SDD lanes: serial`.
- Ledger line shapes (spec sections 3, 5, 6, 7): `Task <N>: dispatch <implementer|fix|integration> report=<report file>`; `head=<sha>` as its own word on `report`, `fix round` and `trivial fix` lines; `Task <N>: merged <head7> into <feature7> (ff|merge|found)`; `Task <N>: merge conflict <head7> onto <feature7>`; `Task <N>: question report=<report file> <one line>`; `Task <N>: answer <one line>`; `Task <N>: BLOCKED <one line>` (the existing `Task <N>: BLOCKED at cap — ...` also reads as blocked); `Task <N>: ruling <one line>`; `Task <N>: restart base=<sha>`.
- `status` task line order: `task N: base=<sha> tier=<tier>[ head=<sha>][ worktree=<encoded path>] newest=<kind>`; `newest=` stays the last field, so existing readers of the last field keep working.
- At most two lanes. Lanes run only on Claude Code with `run_in_background` on the Agent tool.
- `SKILL.md` of subagent-driven-development stays under 19,000 characters, and every step file, `lanes.md` included, under 17,000 (decision record 2026-11-11, `tests/sdd/test-sdd-layout.sh`).
- Evidence directory: `evals/evidence/2026-12-13-parallel-sdd-lanes/`, with run copies under `lanes-runs/` and `regression-runs/`, committed in hyperpowers-evals by the steps of `evals/evidence/README.md:26-78`.
- Campaign arm: `/Users/johnss51/.cache/hyperpowers/parallel-lanes-eval/arm`, a detached worktree of this repository at the feature branch head after Task 9. Worktree add and remove run outside the Bash sandbox.
- Bars (spec, Testing): lanes arm, of 10 non-void runs: `paired` at least 8, `overlap` at least 7, `question` at least 7, `refill` at least 7, `end` at least 9. Regression arm, of 10 non-void runs: `list` at least 9, `inprogress` at least 7. A void run (`evals/docs/scenario-authoring.md` §5) is replaced, at most 3 replacements per arm. A missed bar holds the release.
- No dollar figures and no organization details in any committed file (decision record 2026-11-05).
- **Merge-expected files:** `tests/sdd/test-sdd-contract.sh`

## Review Focus

- A `report=` path in a `dispatch` line that points outside the plan's workspace: `status` never reads it, and prints no `worktree=` from it. Task 1 tests it.
- A `merge` run from the controller's worktree while it sits on another branch or a detached HEAD: refused, nothing merged. Task 2 tests it.
- `merge` run twice after a crash between the branch update and the ledger write: the second records `found` and makes no commit. Task 2 tests it.
- A batch's second member merged with the same head: `found`, no commit, and `done` for both members with the shared range. Task 2 tests it.
- `restart` on a task whose interrupted implementer registered a worktree in its report file: refused. Task 3 tests it.

## Grounding

- `skills/subagent-driven-development/scripts/sdd-state:1-27` (header, usage lines, exit codes), `:42-55` (`usage`), `:104-118` (`code_repo_arg`), `:139-150` (`plan_line_of`, `plan_field`), `:155-165` (`take_lock_or_busy`, `ledger_ready`), `:338-351` (`start_info`, the newest-kind awk), `:353-409` (`cmd_start`), `:411-447` (`cmd_done`), `:459-526` (`plan_state`, which builds each `task N:` line at `:502`), `:528-534` (`cmd_status`), `:929-937` (the dispatch) (Tasks 1-3).
- `skills/subagent-driven-development/scripts/sdd-state:200-202,236-238`: the `HYPERPOWERS_TEST_WRITER_AT` test seam pattern (Task 2).
- `skills/subagent-driven-development/scripts/sdd-common.sh:134` (`hp_ledger_append`), `:169` (`hp_ledger_records`), `:471` (`hp_lock`), `:523` (`hp_unlock`), `:550` (`hp_contained`) (Tasks 1-3).
- `tests/sdd/state/test-status.sh:1-32` and `tests/sdd/state/test-start-done.sh:1-30`: a state suite's shape; `tests/sdd/state/lib.sh:29-30,40-41,49-68,83`: `pass`/`fail`, `run_state`, `run_sdd_dir`, `mkplan`, `PLAN_INDEP`, `fixture`, `count`, `state_suite_status` (Tasks 1-3).
- `tests/claude-code/test-sdd-dir-path.sh:157-175`: the review-package cases (Task 3).
- `skills/requesting-code-review/scripts/gate-run:1-40`: a round's arguments and its one output line (Task 4).
- `skills/subagent-driven-development/SKILL.md:56-90` (process list and step table), `:95` (the one-implementer rule); `tests/sdd/test-sdd-layout.sh:10,56-73,75-77` (step files, rules stated once, step-table names); `tests/sdd/test-sdd-contract.sh:965-971` (step-table assertions) (Task 5).
- `skills/subagent-driven-development/setup.md:92-99` (deps quoting and the overlap check), `:149-151` (setup complete); `task-loop.md:44-86` (take a task, BASE), `:127-134` (implementer line), `:142-176` (handle the report, covering command); `implementer-prompt.md:16,49-55`; `tests/sdd/test-sdd-contract.sh:263` (the in-flight assertion) (Task 6).
- `skills/subagent-driven-development/fix-loop.md:66-83` (a fix round), `:131-136` (the fix round line), `:138-175` (de-minimis and rule-4 fixes), `:180-184` (the breaker); `fix-subagent-prompt.md:27-42`; `review-and-complete.md:121-140` (complete the task); `final-and-finish.md:94-133` (Finish) (Task 7).
- `docs/site/advanced/sdd-internals.md:1-4` and `docs/site/skills/subagent-driven-development.md`: the site pages to re-read; `grep -l "^sources:.*skills/subagent-driven-development" docs/site/*.md docs/site/*/*.md` lists 15 pages (Task 8).
- `evals/evidence/2026-12-10-sdd-todo-list/README.md` and its `logs/`, `*-runs/` layout: a finished campaign's evidence directory (Task 11).
- `docs/hyperpowers/2026-12-10-sdd-todo-list-eval-evidence.md`: an evidence note's layout, citing evals evidence paths (Task 12).

---

## Stage 1: State

### Task 1: `status` fields for lanes

**Risk tier:** high — sdd-state's `status` output is what the controller recovers from after a compaction

**Depends on:** none

**Files:**
- Modify: `skills/subagent-driven-development/scripts/sdd-state:338-351,459-526`
- Create: `tests/sdd/state/test-lanes-status.sh`

**Interfaces:**
- Produces: `status` task lines in the Global Constraints order; `newest=` values `dispatch`, `merged`, `conflict`, `question`, `answer`, `blocked`, `ruling` beside today's; `head=` is the newest `head=<hex>` word among the task's records; `worktree=` comes from the task's newest implementer line's `worktree <path>` when the ledger has a `setup complete lanes=2` line, else, when the task has no implementer line, from the first line `worktree=<path>` of the report file its newest `dispatch` line names, read only when that file is inside the workspace (`hp_contained "$ROOT" <relative path>`).

**Mirror:** `tests/sdd/state/test-status.sh:8-21`

- [ ] **Step 1: Write the failing tests**

`tests/sdd/state/test-lanes-status.sh`, on a `PLAN_INDEP` fixture with Task 2 started and the setup line `session s1: setup complete lanes=2` appended:
- each kind: after appending `Task 2: dispatch implementer report=$ws/reports/task-2-report.md`, `Task 2: merged aaaaaaa into bbbbbbb (ff)`, `Task 2: merge conflict aaaaaaa onto bbbbbbb`, `Task 2: question report=$ws/reports/task-2-report.md which currency`, `Task 2: answer EUR`, `Task 2: BLOCKED at cap — x`, `Task 2: BLOCKED the plan is wrong`, `Task 2: ruling split it`, one at a time, the task line's last field is `newest=dispatch`, `newest=merged`, `newest=conflict`, `newest=question`, `newest=answer`, `newest=blocked`, `newest=blocked`, `newest=ruling`;
- head: after `Task 2: report DONE head=<40-hex A> all green`, the line holds ` head=<A> `; after `Task 2: fix round 1/5 head=<40-hex B> (1 addressed, 0 declined, 0 open — x; commits aaaaaaa..bbbbbbb)`, ` head=<B> `;
- worktree from the implementer line: `Task 2: implementer a1 (model m, session s1, worktree /w/lane2, branch worktree-agent-a1)` gives ` worktree=/w/lane2 `; the same line in a ledger without `lanes=2` prints no `worktree=`;
- worktree from the registration: a `dispatch` line naming `$ws/reports/task-2-report.md` whose file starts `worktree=/w/lane2b` and `branch=worktree-agent-b`, and no implementer line, give ` worktree=/w/lane2b ` and `newest=dispatch`; a `dispatch` line naming `/tmp/elsewhere.md` holding a registration prints no `worktree=`;
- order: the full line equals `task 2: base=<base> tier=none head=<B> worktree=/w/lane2 newest=<kind>` exactly.

- [ ] **Step 2: Run them to see them fail**

Run: `bash tests/sdd/test-sdd-state.sh lanes-status`
Expected: FAIL on the new kinds and fields.

- [ ] **Step 3: Extend `start_info` and the task line in `plan_state`**

`start_info` maps the new record kinds (`is(r, "dispatch")`, `is(r, "merged")`, `is(r, "merge conflict")` to `conflict`, `is(r, "question")`, `is(r, "answer")`, `is(r, "BLOCKED")` to `blocked`, `is(r, "ruling")`) and returns the newest `head=` word and the worktree inputs beside base, tier and kind; `plan_state` writes them in the Global Constraints order. Lines that are none of these leave the newest kind as it was, as today.

- [ ] **Step 4: Run the new and existing state suites**

Run: `bash tests/sdd/test-sdd-state.sh`
Expected: `STATUS: PASSED`, `test-status.sh` unchanged.

- [ ] **Step 5: Commit**

```bash
git add skills/subagent-driven-development/scripts/sdd-state tests/sdd/state/test-lanes-status.sh
git commit -m "feat: sdd-state status reports lane head, worktree and new record kinds"
```

### Task 2: `sdd-state merge`

**Risk tier:** high — writes the feature branch and a durable ledger record under the lock

**Depends on:** Task 1

**Files:**
- Modify: `skills/subagent-driven-development/scripts/sdd-state:1-27,42-55,929-937` and a new `cmd_merge`
- Create: `tests/sdd/state/test-merge.sh`

**Interfaces:**
- Consumes: `plan_line_of`, `plan_field … integration`, `start_info`'s base, `hp_plan_graph --titles` for the title.
- Produces: `sdd-state merge PLAN_FILE N --head <sha> [--code-repo DIR]`. Outputs and exits: `status=merged task=N head=<feature sha> mode=ff|merge|found` (0); `status=merged task=N already=1` (0); `status=conflict task=N` (1); `status=error` with git's first stderr line on stderr (2); `status=wrong-branch expected=<integration> actual=<branch|detached>` (2); `status=dirty` (2); `status=not-descendant task=N` (2); `status=not-started task=N` (4); `busy` (3); `wrong-repo` (9). The header's exit list gains `1 conflict (merge)`.

**Mirror:** `cmd_done` at `sdd-state:411-447` for argument parsing, the lock and the ledger append.

- [ ] **Step 1: Write the failing tests**

`tests/sdd/state/test-merge.sh`, on a fixture with Task 1 and Task 2 started at base `B` and lane commits made on side branches (`git -C "$r" checkout -q -b lane1 B`, commit, back to `main`):
- fast-forward: `merge docs/plan.md 1 --head <lane1 head>` with `main` at `B` prints `status=merged task=1 head=<lane1 head> mode=ff`, `main` equals the lane head, and the ledger has `Task 1: merged <head7> into <head7> (ff)`;
- merge commit: then `merge docs/plan.md 2 --head <lane2 head>` prints `mode=merge`, `main`'s new commit has two parents and subject `merge Task 2: B`;
- found: a third call for Task 2 with the same head prints `status=merged task=2 already=1`; with the `merged` line removed from the ledger, the call prints `mode=found`, makes no commit and appends `(found)`;
- crash seam: with `HYPERPOWERS_TEST_WRITER_AT=merge-after-update`, the call exits 2 after `main` moved and before the ledger line; the next call without the seam prints `mode=found`;
- batch: Tasks 3 and 4 started together and sharing one lane head: the first `merge` prints `mode=ff` or `merge`, the second `mode=found`, and `done --commits <B7>..<head7>` succeeds for both;
- conflict: two lanes editing the same line: the second merge prints `status=conflict task=N`, exits 1, `git status --porcelain` is empty, `main` is unchanged, and the ledger has `Task N: merge conflict <head7> onto <main7>`;
- hook error: with an executable `.git/hooks/pre-merge-commit` that exits 1, a merge that needs a commit prints `status=error`, exits 2, `main` is unchanged and the worktree is clean;
- refusals, each changing nothing: on another branch (`status=wrong-branch expected=main actual=other`), detached (`actual=detached`), a modified tracked file (`status=dirty`), a task never started (`status=not-started task=5`, exit 4), a head that does not descend from the base (`status=not-descendant task=1`).

- [ ] **Step 2: Run them to see them fail**

Run: `bash tests/sdd/test-sdd-state.sh merge`
Expected: FAIL, unknown subcommand.

- [ ] **Step 3: Implement `cmd_merge`**

Under the lock, in the code repository: refuse as listed; answer `already=1` when a `Task <N>: merged` record exists; record `found` when `git merge-base --is-ancestor <head> HEAD`; fast-forward (`git merge --ff-only`) when HEAD is an ancestor of `<head>` (the base, or a feature head an integration round merged in); otherwise `git merge --no-ff -m "merge Task N: <title>" <head>`. A failed merge with unmerged paths (`git diff --name-only --diff-filter=U` non-empty) is a conflict: `git merge --abort`, conflict line, exit 1. Any other failure: `git merge --abort` when `MERGE_HEAD` exists, confirm HEAD is unchanged, `status=error`, exit 2. The seam `merge-after-update` exits 2 between a successful merge and the ledger append.

- [ ] **Step 4: Run the state suites**

Run: `bash tests/sdd/test-sdd-state.sh`
Expected: `STATUS: PASSED`.

- [ ] **Step 5: Commit**

```bash
git add skills/subagent-driven-development/scripts/sdd-state tests/sdd/state/test-merge.sh
git commit -m "feat: sdd-state merge integrates an approved lane"
```

### Task 3: `sdd-state restart`, the lane range and review-package

**Risk tier:** high — changes the base every later command reads for a task

**Depends on:** Task 2

**Files:**
- Modify: `skills/subagent-driven-development/scripts/sdd-state` (header, `usage`, `start_info`, a new `cmd_restart`, the dispatch)
- Create: `tests/sdd/state/test-restart.sh`
- Modify: `tests/claude-code/test-sdd-dir-path.sh` (after `:175`)

**Interfaces:**
- Consumes: Task 1's record kinds and registration reading.
- Produces: `sdd-state restart PLAN_FILE N [--code-repo DIR]`: appends `Task <N>: restart base=<code repo HEAD>`, prints `status=restarted task=N base=<sha>` (0); refuses `status=not-started task=N` (4) and `status=has-work task=N` (2) when the task has a `report` record, a `head=` word, an implementer line with a worktree, or a `dispatch` line whose report file (inside the workspace) holds a `worktree=` registration. `start_info`'s base is the newest `restart` record's when one exists, so `status`, `start` with `resumed=1` and `done` without `--commits` use it.

**Mirror:** `cmd_done` at `sdd-state:411-447`.

- [ ] **Step 1: Write the failing tests**

`tests/sdd/state/test-restart.sh`:
- a started task with only its start line: after a commit on `main`, `restart docs/plan.md 1` prints `status=restarted task=1 base=<new HEAD>`, `status`'s line shows `base=<new HEAD>`, `start` prints `resumed=1` with that base, and `done` without `--commits` records `(commits <new7>..<head7>)`;
- refusals: after `Task 1: report DONE head=<sha> x`, `status=has-work task=1`; with an implementer line naming a worktree, the same; with a `dispatch` line whose workspace report file starts `worktree=/w/x`, the same; a task never started, `status=not-started task=2`, exit 4;
- the lane range: with Task 1 merged into `main` and `main` moved past Task 2's base, `done docs/plan.md 2 --commits <base7>..<lane2 head7>` prints `status=done task=2`.

In `tests/claude-code/test-sdd-dir-path.sh`: `review-package` given a BASE and a HEAD on a branch that is not checked out writes a package whose `git log` section lists the lane's commits.

- [ ] **Step 2: Run them to see them fail**

Run: `bash tests/sdd/test-sdd-state.sh restart` and `bash tests/claude-code/test-sdd-dir-path.sh`
Expected: `restart` fails (unknown subcommand); the review-package case is expected to pass already (it reads commit ids); if it fails, report it, since the spec relies on it.

- [ ] **Step 3: Implement `cmd_restart` and the base rule**

- [ ] **Step 4: Run the suites**

Run: `bash tests/sdd/test-sdd-state.sh` and `bash tests/claude-code/test-sdd-dir-path.sh`
Expected: `STATUS: PASSED` and every case passing.

- [ ] **Step 5: Commit**

```bash
git add skills/subagent-driven-development/scripts/sdd-state tests/sdd/state/test-restart.sh tests/claude-code/test-sdd-dir-path.sh
git commit -m "feat: sdd-state restart gives a fallen-back task a fresh base"
```

### Task 4: Two per-task Codex rounds at once

**Risk tier:** low — a probe whose only repository change is an evidence file in the evals repository; its result decides whether Stage 2 proceeds

**Depends on:** none

**Files:**
- Create (evals): `evidence/2026-12-13-parallel-sdd-lanes/gate-pair-probe.txt`

**Interfaces:**
- Produces: the probe record Task 12 cites. Spec assumption: two `gate-run` rounds started together from two worktrees each review their own range and do not disturb each other.

- [ ] **Step 1: Make two worktrees with one commit each**

Outside the sandbox: `git worktree add --detach <cache>/gate-pair/a HEAD` and `.../b HEAD` under `/Users/johnss51/.cache/hyperpowers/parallel-lanes-eval/`; in each, one commit changing a different doc line (a: `docs/testing.md`, b: `README.md`), also made outside the sandbox (a sandboxed commit fails with `index.lock: Operation not permitted` in a worktree made with `git worktree add`). Expected: two clean worktrees, each one commit ahead of the shared base.

- [ ] **Step 2: Run both rounds at once**

Get `codexPath` from `skills/requesting-code-review/scripts/codex-preflight` (outside the sandbox). For each worktree, set up a task gate as `skills/requesting-code-review/gate-setup.md` says: a gate directory from `codex-review-dir`, `gate-round` for its round, and one lens (`correctness`) whose prompt file is built as `gate-lenses.md` and `recipe-code.md` say for a task gate, with its required `Coverage:` section. Allocate two tracked jobs in the foreground, `scripts/tracked-job new PLAN_FILE gate-pair-a --budget-ms 1500000` and the same for `gate-pair-b` (from `skills/subagent-driven-development/`). Then send one message holding both `tracked-job run <jobdir> -- bash -c 'cd <worktree> && exec bash /Users/johnss51/Development/agents/hyperpowers/skills/requesting-code-review/scripts/gate-run --gate task --gate-dir <dir> --round 1 --prompt correctness=<prompt file> --base <base> --codex-path <codexPath> --budget 1200'` calls through the background option, outside the sandbox, and block on `tracked-job wait <jobdir> --max-ms 540000` for each job in turn (tool timeout 600000 ms), repeated only while it prints `running`, handling its other answers as `task-loop.md` says. Expected: both waits print `exited code=0`; each job's `out.log` holds one `gate-run: round=1 lenses=1 ...` line, neither says `verdict=incomplete`, and each round's verdicts file names only its own worktree's changed file.

- [ ] **Step 3: Record and clean up**

Write both verdict lines, the files each round's findings and `Coverage:` section named, and the two run times (from each verdicts file's mtime and the launch time) into `gate-pair-probe.txt`; commit it in `evals/` (`evidence: two per-task Codex rounds at once`, after `scripts/dollar-scan --staged -- evidence/2026-12-13-parallel-sdd-lanes` prints `hits: 0`). Remove both worktrees outside the sandbox. A round that reviewed the other's file, or an `incomplete` verdict caused by the other round, stops the plan: report it to your human partner as BLOCKED with the record's path.

## Stage 2: Skill text

### Task 5: `lanes.md` and the controller

**Risk tier:** high — skill text that makes the controller run two tasks concurrently

**Depends on:** Task 3, Task 4

**Files:**
- Create: `skills/subagent-driven-development/lanes.md`
- Modify: `skills/subagent-driven-development/SKILL.md:56-90,95`
- Modify: `tests/sdd/test-sdd-layout.sh:10,56-73`, `tests/sdd/test-sdd-contract.sh:965-971` (and new assertions)

**Interfaces:**
- Produces: `lanes.md`, which every other step file links for lane mode; the `SKILL.md` rule text `At most two tasks run at once in this session, and only when Setup recorded \`lanes=2\``, which replaces the one-implementer rule.

- [ ] **Step 1: Write the failing contract and layout assertions**

`test-sdd-layout.sh`: `STEPS` gains `lanes.md`; the rules-stated-once list replaces `One implementer at a time in this session` with `At most two tasks run at once in this session`. `test-sdd-contract.sh` asserts:
- `SKILL.md` step-table rows, verbatim: `| a started task's newest line is \`dispatch\` (\`newest=dispatch\`), \`question\`, \`answer\` or \`blocked\` | [lanes.md](lanes.md) |`, `| its newest line is a \`merged\` line (\`newest=merged\`) | [review-and-complete.md](review-and-complete.md) |`, `| its newest line is a \`merge conflict\` line (\`newest=conflict\`) or a \`ruling\` line | [fix-loop.md](fix-loop.md) |`, and the sentence `With two started tasks, read the table once for each.`;
- `lanes.md` holds: `SDD lanes: serial`; `setup complete lanes=2`; `isolation: "worktree"`; `Task <N> <role>`; `Task <N>: dispatch <implementer|fix|integration> report=<report file>`; `scripts/sdd-state merge PLAN_FILE N --head <sha>`; `scripts/sdd-state restart PLAN_FILE N`; `A ruling never triggers a dispatch on its own.`; `A checkpoint task runs alone`.

- [ ] **Step 2: Run them to see them fail**

Run: `bash tests/sdd/test-sdd-layout.sh` and `bash tests/sdd/test-sdd-contract.sh`
Expected: FAIL on `lanes.md` and the new rows.

- [ ] **Step 3: Write `lanes.md`**

Its sections follow the spec: when lanes run (the `lanes=` line, the fallback line); the loop (spec section 4: Codex jobs first, then one message with every lane's dispatches and any widget, merges and `done` one at a time, refill from `next`); the lane's worktree (section 2: the implementer with `isolation: "worktree"`, later dispatches without it in that worktree, every checkout-sensitive controller step there); dispatch lines and the `Task <N> <role>` description; recording `head=` and the ancestry check (`git merge-base --is-ancestor <previous lane head> <reported head>`) before the review package; merging (section 3, with every `merge` answer and what the controller does with it); questions and rulings (section 6); failures (section 7, `restart`); a batch takes one lane; a checkpoint runs alone; both running tasks are marked in progress in the todo list. Under 17,000 characters, in the voice of the other step files. It does not repeat the `SKILL.md` rule sentence: the layout test requires each rule to appear once, in `SKILL.md`.

- [ ] **Step 4: Change `SKILL.md`**

Replace the rule at `:95` with: `At most two tasks run at once in this session, and only when Setup recorded \`lanes=2\` ([lanes.md](lanes.md)); otherwise one implementer at a time. Never run a second controller session on the plan while this one is live.` Add the three rows and the sentence above to the step table, and `lanes.md` to the process list at step 2. Keep it under 19,000 characters.

Correction (2026-12-14): a batch in one lane starts several tasks, so the rule counts lanes. Its text is `At most two lanes run at once in this session (a batch is one lane), and only when Setup recorded \`lanes=2\` ([lanes.md](lanes.md)); otherwise one implementer at a time. Never run a second controller session on the plan while this one is live.`, and the layout test's rules-stated-once entry is `At most two lanes run at once in this session`.

- [ ] **Step 5: Run the tests**

Run: `bash tests/sdd/test-sdd-layout.sh`, `bash tests/sdd/test-sdd-contract.sh`, `bash tests/run-quick.sh`
Expected: `ALL PASS` for both; the quick check passes with no map doubt (`lanes.md` matches `skills/subagent-driven-development/*.md`).

- [ ] **Step 6: Commit**

```bash
git add skills/subagent-driven-development/lanes.md skills/subagent-driven-development/SKILL.md tests/sdd/test-sdd-layout.sh tests/sdd/test-sdd-contract.sh
git commit -m "feat: SDD lanes step file and controller rule"
```

### Task 6: Setup, the task loop and the implementer prompt

**Risk tier:** high — turns on concurrent dispatch and adds `git reset --hard` to the implementer prompt

**Depends on:** Task 5

**Files:**
- Modify: `skills/subagent-driven-development/setup.md:92-99,149-151`, `task-loop.md:44-86,127-134,142-176`, `implementer-prompt.md:16,49-55`
- Modify: `tests/sdd/test-sdd-contract.sh`

**Interfaces:**
- Consumes: `lanes.md` (Task 5); `status` fields (Task 1).
- Produces: Setup's `lanes=` decision; the implementer prompt's lane block.

- [ ] **Step 1: Write the failing contract assertions**

- `setup.md`: the four conditions of spec section 1, and `append \`session <sid>: setup complete lanes=<1|2>\``;
- `task-loop.md`: `In lane mode (\`lanes=2\`), take and dispatch tasks as [lanes.md](lanes.md) says`; the report line `Task <N>: report <status> head=<sha> <one line>` in lane mode; `rerun the covering command in the lane's worktree`;
- `implementer-prompt.md`: a lane block holding `git reset --hard [LANE_HEAD]`, `git rev-parse HEAD`, `write \`worktree=<path>\` and \`branch=<name>\` as the first two lines of your report file before any edit`, and `[WORKTREE_SETUP]`.

- [ ] **Step 2: Run them to see them fail**

Run: `bash tests/sdd/test-sdd-contract.sh`
Expected: FAIL on the new assertions.

- [ ] **Step 3: Write the text**

Setup decides `lanes=` after the overlap check and writes it in its last line. The task loop points lane mode to `lanes.md` and adds `head=` to the report line; serial text stays as it is. The implementer prompt's lane block is marked "lane dispatches only".

- [ ] **Step 4: Run the tests**

Run: `bash tests/sdd/test-sdd-contract.sh`, `bash tests/sdd/test-sdd-layout.sh`, `bash tests/run-quick.sh`
Expected: all pass.

- [ ] **Step 5: Commit**

```bash
git add skills/subagent-driven-development/setup.md skills/subagent-driven-development/task-loop.md skills/subagent-driven-development/implementer-prompt.md tests/sdd/test-sdd-contract.sh
git commit -m "feat: SDD Setup decides lanes; lane dispatch in the task loop"
```

### Task 7: The fix loop, completion and Finish

**Risk tier:** high — governs merging into the feature branch and removing worktrees and branches

**Depends on:** Task 5

**Files:**
- Modify: `skills/subagent-driven-development/fix-loop.md:66-83,131-136,138-175 (the rule-4 line at :175),180-184`, `fix-subagent-prompt.md:27-42`, `review-and-complete.md:121-140`, `final-and-finish.md:94-133`
- Modify: `tests/sdd/test-sdd-contract.sh`

**Interfaces:**
- Consumes: `merge` and `restart` (Tasks 2-3); `lanes.md` (Task 5).

- [ ] **Step 1: Write the failing contract assertions**

- `fix-loop.md`: in lane mode the fix round line carries `head=<sha>`, and so does the rule-4 line, `Task <N>: trivial fix (rule 4) controller-applied (de minimis): <finding one-liners>; commit <a7> head=<sha>`, the head after the controller's commit in the lane's worktree; `an integration fix round` after `newest=conflict`; at a `ruling` line `carry out the ruling as the breaker says`;
- `fix-subagent-prompt.md`: a lane block holding `confirm that \`git rev-parse HEAD\` in [LANE_WORKTREE] equals [LANE_HEAD]` and `report BLOCKED and change nothing`;
- `review-and-complete.md`: in lane mode `run \`scripts/sdd-state merge PLAN_FILE N --head <sha>\` before \`done\``, `done` takes `--commits <base7>..<head7>` from the lane, and the lane's worktree and branch are removed outside the sandbox after `done`;
- `final-and-finish.md`: before `scripts/sdd-state finish`, remove each worktree the plan's implementer lines name that still exists, with its branch, after checking the feature branch contains the branch's head; `never select worktrees by name pattern`.

- [ ] **Step 2: Run them to see them fail**

Run: `bash tests/sdd/test-sdd-contract.sh`
Expected: FAIL on the new assertions.

- [ ] **Step 3: Write the text**

Each change is a lane-mode paragraph beside the serial text, which stays unchanged.

- [ ] **Step 4: Run the tests**

Run: `bash tests/sdd/test-sdd-contract.sh`, `bash tests/sdd/test-sdd-layout.sh`, `bash tests/run-quick.sh`
Expected: all pass.

- [ ] **Step 5: Commit**

```bash
git add skills/subagent-driven-development/fix-loop.md skills/subagent-driven-development/fix-subagent-prompt.md skills/subagent-driven-development/review-and-complete.md skills/subagent-driven-development/final-and-finish.md tests/sdd/test-sdd-contract.sh
git commit -m "feat: SDD lane merge, integration rounds, rulings and worktree cleanup"
```

### Task 8: The site pages

**Risk tier:** low — documentation of behaviour Tasks 1-7 define

**Depends on:** Task 6, Task 7

**Files:**
- Modify: `docs/site/advanced/sdd-internals.md`, `docs/site/skills/subagent-driven-development.md`, and any other page the grep below shows stale

- [ ] **Step 1: Find stale text**

Run: `grep -n -i -E "one implementer|one task at a time|per-task branch|merge-back|second controller" docs/site/*.md docs/site/*/*.md`
Expected: a list of lines to re-read beside the 15 pages whose `sources:` include the SDD skill.

- [ ] **Step 2: Update the pages**

`sdd-internals.md` gains a section on lanes (when they run, the worktree, merge, the new ledger lines and `status` fields); the skill page says two tasks may run at once. Leave every `source-digest:` alone.

- [ ] **Step 3: Check the docs**

Run: `bash tests/docs/docs-check.sh`
Expected: exit 0; stale-digest warnings are expected and left for the release step.

- [ ] **Step 4: Commit**

```bash
git add docs/site
git commit -m "docs: site pages describe SDD lanes"
```

### Task 9: Verify Stages 1 and 2

**Risk tier:** low — runs the existing checks; changes nothing

**Depends on:** Task 8

**Files:** none

- [ ] **Step 1: The quick check and the SDD suites**

Run: `bash tests/run-quick.sh`, `bash tests/sdd/test-sdd-state.sh`, `bash tests/sdd/test-sdd-layout.sh`, `bash tests/sdd/test-sdd-contract.sh`, `bash tests/hooks/test-sdd-stop-guard.sh`, `bash tests/hooks/test-sdd-dispatch-guard.sh`
Expected: every one passes.

## Stage 3: Evidence

### Task 10: Smoke run in an eval session

**Risk tier:** low — runs a live session and commits its log as evidence; changes no code

**Depends on:** Task 9

**Files:**
- Create (evals): `evidence/2026-12-13-parallel-sdd-lanes/smoke/lanes-1.log`, `smoke/launch.out`

**Interfaces:**
- Consumes: the evals plan's `launch.sh` (with its `LAUNCH_LOG_DIR` seam) and `tally.py`.
- Produces: the arm worktree Task 11 uses. Spec assumption: in an eval session, an `isolation: "worktree"` dispatch makes and keeps a worktree, and a later dispatch without `isolation` commits in it.

- [ ] **Step 1: Create the arm**

Outside the sandbox: `git worktree add --detach /Users/johnss51/.cache/hyperpowers/parallel-lanes-eval/arm <feature head>`. Expected: `git -C <arm> status --short` prints nothing.

- [ ] **Step 2: Run one lanes session**

From `evals/`, with `SUPERPOWERS_ROOT` exported to the arm and `LAUNCH_LOG_DIR` set to `evidence/2026-12-13-parallel-sdd-lanes/smoke` (so the smoke log stays out of `logs/`, which the tally reads), start `bash evidence/2026-12-13-parallel-sdd-lanes/launch.sh lanes <feature head> 1 > evidence/2026-12-13-parallel-sdd-lanes/smoke/launch.out 2>&1; echo $? > evidence/2026-12-13-parallel-sdd-lanes/smoke/launch.exit` in the background outside the sandbox, and block on `bash skills/finishing-a-development-branch/scripts/wait-exit <exit file> --max-ms 540000` (from the hyperpowers checkout), repeated while it prints `running`. Expected: `smoke/lanes-1.log` holds a `run-id:` line.

- [ ] **Step 3: Read the run**

From the run's transcript: an `Agent` call with `isolation: "worktree"` returned a worktree path, and a later lane dispatch without `isolation` committed in it (its report's `head=` is in that worktree's history). Expected: both hold. If not, stop and report BLOCKED to your human partner with the run id and what failed: the spec's lane mechanism does not hold in eval sessions.

- [ ] **Step 4: Commit the log in evals**

`git add evidence/2026-12-13-parallel-sdd-lanes/smoke/lanes-1.log evidence/2026-12-13-parallel-sdd-lanes/smoke/launch.out`, `scripts/dollar-scan --staged -- evidence/2026-12-13-parallel-sdd-lanes` printing `hits: 0`, commit `evidence: parallel SDD lanes smoke run`.

Correction (2026-12-14): the first smoke run (`sdd-parallel-lanes-claude-auto-20261215T030722Z-78ad`, evals c1527ebfff) confirmed the isolated dispatches, but no later lane dispatch ran, and the fixture's Task 2 text ("Ask your human partner before writing the formatter") let Setup's scan ask the price question before any dispatch, so the question and refill bars could not pass. Your human partner chose to fix the fixture first. In evals, the fixture's Task 2 now commits a `split_cents(cents: int) -> tuple[int, int]` helper (non-negative only) first, and only then writes `format_price` in the house price style that a shipped `inventory/style.py` records. That file leaves the price style undecided for the product owner, so the question comes up in the middle of the lane, after a commit, and the answer goes to a fresh implementer in the lane's worktree with no `isolation`. `design.md` drops the sentence that leaves the format to the human partner and says a negative amount raises `ValueError`. The story's scripted answers are unchanged. Then run Steps 2 to 4 again with first index 2 (`launch.sh lanes <feature head> 1 2`, log `smoke/lanes-2.log`), and commit `evidence: parallel SDD lanes smoke run 2`. If Step 3 still fails, report BLOCKED.

### Task 11: The campaign

**Risk tier:** low — runs the measurement and commits its evidence in hyperpowers-evals; changes no code

**Depends on:** Task 10

**Files:**
- Create (evals): `evidence/2026-12-13-parallel-sdd-lanes/lanes-runs/`, `regression-runs/`, `logs/lanes-*.log`, `logs/regression-*.log`, `tally.txt`

Correction (2026-12-14), decision 8 (Two plans and one campaign): smoke runs 1 and 2 (`smoke/lanes-1.log`, `smoke/lanes-2.log`; the second on the fixture from evals 91a00d58f1) both ran Tasks 1 and 2 as parallel lanes and passed paired, overlap and finished. In both, Setup's scan found the price question (from the plan text in run 1, from `inventory/style.py` in run 2) and asked it before the first dispatch, as setup.md requires. So the question never reached a lane, Task 2 never waited on it, and Task 3 never took a freed lane. Neither run needed a fix round. Your human partner chose to re-scope the campaign. The release bars are now `paired` at least 8, `overlap` at least 7 and `end` at least 9 for the lanes arm, and `list` at least 9 and `inprogress` at least 7 for the regression arm. `question` and `refill` are still tallied and reported, but they do not hold the release. The evidence note (Task 12) says they could not be reached in evals, and that the question relay, and a lane's later dispatch without `isolation`, are covered only by offline tests and skill text. Task 10 ends with the two smoke runs as its evidence. The arm stays at 8dd56e9e and is the `<feature head>` pin below, because every commit since then changes only this plan.

- [ ] **Step 1: Run 10 lanes sessions**

As Task 10 Step 2, with `launch.sh lanes <feature head> 10 1`. Expected: `exited code=0` and ten `run-id:` lines across `logs/lanes-*.log`.

- [ ] **Step 2: Run 10 regression sessions**

The same with `launch.sh regression <feature head> 10 1`.

- [ ] **Step 3: Tally and replace voids**

Run: `python3 evidence/2026-12-13-parallel-sdd-lanes/tally.py evidence/2026-12-13-parallel-sdd-lanes`. For each void run, launch a replacement with the next index, at most 3 per arm. Expected: each arm has 10 non-void runs. Save the final output to `tally.txt`.

- [ ] **Step 4: Copy the runs and commit in evals**

Copy each run's record and workspace into `lanes-runs/` or `regression-runs/` and follow `evals/evidence/README.md:26-78` steps 1-6, ending with `scripts/dollar-scan --staged -- evidence/2026-12-13-parallel-sdd-lanes` printing `hits: 0`. Commit in `evals/`: `evidence: parallel SDD lanes campaign`.

- [ ] **Step 5: Remove the arm**

Outside the sandbox, after a clean `git -C <arm> status --short`: `git worktree remove /Users/johnss51/.cache/hyperpowers/parallel-lanes-eval/arm`.

### Task 12: Evidence note and BACKLOG

**Risk tier:** low — documentation of measured results

**Depends on:** Task 11

**Files:**
- Create: `docs/hyperpowers/2026-12-13-parallel-sdd-lanes-eval-evidence.md`
- Modify: `BACKLOG.md` (the "Parallel development on the same machine" entry)

- [ ] **Step 1: Write the evidence note**

Each bar's count against its threshold from `tally.txt`, the void runs and why, the gate-pair probe (Task 4) and the smoke run (Task 10), each citing its path under `evals/evidence/2026-12-13-parallel-sdd-lanes/`. State plainly which bars passed and which missed; a missed bar holds the release.

- [ ] **Step 2: Update BACKLOG.md**

The "Parallel development" entry's status says item 1 shipped (or that it waits on the missed bars named in the note), and a new entry records the follow-up from the spec's Out of scope: rerun `sdd-compaction-reread` with a two-lane plan.

- [ ] **Step 3: Commit**

```bash
git add docs/hyperpowers/2026-12-13-parallel-sdd-lanes-eval-evidence.md BACKLOG.md
git commit -m "docs: parallel SDD lanes evidence note"
```
