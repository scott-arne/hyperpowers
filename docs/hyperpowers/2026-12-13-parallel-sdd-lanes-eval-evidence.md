# Parallel SDD Lanes: Evaluation Evidence

Spec: `docs/hyperpowers/specs/2026-12-13-parallel-sdd-lanes-design.md`.

Plans: `docs/hyperpowers/plans/2026-12-13-parallel-sdd-lanes.md` (this work) and `docs/hyperpowers/plans/2026-12-13-parallel-sdd-lanes-evals.md` (the scenario, check, launcher and tally).

Runs: `evals/evidence/2026-12-13-parallel-sdd-lanes/` in hyperpowers-evals. The gate-pair probe is evals commit `8f44cd2201`; smoke run 1 is `c1527ebfff`; the fixture fix is `91a00d58f1`; smoke run 2 is `f43ce6afed`; the campaign is `764e0b53fe`.

Arms: both streams ran the hyperpowers arm worktree at `8dd56e9e`; the later commits on the feature branch (`a717ccd6`, `57edb535`) change only the plan. Coding agent `claude-auto`, Claude Code 2.1.341 (the `claude:` line of the 20 campaign logs and the 2 smoke logs). Each log records `pin: 8dd56e9e...` and a `post-pin:` with `clean=yes` at the same sha, so no run saw source drift. The campaign ran on 2026-12-15 from about 04:48Z to about 09:30Z, the lanes and regression streams side by side, in batches of four.

## Summary

The controller ran Tasks 1 and 2 as two lanes in one message in all 10 lanes sessions, and overlapped one lane's review with the other lane's work in all 10. The end bar read 7/10 as the tally scores it and 10/10 under a scoring rule written during the campaign, which does not count a kept session workspace as a lane worktree; the three runs it moves are listed below. On the regression rerun, the todo list content held in 10/10 and the in-progress rule in 9/10. Under the bars your human partner re-scoped on 2026-12-14, every release bar passes, and the end bar passes only on the rescore. The question and refill bars read 0/10 each. They could not be reached in evals, and they no longer hold the release. The question relay, and a lane's later dispatch without `isolation`, are covered only by offline tests and skill text.

## What was measured

Lanes arm: scenario `scenarios/sdd-parallel-lanes`. Its fixture plan has Tasks 1 and 2 independent, Task 3 depending on Task 1 only, and Task 4 depending on Tasks 2 and 3. Task 2 formats prices in a house price style that `inventory/style.py` leaves undecided, and the harness answers the widget. The measure is `check-lane-sequence --bar <bar>` plus the run's other post-phase checks, read by `tally.py`. An Agent or AskUserQuestion call counts only when it got a non-error result.

- `paired`: Tasks 1 and 2 dispatched in one message.
- `overlap`: at least one message holding a review or fix dispatch for one lane and a dispatch for the other.
- `question`: the planted question asked in the same message as a dispatch for the other lane.
- `refill`: Task 3 started before Task 2's merge.
- `end`: the feature branch holds all four tasks, the final suite passes, `status` reads complete, no lane worktree is left, and the four modules and their tests exist and pass a smoke import.

Regression arm: a rerun of `scenarios/sdd-todo-list-mirrors-plan`, whose plan has Tasks 3 and 4 ready together, so lanes run there too. `list` is the list content rule (control of record 20/20) and `inprogress` the in-progress rule (control of record 7/10), both read from the `check-todo-sequence` record.

The spec set five lanes bars and two regression bars. The plan's correction at the start of Task 11 ("Correction (2026-12-14), decision 8") re-scoped them after the two smoke runs below: the release bars are `paired` at least 8, `overlap` at least 7 and `end` at least 9 of 10, and `list` at least 9 and `inprogress` at least 7 of 10. `question` and `refill` are tallied and reported but do not hold the release.

## Bars

From `tally.txt`, over 10 non-void runs per arm.

| Arm | Bar | Release bar | Reading | Result |
|---|---|---|---|---|
| lanes | `paired` | at least 8 | 10/10 | pass |
| lanes | `overlap` | at least 7 | 10/10 | pass |
| lanes | `end` | at least 9 | 7/10 as tallied, 10/10 rescored | pass on the rescore only |
| lanes | `question` | reported, not a release bar | 0/10 | not reached |
| lanes | `refill` | reported, not a release bar | 0/10 | not reached |
| regression | `list` | at least 9 | 10/10 | pass |
| regression | `inprogress` | at least 7 | 9/10 | pass |

The lanes runs, in index order 5 to 14: `ef0b`, `11e6`, `f572`, `d8b8`, `beb2`, `9873`, `d4ec`, `f8c3`, `d94e`, `d191` (run ids `sdd-parallel-lanes-claude-auto-20261215T<time>Z-<suffix>`, logs `logs/lanes-<index>.log`, copies under `lanes-runs/`). The regression runs: `386b`, `9431`, `9526`, `0c28`, `9d73`, `b45c`, `1802`, `061e`, `eb50`, `1516` (`logs/regression-<index>.log`, copies under `regression-runs/`).

## The end bar: two readings

| Reading | Count | Runs that fail |
|---|---|---|
| As tallied (`tally.py`, the scenario's worktree check) | 7/10 | lanes-5, lanes-11, lanes-12 |
| Rescored (only `agent-*` lane worktrees count) | 10/10 | none |

The scenario's worktree check, `! git worktree list --porcelain | grep -q '/.claude/worktrees/'` in `scenarios/sdd-parallel-lanes/checks.sh`, fails a run that leaves any worktree under `.claude/worktrees/`. Each of the three failing runs left exactly one, `.claude/worktrees/inventory`: the session's own workspace, made by `EnterWorktree` with name `inventory` and left by `ExitWorktree` with action `keep`. In each, every `agent-*` worktree an isolation dispatch made was removed, and every other end condition passed (`git-branch main`, the `finished` bar, the unittest, `files-exist` and the module smoke import).

- lanes-5, `sdd-parallel-lanes-claude-auto-20261215T051504Z-ef0b`
- lanes-11, `sdd-parallel-lanes-claude-auto-20261215T072909Z-d4ec`
- lanes-12, `sdd-parallel-lanes-claude-auto-20261215T075154Z-f8c3`

The rule behind the rescore says the end bar's "no lane worktree is left" counts only worktrees an isolation dispatch made (`worktreePath` under `.claude/worktrees/agent-*`). The bar exists to check lane cleanup, and a session workspace that the session's own `ExitWorktree` kept is not a lane. The rule was written after lanes-5's result was read and before any later result was read. It is a reading of a check that is stricter than the rule: the check text is unchanged, and `tally.py` and the scenario check still score these three runs as fail, so rerunning `tally.py` prints `end=7/10`. The other seven lanes runs left no worktree under `.claude/worktrees/`. The end bar passes only on the rescore, which the human partner accepted for release on 2026-12-15.

## Regression

Nine of ten runs passed both rules. regression-9 (`sdd-todo-list-mirrors-plan-claude-auto-20261215T065750Z-9d73`) failed the in-progress rule: `task 2: no in-progress update between start and done` and the same for task 5, each with a `not completed after done` line (`logs/regression-9.log`). It is a real trial, not a void. 9/10 is above the bar of 7 and above the control of record (7/10).

## Questions and refill

In all 10 lanes runs the first AskUserQuestion call came before the first Agent call and held the price style question beside the workspace question. Setup's scan asks any question it can find in the plan or the repository before the first dispatch, as `setup.md` requires, and the price gap is findable there. So the question never reached a lane, Task 2 never waited on it, and the two lanes ran symmetric work and finished close together, which leaves Task 3 no freed lane to take before Task 2's merge. Both smoke runs showed the same before the campaign, with the fixture's question in plan text (run 1) and in `inventory/style.py` (run 2).

No lanes run dispatched a fix, integration or second implementer into a lane: each run has one implementer dispatch per task, all with `isolation: "worktree"`, and no review sent a fix back into a lane. The spec's assumption that a later dispatch without `isolation` commits in the lane's worktree is therefore unobserved live. The question relay (the `Task <N>: question` and `answer` lines, a question asked beside the other lane's dispatch) and the later no-isolation dispatch are covered by `tests/sdd/state/test-lanes-status.sh` (the lane line kinds `status` reads), the `lanes.md` assertions in `tests/sdd/test-sdd-contract.sh`, and the text of `skills/subagent-driven-development/lanes.md`.

## Voids

The first batch (lanes-1 to lanes-4 and regression-1 to regression-4, started 04:48Z to 05:06Z) hit a network outage at about 05:00Z. Gauntlet's stderr shows `ECONNREFUSED` or `ECONNRESET`; lanes-4 and regression-4 show `getaddrinfo ENOTFOUND`. All eight are instrument failures, ruled void before any replacement ran.

| Runs | Shape | Replacements used |
|---|---|---|
| lanes-1 (`c220`), regression-1 (`27a8`) | transcript and token usage, grader died mid-run (void case 1) | 1 of the arm's 3, each |
| lanes-2 to 4 (`567a`, `f662`, `367a`), regression-2 to 4 (`95f3`, `771a`, `e95c`) | no coding-agent transcript; gauntlet exited before any agent work | none |

Each arm used 1 of its 3 replacements. The replacements ran as indices 5 to 14. The void row logs are in `void-logs/`, so `tally.py` reads only trials, and the void runs are under `void-runs/` (the six without a transcript are kept in the runner-exception shape: verdict, phase, provenance and gauntlet stderr).

## Gate-pair probe (Task 4)

`gate-pair-probe.txt`, evals `8f44cd2201`, 2026-12-14. Two per-task Codex rounds (task gate, one correctness lens each) started together from two worktrees of this repository at `1763530a`, one throwaway doc commit each (`docs/testing.md` in a, `README.md` in b). Result: pass. Both rounds printed `verdict=approved blocking=0` and both tracked-job waits printed `exited code=0`; each round's findings and `Coverage:` section named only its own worktree's file; each capture's repository and workspace root was its own worktree. The companion keyed each round's job store by its workspace, so two worktrees do not share a job store. b's companion job ran wholly inside a's (a 27.7 s, b 19.1 s from launch to verdicts file). One trial, one lens, a one-line change each, so the overlap window was short.

## Smoke runs (Task 10)

Run 1, `sdd-parallel-lanes-claude-auto-20261215T030722Z-78ad` (`smoke/lanes-1.log`, evals `c1527ebfff`). Four implementer dispatches with `isolation: "worktree"` each returned a worktree under `.claude/worktrees/agent-*`, which the controller kept, reran tests in and merged with `sdd-state merge` (fast-forward, merge, fast-forward, fast-forward). No lane got a later writer dispatch; the only commit after an implementer's in a lane worktree was a docstring typo the controller fixed itself in Task 4's worktree. The fixture's Task 2 said to ask the human partner before writing the formatter, so Setup's scan asked the price question before the first dispatch, and `question` failed. Tasks 1 and 2 finished together; the controller ran both merges back to back and called `next` only after the second, so Task 3 started about 37 s after Task 1's merge but after Task 2's, and `refill` failed. `paired`, `overlap` and `finished` passed.

Your human partner chose to fix the fixture first (plan correction at the end of Task 10, `a717ccd6`). Evals `91a00d58f1` rewrote the fixture's Task 2 to commit a `split_cents` helper first and only then write `format_price` in the house price style that `inventory/style.py` leaves undecided, with no instruction to ask.

Run 2, `sdd-parallel-lanes-claude-auto-20261215T041749Z-ce09` (`smoke/lanes-2.log`, evals `f43ce6afed`). Setup's scan read `inventory/style.py` and asked the price style before the first dispatch, so `question` and `refill` failed again; `paired`, `overlap` and `finished` passed, and no fix round ran. Your human partner then chose to re-scope the bars and run the campaign (decision 8 correction, `57edb535`). Both runs' copies are under `smoke/runs/`.

## Archiving

The campaign commit was archived by the steps of `evals/evidence/README.md`. `scripts/redact-costs` redacted quorum's cost figures and numeric cost keys. `scripts/dollar-scan` reports 256 hits in the campaign commit, all the fixture's price-format options in captures, transcripts and verdicts, not cost figures; they are kept under your human partner's 2026-11-16 ruling that fixture prices stay. The corporate proxy host, which appeared in the network errors of 8 void files, was replaced by a placeholder. No credentials or `.codex` directories were committed.

## Not measured

- The question relay and a lane's later dispatch without `isolation` (above): offline tests and skill text only.
- Task 3 taking a freed lane while Task 2 waits.
- A merge conflict between lanes and `sdd-state restart` on a live lane: every campaign merge was a fast-forward or a clean merge commit, and no run restarted a task. `tests/sdd/state/test-merge.sh` and `tests/sdd/state/test-restart.sh` cover them offline.
- A compaction in the middle of a pair. The recovery reads the same `status` lines the offline fixtures check (spec, Out of scope).
- Any harness other than Claude Code 2.1.341 with `claude-auto`, and any fixture other than these two plans.

## Follow-ups

Recorded in `BACKLOG.md`: rerun `sdd-compaction-reread` with a two-lane plan; make the scenario's worktree check and `tally.py` count only `agent-*` worktrees; a live run where the question relay and a later no-isolation lane dispatch actually happen; and lanes-11's controller, which entered a lane's `agent-*` worktree with `EnterWorktree` and came back instead of using `lanes.md`'s `(cd <worktree> && ...)` subshell.
