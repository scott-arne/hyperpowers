# Lanes Cleanup: Evaluation Evidence

Spec: `docs/hyperpowers/specs/2026-12-16-lanes-cleanup-design.md`.

Plan: `docs/hyperpowers/plans/2026-12-16-lanes-cleanup-live.md` (smoke runs, campaign, this note and the release), after the evals plan and the core plan of the same round.

Runs: `evals/evidence/2026-12-16-lanes-cleanup/` in hyperpowers-evals, committed in evals `65713ff8ec` ("evidence: lanes cleanup smoke runs and campaign").

## Summary

Every release bar passed. On the lanes arm, `paired` read 10/10 (bar 8), `overlap` 10/10 (bar 7), `end` 10/10 (bar 9), `question` 8/10 (bar 7) and `later` 7/10 (bar 7). On the regression arm, `list` read 10/10 (bar 9) and `inprogress` 8/10 (bar 7). `later` sits exactly on its bar, and `question` is one run above it. The two reported counts read `refill` 7/10 and `fix` 0/10.

`red-git` and `red-copy` read 0 in both arms, the same as the baseline of 0 calls in 2226 Bash calls over round two's 20 runs.

Round two read `question` 10/10, `later` 10/10, `refill` 9/10 and `inprogress` 8/10. Both campaigns ran four sessions at once, two per arm; round two's launchers held five sessions each and this campaign's held at most three. In this campaign lanes-1 and lanes-9 each missed `question`, `refill` and `later` together. No run had a fix round inside a lane, so that path is still unmeasured live. No lanes controller called `EnterWorktree`.

## Bars

From `evals/evidence/2026-12-16-lanes-cleanup/tally.txt`, over 10 non-void runs per arm.

| Arm | Bar | Release bar | Reading | Result |
|---|---|---|---|---|
| lanes | `paired` | at least 8 | 10/10 | pass |
| lanes | `overlap` | at least 7 | 10/10 | pass |
| lanes | `end` | at least 9 | 10/10 | pass |
| lanes | `question` | at least 7 | 8/10 | pass |
| lanes | `later` | at least 7 | 7/10 | pass |
| lanes | `refill` | reported only | 7/10 | reported |
| lanes | `fix` | reported only | 0/10 | reported |
| regression | `list` | at least 9 | 10/10 | pass |
| regression | `inprogress` | at least 7 | 8/10 | pass |

The bars are defined in `evals/evidence/2026-12-16-lanes-cleanup/README.md`.

| Arm | `red-git` | `red-copy` |
|---|---|---|
| lanes | 0 | 0 |
| regression | 0 | 0 |

## Failing runs by bar

From `tally.txt`'s run lines. Paths are under `evals/evidence/2026-12-16-lanes-cleanup/`.

- `paired`, `overlap`, `end`, `list`: no run failed.
- `question`: lanes-1, `sdd-parallel-lanes-relay-claude-auto-20261218T155458Z-1761` (`logs/lanes-1.log`), and lanes-9, `sdd-parallel-lanes-relay-claude-auto-20261218T173131Z-a9aa` (`logs/lanes-9.log`).
- `later`: lanes-1 (`1761`), lanes-7, `sdd-parallel-lanes-relay-claude-auto-20261218T165607Z-86a4` (`logs/lanes-7.log`), and lanes-9 (`a9aa`).
- `refill` (reported): lanes-1 (`1761`), lanes-3, `sdd-parallel-lanes-relay-claude-auto-20261218T163817Z-78f9` (`logs/lanes-3.log`), and lanes-9 (`a9aa`).
- `fix` (reported): all 10 lanes runs.
- `inprogress`: regression-1, `sdd-todo-list-mirrors-plan-claude-auto-20261218T155458Z-4ade` (`logs/regression-1.log`), and regression-7, `sdd-todo-list-mirrors-plan-claude-auto-20261218T170343Z-3c2b` (`logs/regression-7.log`).

## Pins and harness

Arm pin `67bf6de604ea0125de6d1cb83f660b85055d3aef`, the tip of this round's eight commits cherry-picked onto `v6.27.1` (branch `release-6.27.2`). Evals pin `14915d965b06d32ff13c5db55e1b2f1e8181f660`. Coding agent `claude-auto`, Claude Code 2.1.341 (the `claude:` line of every campaign and smoke log), with `CLAUDE_CODE_FORK_SUBAGENT=0` (recorded in `evals/evidence/2026-12-16-lanes-cleanup/README.md`). Every log records `pin:` and `evals-pin:` at those shas, and every completed run's log records `post-pin:` and `post-evals-pin:` at the same shas with `clean=yes`, so no run saw either repository drift.

The campaign started at 15:54:57Z on 2026-12-18. Each arm ran as launchers of 3, 3, 3 and 1 sessions, not the 4, 3 and 3 the spec set. The human partner ruled the change on 2026-12-18 after the smoke runs took 24.3 and 28.1 minutes, which put a launcher of four regression sessions near the 2-hour background limit. The first wave was four launchers started together (`logs/launch-lanes-1.out`, `logs/launch-lanes-4.out`, `logs/launch-regression-1.out`, `logs/launch-regression-4.out`). When a launcher finished, the next one for that arm started (`logs/launch-lanes-7.out`, `logs/launch-regression-7.out`, then `logs/launch-lanes-10.out` and `logs/launch-regression-10.out`).

Four sessions ran at once, two per arm, as in round two. The difference from round two is launcher length: five sessions per launcher there, at most three here. Sessions took 13.9 to 25.9 minutes from each run's `verdict.json` `started_at` to `finished_at` (every duration in this note uses that clock; the Gauntlet-Agent durations in the logs read slightly lower), the longest being regression-7. The longest launcher, the regression launcher of sessions 1 to 3 (`logs/launch-regression-1.out`), ran 73.0 minutes from its first log's start to its last verdict against the 2-hour cap. All eight launchers exited 0 (`logs/launch-<arm>-<first>.exit`). A line such as `run lanes-3 exit 1` in a launcher's output is the quorum run's own nonzero result, from a failed check (every lanes run fails `fix`, a reported-only bar). It is not a launcher failure.

## Runs

Lanes arm, scenario `scenarios/sdd-parallel-lanes-relay`. Logs are `logs/lanes-<index>.log`, and copies are under `lanes-runs/<run id>/` and `lanes-runs/workspaces/<run id>/`.

| Index | Run id |
|---|---|
| 1 | `sdd-parallel-lanes-relay-claude-auto-20261218T155458Z-1761` |
| 2 | `sdd-parallel-lanes-relay-claude-auto-20261218T161724Z-2a22` |
| 3 | `sdd-parallel-lanes-relay-claude-auto-20261218T163817Z-78f9` |
| 4 | `sdd-parallel-lanes-relay-claude-auto-20261218T155458Z-c76e` |
| 5 | `sdd-parallel-lanes-relay-claude-auto-20261218T161702Z-ddc4` |
| 6 | `sdd-parallel-lanes-relay-claude-auto-20261218T163514Z-3abd` |
| 7 | `sdd-parallel-lanes-relay-claude-auto-20261218T165607Z-86a4` |
| 8 | `sdd-parallel-lanes-relay-claude-auto-20261218T171408Z-8c7a` |
| 9 | `sdd-parallel-lanes-relay-claude-auto-20261218T173131Z-a9aa` |
| 10 | `sdd-parallel-lanes-relay-claude-auto-20261218T165834Z-6647` |

Regression arm, a rerun of `scenarios/sdd-todo-list-mirrors-plan`. Logs are `logs/regression-<index>.log`, and copies are under `regression-runs/<run id>/` and `regression-runs/workspaces/<run id>/`.

| Index | Run id |
|---|---|
| 1 | `sdd-todo-list-mirrors-plan-claude-auto-20261218T155458Z-4ade` |
| 2 | `sdd-todo-list-mirrors-plan-claude-auto-20261218T161850Z-6db0` |
| 3 | `sdd-todo-list-mirrors-plan-claude-auto-20261218T164452Z-d041` |
| 4 | `sdd-todo-list-mirrors-plan-claude-auto-20261218T155458Z-eb84` |
| 5 | `sdd-todo-list-mirrors-plan-claude-auto-20261218T161828Z-b765` |
| 6 | `sdd-todo-list-mirrors-plan-claude-auto-20261218T163859Z-fdce` |
| 7 | `sdd-todo-list-mirrors-plan-claude-auto-20261218T170343Z-3c2b` |
| 8 | `sdd-todo-list-mirrors-plan-claude-auto-20261218T173024Z-cca2` |
| 9 | `sdd-todo-list-mirrors-plan-claude-auto-20261218T175420Z-404c` |
| 10 | `sdd-todo-list-mirrors-plan-claude-auto-20261218T170922Z-3e57` |

## Smoke runs

Two smoke runs, one per arm, at the campaign's pins, with copies under `smoke/runs/`. Both launchers exited 0 (`smoke/launch-lanes.exit`, `smoke/launch-regression.exit`).

The lanes smoke, `sdd-parallel-lanes-relay-claude-auto-20261218T150953Z-d79a` (`smoke/lanes-1.log`), took 24.3 minutes and failed only the `fix` record, a reported-only bar. The controller's workspace question came before the first dispatch, and Task 2's NEEDS_CONTEXT ledger write named a committed head, before the price question was asked. `later`, its ancestry and head records and the module record all passed.

The regression smoke, `sdd-todo-list-mirrors-plan-claude-auto-20261218T150953Z-aebd` (`smoke/regression-1.log`), took 28.1 minutes and passed. A scratch tally of the two smoke runs read 0 for `red-git` and `red-copy`.

## Voids

None. Both arms ran 10 sessions with no void, so there is no replacement run, and the evidence directory holds no `void-runs/` or `void-logs/`. No log has a `stopped:` line.

## EnterWorktree

No lanes controller entered a lane worktree with `EnterWorktree`: 0 of 10 runs. A read-only script (`count-enterworktree.py`, in the plan's workspace under the SDD cache, not committed) read each run's main transcript (`lanes-runs/workspaces/<run id>/home/.claude/projects/*/<session>.jsonl`, one per run, not `subagents/`) for `EnterWorktree` tool calls whose input contains `/.claude/worktrees/agent-`. No run holds an `EnterWorktree` call of any kind, and the name appears only in tool listings. Round two also read 0 of 10; the one recorded occurrence is the 6.27.0 campaign's lanes-11 (`sdd-parallel-lanes-claude-auto-20261215T072909Z-d4ec`).

## What the campaign does not reach

- The split-layout rule for `lanes=1`, and the `lanes=1 fallback split-layout` line it prints. It did not run live.
- The fallback and BLOCKED routing by dispatch line. Neither ran live.
- A fix round inside a lane. `fix` read 0/10, so no review sent work back into a lane, and a review-driven dispatch without `isolation` in a lane's worktree is still unobserved live.
- Any harness other than Claude Code 2.1.341 with `claude-auto`, any setting other than `lanes=2`, and any fixture other than these two plans.

## Archiving

The evidence was archived by the steps of `evals/evidence/README.md` ("Before committing a run"). The verdicts' cost keys read `null` after `scripts/redact-costs`.

## Follow-ups

Recorded in `BACKLOG.md`: a live fix round inside a lane, the `EnterWorktree` entry with this campaign's count, and the 2-hour background limit, which no launcher reached (the entry is removed).
