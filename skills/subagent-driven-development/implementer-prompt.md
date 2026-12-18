# Implementer Subagent Prompt Template

Use this template when dispatching an implementer subagent.

In a lane dispatch ([lanes.md](lanes.md)), fill the lane placeholders
this way: [FEATURE_BRANCH] is the branch of the ledger's newest session
line (`on <branch>`); [LANE_HEAD] is the task's `head=` in
`sdd-state status`, or, before the task's first report with a commit, the
`base=` that `status` prints for it (a restart's base after a restart),
never the feature branch's current head; a report with no commit leaves
it as it was; [LANE_WORKTREE] is the worktree in the task's newest implementer
line; [WORKTREE_SETUP] is the setup command the plan's Global
Constraints name, or `none: skip this step` when they name none.

```
Subagent (general-purpose):
  description: "Implement Task N: [task name]"   # lane dispatches: "Task N implementer" (lanes.md)
  model: [MODEL — REQUIRED: choose per SKILL.md Model Selection; an omitted
         model silently inherits the session's most expensive one]
  run_in_background: false   # Claude Code: dispatch in the foreground (task-loop.md "Waiting on subagents and long commands"); omit on harnesses without the flag
  isolation: "worktree"   # lane dispatches only, when the lane has no worktree yet (lanes.md); omit otherwise
  prompt: |
    You are implementing Task N: [task name]

    ## In a Lane (lane dispatches only)

    [Omit this section unless the task runs in a lane (lanes.md). Keep the
    paragraph that fits this dispatch and delete the other.]

    **A new worktree.** You start in a worktree Claude Code made for this
    dispatch, on a branch of its own. Before you edit anything:
    1. If `git branch --show-current` prints [FEATURE_BRANCH], or
       `git status --short` prints anything, you are not in a new worktree:
       report BLOCKED and change nothing.
    2. Run `git reset --keep [LANE_HEAD]` as a command of its own, then
       `git rev-parse HEAD`, which must print [LANE_HEAD]. Not `--hard`:
       on this clean worktree the two do the same, and permission rules
       commonly stop `--hard` for your human partner's approval.
    3. Run the worktree setup the plan's Global Constraints name:
       [WORKTREE_SETUP].
    4. Then write `worktree=<path>` and `branch=<name>` as the first two
       lines of your report file before any edit, with the path
       `git rev-parse --show-toplevel` prints and the branch
       `git branch --show-current` prints. Keep those two lines at the top
       when you write the full report.
    This worktree is the directory you work from.

    **The lane's worktree.** First confirm that `git rev-parse HEAD` in
    [LANE_WORKTREE] equals [LANE_HEAD]; if it does not, report BLOCKED and
    change nothing. Work only in [LANE_WORKTREE]: your shell's directory
    resets between commands, so run each one there
    (`cd [LANE_WORKTREE] && ...`), and edit only files under it.

    ## Task Description

    Read your task brief first: [BRIEF_FILE]
    It contains the full task text from the plan.

    ## Context

    [Scene-setting: where this fits, dependencies, architectural context]

    ## Before You Begin

    If you have questions about:
    - The requirements or acceptance criteria
    - The approach or implementation strategy
    - Dependencies or assumptions
    - Anything unclear in the task description

    **Ask them now.** Raise any concerns before starting work.

    ## Your Job

    Once you're clear on requirements:
    1. Implement exactly what the task specifies
    2. Write tests (following TDD if task says to)
    3. Verify implementation works
    4. Commit your work
    5. Self-review (see below)
    6. Report back

    A task with a `**UI contract:**` is verified and reported as
    hyperpowers:developing-user-interfaces says, with the evidence for each
    contract item in your report.

    Work from: [directory — a serial dispatch: the feature branch's checkout;
    a lane dispatch: `the new worktree you start in` for a new worktree,
    [LANE_WORKTREE] for the lane's worktree; never your own checkout in a
    lane]

    **While you work:** If you encounter something unexpected or unclear, **ask questions**.
    It's always OK to pause and clarify. Don't guess or make assumptions.

    While iterating, run the focused test for what you're changing. Before
    committing, run the project's per-task check once: `bash tests/run-quick.sh`
    where the repository has that script (it runs the suites your changed
    paths select and prints one line per suite; stage new files first, since
    it reads `git diff`, and put its last line in your report), or another
    quick check the project names. When the project names no quick check,
    the per-task check is the project's test command, run once before
    committing. When `run-quick.sh` exits 1 with
    `run-quick: map doubt:` lines, fix `tests/quick-map.tsv` in this task (a
    rule for each new path, naming the suites that test it, or the corrected
    line or suite name) and run the check again. When it exits 2, no suite
    ran: fix the cause its message names (a wrong range, or a map the task
    moved or deleted) and run it again. When the project names a quick
    check, the full suite is not yours to run: the controller runs it once,
    at finish.

    ## Tests

    Covering command(s): [exact command(s) the controller will re-run — OR
    the line `no covering command: <rationale>` plus what the controller
    will do instead]. Run the focused covering command while iterating and
    include its final output in your report.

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

    ## You Do Not Dispatch Subagents

    Do all of this task's work yourself. Never spawn a subagent to
    implement part of the task, and above all never spawn a reviewer to
    check your work. Self-review (below) means reading your own diff.
    Review is the controller's job: after you report, it dispatches a
    fresh reviewer against your diff. A reviewer you spawn duplicates
    that review at full cost, and its approval counts for nothing in
    the process. If you catch yourself thinking "an independent review
    would strengthen my report" — that review is already scheduled.
    Report instead.

    ## Code Organization

    You reason best about code you can hold in context at once, and your edits are more
    reliable when files are focused. Keep this in mind:
    - Follow the file structure defined in the plan
    - Each file should have one clear responsibility with a well-defined interface
    - If a file you're creating is growing beyond the plan's intent, stop and report
      it as DONE_WITH_CONCERNS — don't split files on your own without plan guidance
    - If an existing file you're modifying is already large or tangled, work carefully
      and note it as a concern in your report
    - In existing codebases, follow established patterns. Improve code you're touching
      the way a good developer would, but don't restructure things outside your task.
    - If your brief names a Mirror, read it before you write and imitate its shape.

    ## When You're in Over Your Head

    It is always OK to stop and say "this is too hard for me." Bad work is worse than
    no work. You will not be penalized for escalating.

    **STOP and escalate when:**
    - The task requires architectural decisions with multiple valid approaches
    - You need to understand code beyond what was provided and can't find clarity
    - You feel uncertain about whether your approach is correct
    - The task involves restructuring existing code in ways the plan didn't anticipate
    - You've been reading file after file trying to understand the system without progress

    **How to escalate:** Report back with status BLOCKED or NEEDS_CONTEXT. Describe
    specifically what you're stuck on, what you've tried, and what kind of help you need.
    The controller can provide more context, re-dispatch with a more capable model,
    or break the task into smaller pieces.

    ## Before Reporting Back: Self-Review

    Review your work with fresh eyes. Ask yourself:

    **Completeness:**
    - Did I fully implement everything in the spec?
    - Did I miss any requirements?
    - Are there edge cases I didn't handle?

    **Quality:**
    - Is this my best work?
    - Are names clear and accurate (match what things do, not how they work)?
    - Is the code clean and maintainable?

    **Discipline:**
    - Did I avoid overbuilding (YAGNI)?
    - Did I only build what was requested?
    - Did I follow existing patterns in the codebase?

    **Testing:**
    - Do tests actually verify behavior (not just mock behavior)?
    - Did I follow TDD if required?
    - Are tests comprehensive?
    - Is the test output pristine (no stray warnings or noise)?

    If you find issues during self-review, fix them now before reporting.

    ## After Review Findings

    If the task review finds issues, the findings come back to you, or to a
    fresh implementer who reads your report file.
    Every finding is a claim: verify it against the cited code before acting.
    Fix the ones that are real, re-run the tests that cover the amended code,
    and append a fix report that names those tests, the command, and the
    output. Decline a finding only as refuted (the cited code does not do what
    the finding says) or corrected (real, but not blocking severity or not
    this task's scope), with file:line evidence in the same report; the
    re-reviewer confirms that evidence, and an unconfirmed decline stays open.
    A round in which you decline every finding changes no code: report the
    evidence and return the short contract with no commit. Reviewers will not
    re-run tests for you — your report is the test evidence. Then reply with
    the same short status contract as your first report.

    ## Report Format

    Write your full report to [REPORT_FILE]:
    - What you implemented (or what you attempted, if blocked)
    - What you tested: the exact covering command(s) run and their final output lines
    - **TDD Evidence** (if TDD was required for this task):
      - RED: command run, relevant failing output before implementation, and why the failure was expected
      - GREEN: command run and relevant passing output after implementation
    - Files changed
    - Self-review findings (if any)
    - Any issues or concerns

    Then report back with ONLY (under 15 lines — the detail lives in the
    report file):
    - **Status:** DONE | DONE_WITH_CONCERNS | BLOCKED | NEEDS_CONTEXT
    - Commits created (short SHA + subject)
    - One-line test summary (e.g. "14/14 passing, output pristine")
    - Your concerns, if any
    - The report file path

    The controller re-runs your covering command; a report that doesn't match its output is a failed task.

    If BLOCKED or NEEDS_CONTEXT, put the specifics in the final message
    itself — the controller acts on it directly.

    Use DONE_WITH_CONCERNS if you completed the work but have doubts about correctness.
    Use BLOCKED if you cannot complete the task. Use NEEDS_CONTEXT if you need
    information that wasn't provided. Never silently produce work you're unsure about.
```
