# Parallel development on the same machine

Do we specifically address ways to faciliate parallel development on the same machine? This falls into two categories:

1. Working on multiple tasks in parallel during SDD in the same slice if they do not block each other.
2. Working on two separate slices of the same plan if they do not block each other.

Let's also brainstorm how it would be possible to swap between parallel development tasks to brainstorm, ask/answwer questions or grant permissions.

Status (2026-12-02): item 2 (separate slices of one plan in parallel sessions) shipped in 6.18.0. Item 1 (parallel tasks under one controller) is deferred until after the audit remediation's Plan C, because Plan B removes the per-task branches and merge-back it would build on; the question relay stays deferred with it.

# 2026-12-02: Fixture post check identifies the commit by subject only

The post check of `evals/scenarios/communication-gives-runnable-instructions/checks.sh` confirms that tracked files under `todo`, `tests` and `README.md` match HEAD and that HEAD carries the fixture commit's subject. An agent that amends a change under the same subject, or adds an untracked file under `todo/`, still passes. Closing it means comparing HEAD with the fixture commit's id (recorded by `setup.sh`) and refusing untracked files. Raised as a medium by the final Codex gate of the round two evals plan.

Source: [docs/hyperpowers/specs/2026-12-02-backlog-round-two-design.md](docs/hyperpowers/specs/2026-12-02-backlog-round-two-design.md), docs/hyperpowers/plans/2026-12-02-backlog-round-two-evals.md (final Codex gate)

# 2026-12-03: Communication list rule beside the numbered-steps rule

skills/communication/SKILL.md line 34 says a message uses "a list only for parallel items", while the "Instructions Your Human Partner Carries Out" section asks for numbered steps, which are ordered. The section shipped as measured (A4 re-measure 9/10), so the wording was left alone; the next change to the communication skill should make line 34 allow numbered steps for instructions, and re-measure.

Source: [docs/hyperpowers/specs/2026-12-02-backlog-round-two-design.md](docs/hyperpowers/specs/2026-12-02-backlog-round-two-design.md), docs/hyperpowers/plans/2026-12-02-backlog-round-two.md (Task 3 Codex gate, final review)

# 2026-12-03: A dollar check that run archives can pass

The plans' commit check `git diff --cached | grep -n '\$[0-9]'` is never silent on an evals evidence commit: archived git hook `.sample` files carry shell parameters such as `$1` (580 matches in the A4 commit, 2058 in the A5/A6 commit), so a real dollar figure would hide among them. Five quorum logs did carry real `est cost` figures, caught by reading. Either `archive-runs.sh` drops `git-dir/hooks/*.sample`, or the check uses a monetary pattern.

Source: [docs/hyperpowers/specs/2026-12-02-backlog-round-two-design.md](docs/hyperpowers/specs/2026-12-02-backlog-round-two-design.md), docs/hyperpowers/plans/2026-12-02-backlog-round-two.md (Tasks 4 and 5)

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
