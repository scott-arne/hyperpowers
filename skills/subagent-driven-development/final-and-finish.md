## Final Review

Part of [SKILL.md](SKILL.md); the rules there hold in this step.

When `next` prints `status=complete` (`status` shows `final=ready`), the
final review runs on the feature branch in this session's worktree, with no
claim and no lease: the review package, the final reviewer, the fix wave and
the final Codex gate all run there, and the fix commits land on that branch.

The final whole-branch review gets a package too: run
`scripts/review-package PLAN_FILE MERGE_BASE HEAD` (MERGE_BASE = the commit the
branch started from, e.g. `git merge-base main HEAD`) — take the path from the
`wrote <path>: ...` line and include it in the final review dispatch, so the
final reviewer reads one file instead of re-deriving the branch diff with git
commands. Dispatch
on the most capable available model (see [Model Selection](SKILL.md#model-selection)), using
hyperpowers:requesting-code-review's
[code-reviewer.md](../requesting-code-review/code-reviewer.md). Point it at
the ledger's deferred-minor lines — and at `tier-skips.md`, if any task
skipped its review or its per-task gate (a `skip` line in the ledger with no line there gets one now) — so it can triage which must be fixed before
merge.

**Rule on the reviewer's "Declined to judge" list** before you settle anything: every line there is a behavior it
set aside as outside the plan or spec, and the ruling is yours. Write one ledger line per entry,
`Final: ruling: <behavior> — stands: <reason>` or `Final: ruling: <behavior> — finding: <severity>`, graded by
what a reasonable person using the software gets if it ships. Your human partner's
answer about one defect, an acceptance or a choice of option, is no reason in a ruling on another behavior: it
answers only the defect they were told of. A line you rule a finding joins the review's
findings at that severity. Nothing on that list is dropped silently.

**Take out what your human partner accepted.** Compare each of the review's findings, a re-run's included,
with their earlier answers, by the lookup and the test for the same defect in [fix-loop.md](fix-loop.md).
For one they accepted, append `Final: accepted risk: <finding> — "<their words>"` and leave the finding out
of the fix wave and the open items. Split a finding that names two failures: the line names only the one they
were told of, and you ask about the other, whatever rule would decide it: with the open items, or before the
finishing menu when it comes up later. A `scan: deferred` line accepts nothing: when the fix of a finding or of
an open item would go against that answer, ask before you make it.

**Settle the open items** once the final reviewer returns, before its fix
wave: follow
[settle-open-items.md](../finishing-a-development-branch/settle-open-items.md).
Its items are the deferred minors the reviewer did not mark must-fix, its
own Minor findings, each defect a `scan: deferred` line put off that still
stands, and owed work the plan or spec names; its default rules decide each item, the Minors are settled together with one question, and only what no rule decides is asked. Each decision and answer is an
`open item:` ledger line written as it is made. Fixed Minors ride the fix wave as one commit per subsystem; a rule-4 trivial fix within the de-minimis bounds is the controller's de-minimis fix ([fix-loop.md](fix-loop.md)), committed before the wave and left out of it; one beyond them joins the wave. For a whole-branch item that belongs to no task, its fix report goes in the final-review findings file (the final wave's report file in [fix-subagent-prompt.md](fix-subagent-prompt.md)) and its ledger line is `Final: trivial fix <one line>; commit <a7>`.

If the final whole-branch review returns Critical or Important findings, or settlement chose fix now for any item, dispatch ONE fix subagent with the complete list (the review's Critical and Important findings, which include any deferred minor it marked must-fix, and the items settlement answered fix now; an item answered after, defer or dismiss stays out of it) — not one fixer per finding. A review with only Minor findings, none answered fix now, has no fix wave and no re-review. Compose the
dispatch from [fix-subagent-prompt.md](fix-subagent-prompt.md).
Per-finding fixers each rebuild context and re-run suites; a real
session's final-review fix wave cost more than all its tasks combined.
Then run exactly one scoped re-review of the fix wave
(`scripts/review-package PLAN_FILE FIX_BASE HEAD` over the fix range,
[re-review-prompt.md](re-review-prompt.md) using its Final-wave usage note).
There is no second fix wave. Take out what your human partner accepted from the re-review's findings too; then anything the re-review leaves open is a late item, which finishing settles at Step 4 by the rules, with one bounded fix (settle-open-items.md, "Late Items"), and any finding that conflicts with the plan's text goes to your human partner with the evidence, as BLOCKED, when finishing-a-development-branch presents the options.

**Codex Review Gate — final whole-branch (Claude Code only).** After the final code-reviewer
subagent and its fix wave, and before hyperpowers:finishing-a-development-branch,
run the gate using the final whole-branch code recipe with `--base <branch
merge-base, e.g. git merge-base main HEAD>`. Provide the branch
review-package path, plan or requirements path, the Minor findings ledger if
present, and the tier-skip summary if any task skipped. The final dossier passes the plan's `**Spec:**` file as a `--doc` input beside the plan, and carries the tier-skip summary among its `--adjudications`. When the ledger has `Task <N>: codex unconfirmed` lines, copy them into `codex-unconfirmed.md` in this plan's workspace and pass that file there too, so the gate reads the fixes no Codex round has seen. Resolve blocking
findings with one fix subagent carrying the complete list, per this
section's existing guidance, before finishing. After any Codex-triggered
final-review fix, re-run the final code-reviewer before re-running the final
Codex gate, and take out what your human partner accepted from its findings
first. That re-run does not settle again: its Minor findings are late items.

Unlike the per-task gate, the final gate keeps a ceiling of its own: the
gate's convergence stop-rule and per-gate backstop bound this loop (code
gates use a code-gate backstop of 3 rounds). If the backstop is hit with
unresolved blocking findings, surface them to your human partner rather than
looping.

**Run the full suite once, here.** A resumed Final Review first looks in
the ledger for `Full suite: green at <sha>` with `<sha>` equal to
`git rev-parse HEAD`, and runs no suite when it finds one. When the final
review, its fix wave and the final gate are done, and before Finish removes the workspace, run the
project's full test suite (`bash tests/run-offline.sh` where the repository
has that script) as a tracked job, as [task-loop.md](task-loop.md) describes
under "Waiting on subagents and long commands":
`scripts/tracked-job new PLAN_FILE full-suite --budget-ms <budget>`, then
`scripts/tracked-job run <jobdir> -- <suite command>` through the tracked
background option, then one blocking
`scripts/tracked-job wait <jobdir> --max-ms 540000` call in the foreground,
with the tool call's own timeout at 600000 ms (the default Bash timeout of
120000 ms cuts the wait short), repeated only while it prints `running`. A
tracked job is not held to a foreground call's time limit, so a suite that
runs for an hour still ends with a result. Tasks ran the per-task check only
(the quick check, or the project's own test command when it names none), and
the full suite runs here, once. `exited code=0` is a green suite: append
`Full suite: green at <sha>` to the ledger, `<sha>` being the full
40-character `git rev-parse HEAD`, and copy that line into the
hand-off message in Finish step 1, so
hyperpowers:finishing-a-development-branch does not run the suite again. A
suite the project's testing docs mark as needing an unsandboxed shell
(`docs/testing.md`, where the repository has it) is rerun unsandboxed before
its failure counts, and a run whose only failures pass that rerun is green.
Any other result is a failing suite: write the `out.log` tail to
`<workspace>/reports/job-full-suite.txt`, fix it with one fix subagent
composed from [fix-subagent-prompt.md](fix-subagent-prompt.md), put that fix
through the scoped re-review this section gives a fix wave, re-run the final
gate's re-review over the new head when that gate ran, and run the suite
again as a new tracked job. A commit made after the green run makes
the line stale: run the suite again before Finish.

## Finish

When the final whole-branch review is done (its one fix wave and that wave's
re-review included) and its fixes are committed on the feature branch; a finding the re-review left
open goes on as a late item and does not hold Finish back:

1. **Read your session line** from the ledger (its `mode`), and copy
   its `Full suite: green at <HEAD sha>` line, every `open item:` line, and a `late item: <text>` line
   for each re-review leftover, each Minor finding of a final-reviewer
   re-run, and each final Codex gate medium or low note, leaving out every one that your human partner accepted, by the same comparison, into the hand-off
   message you are about to send: step 3
   removes the ledger, and
   hyperpowers:finishing-a-development-branch takes the mode, the plan and
   the spec as its input; after a compaction, that message is what you resume from.
   For each `Task <N>: skip` line whose loss no question to your human
   partner has said yet, add the line
   `say in the next question: Task <N> went without <reviews>, so a defect only they would catch could come up at the final review at the earliest`
   to that message, with the reviews the skip line lists after
   `will not run:` ([risk-tiers.md](risk-tiers.md)).
2. **Remove the lane worktrees.** Before `scripts/sdd-state finish` removes
   the ledger, remove each worktree the plan's implementer lines name that
   still exists, with its branch ([lanes.md](lanes.md) removes each one
   after `done`; this catches any left). Take each distinct
   `worktree <path>, branch <name>` pair from the plan's
   `Task <N>: implementer` lines, and skip a pair whose path is your
   session's own toplevel (`git rev-parse --show-toplevel`) or whose branch
   is the feature branch: a serial run's lines name only those, and this
   step removes nothing. Skip a pair whose branch no longer exists
   (`git rev-parse -q --verify refs/heads/<branch>` prints nothing): its
   removal after `done` ran. For each other pair, check that the feature
   branch contains the branch's head
   (`git merge-base --is-ancestor <branch> <feature branch>`); then, outside
   the sandbox, run `git worktree remove <path>` when `git worktree list`
   still shows the path, and `git branch -d <branch>`. A branch the
   feature branch does not contain, or a removal that fails, is reported
   to your human partner and left; never force either.
   Remove only these pairs: never select worktrees by name pattern, and
   never touch your own checkout, the feature branch, or a worktree no
   implementer line names, such as the plugin's install worktree.
3. **Finish the workspace** with `scripts/sdd-state finish PLAN_FILE`:
   it refuses with `open-tasks tasks=<list>` (exit 6) while a started task
   lacks a completion line (that is a plan not finished: complete the
   tasks it names first); with `live-jobs` (exit 13) while a tracked job it
   names is still live (run `tracked-job wait` on it, or `tracked-job stop`
   when the job is no longer wanted, then run `finish` again); and with
   `busy` (exit 3) when the lock is held or a copy from an interrupted
   removal sits beside the workspace (report the stderr line, ask your
   human partner about the copy, then run `finish` again). Otherwise it
   writes the receipt, removes the plan's directory, and prints
   `status=finished backend=plain receipt=<path>`: the receipt is the
   durable copy of the ledger, the guard's log and the job records; record
   its path in your closing message. A line reading
   `receipt=none staging=<path>` means the record exists only under that
   staging path: name the path to your human partner in the closing
   message. A space in either path prints as `%20`, so decode it before you
   name the path. `none` means there was no workspace to remove, and
   `error` (exit 2) that the removal failed: any status other than
   `finished` stops Finish until the command succeeds; show its stderr
   line.
4. **Verify deletion** with `test ! -d "<workspace>"` to confirm it is gone.

A clean finish that leaves the workspace behind is an INCOMPLETE finish —
"keeping it for reference" is not an option; the repo's commits and the
receipt are the durable record. Sibling directories belong to other plans;
leave them alone. Nothing else removes a workspace.

Use hyperpowers:finishing-a-development-branch, passing the mode from your
session line. Hand it the plan and the spec; when the plan has no spec, say
that.

