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
non-SDD review. The Claude task reviewer always runs.

When any task skipped, write `tier-skips.md` in this plan's workspace — one
line per skip: `Task N: <rationale> (<base>..<head>)` — and hand its path
to the final code-reviewer dispatch (beside the Minor-findings list) and
to the final Codex gate as `<TIER_SKIPS_PATH>` plus a dossier
`--adjudications` input, per the gate doc's final recipe.
