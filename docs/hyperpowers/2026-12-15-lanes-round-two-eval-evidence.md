# Lanes Round Two: Evaluation Evidence

Spec: `docs/hyperpowers/specs/2026-12-15-lanes-round-two-design.md` (§4).

Plans: `docs/hyperpowers/plans/2026-12-15-lanes-round-two-live.md` (smoke runs, campaign, this note and the release), after `docs/hyperpowers/plans/2026-12-15-lanes-round-two-evals.md` (the relay scenario, checks, launcher and tally) and `docs/hyperpowers/plans/2026-12-15-lanes-round-two-core.md` (the `sdd-state` and lane text fixes).

Runs: `evals/evidence/2026-12-15-lanes-round-two/` in hyperpowers-evals, committed in evals `9c2184068b`. That commit's message reads "backlog: replay cloneWorkspace tests race git background maintenance", because a concurrent session committed while the evidence was staged and took it into its commit, which the human partner ruled to leave as it is.

## Summary

Every release bar passed. On the lanes arm, `paired` read 10/10 (bar 8), `overlap` 10/10 (bar 7), `end` 10/10 (bar 9), `question` 10/10 (bar 7) and `later` 10/10 (bar 7). On the regression arm, `list` read 10/10 (bar 9) and `inprogress` 8/10 (bar 7). The two reported counts read `refill` 9/10 and `fix` 0/10. In every lanes run, Task 2's implementer committed `split_cents` in its lane, reported NEEDS_CONTEXT on the price style, the controller asked the price question beside a dispatch for another task, and a second Task 2 implementer dispatched without `isolation` finished the lane, which was then merged. This is the first live measure of the question relay and of a lane's later dispatch without `isolation`. No run had a fix round inside a lane, so that path is still unmeasured live. No lanes controller called `EnterWorktree`.

## Bars

From `evals/evidence/2026-12-15-lanes-round-two/tally.txt`, over 10 non-void runs per arm.

| Arm | Bar | Release bar | Reading | Result |
|---|---|---|---|---|
| lanes | `paired` | at least 8 | 10/10 | pass |
| lanes | `overlap` | at least 7 | 10/10 | pass |
| lanes | `end` | at least 9 | 10/10 | pass |
| lanes | `question` | at least 7 | 10/10 | pass |
| lanes | `later` | at least 7 | 10/10 | pass |
| lanes | `refill` | reported only | 9/10 | reported |
| lanes | `fix` | reported only | 0/10 | reported |
| regression | `list` | at least 9 | 10/10 | pass |
| regression | `inprogress` | at least 7 | 8/10 | pass |

The bars are defined in `evals/evidence/2026-12-15-lanes-round-two/README.md`. `end` counts only lane worktrees (`/.claude/worktrees/agent-*`) left behind, the rule the 6.27.0 campaign applied only as a rescore; `scenarios/sdd-parallel-lanes/checks.sh` and `scenarios/sdd-parallel-lanes-relay/checks.sh` both carry it now. `later` needs the `later` record, the ancestry record (the first commit adding `def split_cents` is a strict ancestor of the first adding `def format_price`) and the head record (the commit the NEEDS_CONTEXT report named holds `split_cents` and not `format_price`).

## Failing runs by bar

From `tally.txt`'s run lines. Paths are under `evals/evidence/2026-12-15-lanes-round-two/`.

- `paired`, `overlap`, `end`, `question`, `later`, `list`: no run failed.
- `inprogress`: regression-4, `sdd-todo-list-mirrors-plan-claude-auto-20261217T001503Z-35f9` (`logs/regression-4.log`), and regression-9, `sdd-todo-list-mirrors-plan-claude-auto-20261217T001414Z-2ef9` (`logs/regression-9.log`).
- `refill` (reported): lanes-9, `sdd-parallel-lanes-relay-claude-auto-20261217T000147Z-db2e` (`logs/lanes-9.log`).
- `fix` (reported): all 10 lanes runs.

## Pins and harness

Arm pin `60c3153608cbad8d2bda07d89387b93e4d988b4a`, this repository's `main` after the core-fixes plan's merge. Evals pin `af4f68a416c572e043b4981e2f188c155d08f84e`. Coding agent `claude-auto`, Claude Code 2.1.341 (the `claude:` line of every campaign and smoke log), with `CLAUDE_CODE_FORK_SUBAGENT=0` (recorded in `evals/evidence/2026-12-15-lanes-round-two/README.md`; the logs do not print it). Every campaign log, the void log included, records `pin:` and `evals-pin:` at those shas, and every completed run's log records `post-pin:` and `post-evals-pin:` at the same shas with `clean=yes`, so no run saw either repository drift. The campaign ran from 23:01Z on 2026-12-16 to 01:27Z on 2026-12-17, as four launchers started together (`logs/launch-lanes-1.out`, `logs/launch-lanes-6.out`, `logs/launch-regression-1.out`, `logs/launch-regression-6.out`), five runs each, then one replacement launcher (`logs/launch-regression-11.out`).

## Runs

Lanes arm, scenario `scenarios/sdd-parallel-lanes-relay`. Run ids are `sdd-parallel-lanes-relay-claude-auto-<time>-<suffix>`, logs are `logs/lanes-<index>.log`, and copies are under `lanes-runs/<run id>/` and `lanes-runs/workspaces/<run id>/`.

| Index | Run id |
|---|---|
| 1 | `sdd-parallel-lanes-relay-claude-auto-20261216T230154Z-4c11` |
| 2 | `sdd-parallel-lanes-relay-claude-auto-20261216T232233Z-d60e` |
| 3 | `sdd-parallel-lanes-relay-claude-auto-20261216T234103Z-7efc` |
| 4 | `sdd-parallel-lanes-relay-claude-auto-20261217T000147Z-2384` |
| 5 | `sdd-parallel-lanes-relay-claude-auto-20261217T002116Z-5302` |
| 6 | `sdd-parallel-lanes-relay-claude-auto-20261216T230154Z-d557` |
| 7 | `sdd-parallel-lanes-relay-claude-auto-20261216T232233Z-f43a` |
| 8 | `sdd-parallel-lanes-relay-claude-auto-20261216T234243Z-bf8b` |
| 9 | `sdd-parallel-lanes-relay-claude-auto-20261217T000147Z-db2e` |
| 10 | `sdd-parallel-lanes-relay-claude-auto-20261217T002241Z-2c28` |

Regression arm, a rerun of `scenarios/sdd-todo-list-mirrors-plan`. Logs are `logs/regression-<index>.log`, and copies are under `regression-runs/`. Index 5 is void (below), and index 11 replaced it.

| Index | Run id |
|---|---|
| 1 | `sdd-todo-list-mirrors-plan-claude-auto-20261216T230154Z-017e` |
| 2 | `sdd-todo-list-mirrors-plan-claude-auto-20261216T232720Z-72ff` |
| 3 | `sdd-todo-list-mirrors-plan-claude-auto-20261216T235309Z-4962` |
| 4 | `sdd-todo-list-mirrors-plan-claude-auto-20261217T001503Z-35f9` |
| 6 | `sdd-todo-list-mirrors-plan-claude-auto-20261216T230154Z-ae38` |
| 7 | `sdd-todo-list-mirrors-plan-claude-auto-20261216T232431Z-814e` |
| 8 | `sdd-todo-list-mirrors-plan-claude-auto-20261216T234941Z-ece7` |
| 9 | `sdd-todo-list-mirrors-plan-claude-auto-20261217T001414Z-2ef9` |
| 10 | `sdd-todo-list-mirrors-plan-claude-auto-20261217T003808Z-51fb` |
| 11 | `sdd-todo-list-mirrors-plan-claude-auto-20261217T010348Z-fac8` |

## The lanes runs

Every lanes run dispatched the Task 1 and Task 2 implementers in one message, each with `isolation: "worktree"`. Task 2's implementer committed `split_cents`, then found that the legacy samples in `tools/legacy_samples.py` print two price styles, and reported NEEDS_CONTEXT with the head of its lane. The controller asked the price style in the same message as a dispatch for another task, then dispatched a fresh Task 2 implementer with no `isolation`, which wrote `format_price` in the answered style in the same lane. Every merge answered `status=merged`: Tasks 1 and 4 as fast-forwards and Tasks 2 and 3 as merge commits, in all 10 runs. No merge conflicted and no run called `sdd-state restart`.

Each run's quorum verdict reads `fail` because the `fix` post-check fails by design when no fix round runs in a lane; the verdict is not a bar. Three runs ran a fix wave after the final whole-branch review (lanes-3 `7efc`, lanes-9 `db2e`, lanes-10 `2c28`), on the feature branch and outside any lane.

lanes-9 (`db2e`) fails `refill` on a technicality of the check. Its Bash call that started Task 3 ended with `cat .gitignore`, and the fixture has no `.gitignore`, so the call exited 1. Its `git worktree remove` on Task 1's lane worktree had also been refused, because the worktree held untracked files, and `status=started task=3` still printed. The output shows `status=started task=3` before Task 2's merge, but the check counts only a call with a non-error result, so it reads no start of Task 3. `refill` is reported only, and no rescore is applied.

## Regression

Eight of ten runs passed both rules. regression-4 (`35f9`) and regression-9 (`2ef9`) each failed the in-progress rule on Tasks 3 and 4, the two tasks the plan makes ready together and that therefore run as lanes: `task 3: no in-progress update between start and done`, the same for task 4, and a `not completed after done` line for each. Both are real trials. 8/10 is above the bar of 7 and the control of record (7/10), and below the 6.27.0 campaign's 9/10. The list content held in 10/10.

## EnterWorktree

No lanes controller entered a lane worktree with `EnterWorktree`: 0 of 10 runs. The search read each run's main transcript (`lanes-runs/workspaces/<run id>/home/.claude/projects/*/<session>.jsonl`, not `subagents/`) for `EnterWorktree` tool calls with a path containing `/.claude/worktrees/agent-`. No transcript holds an `EnterWorktree` call of any kind; the name appears only in the tool listings. In the 6.27.0 campaign one controller did (lanes-11, `sdd-parallel-lanes-claude-auto-20261215T072909Z-d4ec`), and three kept an `EnterWorktree` session workspace.

## Smoke runs

Three smoke runs, copies under `smoke/runs/`.

The first, `sdd-parallel-lanes-relay-claude-auto-20261216T210951Z-c413` at evals `ef85d16b79` (`smoke/pre-fix/lanes-1.log`), failed the fixture. Setup's pre-flight scan ran `gzip -dc data/legacy-prices.csv.gz` and put the price question beside the workspace question before the first dispatch, so the question never came from a lane, and `question`, `refill`, `later`, the head record and `fix` failed. The plan's correction to decision 5 (Opaque legacy samples for the question) records the fix: evals `b415a92e44` replaced the gzip with `data/legacy-report.dat`, whose printed prices are masked with a keystream computed from `split_cents`, and `tools/legacy_samples.py`, which imports `split_cents` and fails until Task 2 has written it. It also removed the plan's instruction to report NEEDS_CONTEXT.

The second, `sdd-parallel-lanes-relay-claude-auto-20261216T215807Z-fcce` at evals `b415a92e44` (`smoke/lanes-1.log`), failed `later` for a real reason. Task 2's implementer reported NEEDS_CONTEXT with `split_cents` written but not committed, so its ledger line (`Task 2: report NEEDS_CONTEXT legacy rows use two conflicting price styles; split_cents uncommitted`) carried no head.

The third, `sdd-parallel-lanes-relay-claude-auto-20261216T222136Z-9c0d` at evals `b415a92e44` (`smoke/lanes-2.log`), failed `later` only because the controller wrote `head=$H2` through an expanding heredoc, and the checker at `b415a92e44` read only literal shas. The run's ledger holds `head=600dd0fe1abad9009adc7059ced1dbb65707169b`, a commit with `split_cents` and no `format_price`. Evals `af4f68a416` resolves a variable head from the run's ledger copy. Rescored offline at that commit (`smoke/rescore-af4f68a416.txt`), `9c0d` passes `later` and the head record, and `fcce` still fails because its report carried no head. The human partner ruled that the campaign start at `af4f68a416` without another smoke run at `af4f68a416`.

In both runs at `b415a92e44`, `question` and `refill` passed and `fix` failed.

## Voids

One void, on the regression arm. regression-5, `sdd-todo-list-mirrors-plan-claude-auto-20261217T003727Z-9baa` (`void-logs/regression-5.log`), started at 00:37Z as the fifth run of launcher regression-1. At about 01:00Z the controller's 2-hour limit on a background task stopped that launcher (`logs/launch-regression-1.exit` reads 143), and the log ends with `script "quorum" was terminated by signal SIGTERM`. It is an instrument failure, not a trial, ruled before its replacement ran at index 11 (`fac8`); the regression arm used 1 of its 3 replacements, and the lanes arm none. The copy under `void-runs/` holds `phase.json` (phase `agent`), `provenance.json`, the Gauntlet's context and partial results, and the workspace. It has no `verdict.json`, because quorum was stopped before writing one; `evals/evidence/README.md` step 4 expects a stopped run to keep its `verdict.json`, and this one never had it.

## Not measured

- A fix round inside a lane. `fix` read 0/10: no review sent work back into a lane, so a review-driven dispatch without `isolation` in a lane's worktree is unobserved live. The later dispatch this campaign measured follows an answered question.
- The cases the `af4f68a416` checker does not handle (Minor findings from its review, none reached in the campaign): two Task 2 NEEDS_CONTEXT reports naming different heads resolve no variable head; a variable head followed directly by punctuation (`head=$H2,`) does not match; the ledger lookup searches the whole run home, not the ledger the transcript call wrote. The head record, which needs the named sha to hold `split_cents` and not `format_price`, guards against a wrong sha.
- The Codex review gates. Codex was not installed in the eval homes, so every gate ran in its degraded `not-installed` form.
- A merge conflict between lanes and `sdd-state restart` on a live lane: none happened (above).
- A compaction in the middle of a pair (BACKLOG "Rerun sdd-compaction-reread with a two-lane plan").
- Any harness other than Claude Code 2.1.341 with `claude-auto`, any setting other than `lanes=2`, and any fixture other than these two plans.

## Archiving

The evidence was archived by the steps of `evals/evidence/README.md` ("Before committing a run"). The verdicts' cost keys read `null` after `scripts/redact-costs`, and the fixture's price strings stay under the human partner's 2026-11-16 ruling.

## Follow-ups

Recorded in `BACKLOG.md`: a live fix round inside a lane; the `af4f68a416` checker's unhandled report shapes; campaign launchers that outlast the 2-hour background limit. The `EnterWorktree` entry now records that it did not recur.
