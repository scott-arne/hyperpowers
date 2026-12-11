# SDD Todo List Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use hyperpowers:subagent-driven-development (recommended) or hyperpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. A correction added during execution that alters one of the spec's decisions names it: `Correction (<date>), decision <N> (<title>):`.

**Spec:** docs/hyperpowers/specs/2026-12-10-sdd-todo-list-design.md

**Goal:** During SDD the todo list holds exactly one todo per plan task, `Task N: <title>`, in run order, with status following the ledger and nothing else on it, shown by a control-versus-treatment campaign.

**Architecture:** A new `sdd-state todos` subcommand prints the list from the committed plan and the ledger (Task 2); setup.md, task-loop.md and checkpoint.md tell the controller to copy it (Task 3). Writing-skills' order holds: the control campaign on v6.24.2 runs first (Task 1, RED), the treatment campaign after the text change (Task 4, GREEN), and the evidence note reads both (Task 5). The campaigns use the scenario, check, launcher and tally built by `docs/hyperpowers/plans/2026-12-10-sdd-todo-list-evals.md`, which finishes before Task 1 starts.

**Tech Stack:** bash (sdd-state, sdd-common.sh, the state test suites), Markdown skill text, quorum campaigns in `evals/`.

## Global Constraints

- The evals plan `docs/hyperpowers/plans/2026-12-10-sdd-todo-list-evals.md` is finished and merged into the evals clone's `main` before Task 1: the scenario `scenarios/sdd-todo-list-mirrors-plan` and `evidence/2026-12-10-sdd-todo-list/{launch.sh,tally.py}` exist there.
- Evidence directory: `evals/evidence/2026-12-10-sdd-todo-list/`, with run copies under `control-runs/` (Task 1) and `treatment-runs/` (Task 4), committed in hyperpowers-evals by the steps of `evals/evidence/README.md:26-78`.
- Campaign arms: `/Users/johnss51/.cache/hyperpowers/sdd-todo-list-eval/arms/control`, a detached worktree of this repository at `b8e5f5db` (v6.24.2), and `.../arms/treatment`, a detached worktree at the feature branch head after Task 3. Worktree add and remove run outside the Bash sandbox.
- Bar: at least 9 of 10 non-void treatment runs `todo=pass` in `tally.py`. Control: 10 non-void runs, reported beside it. A void run (`evals/docs/scenario-authoring.md` §5) is replaced, at most 3 replacements per arm.
- `SKILL.md` of subagent-driven-development stays under 19,000 characters (decision record 2026-11-11).
- The ledger stays the progress record; todos mirror it (the sentence `todos mirror it, never replace it` stays in setup.md, asserted by `tests/sdd/test-sdd-contract.sh:283`).
- No dollar figures and no organization details in any committed file (decision record 2026-11-05).
- **Merge-expected files:** none

## Review Focus

- A done task out of plan order (a controller that ran Task 4 before Task 3): `todos` lists done tasks in the ledger's completion order, not plan order. Task 2 tests it.
- A title with backticks, colons and trailing spaces: printed verbatim, trailing whitespace removed. Task 2 tests it.
- A heading with no title (`### Task 2:`): `subject=Task 2`. Task 2 tests it.
- Tasks a checkpoint appends to the plan after setup: `todos` run again lists them in run order. Task 2 tests it.
- A plan whose graph does not parse, or a missing workspace: `todos` refuses as `status` does and prints no task line. Task 2 tests it.

## Grounding

- `skills/subagent-driven-development/scripts/sdd-common.sh:270-340`: `hp_plan_graph`, the single validator of the task heading grammar, with its `--meta` output variant at `:335-337` (Task 2).
- `skills/subagent-driven-development/scripts/sdd-state:450-496`: `plan_state`, which reads the authoritative plan blob and the ledger records and computes done, started and the frontier; `:497-521`: `status_args`, `cmd_status` and `cmd_next`; `:42-55`: `usage`; `:875-882`: the subcommand dispatch (Task 2).
- `skills/subagent-driven-development/scripts/sdd-state:182-207`: `authoritative_plan_blob`, which reads the current branch's committed plan before the first `start` (Task 2).
- `tests/sdd/state/test-next.sh:1-38` and `tests/sdd/state/test-next-invalid.sh:1-22`: a state suite's shape (`mkplan`, `run_state`, `pass`/`fail`, `state_suite_status`) and its refusal cases; `tests/sdd/state/lib.sh:45-66`: `mkplan` and `fixture` (Task 2).
- `tests/sdd/test-plan-stages.sh:34-37,64-70`: the `graph` helper that tests `hp_plan_graph` output variants (Task 2).
- `skills/subagent-driven-development/setup.md:105-108`: the current todo sentence; `task-loop.md:44-56`: `next` and `start`; `review-and-complete.md:138`: marking the todo complete; `checkpoint.md:13`: step 5, which adds a stage's tasks; `example-workflow.md:13`: `[Create todos for all tasks]` (Task 3).
- `tests/sdd/test-sdd-contract.sh:279-283,317-318,698-699`: the contract assertions on the todo text; `:6-23`: the file variables, `SDD_CHECKPOINT` among them (Task 3).
- `docs/site/advanced/sdd-internals.md:1-4` (sources include `skills/subagent-driven-development`) and `docs/site/skills/subagent-driven-development.md`: the site pages to re-read (Task 3).
- `evals/evidence/2026-11-10-sdd-dispatch-guard/launch.sh:1-30`: how a campaign arm is launched and logged (Tasks 1 and 4).
- `docs/hyperpowers/2026-11-30-workflow-audit-remediation-eval-evidence.md`: an evidence note's layout, citing evals evidence paths (Task 5).

---

### Task 1: Control campaign on v6.24.2

**Risk tier:** standard — runs the released skill through the evals scenario and commits the evidence in hyperpowers-evals; no code in this repository changes

**Depends on:** none

**Files:**
- Create (evals): `evidence/2026-12-10-sdd-todo-list/control-runs/`, `evidence/2026-12-10-sdd-todo-list/logs/control-*.log`, `evidence/2026-12-10-sdd-todo-list/tally-control.txt`

**Interfaces:**
- Consumes: `launch.sh` and `tally.py` from the evals plan's Task 4.
- Produces: `tally-control.txt`, the control arm's tally output, which Task 5 cites.

- [ ] **Step 1: Create the control arm**

Outside the sandbox: `git worktree add --detach /Users/johnss51/.cache/hyperpowers/sdd-todo-list-eval/arms/control b8e5f5db`. Expected: `git -C <arm> rev-parse HEAD` prints `b8e5f5db...` and `git -C <arm> status --short` prints nothing.

- [ ] **Step 2: Run 10 sessions**

From `evals/`, with `SUPERPOWERS_ROOT` exported to the arm, start `bash evidence/2026-12-10-sdd-todo-list/launch.sh control 10 > evidence/2026-12-10-sdd-todo-list/logs/control-launch.out 2>&1; echo $? > evidence/2026-12-10-sdd-todo-list/logs/control-launch.exit` in the background outside the sandbox, and block on `bash skills/finishing-a-development-branch/scripts/wait-exit <exit file> --max-ms 540000` (from the hyperpowers checkout), repeated while it prints `running`. Expected: `exited code=0` and ten `run-id:` lines across `logs/control-*.log`.

- [ ] **Step 3: Tally and replace voids**

Run: `python3 evidence/2026-12-10-sdd-todo-list/tally.py evidence/2026-12-10-sdd-todo-list`. For each void run, launch a replacement with the next index (`launch.sh control 1 11`, and so on, at most 3). Expected: `arm=control runs=<n> void=<v>` with `n - v = 10`. Save the final output to `tally-control.txt`.

- [ ] **Step 4: Copy the runs and commit in evals**

Copy each run's record and workspace into `control-runs/` and follow `evals/evidence/README.md:26-78` steps 1-6 (strip-runs, `.git` renames, `git add -f`, staged-tree check, `scripts/redact-costs`, `scripts/dollar-scan --staged` printing `hits: 0`). Commit in `evals/`: `evidence: SDD todo-list control campaign on v6.24.2`.

- [ ] **Step 5: Remove the control arm**

Outside the sandbox, after a clean `git -C <arm> status --short`: `git worktree remove /Users/johnss51/.cache/hyperpowers/sdd-todo-list-eval/arms/control`.

### Task 2: `sdd-state todos`

**Risk tier:** high — sdd-state takes the plan lock and its output is what the controller copies

**Depends on:** none

**Files:**
- Modify: `skills/subagent-driven-development/scripts/sdd-common.sh:270-340`
- Modify: `skills/subagent-driven-development/scripts/sdd-state` (`usage`, `plan_state`, a new `cmd_todos`, the dispatch)
- Create: `tests/sdd/state/test-todos.sh`
- Modify: `tests/sdd/test-plan-stages.sh` (one `--titles` case)

**Interfaces:**
- Produces: `hp_plan_graph --titles <file>` prints, per task in plan order, `task=<N> depends=<d> title=<text>`, `title=` last, `<text>` the heading after `### Task <N>: ` with trailing spaces and tabs removed (empty when the heading has none). Without the flag the output is unchanged; `--meta` is unchanged.
- Produces: `sdd-state todos PLAN_FILE [--code-repo DIR]`. On success, exit 0 and

  ```
  status=todos plan=<blob7> tasks=<n>
  task=<N> state=<done|started|open> subject=Task <N>: <title>
  ```

  one task line per task, `subject=Task <N>` when the title is empty. Refusals print only the status line, with `status`'s exit codes: `busy` 3, `no-workspace` 2, `invalid plan=<blob7>` 2, `wrong-repo expected=<root7>` 9, `error` 2. `--session` is a usage error, as for `status`.
- Order: done tasks in the order their `Task N: complete` lines appear in the ledger; then started tasks in plan order; then open tasks by repeatedly taking the first open task in plan order whose dependencies are all done, started or already placed.
- `plan_state` gains two globals and one option: `PLAN_BLOB`, the authoritative blob id; `COMPLETED_L`, the done tasks comma-separated in the order their `Task N: complete` lines appear in the `recs` snapshot it takes under the lock (no second ledger read); and, when called with a third argument `titles`, the title of each task in a map read from the same plan blob with `--titles` (never a second read of the branch). `DONE_L` keeps its plan order, so `status` output is unchanged.

- [ ] **Step 1: Write the failing tests**

`tests/sdd/test-plan-stages.sh`: add `graph --titles` over a two-task plan whose first heading is ``### Task 1: Add `split()`: words, lines  `` (two trailing spaces) and second is `### Task 2:`. Expect `task=1 depends=none title=Add `split()`: words, lines|task=2 depends=1 title=|` (dependencies as the plan declares them).

`tests/sdd/state/test-todos.sh`, following `test-next.sh`, with the plan `FWD`: Task 1 `none`, Task 2 `Task 4`, Task 3 `Task 1`, Task 4 `Task 1`, Task 5 `Task 2, Task 3`, titles `A` through `E`:

- `run order differs from plan order`: before any start, output is `status=todos plan=<blob7> tasks=5` then lines for tasks 1, 3, 4, 2, 5, each `state=open subject=Task N: <title>`. Compare the lines after the status line exactly; check the status line with `${out%%$'\n'*}` against `status=todos plan=` plus the 7-character id of `git rev-parse HEAD:docs/plan.md`, then ` tasks=5`.
- `done in completion order, then started, then open`: start and done 1; start and done 4; start 3. Expect task lines 1 done, 4 done, 3 started, 2 open, 5 open.
- `titles verbatim and an empty title`: a plan whose Task 1 heading is ``### Task 1: Add `split()`: words, lines  `` and Task 2 is `### Task 2:`. Expect `subject=Task 1: Add `split()`: words, lines` and `subject=Task 2`.
- `a checkpoint's added tasks join the list`: a plan with `## Stage 1: First` and `### Task 1: A` (`**Depends on:** none`), then `## Stage 2: Rest` and `### Task 2: Checkpoint: Which format?` with `**Kind:** checkpoint`, `**Depends on:** Task 1`. After start/done 1 and start 2, append `### Task 3: C` and `### Task 4: D` under the stage, each `**Depends on:** Task 2`, and commit. Expect lines 1 done, 2 started (`subject=Task 2: Checkpoint: Which format?`), 3 open, 4 open.
- `no workspace`: as `test-next-invalid.sh:13`, expect exit 2 and exactly `status=no-workspace`.
- `invalid plan`: a malformed heading, expect exit 2, output `status=invalid plan=<7>` and no task line.
- `foreign code repo`: as `test-next.sh:27-31`, expect exit 9 and `status=wrong-repo expected=<root7>`.
- `busy`: with the plan's lock held, as `tests/sdd/state/test-handback.sh:28` holds it, expect exit 3 and exactly `status=busy`.
- `error`: with the ledger unreadable, as `tests/sdd/state/test-next-invalid.sh:11`, expect exit 2 and exactly `status=error`.
- `--session is a usage error`: expect exit 2.
- `status keeps plan order`: after the out-of-order completions of the second case, `status` still prints `done=1,4` (plan order), so adding `COMPLETED_L` changed nothing in `status`.

- [ ] **Step 2: Run them to see them fail**

Run: `bash tests/sdd/test-plan-stages.sh; bash tests/sdd/state/test-todos.sh`
Expected: the `--titles` case fails, and every todos case fails (`todos` is a usage error).

- [ ] **Step 3: Add `--titles` to `hp_plan_graph`**

Record the heading's title in the heading rule (the text after the first `: `), strip trailing blanks, print it last in the END loop when the flag is set.

- [ ] **Step 4: Add `PLAN_BLOB` and titles to `plan_state`, and `cmd_todos`**

`cmd_todos` uses `status_args 0`, calls `plan_state "$PLAN_ARG" "$CODE_ARG" titles`, takes the done tasks from `COMPLETED_L`, and prints the lines in the order above. Add the usage line `  todos PLAN_FILE [--code-repo DIR]` after `status` and the dispatch entry `todos) cmd_todos "$@" ;;`.

- [ ] **Step 5: Run the suites**

Run: `bash tests/sdd/test-plan-stages.sh && bash tests/sdd/test-sdd-state.sh && bash tests/sdd/test-sdd-common.sh`
Expected: every suite reports `STATUS: PASSED`.

- [ ] **Step 6: Commit**

```bash
git add skills/subagent-driven-development/scripts/sdd-common.sh skills/subagent-driven-development/scripts/sdd-state tests/sdd/state/test-todos.sh tests/sdd/test-plan-stages.sh
git commit -m "sdd-state: todos prints the plan's tasks in run order with their titles"
```

### Task 3: SDD copies the list

**Risk tier:** standard — skill text that changes a behaviour rule

**Depends on:** Task 1, Task 2

**Files:**
- Modify: `skills/subagent-driven-development/setup.md:105-108`
- Modify: `skills/subagent-driven-development/task-loop.md:44-56`
- Modify: `skills/subagent-driven-development/checkpoint.md:13`
- Modify: `skills/subagent-driven-development/example-workflow.md:13`
- Modify: `tests/sdd/test-sdd-contract.sh` (new assertions beside `:283`)
- Modify, where stale: `docs/site/advanced/sdd-internals.md`, `docs/site/skills/subagent-driven-development.md`

**Interfaces:**
- Consumes: `sdd-state todos PLAN_FILE` (Task 2).

- [ ] **Step 1: Write the failing contract assertions**

In `tests/sdd/test-sdd-contract.sh`, after `:283`:

- `assert_contains "$SDD_SETUP" "scripts/sdd-state todos PLAN_FILE" "setup builds the todo list from sdd-state todos"`
- `assert_contains "$SDD_SETUP" "replace the whole list" "setup replaces leftover todos"`
- `assert_contains "$SDD_SETUP" "Nothing else goes on the list" "no procedure rows"`
- `assert_contains "$SDD_TASK_LOOP" "mark that task's todo in progress" "start marks the todo in progress"`
- `assert_contains "$SDD_CHECKPOINT" "scripts/sdd-state todos PLAN_FILE" "a checkpoint rebuilds the list"`

- [ ] **Step 2: Run them to see them fail**

Run: `bash tests/sdd/test-sdd-contract.sh`
Expected: the five new assertions fail; every existing one passes.

- [ ] **Step 3: Change the text**

- `setup.md`: replace "create a todo per task where your harness surfaces todos" with: where your harness surfaces todos, run `scripts/sdd-state todos PLAN_FILE` and replace the whole list with exactly one todo per printed `task=` line, its subject as printed after `subject=`, in printed order, `state=done` lines completed and `state=started` lines in progress. Nothing else goes on the list: no setup, review or Finish rows, and rows other skills left are removed. With a tool that replaces the list in one call, one call writes it; with TaskCreate, delete every existing task, then create the printed ones. Keep "the ledger is the progress record either way; todos mirror it, never replace it."
- `task-loop.md`: in the `start` bullet, when `start` answers `status=started`, mark that task's todo in progress (where you keep todos).
- `checkpoint.md` step 5: after the commit, run `scripts/sdd-state todos PLAN_FILE` and rebuild the whole list from its output exactly as setup does.
- `example-workflow.md:13`: `[Run sdd-state todos and load one todo per task, in its order]`.

- [ ] **Step 4: Check size and the suites**

Run: `wc -c skills/subagent-driven-development/SKILL.md && bash tests/sdd/test-sdd-contract.sh && bash tests/sdd/test-sdd-layout.sh && bash tests/sdd/test-compaction-reread.sh && bash tests/run-quick.sh`
Expected: under 19000 bytes; every suite passes.

- [ ] **Step 5: Re-read the site pages**

Read the two pages under Files; where a sentence describes how SDD fills the todo list, make it match the new rule. Leave `source-digest:` alone. Run `bash tests/docs/docs-check.sh`; a stale-digest warning is expected, any other failure is not.

- [ ] **Step 6: Commit**

```bash
git add skills/subagent-driven-development tests/sdd/test-sdd-contract.sh docs/site
git commit -m "sdd: the todo list holds the plan's tasks from sdd-state todos and nothing else"
```

### Task 4: Treatment campaign

**Risk tier:** standard — runs the branch's skill through the evals scenario and commits the evidence in hyperpowers-evals; no code in this repository changes

**Depends on:** Task 1, Task 3

**Files:**
- Create (evals): `evidence/2026-12-10-sdd-todo-list/treatment-runs/`, `logs/treatment-*.log`, `tally-treatment.txt`

**Interfaces:**
- Produces: `tally-treatment.txt`, which Task 5 cites.

- [ ] **Step 1: Create the treatment arm**

Outside the sandbox: `git worktree add --detach /Users/johnss51/.cache/hyperpowers/sdd-todo-list-eval/arms/treatment <feature branch head>`. Expected: a clean tree at that commit.

- [ ] **Step 2: Run 10 sessions, tally, replace voids**

As Task 1 Steps 2 and 3 with arm `treatment`. Expected: `arm=treatment runs=<n> void=<v>` with `n - v = 10`. Save the output to `tally-treatment.txt`.

- [ ] **Step 3: Read the result against the bar**

At least 9 non-void runs `todo=pass` meets the bar. Fewer stops this task: report the tally and each failing run's reason to the controller as BLOCKED; the skill text is not changed again inside this task.

- [ ] **Step 4: Copy the runs, commit in evals, remove the arm**

As Task 1 Steps 4 and 5. Commit message: `evidence: SDD todo-list treatment campaign`.

Correction (2026-12-11): the first treatment campaign, on f935b82e, scored 3/10. The list content held in all 10 sessions: plan tasks only, in run order, with full titles. All 7 failures were the in-progress rule: 4 sessions marked the next task in progress right after the previous task's `done`, before its `start`; 2 started Tasks 3 and 4 together; 1 never marked Task 3. Your human partner chose to fix the text and re-run, so this task gets one fix round. In `review-and-complete.md` §5, the mark-complete bullet gains a clause saying the next task's todo stays as it is until that task's `start` prints `status=started`. A contract assertion covers the clause, and the round takes the scoped re-review and the per-task Codex gate. Round 1's logs are renamed `logs/treatment-r1-<i>.log`, which `tally.py` reads as their own arm, its runs go to `treatment-r1-runs/`, and its tally to `tally-treatment-r1.txt`, all committed in evals 4851b1be9a. Steps 1-4 then run again on a new arm at the fix head; the paths above and the 9/10 bar apply to that second campaign. If it also misses the bar, the task stops as BLOCKED, with no further text change.

Correction (2026-12-11), second: the campaign on 0fe09bae scored 4/10 on the committed check. In the same review, `src/check/todo-sequence.ts` turned out to read only the first `sdd-state start` and the first `done` in each Bash command, so a batched `start 3; start 4` lost Task 4's start. Rescored with every match counted: control 0/10, round 1 5/10, round 2 7/10. The list rules passed in all 20 treatment runs. Your human partner chose to fix the check, record the result and finish. A third fix round in evals makes the check record every `start` and `done` in a command, gated on that task's own `status=` line, with a test for a batched command. `rescore.sh` in the evidence directory re-runs the fixed check over every campaign log and writes `rescore.txt`. Round 2's runs go to `treatment-runs/` with `tally-treatment.txt`, and are committed as Step 4 says. Task 5's note reports both the committed tallies and the rescore, and records the in-progress bar as missed (7/10 after the fix) while the list bar held 20/20.

### Task 5: Evidence note and backlog

**Risk tier:** low — documentation

**Depends on:** Task 4

**Files:**
- Create: `docs/hyperpowers/2026-12-10-sdd-todo-list-eval-evidence.md`
- Modify: `BACKLOG.md:91-94` (remove the "TODO List" entry)

- [ ] **Step 1: Write the note**

Sections: what was measured (the scenario, the seed, the check's four conditions); arms with their pins and the Claude Code version from the launch logs; the two tallies (pass, fail, void per arm) and the bar's reading; each failing run with its reason; the field scan that motivated the change (27 sessions, `~/.cache/hyperpowers/todo-list-2026-12-10/`); and what is not measured (the checkpoint rebuild, covered offline by `tests/sdd/state/test-todos.sh`; implementer subagents' own task-tool calls, which the check does not read). Cite `evals/evidence/2026-12-10-sdd-todo-list/` and the evals commits from Tasks 1 and 4.

- [ ] **Step 2: Remove the backlog entry and commit**

```bash
git add docs/hyperpowers/2026-12-10-sdd-todo-list-eval-evidence.md BACKLOG.md
git commit -m "docs: evidence for the SDD todo list; close its backlog entry"
```
