## Risk Tiers (per-task Codex gate applicability)

Each plan task declares `**Risk tier:** low|standard|high — <rationale>`
under its heading; the task brief carries it. The effective tier starts as
the declared tier. You never lower a declared tier, whatever the schedule
pressure. Exactly two things raise a tier: a reviewer finding of Important
or higher raises the task to standard, and work that touches a surface on
the high rubric raises it to high. Nothing else does: a Minor-only fix, a
file outside the plan's list and a plan amendment leave the tier alone,
and a low tier is honoured when the plan's Codex review did not run. The
high rubric is approval-authority code (verdict-normalize, gate-round,
ungated-ledger, or any script whose output other machinery trusts),
concurrency/locking, security surfaces, destructive git operations and
durable-record writers; writing-plans' Risk Tier Rubric is the
authoritative list. Record every escalation or fallback as one
progress-ledger line:
`Task N: tier declared <low|standard|high|none> -> effective <standard|high> (<trigger phrase>)`,
ending `(important finding)` or `(high-rubric surface)` for the two
triggers.
A missing or unparseable tier line is `declared none -> effective standard
(missing tier line)` — full train, fail-closed.

The tier changes exactly one thing: an EFFECTIVE-LOW task — neither
trigger fired at any point — skips the per-task Codex gate after the task
reviewer approves. Record the skip immediately (a raised task runs the full train and records NO tier-skip event):
`bash "${CLAUDE_PLUGIN_ROOT:-.}/skills/requesting-code-review/scripts/ungated-ledger" append --class tier-skip --gate task --base <TASK_BASE> --head <HEAD> --tier-declared low --tier-effective low --note "Task N: <rationale>"`.
Standard and high tiers run today's full train unchanged; so does every
non-SDD review. The Claude task reviewer runs at every tier.

When any task skipped, write `tier-skips.md` in this plan's workspace — one
line per skip: `Task N: <rationale> (<base>..<head>)` — and hand its path
to the final code-reviewer dispatch (beside the Minor-findings list) and
to the final Codex gate as `<TIER_SKIPS_PATH>` plus a dossier
`--adjudications` input, per the gate doc's final recipe.

### A review your human partner tells you to skip

A direct request to skip a task's review wins over every rule in this
skill. It names the review or the task: "skip Task 2's review", "no reviews
for the remaining tasks". Pressure alone ("keep the reviews light", "we're
behind schedule") skips nothing, and you never propose a skip yourself.

1. **Record it before anything else,** one ledger line for each task the
   request covers, also a task that has not started:
   `Task <N>: skip review, your human partner's decision: "<their words>"; will not run: <reviews>`.
   Take `<reviews>` from the task's ledger lines. A review that has run is not
   on the list, and neither is one that is still running. A task with no
   review yet reads `task reviewer, codex gate`. A task whose task reviewer
   approved and whose Codex gate had a round reads `further codex gate rounds`.
2. **Say once what is lost,** in the text of the next question you ask your
   human partner, whatever it is about: where the work goes, a finding, how to
   finish the branch. One sentence there names the task and the reviews its
   line lists after `will not run:`; read the line again first. The sentence
   says that a defect only those reviews would catch is found at the final
   review at the earliest. If your turn ends before you ask anything, the
   message that ends it says so instead. A line you write between two tool
   calls is no place for it: they may see it only as a dim summary. Do not
   ask them to confirm, and do not raise it again.
3. **Skip what they named.** "Its review" means both the task reviewer and
   the per-task Codex gate, and so does a request to treat the task as low
   and skip its review. A request that names one of the two skips that one,
   and the other runs. Its line says which:
   `Task <N>: skip task reviewer, ` or `Task <N>: skip codex gate, `, with
   the rest as above. A request only to treat the task as low skips its
   Codex gate. A task the request covers joins no batch with tasks it does
   not cover. When such a batch is already dispatched, its reviews run for
   the others: hand each review the request names the other tasks' briefs
   only, and tell it that the covered task's changes are out of scope. The
   batch still moves as one: the covered task gets no review or gate line
   for a review it skipped, and it is merged and completed with the others,
   at the batch's final head.
4. **Keep the rest.** The implementer's tests, your rerun of the covering
   command, the final whole-branch review and the final Codex gate still run.
   A review that is already running finishes, and what it finds counts as
   raised. A finding already raised stays in the fix loop, and each fix
   round keeps its scoped re-review.
5. **Leave the task's declared tier as it is,** in the plan and in the
   ledger, and append no tier-skip event for the request: that event records
   a gate skipped by a low tier.
6. **Tell the final reviewers.** Before you run `done` for the task, add a
   line to `tier-skips.md`:
   `Task <N>: review skipped by your human partner, "<their words>" (<base>..<head>)`.

With both reviews skipped, a task in no batch goes from its report to
completion ([review-and-complete.md](review-and-complete.md), step 5), after
its review package was written, which checks the commit range. Its approved
head is the newest head the ledger or the report names: the report's, or that
of the last fix round.
