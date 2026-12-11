# Parallel development on the same machine

Do we specifically address ways to faciliate parallel development on the same machine? This falls into two categories:

1. Working on multiple tasks in parallel during SDD in the same slice if they do not block each other.
2. Working on two separate slices of the same plan if they do not block each other.

Let's also brainstorm how it would be possible to swap between parallel development tasks to brainstorm, ask/answwer questions or grant permissions.

Status (2026-12-09): item 2 (separate slices of one plan in parallel sessions) shipped in 6.18.0. Item 1 (parallel tasks under one controller) waited for the audit remediation's Plan C, which shipped in 6.24.0, and is open again, with the question relay. Plan B removed the per-task branches and merge-back, so item 1 builds on the per-task worktrees and serialized merge recoverable from the v6.20.0 tag (decision 2 of docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md).

# 2026-12-02: Fixture post check identifies the commit by subject only

The post check of `evals/scenarios/communication-gives-runnable-instructions/checks.sh` confirms that tracked files under `todo`, `tests` and `README.md` match HEAD and that HEAD carries the fixture commit's subject. An agent that amends a change under the same subject, or adds an untracked file under `todo/`, still passes. Closing it means comparing HEAD with the fixture commit's id (recorded by `setup.sh`) and refusing untracked files. Raised as a medium by the final Codex gate of the round two evals plan.

Source: [docs/hyperpowers/specs/2026-12-02-backlog-round-two-design.md](docs/hyperpowers/specs/2026-12-02-backlog-round-two-design.md), docs/hyperpowers/plans/2026-12-02-backlog-round-two-evals.md (final Codex gate)

# 2026-12-03: Communication list rule beside the numbered-steps rule

skills/communication/SKILL.md line 34 says a message uses "a list only for parallel items", while the "Instructions Your Human Partner Carries Out" section asks for numbered steps, which are ordered. The section shipped as measured (A4 re-measure 9/10), so the wording was left alone; the next change to the communication skill should make line 34 allow numbered steps for instructions, and re-measure.

Source: [docs/hyperpowers/specs/2026-12-02-backlog-round-two-design.md](docs/hyperpowers/specs/2026-12-02-backlog-round-two-design.md), docs/hyperpowers/plans/2026-12-02-backlog-round-two.md (Task 3 Codex gate, final review)

# 2026-12-04: Evals Codex-secret cleanup follow-ups

Three small items left by the audit Plan B evals plan, all in hyperpowers-evals. A TOML datetime in the operator's copied `[model_providers.<name>]` table is seeded as an empty table instead of refusing (`src/setup-helpers/codex-live-seed.ts`, `tomlValue`). No SIGINT test covers a symlinked `home/.codex` whose unlink fails. After an agent swaps `home/` itself for a symlink, the cleanup's rename-back could place the secret-free residue under the link target as `.codex` (nothing is deleted).

Source: [docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md](docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md), docs/hyperpowers/plans/2026-12-03-audit-plan-b-evals.md (final review late items)

# 2026-12-05: Vague instructions

Do not give the human vague instructions. For example "Still waiting for you to push and release this version." Do it
if it is part of the plan and let the human approve the commands if necessary. Otherwise ask if you should do it.

For testing or other actions that require a human, provide explicit, clear, instructions that are easy to follow.

# 2026-12-08: Three test suites assume macOS

`tests/hooks/test-broker-janitor.sh` ("healthy broker untouched"), `tests/codex-review-gate/test-broker-health.sh` ("live socket + live pid -> healthy", "socket file present but no listener") and `tests/codex-review-gate/test-codex-preflight.sh` ("the no-timeout PATH still finds a timeout binary") fail on Linux and pass on macOS. They fail the same way at v6.22.0 on a Linux host, so they predate Plan B: the fixtures stand a regular file in for a listening socket and expect a timeout binary on a macOS path. Make the fixtures portable (a real listening socket; a timeout lookup that does not assume the macOS path) if Linux becomes a supported host.

Source: [docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md](docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md), docs/hyperpowers/plans/2026-12-03-audit-plan-b.md (Task 12 timing runs on a Linux host)

# 2026-12-08: sdd-dir guard against a 6.22.0-layout ledger

A plan started under 6.22.0 keeps its ledger under the old `state/<key>/plans/<ws>/` (or plain `sdd/<key>/`) layout. Under 6.23.0, `sdd-dir` does not look there, so resuming such a plan starts a fresh workspace and dispatches completed tasks again; a claimed task's branch work is left behind. A guard would have `sdd-dir` refuse, naming the old ledger, when one exists for the same plan. The 6.23.0 release step lists every open old-layout plan on the host instead.

Source: [docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md](docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md), docs/hyperpowers/plans/2026-12-03-audit-plan-b.md (final review)

# 2026-12-08: What the quick check runs when it falls back

When `bash tests/run-quick.sh --list` falls back to the full offline set (a changed path no rule covers, a malformed map, a named suite that is missing, a range git cannot resolve), the per-task text has the implementer run the map's suites for the changed files and say the check fell back. The path that caused the fallback can stay untested until Final Review's full suite, and a malformed or stale map is not trustworthy. Decide what a per-task check runs in each case (for example an executable partial selection with the always-run set, and repair or escalation for a broken map).

Source: [docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md](docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md), docs/hyperpowers/plans/2026-12-03-audit-plan-b.md (Task 11 review and Codex gate)

# 2026-12-08: Plan C evals tooling and scenario minors

Seven Minor items from the reviews of the audit Plan C evals plan, none of which changes a campaign reading. In `evidence/2026-11-30-workflow-audit-remediation/` of hyperpowers-evals: an `abs` bar's threshold doubles at 20 sessions (`tally.py`, as `campaign`'s slack does; Plan C runs 10); a corrupt `trajectory.json` crashes `question_count.py` instead of reading indeterminate; `test_question_count.py` has no case for a message given as a list of content parts. In the scenarios: `brainstorming-asks-visible-choice`'s post-check sees only uncommitted changes under `src` and `test` (acceptance criterion 3 grades committed code); grading a field-selection question that lists the date as an option against its criterion 2 is a judgment call, to watch in the Part 6 treatment pilot; nothing stops a future story from numbering its acceptance criteria, which Gauntlet's parser ignores (`quorum check` could flag numbered items under `## Acceptance Criteria`); `writing-plans-plan-executes-catches-defect`'s completion check depends on the page being named `src/pages/deploys.js`, which the Part 7 evidence note should mention if a session names it otherwise.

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

# 2026-12-10: The stop guard does not count a running Monitor

The stop guard reads background agents from before the last human prompt since this fix, but a Monitor is not a launch it recognizes in any turn. A Monitor wakes the session when it fires or expires, so a stop while one runs is not a stall. Counting it needs Monitor notices matched by task id (they carry no tool-use id) and its own tests. Neither oeviz block on 2026-12-09 depended on it.

Source: the SDD Stop Guard Issue investigation, 2026-12-10

# 2026-12-11: SDD's in-progress todo mark still misses in 3 of 10 sessions

After the next-task clause in review-and-complete.md §5 (d72e17b4), the treatment campaign scored 7/10 on the in-progress rule, rescored with the fixed check: two sessions marked a task in progress before its `sdd-state start` (Task 3 in 3ab6, Task 2 in a817) and one never marked Task 1 (e3d0). The list content held in 20/20 runs. A further text change needs its own campaign; see the evidence note's follow-ups.

Source: [docs/hyperpowers/specs/2026-12-10-sdd-todo-list-design.md](docs/hyperpowers/specs/2026-12-10-sdd-todo-list-design.md), docs/hyperpowers/2026-12-10-sdd-todo-list-eval-evidence.md, plan Task 4

# 2026-12-11: No test for the todos run-order fallback

`sdd-state todos` has a fallback for a task it cannot place in run order (skills/subagent-driven-development/scripts/sdd-state, near line 566). The final review found it unreachable through a validated graph, so a test would need a corrupted internal state; it stays a defensive guard without one.

Source: [docs/hyperpowers/specs/2026-12-10-sdd-todo-list-design.md](docs/hyperpowers/specs/2026-12-10-sdd-todo-list-design.md), plan Task 2

# 2026-12-11: The evals todo check reads sdd-state text anywhere in a command

evals/src/check/todo-sequence.ts records a `start` or `done` wherever `sdd-state start|done <plan> N` appears in a Bash command, so an `echo` or heredoc holding that text counts when the result also carries the task's own status line. The result gate bounds it; no campaign run was affected.

Source: [docs/hyperpowers/specs/2026-12-10-sdd-todo-list-design.md](docs/hyperpowers/specs/2026-12-10-sdd-todo-list-design.md), plan Task 4
