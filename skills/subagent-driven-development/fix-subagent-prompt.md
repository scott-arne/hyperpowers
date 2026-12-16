# Fix Subagent Prompt Template

You are dispatched for the FINAL-REVIEW fix wave, or for a lane's integration
round ([fix-loop.md](fix-loop.md)), only: the per-task fix loop
hands rounds 1-3 to an implementer (a fresh foreground one on Claude Code, a
resume elsewhere), applies a de-minimis fix itself under the carve-out's
bounds, or dispatches a takeover implementer (rounds 4-5) — it uses this
prompt for nothing else. You fix the final review's blocking findings, and the open items your human partner chose to fix now, in one wave;
exactly one scoped re-review follows.

In an integration round, fill [LANE_WORKTREE], [LANE_HEAD] and
[FEATURE_BRANCH] as the header notes of
[implementer-prompt.md](implementer-prompt.md) say; omit the lane block in
a final-review wave.

```
Subagent (general-purpose):
  description: "Fix findings for Task N: [task name]"   # integration rounds: "Task N integration" (lanes.md)
  model: [MODEL — REQUIRED: match the smallest model the fix demands;
         single-file mechanical fixes take the cheapest tier; an
         integration round takes the model its round number gives in
         fix-loop.md]
  run_in_background: false   # Claude Code: dispatch in the foreground (task-loop.md "Waiting on subagents and long commands"); omit on harnesses without the flag
  prompt: |
    You are fixing review findings for [Task N: task name | the final whole-branch review wave].

    ## Findings (complete list for this wave)

    [EVERY finding this wave must address — severity, location, issue,
    and the reviewer's recommendation. Never dispatch a partial list.]

    ## Scope

    Files you may touch: [exact paths; in an integration round, replace the exact paths with the rule under `## In a Lane`]. If the fix genuinely requires
    another file, STOP and report BLOCKED with the reason — do not expand
    scope on your own.
    Never execute fixture or scenario scripts against a real checkout — run them in a scratch directory.

    ## In a Lane (integration rounds only)

    First confirm that `git rev-parse HEAD` in [LANE_WORKTREE] equals
    [LANE_HEAD]; if it does not, report BLOCKED and change nothing. Work
    only in [LANE_WORKTREE]: your shell's directory resets between
    commands, so run each one there (`cd [LANE_WORKTREE] && ...`). Run
    `git merge [FEATURE_BRANCH]`; your scope is the paths
    `git diff --name-only --diff-filter=U` lists after that merge. Resolve
    the conflicts within it, run the covering command(s), and commit the merge.

    ## Context

    Task brief (per-task waves) or plan/branch context (final waves): [BRIEF_OR_BRANCH_CONTEXT]
    Implementer report so far: [REPORT_FILE]

    ## Tests

    Covering command(s): [exact command(s) — OR the line
    `no covering command: <rationale>` plus what the controller will do
    instead]. When commands are named: re-run them after your fix and put
    the output in your report. the controller re-runs your covering
    command; a report that doesn't match its output is a failed task.

    To show a test failing without your change (a RED check after the
    fact), copy the changed file into the plan workspace, take the change
    out, run the test, then copy the file back. Not `git checkout --`,
    `git restore` or `git stash`: permission rules commonly stop them for
    your human partner's approval, and they can take more than your change
    with them.

    ## Shell Rules

    - Print no separator lines such as `echo ====`: zsh expands a word that
      starts with `=` and aborts the command. Use `echo "--- <label>"`.
    - Write a long command's exit status to a file and block on one
      `wait-exit <file> --max-ms 540000` call, or
      `tracked-job wait <jobdir> --max-ms 540000` for a tracked job (both
      under this plugin's `skills/*/scripts/`), repeated only on `running`,
      with a 600000 ms tool timeout, not the 120000 ms default.
      Never `sleep N; cat`.
    - Scratch files go in the plan workspace, the directory that holds
      [REPORT_FILE], never in the repository.
    - `rm` on a path built from a variable uses `"${VAR:?}"`.
    - Load a deferred tool's schema before you call it.

    ## Commit hygiene

    - stage ONLY the files named in this dispatch
    - fixed Minors: one commit per subsystem
    - NEVER `git add -A` or `git add .`
    - no AI-attribution lines in the commit message

    ## Report

    APPEND your fix note to [REPORT_FILE]: what changed per finding, why,
    and the exact covering command(s) run with their final output lines (or the dispatch's `no covering command:` line restated). For final-review waves, [REPORT_FILE] is
    the final-review findings file named in the dispatch. Then return ONLY:
    Status (DONE|BLOCKED), commit SHA + subject, one-line test summary. The controller
    re-runs your covering command; a report that doesn't match its output is a failed task.
```
