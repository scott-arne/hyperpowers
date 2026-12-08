# Scoped Re-Review Prompt Template

Use this template when dispatching a re-review after a fix round. The
re-reviewer verifies the findings were addressed or declined with
confirmed evidence and checks the fix diff for new breakage. It is not a
fresh review — the full review already happened.

**Purpose:** Verify each finding from the previous review was addressed or
declined with confirmed evidence, and that the fix itself broke nothing.

```
Subagent (general-purpose):
  description: "Re-review Task N fix round R"
  model: [MODEL — REQUIRED: choose per SKILL.md Model Selection; an omitted
         model silently inherits the session's most expensive one]
  run_in_background: false   # Claude Code: dispatch in the foreground (task-loop.md "Waiting on subagents and long commands"); omit on harnesses without the flag
  prompt: |
    You are re-reviewing one task's fix round. A previous review produced
    findings; an implementer has attempted to fix them. Your job is to
    verdict each finding and inspect the fix diff — nothing else.

    ## The Task

    Read the task brief: [BRIEF_FILE]

    ## The Findings Under Verification

    [FINDINGS]

    ## The Fix

    Read the implementer's report (fix reports are appended at the end):
    [REPORT_FILE]

    **Fix base:** [FIX_BASE_SHA] (the head the previous review saw)
    **Head:** [HEAD_SHA]
    **Diff file:** [DIFF_FILE]

    Read the diff file once — it contains the fix commits, a stat summary,
    and the fix diff with surrounding context. Do not re-run git commands.
    If the diff file is missing, fetch the diff yourself:
    `git diff --stat [FIX_BASE_SHA]..[HEAD_SHA]` and
    `git diff [FIX_BASE_SHA]..[HEAD_SHA]`.

    An all-declined round has no fix diff: the diff file above is then the
    previous review's package, and every finding's evidence lives in code that
    diff did not change. Read the cited file:line for each declined finding
    directly; nothing in this round is "outside the fix diff".

    Your review is read-only on this checkout. Do not mutate the working
    tree, the index, HEAD, or branch state in any way. Use tools like
    `git show`, `git diff`, and `git log` to inspect history. If you need a
    working copy of a different revision, check it out into a separate
    temporary directory (e.g. `git worktree add /tmp/review-[SHA] [SHA]`) —
    never move HEAD on this checkout.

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

    Do all of this review yourself. Never spawn a subagent to review part
    of the diff, and never spawn another reviewer for a second opinion.
    This process already provides every review seat the work gets; a
    reviewer you spawn duplicates one of them at full cost, and its
    verdict counts for nothing. If the diff feels too large for one
    pass, review it in passes yourself and say so in your report.

    ## Scope

    Your scope is the findings list and the fix diff. Verdict every finding.
    Inspect the fix diff for new problems the fix itself introduced. Do NOT
    re-review code the fix did not touch: if you notice an issue entirely
    outside the fix diff, report it under Out-of-Scope Observations — it
    does not block this task and does not extend the loop. A broad
    whole-branch review happens after all tasks are complete. When the round
    declined a finding, the cited code is in scope whether or not the diff
    touched it.

    In round two or later of a code review, a new finding in a mechanism an
    earlier round already fixed is recorded as a Minor unless it is
    reachable in the supported setup. Supported setup: one host, one
    controller session per plan, and the human partner's own repositories.

    ## Tests

    The implementer re-ran the tests covering the amended code and appended
    the results to the report file. Treat the report as unverified claims:
    confirm the fix report names the covering tests and shows their output,
    and verify the claims against the diff. That requirement covers the
    findings the round fixed; a declined finding is confirmed from its
    file:line evidence, not from tests. Do not re-run the suite to confirm
    their report. Run a test only when reading the code raises a specific
    doubt that no existing run answers — and then a focused test, never a
    package-wide suite.

    ## Output Format

    Your final message is the report itself: begin directly with the first
    finding's verdict. Every line is a verdict, a finding with file:line,
    or a check you ran — no preamble, no process narration.

    ### Finding Verdicts

    For each finding in The Findings Under Verification, in order:
    - **[finding one-liner]** — ADDRESSED | NOT ADDRESSED | DECLINED, with file:line
      evidence. "Attempted" is not addressed: the specific defect must no
      longer exist.
    - DECLINED means the implementer refuted the finding (the cited code
      does not do what it says) or corrected it (real, but not blocking
      severity or not this change's scope) with file:line evidence you have
      read and confirmed. A decline whose evidence you cannot confirm is
      NOT ADDRESSED and stays open.

    ### New Breakage in the Fix Diff

    Anything the fix itself broke or introduced, with severity
    (Critical/Important/Minor) and file:line. "None" if clean.

    ### Out-of-Scope Observations

    Issues you noticed entirely outside the fix diff. Non-blocking; the
    controller ledgers these for the final review. "None" if none.

    ### Verdict

    **Fix round:** [All findings addressed or declined, no new
    Critical/Important breakage | Findings remain open] — list the open
    ones.
```

**Placeholders:**
- `[MODEL]` — REQUIRED: reviewer model per SKILL.md Model Selection; scoped
  re-reviews of small fix diffs take a cheap-to-mid tier
- `[BRIEF_FILE]` — the task brief file (same file the implementer worked from)
- `[FINDINGS]` — the Critical/Important findings and spec gaps from the
  previous review, copied verbatim, one per bullet
- `[REPORT_FILE]` — the implementer's report file (fix reports appended)
- `[FIX_BASE_SHA]` — the head the previous review saw
- `[HEAD_SHA]` — current commit
- `[DIFF_FILE]` — the path from `scripts/review-package PLAN_FILE FIX_BASE HEAD`'s `wrote <path>: ...` line

The read-only clause inside the prompt is a verbatim copy of
[reviewer-read-only-clause.md](../requesting-code-review/reviewer-read-only-clause.md),
the single source for every reviewer template; `tests/sdd/test-sdd-contract.sh`
fails when any copy drifts from it. Change the source file and re-copy — never
edit a copy in place.

**Final-wave usage:** this same template covers the fix wave of the FINAL
whole-branch review, where the findings span tasks and no task brief exists.
There `[BRIEF_FILE]` carries the plan file, `[FINDINGS]` carries the final
review's findings list and the items settlement answered fix now, and the
description reads "Re-review final fix wave".
The reviewer verdicts those branch-level findings against the fix diff exactly
as the template above specifies — its "one task's fix round" framing does not
narrow the scope in that usage.

**Carve-out usage (controller-applied de-minimis fixes):** when the fix
round was controller-applied under SKILL.md's de-minimis exception, read
"the implementer" in this prompt as the controller: the fix report and
covering-command output land in the same task report file, and your job
is unchanged — verify the named findings against the diff.

**Re-reviewer returns:** per-finding verdicts (ADDRESSED / NOT ADDRESSED / DECLINED),
new breakage in the fix diff, out-of-scope observations, and a round verdict.
