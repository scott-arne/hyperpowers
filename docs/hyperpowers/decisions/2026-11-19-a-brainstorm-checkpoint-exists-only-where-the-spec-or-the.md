# A brainstorm checkpoint exists only where the spec or the initial plan calls for one, and SDD runs it, amends the plan, and continues

- Status: accepted
- Spec: docs/hyperpowers/specs/2026-11-19-usability-asking-showing-finishing-design.md (decision 10)
- Recorded: 2026-11-25; notes from the branch diff by a subagent at finish; plan docs/hyperpowers/plans/2026-11-19-usability-asking-showing-finishing.md removed at finish

## Decision

**A brainstorm checkpoint exists only where the spec or the initial plan
calls for one, and SDD runs it, amends the plan, and continues.** A
checkpoint is a plan task, `### Task N: Checkpoint: <question>`, which
carries `**Kind:** checkpoint`; the stage's other tasks are written at
the checkpoint and depend on it. The controller runs it itself through a
new step file, `subagent-driven-development/checkpoint.md`, as one
transaction on the existing task lifecycle (Stage 3 gives the steps):
claim, the questions (legitimate hand-backs under the stop guard), an
approved short design committed into the spec, a refreshed decisions
listing, the stage's tasks added with `sdd-state amend`, then the normal
merge-back and completion line, which releases the tasks that depend on
it. It continues without another prompt. Inline execution
(executing-plans) runs the same conversation and commits, editing and
committing the plan file in place, since it has no dossier. SDD never
adds a checkpoint. Brainstorming's rule that its only next step is
writing-plans is untouched, because the procedure lives in SDD.
Rejected: later stages left as outlines that SDD plans on arrival,
because the design would be made without the human partner; a
one-click continue at each stage boundary, because it keeps the pause
request 5 removes. Decided by the human partner, 2026-11-19, with the
rule that checkpoints are only where the spec or initial plan calls for
them.

## What implementation changed

`skills/subagent-driven-development/checkpoint.md` holds the procedure, with `sdd-state` gaining `amend` support and `hp_plan_graph` reading `**Kind:** checkpoint`; `executing-plans` got its inline paragraph. Plan corrections (2026-11-22, 2026-11-23): step 6's `--base` is the blob the plan copy was taken from, saved so it survives a compaction, so `amend`'s stale check fires; the decisions-listing refresh appends a new block to the ledger and the newest block is in force (`final-and-finish.md` reads it the same way); the plan and spec git commands run in the plan's own repository when it differs from the code repository; and writing-plans makes each checkpoint after the first depend on the one before, so checkpoints run one at a time. sdd-checkpoint-amends-and-continues 10/10 against 7/10.
