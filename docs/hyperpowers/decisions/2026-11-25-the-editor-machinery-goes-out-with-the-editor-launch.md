# The editor machinery goes out with the editor launch

- Status: accepted
- Spec: docs/hyperpowers/specs/2026-11-25-diff-reporting-design.md (decision 3)
- Recorded: 2026-11-25; notes from the branch diff by a subagent at finish

## Decision

**The editor machinery goes out with the editor launch.** Materializing
each side from git objects, the `cleanup=<dir>` field, the `show cleanup`
subcommand with its marker-and-root guard, the age sweep, the binary and
mode-change guards that existed because the editors compare contents only,
and `render-screen.cjs`'s diff renderer all existed to feed a viewer that
no longer runs. They are deleted rather than left unreachable. Finishing's
Step 4 loses its `show cleanup` call and its separate
`git diff --cached --stat`, which `show`'s own `stat=` line replaces.
Decided by the human partner, 2026-11-25.

## What implementation changed

The side-materializing helpers, the `cleanup=<dir>` field, the `show cleanup` subcommand with its guard and age sweep, the binary and mode-change guards, and the diff renderer in `skills/communication/scripts/render-screen.cjs` are deleted; the renderer now handles `image` and `page` only. Step 4 of `skills/finishing-a-development-branch/SKILL.md` drops its `show cleanup` call and its separate `git diff --cached --stat`, since `show`'s `stat=` line replaces it.
