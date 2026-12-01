---
name: requesting-code-review
description: Use when completing tasks, implementing major features, or before merging to verify work meets requirements
---

# Requesting Code Review

Dispatch a code reviewer subagent to catch issues before they cascade. The reviewer gets precisely crafted context for evaluation — never your session's history.

**Core principle:** Review early, review often.

**REQUIRED SUB-SKILL:** Use hyperpowers:communication when you report findings or a gate hand-back to your human partner. The fixed notices in gate-preflight.md are quoted as written.

## When to Request Review

**Mandatory:**
- After each task in subagent-driven development
- After completing major feature
- Before merge to main

**Optional but valuable:**
- When stuck (fresh perspective)
- Before refactoring (baseline check)
- After fixing complex bug

## How to Request

**1. Get git SHAs:**
```bash
HEAD_SHA=$(git rev-parse HEAD)
# Pick the base for the scope you are reviewing. Never HEAD~1: it keeps only
# the last commit of a multi-commit change.
BASE_SHA=$(git merge-base origin/main HEAD)   # whole branch: the branch point
# BASE_SHA=$(git rev-parse "$TASK_BASE")       # one task: the commit recorded before it began
```

**2. Dispatch code reviewer subagent:**

Dispatch a `general-purpose` subagent, filling the template at [code-reviewer.md](code-reviewer.md)

**Placeholders:**
- `{DESCRIPTION}` - Brief summary of what you built
- `{PLAN_OR_REQUIREMENTS}` - What it should do
- `{BASE_SHA}` - Starting commit
- `{HEAD_SHA}` - Ending commit

**3. Act on feedback:**

**REQUIRED SUB-SKILL:** Use hyperpowers:receiving-code-review. Findings arrive
as claims to evaluate, not instructions to execute, and that skill is where the
evaluation discipline lives.

- Fix Critical issues immediately
- Fix Important issues before proceeding
- Note Minor issues for later
- Push back if reviewer is wrong (with reasoning)
- Rule on every line of the reviewer's "Declined to judge" list: it stands, with your reason, or it is now a finding you grade by its effect. Nothing on that list is dropped silently

**4. Codex review gate (Claude Code only):**
After acting on the Claude reviewer's feedback and before declaring the review
complete, run the Codex review gate over the same `{BASE_SHA}`..`{HEAD_SHA}` range
as a **code** review using the code-review recipe. Follow
[codex-review-gate.md](codex-review-gate.md): probe availability; if Codex is
present, provide the same plan/requirements context given to the Claude reviewer,
then resolve Codex blocking findings in the fix loop. Incomplete Codex results are
never treated as approval — recover or surface them per the gate's completion
check. After any Codex-triggered code fix, re-run the Claude code-reviewer before
re-running Codex. If Codex is absent, emit the no-Codex notice and finish. This
gate never blocks completion — at worst it is skipped.

## Example

```
[Just completed Task 2: Add verification function]

You: Let me request code review before proceeding.

BASE_SHA=$(git log --oneline | grep "Task 1" | head -1 | awk '{print $1}')
HEAD_SHA=$(git rev-parse HEAD)

[Dispatch code reviewer subagent]
  DESCRIPTION: Added verifyIndex() and repairIndex() with 4 issue types
  PLAN_OR_REQUIREMENTS: Task 2 from docs/hyperpowers/plans/deployment-plan.md
  BASE_SHA: a7981ec
  HEAD_SHA: 3df7661

[Subagent returns]:
  Strengths: Clean architecture, real tests
  Issues:
    Important: Missing progress indicators
    Minor: Magic number (100) for reporting interval
  Assessment: Ready to proceed

You: [Fix progress indicators]
[Continue to Task 3]
```

## Common Rationalizations

| Excuse | Reality |
|--------|---------|
| "I'll just review the diff myself instead of dispatching a reviewer" | You're the coordinator — reviewing the diff inline burns the context window you need to keep driving the work. Dispatch a reviewer subagent: the diff and the evaluation live in its context, and only the findings come back to you. |
| "The reviewer needs my whole session history to understand the change" | Hand it precisely crafted context, never your session's history. That keeps the reviewer on the work product, not your thought process. |

## Red Flags

**Never:**
- Skip review because "it's simple"
- Ignore Critical issues
- Proceed with unfixed Important issues
- Argue with valid technical feedback

**If reviewer wrong:**
- Push back with technical reasoning
- Show code/tests that prove it works
- Request clarification

See template at: [code-reviewer.md](code-reviewer.md)
