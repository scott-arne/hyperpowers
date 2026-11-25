# A deferred item is appended to `BACKLOG.md` at the repository root with a `Source:` link to its spec; specs get no Deferred section

- Status: accepted
- Spec: docs/hyperpowers/specs/2026-11-19-usability-asking-showing-finishing-design.md (decision 8)
- Recorded: 2026-11-25; notes from the branch diff by a subagent at finish; plan docs/hyperpowers/plans/2026-11-19-usability-asking-showing-finishing.md removed at finish

## Decision

**A deferred item is appended to `BACKLOG.md` at the repository root with
a `Source:` link to its spec; specs get no Deferred section.** A spec is
frozen once finish writes its records, so a deferred item kept there
could never be closed or reworded, and the next design session reads the
decisions index, not old specs. The backlog stays editable and sits beside
items the human partner adds. In a repository without the file, the
first deferral asks before creating it. A choice left out on purpose
stays a rejected option in the spec's Decisions list. Rejected: a Deferred
section in the spec, for the reasons above; a GitHub issue per item,
because it publishes externally, needs confirmation each time, and fails
without a GitHub remote. Decided by the human partner, 2026-11-19.

## What implementation changed

Deferred items are appended to `BACKLOG.md` with a dated heading and a `Source:` line naming the spec, and the branch's own `BACKLOG.md` diff shows the entries the run deferred. The spec has no Deferred section. Three paths remain without a rule (discard deleting the branch that holds the deferrals, a branch with no spec, a failing after-the-action item) and are recorded in `BACKLOG.md`.
