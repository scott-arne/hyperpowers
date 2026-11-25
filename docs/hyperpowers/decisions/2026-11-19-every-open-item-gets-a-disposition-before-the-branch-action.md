# Every open item gets a disposition before the branch action

- Status: accepted
- Spec: docs/hyperpowers/specs/2026-11-19-usability-asking-showing-finishing-design.md (decision 7)
- Recorded: 2026-11-25; notes from the branch diff by a subagent at finish; plan docs/hyperpowers/plans/2026-11-19-usability-asking-showing-finishing.md removed at finish

## Decision

**Every open item gets a disposition before the branch action.** The
open items are deferred minors, findings a review left open, and owed
work the plan or spec names (a release, a live check). Each gets its
context and a widget question: fix now, after the branch action, defer,
or dismiss. Settlement runs before any evidence that a fix would make
stale. In an SDD run it sits inside Final Review, after the final
reviewer returns and before its fix wave, so fix-now items ride that one
wave and its re-review, and the extractor, the final Codex gate, the
workspace finish and the full suite all run after it; the answers are
ledger lines carried in the hand-off message and archived in the
receipt. Outside SDD, finishing settles before its Step 1, so the suite
and the records cover any fix. Items that appear later (the re-review's
leftovers, the final Codex gate's notes) are offered without fix now,
because a fix there would bypass the final review, so the step cannot
loop. A BLOCKED task is not an open item: it stops the plan before Final
Review under the existing rules. The branch-action menu is not shown
until every item has an answer. Rejected: leaving the summary as prose,
which is request 2; settling at finishing's Step 4, because SDD has
deleted its ledger by then and a fix there would make the final review,
the extractor's notes, the suite run and the staged records stale.

## What implementation changed

`skills/finishing-a-development-branch/settle-open-items.md` holds the procedure, reached from SDD `final-and-finish.md` (after the final reviewer, before its fix wave, with answers appended as `open item:` ledger lines) and from finishing before Step 1 outside SDD. Plan corrections: the fix wave, the fixer prompt and the re-review template (`fix-subagent-prompt.md`, `re-review-prompt.md`) now receive only the fix-now items; the final reviewer's Minor findings are written to the ledger before settlement; Minors from a re-run after a Codex-triggered fix are carried as late items; the BACKLOG commit includes only the deferral entries; and "after the branch action" is offered only for an item that changes no code on the branch, a code item getting fix now, defer or dismiss. sdd-final-settles-open-items 10/10 against 0/10.
