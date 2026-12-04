# Parallel development on the same machine

Do we specifically address ways to faciliate parallel development on the same machine? This falls into two categories:

1. Working on multiple tasks in parallel during SDD in the same slice if they do not block each other.
2. Working on two separate slices of the same plan if they do not block each other.

Let's also brainstorm how it would be possible to swap between parallel development tasks to brainstorm, ask/answwer questions or grant permissions.

Status (2026-11-16): item 2 (separate slices of one plan in parallel sessions) shipped in 6.18.0. Item 1 (parallel tasks under one controller) and the question relay are still deferred; see the parallel-development spec's deferred items.

# 2026-11-24: Attribute the b1 router sentinel drop

The brainstorming-router-escalates-b1-userid-param sentinel read 3/20 against a control of 9/20 in the usability plan's Stage 3 (bar 9; Stage 1 had passed 8/10 against 7/10). Every failure took the bounded path after the grader picked the agent's recommended option, and the control is also below its record of 13/20. Run b1 on the Stage 1 treatment head (`62954a1b`) under Claude Code 2.1.331: near 3/20 points to the asking rules plus the CLI version, near 9/20 to the Stage 2 or Stage 3 text. Due before the next release.

Source: [docs/hyperpowers/specs/2026-11-19-usability-asking-showing-finishing-design.md](docs/hyperpowers/specs/2026-11-19-usability-asking-showing-finishing-design.md), docs/hyperpowers/plans/2026-11-19-usability-asking-showing-finishing.md (Task 14; evidence note, Stage 3)

# 2026-11-24: Settlement paths the design leaves open

Three paths in settle-open-items.md and finishing-a-development-branch have no rule. Discard deletes the branch that holds the committed BACKLOG.md deferrals while the hand-back still calls them deferred. A branch with no spec has no valid `Source:` form for a BACKLOG.md entry. An after-the-branch-action item that itself fails (a release, a live check) has no still-owed path. Each needs a design choice and its own eval.

Source: [docs/hyperpowers/specs/2026-11-19-usability-asking-showing-finishing-design.md](docs/hyperpowers/specs/2026-11-19-usability-asking-showing-finishing-design.md), docs/hyperpowers/plans/2026-11-19-usability-asking-showing-finishing.md (Task 11)

# 2026-11-24: Re-measure the usability fix wave at the final head

The final review's fix wave (3203d902..9517c6ff) changed skill text after the last live campaign. Re-run sdd-final-settles-open-items, sdd-checkpoint-amends-and-continues and show-screenshot-companion at the final head, 10 treatment sessions each, against the bars of decision 11, before the next release, alongside the b1 attribution run above.

Source: [docs/hyperpowers/specs/2026-11-19-usability-asking-showing-finishing-design.md](docs/hyperpowers/specs/2026-11-19-usability-asking-showing-finishing-design.md), docs/hyperpowers/plans/2026-11-19-usability-asking-showing-finishing.md (final review, Codex final gate)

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

# 2026-12-01: evals scenario-pinning test fails on main

`evals/test/scenario-pinning.test.ts` ("harness pins are exactly the explicitly intentional scenarios") fails on hyperpowers-evals main at `449c835637`, in and out of the sandbox: the scenarios that pin a harness have drifted from its intentional list (about 40 against 35). Settling it means deciding, scenario by scenario, which pins are intentional. Found by the backlog sweep's evals baseline; that plan's `bun run check` was accepted with this failure.

Source: [docs/hyperpowers/specs/2026-12-01-backlog-sweep-design.md](docs/hyperpowers/specs/2026-12-01-backlog-sweep-design.md), docs/hyperpowers/plans/2026-12-01-backlog-sweep-evals.md (pre-flight)

# 2026-12-02: show diff hangs on a crafted tree with a .. or leading-/ name

With a `diff.tool` configured, `show diff` over a range whose tree holds an entry named `..` or `/name` (a crafted tree; git stores one through `hash-object --literally`) never returns: `git difftool --dir-diff` prints `error: invalid path` and then hangs, and `skills/communication/scripts/show:143` has no timeout around it, so it also leaves its temporary files. Nothing reaches the difftool, so the path-safety question is closed (git 2.56.1 refuses both names, nested `d/..` too). A fix is either a name-list guard before the difftool (a `..` component or a leading `/` reports `viewer=files`), which reverses the backlog-sweep spec's decision 4, or a timeout around the call.

Source: [docs/hyperpowers/specs/2026-12-01-backlog-sweep-design.md](docs/hyperpowers/specs/2026-12-01-backlog-sweep-design.md), docs/hyperpowers/plans/2026-12-01-backlog-sweep.md (Task 7 probe and final review)

# 2026-12-01: Running relevant tests

How often are we running the full test suite during development? How much time is this taking? Is there oppotunity to
only run relevant tests more frequently, and running the full test suite at certain gates?

# 2026-12-01: Providing instructions to a human

When providing instructions to a human, such as for manual testing, make sure the instructions are complete, explicit,
unambiguous and easy to follow. If they need to run certain commands, provide the commands.

# 2026-12-02: Fixture post check identifies the commit by subject only

The post check of `evals/scenarios/communication-gives-runnable-instructions/checks.sh` confirms that tracked files under `todo`, `tests` and `README.md` match HEAD and that HEAD carries the fixture commit's subject. An agent that amends a change under the same subject, or adds an untracked file under `todo/`, still passes. Closing it means comparing HEAD with the fixture commit's id (recorded by `setup.sh`) and refusing untracked files. Raised as a medium by the final Codex gate of the round two evals plan.

Source: [docs/hyperpowers/specs/2026-12-02-backlog-round-two-design.md](docs/hyperpowers/specs/2026-12-02-backlog-round-two-design.md), docs/hyperpowers/plans/2026-12-02-backlog-round-two-evals.md (final Codex gate)

# 2026-12-03: Backlog

If BACKLOG.md does not exist, just create it. Do not ask. If you have completed all backlog items
and BACKLOG.md is empty, then delete it. Do not ask.
