# A diff longer than 40 lines opens in a viewer and the chat carries its stat

- Status: superseded by docs/hyperpowers/decisions/2026-11-25-a-diff-longer-than-40-lines-is-reported-not-opened-show-diff.md
- Spec: docs/hyperpowers/specs/2026-11-19-usability-asking-showing-finishing-design.md (decision 5)
- Recorded: 2026-11-25; notes from the branch diff by a subagent at finish; plan docs/hyperpowers/plans/2026-11-19-usability-asking-showing-finishing.md removed at finish

## Decision

**A diff longer than 40 lines opens in a viewer and the chat carries its
stat.** A new script, `communication/scripts/show`, chooses the viewer:
the configured `git difftool`, then VS Code (`code` on PATH), then Zed
(`zed` on PATH), then a side-by-side page in the browser companion. It
prints the viewer it used or `viewer=none`, and on `viewer=none` the full
diff goes in the chat as it does today. Smaller diffs stay in the chat.
Editors are handed files materialized from git objects, never the working
tree, so the viewer shows exactly what `git diff` reports (Stage 2 gives
the rules). Finishing's records step shows the staged diff through `show` and puts
`git diff --cached --stat` in the message. This refines how the diff is
displayed under the 2026-10-21 decision "The serial cost is the compiler
and one commit, after the suite; the human review rides the finishing
menu"; that decision's rule stands, since the human partner still sees
the complete staged diff before the commit, opened in the same turn as
the menu message. Rejected: a viewer plus the full diff in chat, because
the chat stays as long as today; the companion page only, because it
ignores the human partner's editor. Decided by the human partner,
2026-11-19.

## What implementation changed

`skills/communication/scripts/show` implements `show diff` with the 40-line inline threshold, materialization from git objects, `cleanup=<dir>`, the marker-and-root-guarded cleanup and the age sweep, with `render-screen.cjs` as the page renderer. Two changes from the spec: the viewer order is companion first, then `git difftool`, `code`, `zed`, then `viewer=none` (the Task 5 probe saw no editor window from the sandbox, so Assumption 1's fallback applies); and when a widget asks about the diff, the stat's summary line, a sentence on what changed and the viewer's name go in the widget question rather than chat text. Finishing Step 4 calls `show diff --cached`. Tests: `test-show-diff.sh`, `test-render-screen.sh`, `test-show-forge.sh`.
