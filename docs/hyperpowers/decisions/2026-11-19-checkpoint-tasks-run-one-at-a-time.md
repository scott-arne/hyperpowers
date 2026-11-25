# Checkpoint tasks run one at a time

- Status: accepted
- Spec: docs/hyperpowers/specs/2026-11-19-usability-asking-showing-finishing-design.md (decision 13)
- Recorded: 2026-11-25; plan docs/hyperpowers/plans/2026-11-19-usability-asking-showing-finishing.md removed at finish

## Decision

**Checkpoint tasks run one at a time.** writing-plans makes each
checkpoint after a plan's first depend on the checkpoint before it, and
`checkpoint.md` says why: each checkpoint appends to the spec's
`## Decisions` list, and when the plan lives in another repository than
the code, each commits the spec in the one plan checkout every session
shares, where two at once would lose each other's edits. Rejected:
letting checkpoints run in parallel and resolving the spec conflict at
merge-back, which works with one repository but loses edits in the split
layout. Decided by the human partner, 2026-11-23; recorded at finish,
2026-11-25.

## What implementation changed

Nothing recorded.
