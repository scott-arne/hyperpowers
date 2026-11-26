# A diff longer than 40 lines is reported, not opened: `show diff` prints `viewer=files`, a `stat=` summary and one `path=` line per changed file

- Status: accepted
- Spec: docs/hyperpowers/specs/2026-11-25-diff-reporting-design.md (decision 1)
- Recorded: 2026-11-25; notes from the branch diff by a subagent at finish
- Supersedes: docs/hyperpowers/decisions/2026-11-19-a-diff-longer-than-40-lines-opens-in-a-viewer-and-the-chat.md

## Decision

**A diff longer than 40 lines is reported, not opened: `show diff` prints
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

## What implementation changed

`cmd_diff` in `skills/communication/scripts/show` now reports instead of opening: a diff of 40 lines or fewer prints `viewer=inline`, a longer one prints `viewer=files`, then a `stat=` line from `git diff --shortstat` and one `path=` line per changed file, each path once even when an unmerged path appears per stage. `check_args` still refuses options other than `--cached` or `--staged`. The showing rules changed to match in `skills/communication/SKILL.md`, `showing.md`, `skills/using-hyperpowers/SKILL.md` and `scripts/claude-skill-root.md`. `show file` and the companion are unchanged.
