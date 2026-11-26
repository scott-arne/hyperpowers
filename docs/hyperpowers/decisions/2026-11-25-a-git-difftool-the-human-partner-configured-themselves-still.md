# A `git difftool` the human partner configured themselves still opens

- Status: accepted
- Spec: docs/hyperpowers/specs/2026-11-25-diff-reporting-design.md (decision 2)
- Recorded: 2026-11-25; notes from the branch diff by a subagent at finish

## Decision

**A `git difftool` the human partner configured themselves still opens.**
`diff.tool` is their own opt-in, so `show diff` runs it and prints
`viewer=difftool` ahead of the same `stat=` and `path=` lines. A terminal
tool (vimdiff, nvimdiff, emerge) is skipped, and a diff with an unresolved
merge conflict runs no difftool, because it has no single old and new side.
No editor is launched on `show`'s own initiative. Rejected: dropping the
difftool too, because configuring one is an explicit request for it.
Decided by the human partner, 2026-11-25.

## What implementation changed

`show` keeps a `difftool` function that runs the `git difftool` configured as `diff.tool` and, when it exits 0, prints `viewer=difftool` ahead of the same `stat=` and `path=` lines. A terminal tool is skipped, and a diff with an unresolved merge conflict runs no difftool and falls back to `viewer=files`. No editor is launched on `show`'s own initiative.
