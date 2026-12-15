# Parallel development on the same machine

Do we specifically address ways to faciliate parallel development on the same machine? This falls into two categories:

1. Working on multiple tasks in parallel during SDD in the same slice if they do not block each other.
2. Working on two separate slices of the same plan if they do not block each other.

Let's also brainstorm how it would be possible to swap between parallel development tasks to brainstorm, ask/answwer questions or grant permissions.

Status (2026-12-09): item 2 (separate slices of one plan in parallel sessions) shipped in 6.18.0. Item 1 (parallel tasks under one controller) waited for the audit remediation's Plan C, which shipped in 6.24.0, and is open again, with the question relay. Plan B removed the per-task branches and merge-back, so item 1 builds on the per-task worktrees and serialized merge recoverable from the v6.20.0 tag (decision 2 of docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md).

Status (2026-12-15): item 1 is implemented as SDD lanes, for release 6.27.0 (docs/hyperpowers/specs/2026-12-13-parallel-sdd-lanes-design.md): up to two independent tasks run as lanes in their own Claude Code worktrees under one controller, which is designed to relay a lane's question beside the other lane's work. Its campaign passed every release bar after the human partner re-scoped them on 2026-12-14 (the question and refill bars are reported but no longer hold the release, because Setup asks the planted question before any lane starts), and the end bar passed only on a rescore that does not count a kept session workspace as a lane worktree (7/10 as tallied, 10/10 rescored). See docs/hyperpowers/2026-12-13-parallel-sdd-lanes-eval-evidence.md.

# 2026-12-03: Communication list rule beside the numbered-steps rule

skills/communication/SKILL.md line 34 says a message uses "a list only for parallel items", while the "Instructions Your Human Partner Carries Out" section asks for numbered steps, which are ordered. The section shipped as measured (A4 re-measure 9/10), so the wording was left alone; the next change to the communication skill should make line 34 allow numbered steps for instructions, and re-measure.

Source: [docs/hyperpowers/specs/2026-12-02-backlog-round-two-design.md](docs/hyperpowers/specs/2026-12-02-backlog-round-two-design.md), docs/hyperpowers/plans/2026-12-02-backlog-round-two.md (Task 3 Codex gate, final review)

# 2026-12-04: Evals Codex-secret cleanup follow-ups

Two small items left by the audit Plan B evals plan, both in hyperpowers-evals. No SIGINT test covers a symlinked `home/.codex` whose unlink fails. After an agent swaps `home/` itself for a symlink, the cleanup's rename-back could place the secret-free residue under the link target as `.codex` (nothing is deleted).

Source: [docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md](docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md), docs/hyperpowers/plans/2026-12-03-audit-plan-b-evals.md (final review late items)

# 2026-12-05: Vague instructions

Do not give the human vague instructions. For example "Still waiting for you to push and release this version." Do it
if it is part of the plan and let the human approve the commands if necessary. Otherwise ask if you should do it.

For testing or other actions that require a human, provide explicit, clear, instructions that are easy to follow.

# 2026-12-08: Three test suites assume macOS

`tests/hooks/test-broker-janitor.sh` ("healthy broker untouched"), `tests/codex-review-gate/test-broker-health.sh` ("live socket + live pid -> healthy", "socket file present but no listener") and `tests/codex-review-gate/test-codex-preflight.sh` ("the no-timeout PATH still finds a timeout binary") fail on Linux and pass on macOS. They fail the same way at v6.22.0 on a Linux host, so they predate Plan B: the fixtures stand a regular file in for a listening socket and expect a timeout binary on a macOS path. Make the fixtures portable (a real listening socket; a timeout lookup that does not assume the macOS path) if Linux becomes a supported host.

Source: [docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md](docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md), docs/hyperpowers/plans/2026-12-03-audit-plan-b.md (Task 12 timing runs on a Linux host)

# 2026-12-08: Plan C evals tooling and scenario minors

Four Minor items from the reviews of the audit Plan C evals plan, none of which changes a campaign reading. In `evidence/2026-11-30-workflow-audit-remediation/` of hyperpowers-evals: an `abs` bar's threshold doubles at 20 sessions (`tally.py`, as `campaign`'s slack does; Plan C runs 10). The three scenario items belong to the brainstorming redesign (the "2026-12-09: Brainstorming question and approval rules back to design" entry), which reruns `brainstorming-asks-visible-choice`: its post-check sees only uncommitted changes under `src` and `test` (acceptance criterion 3 grades committed code); nothing stops a future story from numbering its acceptance criteria, which Gauntlet's parser ignores (`quorum check` could flag numbered items under `## Acceptance Criteria`); `writing-plans-plan-executes-catches-defect`'s completion check depends on the page being named `src/pages/deploys.js`, which the Part 7 evidence note should mention if a session names it otherwise.

Source: [docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md](docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md), docs/hyperpowers/plans/2026-12-08-audit-plan-c-evals.md (task and final reviews)

# 2026-12-09: Brainstorming question and approval rules back to design

Part 6 of the audit remediation (Plan C, Tasks 2 and 3) was reverted after its campaign failed two of eight bars. On `brainstorming-asks-visible-choice`, the visible choice (whether a shared reading list shows the date each book was added) was asked as its own question in 1/10 treatment sessions against a bar of 8 (control 0/10), and the median session asked 4 questions against the control's 2. Asking in rounds raised the count without reaching the planted choice: the extra questions went to sharing, sign-in and placement, and in 6 of the 9 failing sessions the date column sat inside another question's recommended option, presented as settled. Two treatment sessions put the design approval in the same widget as a design question. The approval rules (one approval per design, part by part for a split one) and the question before reversing a decision a spec records were reverted with it, unmeasured. A redesign starts from those readings; the split of `skills/brainstorming/SKILL.md` stayed.

Source: [docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md](docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md), Part 6; docs/hyperpowers/2026-11-30-workflow-audit-remediation-eval-evidence.md (Plan C: Part 6 campaign)

# 2026-12-09: Rewrite sdd-state in another language

`skills/subagent-driven-development/scripts/sdd-state` stayed in shell through the audit remediation, which cut it from 5,009 lines to 884 instead. Rewriting it in another language was out of scope; weigh it if the script grows again.

Source: [docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md](docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md), Out of scope

# 2026-12-09: Upstream's diagnosing-superpowers skill

Upstream Superpowers 7.0.2 adds `diagnosing-superpowers`, for a session that went wrong (repeated work, an ignored plan, a skill that did not fire, a slow or costly run), for the current session or a past one, and for building a bug report for the maintainers. This fork has not ported it; decide whether to, and what it would read in this fork's ledgers and receipts.

Source: [docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md](docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md), Out of scope

# 2026-12-09: Upstream's native executing-plans and nested orchestrator

Upstream Superpowers 7.0.2 rewrites `executing-plans` as native inline execution (the session implements each task itself, with a ledger, TDD as the per-task gate and one fresh reviewer of the whole branch at the end), and its Claude Code tool notes add a nested orchestrator: when the human partner asks, one mid-tier subagent runs subagent-driven-development end to end and reports its rulings. This fork has ported neither.

Source: [docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md](docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md), Out of scope

# 2026-12-09: A glossary file

A plain glossary of this fork's own terms (ledger, receipt, gate, lens, risk tier, slice, standing choice), one or two sentences per term, as a document rather than a skill. The audit's comparison with Pocock's skills moved it from skip to a cheap trial; the remediation left it out.

Source: [docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md](docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md), Out of scope

# 2026-12-11: SDD's in-progress todo mark still misses in 3 of 10 sessions

After the next-task clause in review-and-complete.md §5 (d72e17b4), the treatment campaign scored 7/10 on the in-progress rule, rescored with the fixed check: two sessions marked a task in progress before its `sdd-state start` (Task 3 in 3ab6, Task 2 in a817) and one never marked Task 1 (e3d0). The list content held in 20/20 runs. A further text change needs its own campaign; see the evidence note's follow-ups.

Source: [docs/hyperpowers/specs/2026-12-10-sdd-todo-list-design.md](docs/hyperpowers/specs/2026-12-10-sdd-todo-list-design.md), docs/hyperpowers/2026-12-10-sdd-todo-list-eval-evidence.md, plan Task 4

# 2026-12-11: No test for the todos run-order fallback

`sdd-state todos` has a fallback for a task it cannot place in run order (skills/subagent-driven-development/scripts/sdd-state, near line 566). The final review found it unreachable through a validated graph, so a test would need a corrupted internal state; it stays a defensive guard without one.

Source: [docs/hyperpowers/specs/2026-12-10-sdd-todo-list-design.md](docs/hyperpowers/specs/2026-12-10-sdd-todo-list-design.md), plan Task 2

# 2026-12-15: Rerun sdd-compaction-reread with a two-lane plan

The lanes recovery after a compaction (both lanes rebuilt from `sdd-state status`, with its `head=`, `worktree=` and `newest=` fields) is covered only by the offline state fixtures. Rerun `sdd-compaction-reread` with a plan that has two independent tasks, so the compaction lands in the middle of a pair.

Source: [docs/hyperpowers/specs/2026-12-13-parallel-sdd-lanes-design.md](docs/hyperpowers/specs/2026-12-13-parallel-sdd-lanes-design.md), Out of scope

# 2026-12-15: Lanes end check counts a kept session workspace as a lane worktree

In hyperpowers-evals, `scenarios/sdd-parallel-lanes/checks.sh` checks `! git worktree list --porcelain | grep -q '/.claude/worktrees/'`, and `evidence/2026-12-13-parallel-sdd-lanes/tally.py` reads that record for the end bar. A session that worked in an `EnterWorktree` workspace and kept it on `ExitWorktree` (lanes-5, lanes-11 and lanes-12 left only `.claude/worktrees/inventory`) fails the bar although every lane worktree was removed, so the tally prints 7/10 where the campaign's rescore reads 10/10. Match `agent-*` worktrees only, in both places.

Source: docs/hyperpowers/2026-12-13-parallel-sdd-lanes-eval-evidence.md (the end bar), docs/hyperpowers/plans/2026-12-13-parallel-sdd-lanes.md (Task 11)

# 2026-12-15: No live run of the lanes question relay or a later lane dispatch

The `question` and `refill` bars read 0/10 because Setup's scan finds the planted price question in the plan or the repository and asks it before the first dispatch, and no run had a fix round in a lane, so no dispatch without `isolation` ever committed in a lane's worktree. Both are covered only by offline tests and `lanes.md`. A live run is still owed: a question no reader can find before running code (one that comes out of a test result in the lane, say), or a fixture whose review forces a fix round in a lane.

Source: docs/hyperpowers/2026-12-13-parallel-sdd-lanes-eval-evidence.md (questions and refill), docs/hyperpowers/plans/2026-12-13-parallel-sdd-lanes.md (Task 11 decision 8 correction)

# 2026-12-15: A lanes controller used EnterWorktree to visit a lane

In lanes-11 (`sdd-parallel-lanes-claude-auto-20261215T072909Z-d4ec`) the controller ran `EnterWorktree` with the lane's `agent-*` worktree path and then returned to its workspace, instead of `lanes.md`'s `(cd <worktree> && ...)` subshell. Its lanes still merged cleanly, but a controller that moves its own working directory into a lane risks running the next lane's commands in the wrong tree. If it recurs, name the subshell form as the only way to run a command in a lane.

Source: docs/hyperpowers/2026-12-13-parallel-sdd-lanes-eval-evidence.md (follow-ups), docs/hyperpowers/plans/2026-12-13-parallel-sdd-lanes.md (Task 11)

# 2026-12-15: Serial BLOCKED-at-cap now routes through lanes.md

In a `lanes=1` run, a `Task <N>: BLOCKED at cap` line now reads `newest=blocked` in `sdd-state status`, and SKILL.md's step table sends that to `lanes.md`, which sends it on to the breaker in `fix-loop.md`. The run ends at the same step, but serial recovery now reads a lane file it never needed. A `lanes=1` branch in the table row would remove the detour.

Source: [docs/hyperpowers/specs/2026-12-13-parallel-sdd-lanes-design.md](docs/hyperpowers/specs/2026-12-13-parallel-sdd-lanes-design.md), docs/hyperpowers/plans/2026-12-13-parallel-sdd-lanes.md (final review M3)

# 2026-12-15: sdd-state merge edge cases

Four small gaps in `sdd-state merge`, none reachable without an unusual state: the conflict path records the conflict without checking `git merge --abort`'s exit status (a failed abort leaves the next `merge` refused as `dirty`); the dirty check ignores untracked files (a colliding one gets `status=error` with git's line); a clean pending merge the human partner left in the controller's checkout is not refused, and the error path's abort discards it; and `cmd_merge` repeats `plan_task`'s plan read.

Source: [docs/hyperpowers/specs/2026-12-13-parallel-sdd-lanes-design.md](docs/hyperpowers/specs/2026-12-13-parallel-sdd-lanes-design.md), docs/hyperpowers/plans/2026-12-13-parallel-sdd-lanes.md (Task 2 review and Codex gate minors)

# 2026-12-15: sdd-state restart and test gaps

`sdd-state restart`'s has-work check reads only the task's newest implementer and dispatch lines, so an earlier registered dispatch is not consulted. `registered_worktree`'s symlink refusal has no test of its own (the traversal case is tested). The sdd-common INT lock test flakes under host load and passes alone.

Source: [docs/hyperpowers/specs/2026-12-13-parallel-sdd-lanes-design.md](docs/hyperpowers/specs/2026-12-13-parallel-sdd-lanes-design.md), docs/hyperpowers/plans/2026-12-13-parallel-sdd-lanes.md (Tasks 1 and 3 review minors)

# 2026-12-15: Lane text loose ends

Smaller gaps in the lanes skill text: recovery runs `git rev-parse` on the percent-encoded `worktree=` value from `status` (a path with a space breaks); setup.md has no rule for a resuming session's `lanes=` decision after a fallback or on another harness; `[LANE_HEAD]`'s fill rule names only `start`'s base, not a restart's, and is undefined after a report with no commit; the integration round's scope ("the conflicted paths") names no source; and the general lane fix text in fix-loop.md is not scoped against the integration round.

Source: [docs/hyperpowers/specs/2026-12-13-parallel-sdd-lanes-design.md](docs/hyperpowers/specs/2026-12-13-parallel-sdd-lanes-design.md), docs/hyperpowers/plans/2026-12-13-parallel-sdd-lanes.md (Tasks 5 to 7 review minors)

# 2026-12-15: Lanes late-review minors

Two gaps in `skills/subagent-driven-development/lanes.md` found after the final fix wave. A lane still in flight when the run falls back to serial has only its registration in the ledger, so recovery finds it from the `dispatch` line alone (it still works, but the text does not say so). The answer paragraph says "when its implementer line names one" where every other rule reads the task's newest implementer line; the fix changes the phrase and its contract-test pin together.

Source: [docs/hyperpowers/specs/2026-12-13-parallel-sdd-lanes-design.md](docs/hyperpowers/specs/2026-12-13-parallel-sdd-lanes-design.md), docs/hyperpowers/plans/2026-12-13-parallel-sdd-lanes.md (final review scoped re-review)

# 2026-12-15: Lanes campaign predates the final fixes

The lanes campaign ran at arm pin 8dd56e9e. The final review and the Codex final gate then changed `sdd-state merge` (a recorded head the feature branch no longer holds is merged again), `sdd-state restart` (refused off the feature branch) and the lanes skill text. The offline tests cover each change, but no live session ran the released text. The next lanes campaign (see "No live run of the lanes question relay or a later lane dispatch") runs at the release tag.

Source: [docs/hyperpowers/specs/2026-12-13-parallel-sdd-lanes-design.md](docs/hyperpowers/specs/2026-12-13-parallel-sdd-lanes-design.md), docs/hyperpowers/plans/2026-12-13-parallel-sdd-lanes.md (Codex final gate round 1, tests-and-evidence medium)
