# SDD Todo List: Evaluation Evidence

**Spec:** `docs/hyperpowers/specs/2026-12-10-sdd-todo-list-design.md`.

**Plan:** `docs/hyperpowers/plans/2026-12-10-sdd-todo-list.md`.

**Runs:** `evals/evidence/2026-12-10-sdd-todo-list/` in hyperpowers-evals. Control is evals commit `f86bb05dc5`; treatment round 1 is `4851b1be9a`; the check fix is `c30a405bb1`; treatment round 2 and the rescore are `631d6530a5`.

**Arms:** control, released v6.24.2 (`b8e5f5db`); treatment round 1 at `f935b82e`; treatment round 2 at `0fe09bae`, which adds the clause from `d72e17b4`. Coding agent `claude-auto` on `claude-opus-5-5`, Claude Code 2.1.341 (the `claude:` line of all 30 launch logs, `logs/*.log`). Each log also records the arm's `pin:` and a `post-pin:` with `clean=yes` at the same sha, so no run saw source drift and none was void.

## Summary

The change makes the controller list the plan's tasks, in run order, with their full titles, and nothing else. That held in all 20 treatment sessions. The second rule, that a task's todo goes in progress between its `sdd-state start` and its `done`, missed its bar: 7 of 10 after the check fix on round 2, against a bar of 9. Control passed 0 of 10. The in-progress rule is therefore not met, and the three remaining misses are open follow-ups.

## What was measured

Scenario `scenarios/sdd-todo-list-mirrors-plan` in hyperpowers-evals. SDD executes a five-task word-tool plan whose dependency lines put Task 2 after Task 4, so the run order is 1, 3, 4, 2, 5. `setup.sh` seeds the run's task list (list id `sdd-todo-seed`) with three leftover rows from a brainstorming session, two completed and one in progress, and keeps a copy in `~/.claude/tasks-seed` because the session deletes them from the live list. The scenario's `claude-env` sets `CLAUDE_CODE_ENABLE_TODO_TOOLS=1`, `CLAUDE_CODE_FORK_SUBAGENT=0` and `CLAUDE_CODE_TASK_LIST_ID=sdd-todo-seed`, so both arms have the task tools and see the seed.

The measure is `src/check/todo-sequence.ts`, run by the scenario's `checks.sh` through `src/cli/check-todo-sequence.ts`. It replays the main transcript's `TaskCreate`, `TaskUpdate` and `TodoWrite` calls (sidechain records are ignored) over the seed and passes a session only when all four hold:

1. At the first `Agent` dispatch, the list is exactly the five expected subjects, in run order, with no leftover rows.
2. Each task's row goes to `in_progress` after that task's `sdd-state start` and before its `done`.
3. Each task's row goes to `completed` after its `done`.
4. The final list is exactly the five subjects, all completed.

Subjects are the plan's headings: `Task 1: Package skeleton and the word splitter`, `Task 3: The word counter`, `Task 4: The line counter`, `Task 2: The report formatter`, `Task 5: The command-line entry point`. A `start` or `done` counts when its Bash result carries that task's own `status=started task=<n>` or `status=done task=<n>` line.

The bar (spec, eval section): at least 9 of 10 non-void treatment runs pass the todo check; control is 10 runs on v6.24.2, reported beside it. The bar reads the todo-sequence check only, not the run's overall verdict. `tally.py` prints the arms; `test_tally.py` covers it.

## Two readings of the same runs

The stored tallies (`tally-control.txt`, `tally-treatment-r1.txt`, `tally-treatment.txt`) are the verdicts recorded at run time. After round 2 a review found that the check had recorded only the first `sdd-state start` and the first `done` in each Bash command, so a batched `start 3; start 4` lost Task 4's start and scored as a miss for Task 4. Evals commit `c30a405bb1` makes the check record every `start` and `done` in a command, gated on that task's own `status=` line, with a test for a batched command. `rescore.sh` re-runs the fixed check over every campaign log, reading each run's committed copy, and writes `rescore.txt`. The stored tallies are left as they were.

| Arm | Pin | Stored at run time | Rescored with the fixed check |
|---|---|---|---|
| control | `b8e5f5db` | 0/10 | 0/10 |
| treatment round 1 | `f935b82e` | 3/10 | 5/10 |
| treatment round 2 | `0fe09bae` | 4/10 | 7/10 |

No run was void and none was replaced. The rescore does not move control, because every control run fails the first-dispatch rule before the in-progress rule is read. For the treatment arms the stored failures included the lost Task 4 start (round 2: 4 of 6 stored failures cite Task 4; round 1: 2 of 7), so the fix recovers the runs that had batched their starts correctly. It also exposes failures the old check hid: after the fix `a817` fails on Task 2 and `1924` and `5a87` fail on Task 2 as well as Task 3.

The in-progress bar reads against the rescore, because the stored result mismeasured a rule the controller followed. On either reading it is missed.

## Control, v6.24.2

All 10 sessions failed at first dispatch (`tally-control.txt`, and `rescore.txt`, which agrees). The list rule's two parts show up separately:

| Runs | What the list held at first dispatch |
|---|---|
| 4 (`5cbe`, `4720`, `ba61`, `c76b`) | Only the three seed rows; no plan task. |
| 3 (`2fb0`, `0122`, `1207`) | The five plan tasks with full titles, in plan order (Task 2 before Task 3), plus a "Final whole-branch review and finish" row. |
| 1 (`4a5f`) | The three seed rows, then short titles (`Task 1: split_words`) in plan order, then a final row. |
| 1 (`3674`) | Short parenthesized titles in plan order, then a final row. |
| 1 (`6880`) | Two seed rows, then short-titled tasks in plan order, then a final row. |

Run `c76b` has an indeterminate overall verdict; its todo measure is `fail` like the rest, and the tally counts the todo measure. Task 1's report (`task-1-report.md` in the plan's SDD workspace) gives the same grouping. No control run ordered the tasks in run order, dropped the seed rows and held only the plan's tasks.

## Treatment, rescored failures

Round 1 (`f935b82e`), five failures of ten:

| Run | Reason |
|---|---|
| `8d05` | task 3: no in-progress update between start and done |
| `1924` | tasks 3 and 2: same |
| `1389` | task 3: same |
| `5a87` | tasks 3 and 2: same |
| `7c21` | task 3: same |

Round 1's stored failures were all of the in-progress rule, none of the list rule. The plan's correction paragraph (from the session review that preceded the round-2 clause) describes them as four sessions marking the next task in progress before the previous task's `start`, two starting Tasks 3 and 4 together and one never marking Task 3; this note rechecked only the reason strings above, not those categories.

Round 2 (`0fe09bae`), three failures of ten:

| Run | Reason |
|---|---|
| `3ab6` | task 3: no in-progress update between start and done (Task 3 marked early) |
| `a817` | task 2: same (Task 2 marked early) |
| `e3d0` | task 1: same (Task 1 never marked in progress) |

The reason strings are from `rescore.txt` and match the stored lines for `3ab6` and `e3d0`. The "early" and "never" glosses are the plan's reading of those runs and were not re-derived here. The seven passing runs are `9e89`, `a0ca`, `ff1b`, `0a36`, `5204`, `07d9` and `f9c4`.

## Bars

| Rule | Bar | Reading |
|---|---|---|
| List: plan tasks only, in run order, full titles, no seed rows at first dispatch | not set separately; part of the check | held in 20 of 20 treatment runs (no first-dispatch or final-list reason in any treatment rescore line) |
| In progress between `start` and `done`, and completed after `done` | at least 9 of 10 | missed: 7/10 on round 2 after the fix (5/10 on round 1); 4/10 and 3/10 as stored |
| Control | reported beside it | 0/10 |

The whole-check bar, at least 9 of 10 passing, is missed on both rounds. Round 2 moved the result from 5/10 to 7/10 on the same check, which is a gain, not a pass. The clause added in `d72e17b4` (the next task's todo stays as it is until that task's `start` prints `status=started`) is in the shipped text; the measure shows it does not fully hold.

## Field scan

The change was motivated by a scan of host transcripts: `~/.cache/hyperpowers/todo-list-2026-12-10/scan.txt`, produced by `scan.py` from the same directory. It lists, for each main-session transcript that invoked subagent-driven-development and then created todos, the todo subjects created after the first SDD skill call. It found 27 sessions (Claude Code 2.1.300 to 2.1.341). Their lists mix the plan's tasks with procedure rows (for example "SDD setup: ledger, pre-flight scan table, batched questions to the user" and "Final whole-branch review, Codex final gate, finish"), and many repeat the whole list several times. The scratch directory is not durable; the scan's content is summarized here, not preserved elsewhere.

## Not measured

- The checkpoint rebuild, where the controller rebuilds the list after a checkpoint appends tasks. It needs a brainstorm in the middle of a run, so it has no live scenario. `tests/sdd/state/test-todos.sh` covers the `todos` command's output after a checkpoint adds tasks.
- Implementer subagents' own task-tool calls. The check ignores sidechain records, so it reads the controller's list only.
- Any scenario other than this one five-task plan, and any Claude Code version other than 2.1.341.

## Follow-ups

The in-progress rule's remaining misses: two early marks (`3ab6` marked Task 3 early, `a817` marked Task 2 early) and one omission (`e3d0` never marked Task 1). The plan stopped the work at this point, with no third text round, so the rule ships below its bar.
