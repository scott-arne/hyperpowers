# Reporting a Diff Instead of Opening One: Design

**Outcome:** implemented 2026-11-25; 5 decisions under docs/hyperpowers/decisions/.

Date: 2026-11-25. One correction to the showing rules the 2026-11-19 usability
work shipped.

## Problem

The usability branch merged on 2026-11-25 (`3171fe5e`). Its `show diff` sends
any diff over 40 lines to the first viewer that opens, and the viewer it tries
first is a side-by-side page in the browser companion. The first finish that
ran it opened a browser window of the staged records diff, which the human
partner had not asked for and does not want.

That order is not what the spec said. Decision 5 of
`docs/hyperpowers/specs/2026-11-19-usability-asking-showing-finishing-design.md`
put the companion last, behind the configured `git difftool`, VS Code and Zed.
The Task 5 probe found that `code` launched from inside the Claude Code
sandbox exits 0 with no window appearing, so execution moved the companion to
the front and recorded the change in
`docs/hyperpowers/decisions/2026-11-19-a-diff-longer-than-40-lines-opens-in-a-viewer-and-the-chat.md`.

Restoring the spec's order would not fix it. The probe's finding is real: with
the editors first, the agent says "opened in VS Code" while nothing appears.
And the fallback at the end of the chain, `viewer=none`, tells the caller to
paste the complete diff into the message, which is the original complaint that
started the usability work.

What the human partner asked for, twice, is neither: report the change the way
Claude Code reports an edit, as paths they click in Zed or VS Code, where the
editor shows the diff in its own view.

## Decisions

1. **A diff longer than 40 lines is reported, not opened: `show diff` prints
   `viewer=files`, a `stat=` summary and one `path=` line per changed file.**
   The caller's message carries the summary, a sentence on what changed, and
   those paths, each on its own line, and never the diff itself. A diff of 40
   lines or fewer still prints `viewer=inline` and goes in the message whole.
   The browser companion keeps `show file` (images and rendered pages, which
   nothing else can display) and brainstorming's mockups; no diff reaches it.
   Rejected: the spec's original order with the companion last, because the
   Task 5 probe's silent editor launch makes the agent claim a viewer opened
   when none did; an off switch over today's behavior, because the browser
   stays the default for anyone who has not set it.
   Supersedes: docs/hyperpowers/decisions/2026-11-19-a-diff-longer-than-40-lines-opens-in-a-viewer-and-the-chat.md
   Decided by the human partner, 2026-11-25.

2. **A `git difftool` the human partner configured themselves still opens.**
   `diff.tool` is their own opt-in, so `show diff` runs it and prints
   `viewer=difftool` ahead of the same `stat=` and `path=` lines. A terminal
   tool (vimdiff, nvimdiff, emerge) is skipped, and a diff with an unresolved
   merge conflict runs no difftool, because it has no single old and new side.
   No editor is launched on `show`'s own initiative. Rejected: dropping the
   difftool too, because configuring one is an explicit request for it.
   Decided by the human partner, 2026-11-25.

3. **The editor machinery goes out with the editor launch.** Materializing
   each side from git objects, the `cleanup=<dir>` field, the `show cleanup`
   subcommand with its marker-and-root guard, the age sweep, the binary and
   mode-change guards that existed because the editors compare contents only,
   and `render-screen.cjs`'s diff renderer all existed to feed a viewer that
   no longer runs. They are deleted rather than left unreachable. Finishing's
   Step 4 loses its `show cleanup` call and its separate
   `git diff --cached --stat`, which `show`'s own `stat=` line replaces.
   Decided by the human partner, 2026-11-25.

4. **The repository's own rule changes with the skills.** `CLAUDE.md` rule 3
   said to show the complete diff before committing, which is the instruction
   that makes an agent paste one. It now says to report what changed through
   `show diff`, with the long form as stat and paths.
   Supersedes: docs/hyperpowers/decisions/2026-10-21-records-are-mandatory-for-a-branch-that-has-a-spec-and-the.md
   Decided by the human partner, 2026-11-25.

5. **Evidence is the offline suites, with no live campaign.** The change
   removes a behavior rather than tuning one, and the contract needles in
   `tests/communication/test-communication-contract.sh` hold the prose that
   the eval would re-measure. `tests/communication/test-show-diff.sh` is
   rewritten around the new contract, `test-render-screen.sh` loses its diff
   cases, and `tests/packaging/test-package-skill.sh` follows the bundle
   router's text. The `finish-records-diff-viewer` scenario in the evals
   repository describes the viewer contract and needs rewriting before it is
   run again. Rejected: a live before-and-after campaign, because it would
   mostly re-measure the behavior being removed. Decided by the human
   partner, 2026-11-25.

## What changes

These are the implementation surfaces. The decision records the Outcome line
declares are written by `decisions-compile` at finish, not by hand, and are not
listed here.

- `skills/communication/scripts/show`: `cmd_diff` reports instead of opening;
  `sides`, `materialize`, `put`, `is_binary`, `plain_path`, `editor`,
  `new_dir`, `remove_dir`, `sweep` and the `cleanup` subcommand are gone.
- `skills/communication/scripts/render-screen.cjs`: `image` and `page` only.
- `skills/communication/SKILL.md`, `showing.md`: the showing rules.
- `skills/using-hyperpowers/SKILL.md`, `scripts/claude-skill-root.md`: the
  bootstrap's short form of those rules.
- `skills/finishing-a-development-branch/SKILL.md`: Step 4.
- `CLAUDE.md`: rule 3.
- `docs/site/`: the communication, using-hyperpowers, finishing and triggering
  pages, with every affected `source-digest`.
- `tests/communication/`, `tests/packaging/test-package-skill.sh`,
  `docs/testing.md`.
