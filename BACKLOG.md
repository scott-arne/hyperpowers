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
