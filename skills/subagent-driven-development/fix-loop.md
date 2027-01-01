### 4. The fix loop

Part of [SKILL.md](SKILL.md); the rules there hold in this step.

The loop triggers when the review reports spec ❌, any Critical or Important
finding, a ⚠️ item you confirmed as a real gap, or a blocking finding from
the per-task Codex gate in [review-and-complete.md](review-and-complete.md).
Before it starts, the default rules below decide every finding of a task
review, scoped re-review or per-task Codex gate, reviewer-labelled Minors
and an approving review's notes included, the first matching rule deciding;
the loop runs for the findings they send to it.

Task-reviewer findings are claims too. The fixing implementer verifies
each finding against the code before fixing it
(hyperpowers:receiving-code-review); a finding is declined only as
refuted or corrected with file:line evidence, which the controller
records in the ledger; a confirmed finding is fixed or carried open; a
finding nobody can settle stays open and counts against the round cap.

Before the loop starts, each finding is routed:

- A finding your human partner has already answered. Before you route any
  finding, look for their answer:
  `grep -E '^(scan: (accepted|deferred) |(Task [0-9]+|Final): accepted risk: )' <workspace>/progress.md`.
  When a `scan: accepted` or `accepted risk` line answers the same defect, it
  is an accepted risk: do not ask about it and do not fix it. A
  `scan: deferred` line accepts nothing: the finding goes on to the routes
  after this one, and when its fix would go against that answer, ask.
  **The same defect:** it cites the same code and the same failure as the one
  your human partner was asked about. A finding with another failure, with a
  consequence worse than the one they were told of, or one you are not sure
  of, is asked. Split a finding that names two failures: only the one they
  were told of is accepted, and the other is asked.
- A finding your human partner accepts, at the scan or in answer to a
  question asked here, does not enter the loop. Append
  `Task <N>: accepted risk: <finding> — "<their words>"`.
- A finding labeled plan-mandated — or any finding that conflicts with what
  the plan's text requires — is your human partner's decision: present the
  finding and the plan text beside it and ask which governs. Do not dismiss
  the finding because the plan mandates it, and do not dispatch a fix that
  contradicts the plan without asking.
- Every other finding is decided by the ten default rules in [settle-open-items.md](../finishing-a-development-branch/settle-open-items.md)
  ("Deciding by the Default Rules"), unless your human partner's
  instructions say otherwise. The first rule that matches decides it, and
  each decision is a ledger line written as it is made. Rules 1 to 4 apply to every finding:
  - Rule 1 (an unrelated critical): ask your human partner, with a recommendation, the impact of the choice and the cost of not fixing.
  - Rule 2 (a later task resolves it): dismiss it with a ledger line naming the task,
    `Task <N>: dismissed (rule 2): <one-liner> — Task <M> resolves it`.
  - Rule 3 (a related critical): the finding enters the loop as a fix.
  - Rule 4 (a trivial fix): the controller makes it as the de-minimis fix below, within its bounds, with no extra review round.

  A finding a reviewer labels Minor (a Codex medium or low note among them)
  that rules 1 to 4 do not decide joins the Minors bucket (rule 6): record
  it in the progress ledger as you go (`Task <N>: minor (deferred): <one-liner>`),
  and point the final whole-branch review at that list so it can triage
  which must be fixed before merge. A roll-up nobody reads is a silent
  discard. It never reaches rule 5, so rule 5 never pulls a Minor into the
  loop. Every other finding continues down the rules from rule 5, in rule order:
  - Rule 5 (a fix you recommend): the finding enters the loop as a fix.
    Rule 5's recommendation is yours, not the reviewer's "how to fix".
  - Rule 6 (the Minor rules, the round-two rule among them): record it as `Task <N>: minor (deferred): <one-liner>`,
    as for a reviewer-labelled Minor. It never enters the loop.
  - Rule 7 (unused code or text): the finding enters the loop as a fix.
  - Rule 8 (already resolved): dismiss it,
    `Task <N>: dismissed (rule <k>): <one-liner> — <reason>`.
  - Rule 9 (cosmetic): a fix when it affects the user; otherwise dismiss it, as for rule 8.
  - Rule 10 (good practice): a fix when you agree; otherwise ask, as for rule 1. A finding no rule decides is asked too.

An approving review or gate stays approving: a rule-4 fix of one of its
notes is made and committed before the next step, and before you append
that review's `approved` line or that gate round's `approved` line, so the
approved head, and the completion range `done` records from it, include the
fix; its other notes are deferred Minors, apart from one rule 1 or 2
decides (asked or dismissed as above). It opens no fix round. The one exception is a note rule 3 decides,
one you judge a related critical: it enters the loop as a fix, as the
routing above sends it.

The findings the rules send to the loop enter it — the Claude task
reviewer's and the per-task Codex gate's alike. When they send none, the
task goes on as after an approving review. They share
the five-round cap SKILL.md sets. A fix round is one fix dispatch — or one
controller-applied de-minimis fix — plus one scoped re-review.

**Rounds 1-3 — the same model, carrying the task's record.** Where the Agent
tool offers `run_in_background` (Claude Code outside fork mode), dispatch a
fresh implementer in the foreground (`run_in_background: false`) with the
brief path, the report-file path, and the open findings verbatim, on the
original implementer's model (the `model` in its ledger identity line);
tell it a prior implementer did the
task and the report file records what it did and tried. A foreground
dispatch keeps your turn open until the fix returns, so a fix round on
Claude Code dispatches a fresh foreground implementer; a SendMessage resume
is for harnesses without the option, Claude Code's fork mode among them. On
those harnesses, resume the original
implementer with the findings verbatim: its context is intact. If the
harness cannot message a live subagent either, dispatch a fresh implementer
with the brief path, the report-file path, and the findings; the report file
is the persistent memory either way.

**In lane mode**
(`lanes=2`, or a task with a `dispatch` line after its newest `start` or `restart` line),
this paragraph does not cover an integration round, which the
integration paragraph below defines. Every round's dispatch, the takeover's
included, is a later dispatch of the lane, made as [lanes.md](lanes.md)
says (its `dispatch fix` line first, the description `Task <N> fix`), with
the "The lane's worktree" paragraph of
[implementer-prompt.md](implementer-prompt.md)'s lane block. The
round's scoped re-review packages lane heads: FIX_BASE is the head the
previous review saw, and HEAD the round's `head=`.

**Rounds 4-5 — dispatch a fresh takeover implementer on a more capable
model** (per [Model Selection](SKILL.md#model-selection)), with the brief path, the report-file path,
the open findings, and this framing: "A prior implementer attempted this
task [N] times; you own it now. Read the report file for what was tried." A
loop that survives three rounds usually means the same model cannot see
its own problem: the takeover brings a more capable one.

**Every round, either way:** the implementer fixes, re-runs the tests
covering the amended code, appends its fix report to the same report file,
and returns the short contract. Before re-dispatching the reviewer, confirm
the fix report contains the covering tests, the command run, and the
output; dispatch the re-review once all three are present. That
precondition covers the findings the round fixed; a round that declines
every finding is defined below. Name the covering test files in the fix
message — a one-line fix does not need the whole suite. The per-task loop
gives a fix round to an implementer rather than a fixer, so it uses
[fix-subagent-prompt.md](fix-subagent-prompt.md) only for a lane's
integration round (below) — that template belongs to the final review's one
fix wave.

**The re-review is scoped.** Run `scripts/review-package PLAN_FILE FIX_BASE HEAD`
where FIX_BASE is the head the previous review saw, and dispatch
[re-review-prompt.md](re-review-prompt.md) with the findings list, the
brief, the report file, and the printed diff path. The re-reviewer verdicts
each finding ADDRESSED, NOT ADDRESSED, or DECLINED — a refuted or corrected
finding whose file:line evidence the re-reviewer has confirmed; an unconfirmed
decline stays NOT ADDRESSED — and flags new breakage in the fix diff only. The
controller records each DECLINED finding in the ledger with its evidence. New
Critical/Important breakage in the fix diff joins the open findings list.
Out-of-scope observations are decided as reviewer-labelled Minors are
above: rules 1 to 4 first, the rest to the ledger as deferred minors —
rule 5 never extends the loop for them. Every round in this loop ends with the scoped re-review —
never a full task-reviewer re-run, whatever the finding's origin. Append the `Task <N>: review ...`
line (SKILL.md's ledger lines) after the round's `fix round` line, so the
newest line tells a resumed session whether the round left findings open.

**A round that declines every finding changes no code.** There is no fix
diff and no covering test to confirm; the implementer's report is the
artifact, carrying for each finding the refuted or corrected evidence at
file:line. Skip `scripts/review-package` for that round — its range is
empty — and dispatch the scoped re-review with the findings list, the brief,
the report, and the previous review's package path, so the re-reviewer
verdicts each finding DECLINED or NOT ADDRESSED from the evidence alone. The
covering-tests precondition applies only to findings that were fixed. Record
the round as `(0 addressed, <Y> declined, <Z> open)`; a NOT ADDRESSED verdict
keeps that finding open and the round counts toward the cap as usual.

A task whose newest line is a `fix round` line, or a blocking `review`
line after one, is mid-loop: resume the loop at the next round; a round
whose `review` line approves goes on to the gate.

**After each round,** append to the ledger:
`Task <N>: fix round <R>/5 (<X> addressed, <Y> declined, <Z> open — <finding one-liners>; commits <a7>..<b7>)`
In lane mode the line ends with the lane head, taken as
[lanes.md](lanes.md) says ("The lane head"):
`Task <N>: fix round <R>/5 (<X> addressed, <Y> declined, <Z> open — <finding one-liners>; commits <a7>..<b7>) head=<sha>`;
a round with no commit carries no `head=`.

One narrow exception to the controller rule in SKILL.md: a fix fully specified by the finding itself — exact file, exact
lines, exact replacement, no judgment left — touching at most 3 lines in
one file with no new logic, may be controller-applied — one finding per
reach; a round holding two such findings is not de minimis. The exception
waives nothing else: it consumes a fix round and ends in the same scoped
re-review; the controller applies the edit and runs the fix's covering
command FIRST — a failure means the fix was not de minimis: revert the
edit, spend no round, and go back to the round's own rule — then commits
the verified fix (the re-review packages committed diffs — an
uncommitted fix hands it nothing) and appends the fix report — the
command, its output, and a diff summary — to the task's report file
itself, exactly as an implementer would. Its ledger line keeps the
fix-round schema with the marker inside it:
`Task <N>: fix round <R>/5 controller-applied (de minimis) (<X> addressed, <Y> declined, <Z> open — <finding one-liners>; commits <a7>..<b7>)`.
Reaching for it twice in the same task means the findings are not de
minimis — go back to the round's own rule: hand the findings to an
implementer at rounds 1-3, dispatch the takeover at rounds 4-5.

**A trivial finding (rule 4)** — one whose fix alters no behaviour: a typo,
a name, a comment, a docstring, a log message — a reviewer-labelled Minor
or not, is controller-applied as this de-minimis fix, before the loop
starts (after an approving review or gate, before the next step), within
the same bounds: fully
specified by the finding, at most 3 lines in one file, no new logic. What
rule 4 drops is only the extra review round: it spends no fix round and gets
no scoped re-review. Each rule-4 finding is its own reach, so several
separate ones may each be applied; the rule against reaching for it twice
counts the fix rounds above. A trivial finding beyond those bounds enters
the loop as a fix only if it would enter the loop anyway (spec ❌, a
Critical or Important finding, a ⚠️ gap you confirmed, a blocking Codex
finding); a reviewer-labelled Minor, a note of an approving review or gate,
or an out-of-scope observation beyond those bounds joins the Minors bucket
instead (`Task <N>: minor (deferred): <one-liner>`), so it never opens or
extends a fix round. The rest holds: the covering command runs FIRST
(a failure means the fix altered behaviour: revert it, and route the
finding as one beyond the bounds), then the commit and the fix report in the task's
report file, and the ledger line
`Task <N>: trivial fix (rule 4) controller-applied (de minimis): <finding one-liners>; commit <a7>`.

**In lane mode**
(`lanes=2`, or a task with a `dispatch` line after its newest `start` or `restart` line),
a de-minimis or rule-4 fix, its covering command and its commit run in
the lane's worktree ([lanes.md](lanes.md)), and its ledger line ends with `head=<sha>`, the head after the controller's
commit in the lane's worktree: the de-minimis round line as the fix round
line above, and the rule-4 line as
`Task <N>: trivial fix (rule 4) controller-applied (de minimis): <finding one-liners>; commit <a7> head=<sha>`.

When the re-review leaves no finding open, go to the per-task Codex gate in [review-and-complete.md](review-and-complete.md), or, for an effective-low task or one whose gate your human partner told you to skip, to step 5 there, at the spent cap too.

**An integration fix round (lane mode).** A task whose newest line is a
`merge conflict` line (`newest=conflict`) gets an integration fix round:
[lanes.md](lanes.md) ("Merging") says what it does. It is a fix round like
the others: it takes the next round number under the shared cap (at the
spent cap, the breaker below), on the model that round number gives above.
Compose its dispatch from [fix-subagent-prompt.md](fix-subagent-prompt.md)
with its lane block, the conflict as its one finding and, as its scope, the
rule in that block: the paths `git diff --name-only --diff-filter=U` lists
in the lane's worktree after the round merges the current feature head. The
fixer's merge makes those paths known, so you do not compute them.
Send it after the line
`Task <N>: dispatch integration report=<report file>`. Its `fix round` line
carries `head=<sha>`, and its scoped re-review packages the lane head
`merge` refused (FIX_BASE) to that new head. Tell the re-reviewer that the
commits merged in from the feature branch are already approved and out of
scope: it reviews the resolution, `git show --remerge-diff <merge commit>`,
so no finding against the other lane's code spends this task's rounds.
When the re-review leaves no finding open, run `merge` again: the gate
approved the task before the conflict, and an integration round does not
run it again.

**The breaker.** At the spent cap no Codex gate round runs again for this
task. The first case that matches decides what does:

1. **No finding is open, the ledger shows all five rounds spent, and Codex
   has reviewed this task (a `codex gate round` line) or is absent.** The
   last scoped re-review approved the last fix, and only a Codex round to
   confirm it is missing. Complete the task without asking: append
   `Task <N>: codex unconfirmed <a7>..<b7> — <the fix in one line>`, then go
   to step 5 of [review-and-complete.md](review-and-complete.md). The final
   whole-branch gate reviews the fix, and its dossier names this line.
2. **A finding is open, the extra round is unspent, and the fix is the
   task's own.** All of these hold for every open finding: you confirmed it
   against the code, or hold file:line evidence that refutes it; its fix
   stays inside what the task was asked to build; and the fix contradicts
   neither the plan nor the spec. A lane's merge conflict counts as such a
   finding. Run one extra round without asking, on the terms of rounds 4-5
   (a takeover implementer and a scoped re-review; an integration round for
   a merge conflict), and ledger it as `Task <N>: fix round 6/5 (...)`.
   A task gets one extra round, ever: a `fix round 6/5` line means it is
   spent. When its re-review leaves nothing open, start again at case 1.
3. **Anything else**, including a `gate-round` call that failed before the
   cap was spent, and a task Codex never reviewed although it is available and nothing skips its gate.
   The task does not silently continue and nothing is
   parked on your own authority: surface the open findings to your human
   partner as BLOCKED, each with the rounds already spent, what was tried,
   and the evidence. Recommend the fix when you confirmed the finding and
   its fix belongs to this plan's work; recommend accepting the finding only
   with the reason a fix is not worth its cost. Ledger it:
   `Task <N>: BLOCKED at cap — <finding one-liners>`. They decide what
   happens next.

A task whose newest line is a `ruling` line (`Task <N>: ruling <one line>`,
written as [lanes.md](lanes.md) says) holds their decision on a BLOCKED
task: carry out the ruling as the breaker says, so what happens next is
what they decided.

