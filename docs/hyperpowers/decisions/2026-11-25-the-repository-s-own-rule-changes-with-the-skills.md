# The repository's own rule changes with the skills

- Status: accepted
- Spec: docs/hyperpowers/specs/2026-11-25-diff-reporting-design.md (decision 4)
- Recorded: 2026-11-25; notes from the branch diff by a subagent at finish
- Supersedes: docs/hyperpowers/decisions/2026-10-21-records-are-mandatory-for-a-branch-that-has-a-spec-and-the.md

## Decision

**The repository's own rule changes with the skills.** `CLAUDE.md` rule 3
said to show the complete diff before committing, which is the instruction
that makes an agent paste one. It now says to report what changed through
`show diff`, with the long form as stat and paths.
Supersedes: docs/hyperpowers/decisions/2026-10-21-records-are-mandatory-for-a-branch-that-has-a-spec-and-the.md
Decided by the human partner, 2026-11-25.

## What implementation changed

Rule 3 in `CLAUDE.md` now says to show the human partner what changed through `skills/communication/scripts/show diff`, with a short diff in the message and a long one as its stat and paths, and not to paste a long diff.
