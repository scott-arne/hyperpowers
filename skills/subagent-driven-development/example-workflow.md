## Example Workflow

```
You: I'm using Subagent-Driven Development to execute this plan.

[Resolve workspace: scripts/sdd-dir docs/hyperpowers/plans/feature-plan.md → the workspace path; its ledger holds only the identity line, a fresh start]
[Setup: branch question answered: worktree; baseline tests pass]
[Ledger: # SDD ledger — plan: docs/hyperpowers/plans/feature-plan.md — written by sdd-dir]
[Ledger: session 1f3a9c: mode worktree on feature-plan at /repo/.worktrees/feature-plan started 2026-10-20T10:00:00Z]
[Read plan file once: docs/hyperpowers/plans/feature-plan.md, and the spec its **Spec:** header names]
[Scan table into the ledger; scripts/sdd-state deps docs/hyperpowers/plans/feature-plan.md → status=deps plan=3c4d5e6 tasks=4, its lines after the table; deps --check → status=clean plan=3c4d5e6]
[The plan is committed on feature-plan already: git log -1 -- docs/hyperpowers/plans/feature-plan.md]
[Run sdd-state todos and load one todo per task, in its order]
[Ledger: session 1f3a9c: setup complete lanes=1]

Task 1: Hook installation script (declared low)

[scripts/sdd-state next docs/hyperpowers/plans/feature-plan.md → status=next tasks=1,2]
[scripts/sdd-state start docs/hyperpowers/plans/feature-plan.md 1 → status=started task=1 base=a1b2c3d4e5f6a7b8c9d0e1f2a3b4c5d6e7f8a9b0, todo: mark Task 1 in progress now, if you keep todos — BASE; the ledger gets the plan: line and Task 1: start]
[Run task-brief for Task 1; dispatch implementer with brief + report paths + context]
[Ledger: Task 1: implementer subagent-01f3 (model sonnet, session 1f3a9c, worktree /repo/.worktrees/feature-plan, branch feature-plan) — recorded for fix rounds]

Implementer: "Before I begin - should the hook be installed at user or system level?"

You: "User level (~/.config/hyperpowers/hooks/)"

Implementer: [Later]
  - Implemented install-hook command
  - Added tests, 5/5 passing
  - Self-review: Found I missed --force flag, added it
  - Committed on feature-plan

[Ledger: Task 1: report DONE install-hook command, 5/5 tests]
[Re-run the covering command myself: 5/5 — matches the report]
[Run review-package PLAN_FILE BASE HEAD; dispatch task reviewer with the path from the `wrote <path>: ...` line]
Task reviewer: Spec ✅ - all requirements met, nothing extra.
  Strengths: Good test coverage, clean. Issues: None. Task quality: Approved.

[Ledger: Task 1: review approved subagent-5a1e spec and quality approved]
[Effective tier still low, neither trigger fired: record the tier-skip event, skip the Codex task gate]
[Write tier-skips.md in this plan's workspace — Task 1's skip, one line]
[scripts/sdd-state done docs/hyperpowers/plans/feature-plan.md 1 --commits a1b2c3d..d4e5f6a → status=done task=1, todo: mark Task 1 complete now, if you keep todos]

Task 2: Recovery modes (declared standard)

[scripts/sdd-state next docs/hyperpowers/plans/feature-plan.md → status=next tasks=2,3]
[scripts/sdd-state start docs/hyperpowers/plans/feature-plan.md 2 → status=started task=2 base=d4e5f6a7b8c9d0e1f2a3b4c5d6e7f8a9b0c1d2e3, todo: mark Task 2 in progress now, if you keep todos]
[Run task-brief for Task 2; dispatch implementer with brief + report paths + context]
[Ledger: Task 2: implementer subagent-7c42 (model sonnet, session 1f3a9c, worktree /repo/.worktrees/feature-plan, branch feature-plan) — recorded for fix rounds]

Implementer: [No questions]
  - Added verify/repair modes
  - 8/8 tests passing
  - Committed on feature-plan

[Ledger: Task 2: report DONE verify/repair modes, 8/8 tests]
[Re-run the covering command myself: 8/8 — matches the report]

[Run review-package PLAN_FILE BASE HEAD; dispatch task reviewer with the path from the `wrote <path>: ...` line]
Task reviewer: Spec ❌:
  - Missing: Progress reporting (spec says "report every 100 items")
  Issues (Important): Magic number (100)

[Ledger: Task 2: review blocking subagent-9b3d missing progress reporting, magic number]
[Fix round 1, on Claude Code: dispatch a fresh foreground implementer on the recorded model (sonnet) with the brief, the report file and both findings; on a harness without the option, resume subagent-7c42 with both findings]
Implementer: Added progress reporting, extracted PROGRESS_INTERVAL constant.
  Re-ran test/recovery.test.js — 10/10 passing. Fix report appended.

[Re-run the fix's covering command myself: 10/10 — matches the fix report]

[Run review-package PLAN_FILE FIX_BASE HEAD; dispatch scoped re-review]
Re-reviewer: Missing progress reporting — ADDRESSED (src/recovery.js:41).
  Magic number — ADDRESSED (src/recovery.js:7). New breakage: none.
  Verdict: all findings addressed.

[Ledger: Task 2: fix round 1/5 (2 addressed, 0 declined, 0 open; commits d4e5f6a..b7c8d9e)]
[Ledger: Task 2: review approved subagent-2e6f all findings addressed]
[Codex per-task gate over d4e5f6a..b7c8d9e — approved; that would have been round 2 of the same five]
[Ledger: Task 2: codex gate round 1 approved no findings]
[scripts/sdd-state done docs/hyperpowers/plans/feature-plan.md 2 --commits d4e5f6a..b7c8d9e → status=done task=2, todo: mark Task 2 complete now, if you keep todos]

...

[After all tasks]
[scripts/sdd-state next docs/hyperpowers/plans/feature-plan.md → status=complete]
[Final review on feature-plan in this worktree: run review-package PLAN_FILE MERGE_BASE HEAD; dispatch final code-reviewer, most capable model, with tier-skips.md]
Final reviewer: All requirements met. Deferred minors triaged: none block merge.
[Codex final code gate over the branch range, tier-skips.md among the dossier adjudications — approved]
[scripts/tracked-job new docs/hyperpowers/plans/feature-plan.md full-suite --budget-ms 1800000; scripts/tracked-job run <jobdir> -- bash tests/run-offline.sh through the tracked background option; one blocking scripts/tracked-job wait <jobdir> --max-ms 540000 call in the foreground → exited code=0]
[Append to the ledger: Full suite: green at 6e7f8a9b0c1d2e3f4a5b6c7d8e9f0a1b2c3d4e5f — the full git rev-parse HEAD of the feature branch after the last task]

[Read my session line (mode worktree); scripts/sdd-state finish docs/hyperpowers/plans/feature-plan.md → status=finished backend=plain receipt=…/hyperpowers/receipts/feature-plan-a1b2c3d4-20261023T184500Z; test ! -d the workspace — the receipt keeps the ledger, and the feature branch keeps the code]

Done! Using hyperpowers:finishing-a-development-branch — mode worktree, the plan and its spec.
```
