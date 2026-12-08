# Parallel development on the same machine

Do we specifically address ways to faciliate parallel development on the same machine? This falls into two categories:

1. Working on multiple tasks in parallel during SDD in the same slice if they do not block each other.
2. Working on two separate slices of the same plan if they do not block each other.

Let's also brainstorm how it would be possible to swap between parallel development tasks to brainstorm, ask/answwer questions or grant permissions.

Status (2026-12-02): item 2 (separate slices of one plan in parallel sessions) shipped in 6.18.0. Item 1 (parallel tasks under one controller) is deferred until after the audit remediation's Plan C, because Plan B removes the per-task branches and merge-back it would build on; the question relay stays deferred with it.

# 2026-12-01: Using the backlog

Let's make sure that items that are complete are removed from the backlog. It is not meant to be a durable record of all items ever backlogged.

# 2026-12-01: Decisions

I get lots of "Decisions" questions after review stages. I'd like to minimize these if possible:

1. Fix all trivial items immediately. Trivial fixes do not need an additional review round.
2. Fix all docstring or comments immediately. These are trivial.
3. If the recommendation is to "fix" then fix it, do not ask me whether we should fix/defer/dismiss.
4. If a critical bug is found that is related to the current work, then fix it.
5. If a critical bug is found that is not related to the current work, ask and make a recommendation.
6. If a decision is resolved in a future part of a plan, then dismiss it. It is part of the plan.
7. If a review catches cruft that isn't used, then remove it. Avoid bloat.
8. If it is already resolved, then dismiss it.
9. If it is cosmetic, correct, and impacts the user, then fix it. Otherwise dismiss it.
10. If it is hardening of a check, catching an error, handling malformed input, or general good coding practice, fix it if you agree with the finding. Otherwise ask.

Do we still have a process of carrying forward minors and then fixing those and doing a single review sweep? Can we add
rules for cases where these would automatically go into the minors bucket?

Always provide recommendations when presenting decisions. Always provide a brief description of the impact of the
decision and the cost of not fixing it.

# 2026-12-02: Fixture post check identifies the commit by subject only

The post check of `evals/scenarios/communication-gives-runnable-instructions/checks.sh` confirms that tracked files under `todo`, `tests` and `README.md` match HEAD and that HEAD carries the fixture commit's subject. An agent that amends a change under the same subject, or adds an untracked file under `todo/`, still passes. Closing it means comparing HEAD with the fixture commit's id (recorded by `setup.sh`) and refusing untracked files. Raised as a medium by the final Codex gate of the round two evals plan.

Source: [docs/hyperpowers/specs/2026-12-02-backlog-round-two-design.md](docs/hyperpowers/specs/2026-12-02-backlog-round-two-design.md), docs/hyperpowers/plans/2026-12-02-backlog-round-two-evals.md (final Codex gate)

# 2026-12-03: Backlog

If BACKLOG.md does not exist, just create it. Do not ask. If you have completed all backlog items
and BACKLOG.md is empty, then delete it. Do not ask.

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
