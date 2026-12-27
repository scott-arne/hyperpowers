### 3. Review the task

Part of [SKILL.md](SKILL.md); the rules there hold in this step.

Per-task reviews are task-scoped gates. The broad review happens once, at the
final whole-branch review. The task review runs for every task without a
`Task <N>: skip review` or `Task <N>: skip task reviewer` line, which only
your human partner's direct request puts there ([risk-tiers.md](risk-tiers.md)).
Look for one before you dispatch:
`grep '^Task <N>: skip ' <workspace>/progress.md`. Never accept a
report missing either verdict — spec compliance AND task quality are both
required. Implementer self-review never replaces the task review; both are
needed. Note the task's effective risk tier as you go (see Risk Tiers
in [SKILL.md](SKILL.md)) — the tier never decides whether the Claude task review runs, only
whether step 5's per-task Codex gate does.

- Hand the reviewer its diff as a file: run this skill's
  `scripts/review-package PLAN_FILE BASE HEAD` — it prints
  `wrote <path>: <N> commit(s), <N> bytes`, so take the path from that line
  and pass it to the reviewer (or, without bash: `git log --oneline`,
  `git diff --stat`, and `git diff -U10` for the range, redirected to one
  uniquely named file). The output never enters your own context, and the reviewer sees
  the commit list, stat summary, and full diff with context in one Read
  call. Use the BASE you recorded before dispatching the implementer —
  never `HEAD~1`, which silently truncates multi-commit tasks. Never
  dispatch a task reviewer without a diff file.
- **Reviewer inputs:** the task reviewer gets three paths — the same brief
  file, the report file, and the review package — plus the global
  constraints that bind the task. Write those global constraints to a small
  file alongside the brief and report: the per-task Codex gate takes the
  same file as its global-constraints handoff.
- The global-constraints block you hand the reviewer is its attention
  lens. Copy the binding requirements verbatim from the plan's Global
  Constraints section or the spec: exact values, exact formats, and the
  stated relationships between components ("same layout as X", "matches
  Y"). The reviewer's template already carries the process rules (YAGNI,
  test hygiene, review method) — the constraints block is for what THIS
  project's spec demands.
- Do not add open-ended directives like "check all uses" or "run race tests
  if useful" without a concrete, task-specific reason
- Do not ask a reviewer to re-run tests the implementer already ran on the
  same code — the implementer's report carries the test evidence
- Do not pre-judge findings for the reviewer — never instruct a reviewer to
  ignore or not flag a specific issue. If you believe a finding would be a
  false positive, let the reviewer raise it and adjudicate it in the review
  loop. If the prompt you are writing contains "do not flag," "don't treat X
  as a defect," "at most Minor," or "the plan chose" — stop: you are
  pre-judging, usually to spare yourself a review loop. When the plan supplies
  example code, weaknesses in that code are fair review targets — the example
  was a starting point, not evidence that its weaknesses were chosen.

Append `Task <N>: review <approved|blocking> <reviewer id> <one line>` when a
task review or scoped re-review returns; for an approving one, once the
rule-4 fixes of its notes are committed ([fix-loop.md](fix-loop.md)).

The task reviewer may report "⚠️ Cannot verify from diff" items — requirements
that live in unchanged code or span tasks. These do not block the rest of the
review, but you must resolve each one yourself before marking the task
complete: you hold the plan and cross-task context the reviewer
lacks. If you confirm an item is a real gap, treat it as a failed spec
review — it enters the fix loop with the other findings.

Template: [task-reviewer-prompt.md](task-reviewer-prompt.md)

**Codex Review Gate (Claude Code only).** When running under Claude Code, add
a Codex **code** review gate at two points — here, per task, and once more
at the final whole-branch review — following
[../requesting-code-review/codex-review-gate.md](../requesting-code-review/codex-review-gate.md).
Probe once per skill run and reuse the result; if Codex is absent, emit the
no-Codex notice once and run both gates as no-ops.

- **Per task:** after the task reviewer approves (spec ✅ and quality approved) and
  before marking the task complete, run the gate (standard/high effective tiers; an effective-low task skips it per Risk Tiers in [SKILL.md](SKILL.md), recording the tier-skip event instead; a task with a `skip review` or `skip codex gate` line skips it too) using the per-task code recipe
  with `--base <the task BASE you recorded before dispatching the implementer>`.
  Provide the task brief path, implementer report path, review-package path, and
  the global-constraints file you wrote in step 3. With a `skip task reviewer` line there is no approval to wait for: write that file and run the gate once you have the package. The gate's dossier `--adjudications` inputs carry the plan's `**Spec:**` file path beside any spec-gate ledger, so the reviewer is handed the binding authority instead of inferring it.
- **Rounds are shared, not stacked.** Blocking findings from this gate enter
  the five-round loop in [fix-loop.md](fix-loop.md), at the next round number — the gate has no
  separate Codex ceiling of its own. The task's fix-round budget is five,
  shared across Claude-reviewer rounds and Codex-gate rounds. Three mechanics
  keep that single budget honest:

  1. **One `GATE_DIR` for this task's whole gate lifecycle.** Create it at
     the task's first gate invocation and reuse that same dir for every
     Codex re-round of this task — the gate doc's §3 contract, "Use one
     `GATE_DIR` for the whole gate." `gate-round`'s counter lives in that
     dir, so it counts exactly this task's gate rounds and nothing else.
     When the `GATE_DIR` is first created, record it in the progress ledger
     as one line `Task N gate dir: <path>`; on resume (or any later Codex
     re-round), reuse the ledgered path instead of creating a new one; if
     the ledgered dir no longer exists (cache purged), treat the task's
     prior gate rounds as unknown and fail closed: do not assume zero —
     reconstruct the consumed-round count from the ledger's fix-round
     entries and, if gate rounds cannot be established, surface via BLOCKED
     rather than restarting the count. After each gate round, append
     `Task <N>: codex gate round <R> <approved|blocking> <one line>`, R being
     the gate's own round number.
  2. **Let the counter do the arithmetic.** `gate-round` compares its LOCAL
     count — gate rounds only, monotonic within the `GATE_DIR` — against a
     ceiling, so the ceiling must leave gate rounds out; they are already in
     that count. Pass `--consumed <NON-gate fix rounds this task has consumed
     so far>` (all fix/re-review rounds, whatever the finding's origin — the
     gate's own invocation rounds are excluded only because `gate-round`'s
     counter already holds them) and the script derives the ceiling from the
     shared five-round cap itself. Recompute the consumed count at each call:
     non-gate rounds may land between gate rounds. Do not hand-compute
     `--ceiling` for a task gate — that is how twenty measured task gates
     recorded ceilings of 1, 2, 6, and 7, two of which the cap makes
     impossible. `--consumed` cannot express them.
  3. **A spent cap goes to the breaker, not to a gate round.** When the task's consumed
     rounds already total five, `--consumed 5` yields a ceiling of zero and
     the gate backstops on its first call. That is the fail-closed floor, not
     the intended path: check before calling, and when the cap is spent follow
     the breaker in [fix-loop.md](fix-loop.md), which completes the task, runs its one
     extra round or surfaces it as BLOCKED, rather than spending a gate
     invocation to learn it.

  The invariant in one line: **local gate rounds + non-gate fix rounds ≤ 5**,
  enforced because `gate-round` blocks (verdict `backstop`) the moment its
  local count would exceed the ceiling. Count every round the
  gate runs against the task's shared budget — each gate round consumes one
  of the five, exactly like a reviewer round. After a Codex-triggered fix,
  the scoped re-review verifies it; the gate re-runs only once that
  re-review verdicts every finding ADDRESSED or DECLINED.

### 5. Complete the task

When the review comes back clean — the task reviewer approved, every
fix-loop finding is addressed or declined, and the per-task Codex gate
approved, was skipped by tier, or was left unconfirmed by the breaker's
first case, a review the task's `skip` line covers counting as
clean — in this order:

- Add the task's line to `tier-skips.md` first, when your human partner told
  you to skip one of its reviews ([risk-tiers.md](risk-tiers.md)).
- Complete the task: run `scripts/sdd-state done PLAN_FILE N
  --commits <base7>..<head7>`, BASE's first seven characters and those of
  the approved head (the head the reviewers saw, or the rule-4 commit made
  on their approval; for a skipped review, the newest head, as [risk-tiers.md](risk-tiers.md) says), and repeat it until it prints `status=done`
  (`busy` (exit 3) is retried; `already=1` means the completion line was
  written before, on a resume; `not-started` (exit 4) means the ledger has
  no `start` line for the task, `unknown-task` that the number is not a
  heading in the plan, `no-workspace` that the ledger is gone, `wrong-repo`
  that this is not the plan's code repository, and a usage error that the
  arguments are wrong: each of those, and any other status, stops you, not
  the loop; show its stderr line).
- Mark the todo complete (where you keep todos), and run `next`. The next
  task's todo stays as it is until that task's `start` prints
  `status=started` (task-loop.md marks it then).

In lane mode
(`lanes=2`, or a task with a `dispatch` line after its newest `start` or `restart` line),
run `scripts/sdd-state merge PLAN_FILE N --head <sha>` before `done`,
from your session's checkout with the approved lane head, and act on its answer as [lanes.md](lanes.md) ("Merging") says. A task
resumed at `done` with no `merged` line runs `merge` first; a newest
`merged` line (`newest=merged`) goes straight to `done`. An integration round's approving
re-review ([fix-loop.md](fix-loop.md)) also goes straight to `merge`.
`done` takes the lane's own range, `--commits <base7>..<head7>`, from the
task's base to the merged lane head. After `done` prints `status=done`,
remove the lane's worktree and its branch outside the sandbox, as Merging
says, with the checkout and branch it never removes.

A task whose reviews and gate approved but that has no completion line is
resumed at `done`, never redispatched.
