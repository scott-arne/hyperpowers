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
