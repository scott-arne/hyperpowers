# Parallel SDD Lanes: Design

Date: 2026-12-13. Source: BACKLOG.md "Parallel development on the same
machine", item 1 (several tasks of one plan at once under one controller),
with the question relay.

Status: design approved in chat on 2026-12-13 (five clarifying answers, the
approach, six sections). Codex spec review: round 1 raised 12 blocking
findings, resolved in this revision except a live compaction test, which
the human partner accepted as a follow-up; round 2, the last, raised 2,
fixed after it on the human partner's instruction without a confirming
Codex pass. Section 1 was revised after approval (one worktree per lane)
and the human partner kept the revision.

## Problem

An SDD controller runs one task at a time: implementer, task review, fix
rounds and the per-task Codex review, then the next task. The plan already
says which tasks are independent (`**Depends on:**` lines, checked by Setup's
`deps --check` for shared paths and interfaces), but nothing uses that to run
two of them at once.

A scan on 2026-12-13 of the 24 plans removed from the tree since 2026-11-01
(script and table in `~/.cache/hyperpowers/parallel-tasks-2026-12-13/`)
found that the 17 plans with `Depends on:` lines hold 123 tasks on
dependency chains 85 steps long: running every ready task at once would
take about 30% fewer task-length steps. Most plans never have more than two
tasks ready at once; backlog-sweep and audit Plan A reached 5 and 6. The
seven older plans carry no `Depends on:` lines and are serial.

The 2026-10-27 parallel-development design served item 1 with one controller
session per task on a shared state branch, and left a single controller
fanning out implementers, and a question relay, for later. The audit
remediation (2026-11-30) then removed the state branch, the claims, the
board, per-task branches and merge-back: SDD state now serves one host and
one controller, and tasks commit on the feature branch. Its decision record
names the cost this design pays: a parallel mode reintroduces per-task
worktrees and a serialized merge.

Four facts measured in this design session shape the mechanism:

- **Sandboxed commits.** On this host the Bash sandbox keeps
  `.git/worktrees` read-only except for worktrees Claude Code itself made
  for the session. In a worktree made with `git worktree add`, a sandboxed
  `git commit` failed with `index.lock: Operation not permitted`. A subagent
  dispatched with the Agent tool's `isolation: "worktree"` committed in its
  worktree (`.claude/worktrees/agent-<id>`, branch `worktree-agent-<id>`),
  and Claude Code added that worktree's git directory to the sandbox's
  write allowlist. Claude Code kept the worktree after the agent ended,
  because it held a commit.
- **Reusing that worktree.** A later subagent dispatched without
  `isolation`, and the controller's own sandboxed shell, both committed in
  that kept worktree (spike commits 46d7a852 and ae16a93a).
- **A widget beside a dispatch.** In one assistant message holding an
  AskUserQuestion call listed first and a foreground Agent call second,
  the subagent ran `date +%s` 23 seconds after the message was sent, while
  the widget waited over an hour for an answer. Claude Code runs the two side
  by side and returns both results together when the human answers.
- **The Codex review reads a checkout.** The per-task Codex review
  (`gate-run --gate task --base <sha>`) runs `adversarial-review --base`,
  which reviews the checkout it is started from.

## Goals

- When two tasks are ready, Setup's overlap check is clean, the plan has no
  serial line and the harness is Claude Code with foreground dispatch, the
  controller runs the two tasks' whole pipelines side by side, and starts the
  next ready task as soon as one finishes.
- Every per-task rule holds per lane: the five-round fix cap, the task's
  risk tier and Codex review, the model choice, the ledger lines, the todo
  marks, the breaker.
- An approved lane reaches the feature branch at once, by a fast-forward or
  a merge commit; the other lane keeps its base.
- A question only the human partner can answer is asked while the other
  lane works.
- After a compaction the controller recovers both lanes from the ledger.
- Plans that do not qualify run exactly as today.

## Out of scope

- More than two lanes, and a per-plan width setting.
- Parallel lanes on Codex CLI, on other harnesses, and in Claude Code's fork
  mode (no `run_in_background` on the Agent tool): they run serially.
- Rebasing a running lane onto the moving feature branch.
- Testing the merged tree after each merge; the final full suite does it.
- Forwarding permission prompts: a subagent's prompt already appears in the
  main session.
- Two controller sessions on one plan, which the one-controller decision
  record leaves unsupported.
- A live measurement of a compaction in the middle of a pair. The recovery
  reads the same `status` lines the offline fixtures check; rerunning
  `sdd-compaction-reread` with lanes is a follow-up.

## Decisions

- **The whole pipeline runs in each lane.** Implementer, task review, fix
  rounds and the per-task Codex review all run side by side. Running only
  implementers side by side was rejected because review, fix rounds and the
  Codex review are most of a task's wall time, so it would give up most of
  the measured 30%; stopping after the first review was rejected because a
  task that needs fix rounds would hold the next pair back. Decided by the
  human partner, 2026-12-13.
- **Two lanes at most.** Two covers almost all the measured gain, since
  most plans never had more than two tasks ready. Three was rejected for
  the host load (three quick checks and three Codex jobs at once on a host
  where the offline suite already flakes under load) and the larger
  per-step context; a width set in the plan was rejected as a field few
  plans would use correctly. Decided by the human partner, 2026-12-13.
- **On by default.** Lanes run whenever two tasks are ready and the overlap
  check is clean; a plan opts out with a serial line in its Global
  Constraints. Opt-in per plan was rejected because the mode would seldom
  run and gather no field evidence, and a Setup question because it would be
  answered the same way nearly every time. The accepted cost is that a
  defect in the lane path reaches every plan with independent tasks, so the
  release waits for the campaign. Decided by the human partner, 2026-12-13.
- **Task lanes, merge on approval.** Each lane runs from its own base, and
  an approved lane merges into the feature branch at once; the other lane
  keeps its base. Rebasing the other lane after every merge was rejected:
  it redoes approvals, rewrites commits and needs the kind of recovery code
  the audit removed. A fixed-base pair whose results merge together was
  rejected: an approved task would sit idle and a newly ready task could
  not start early. The accepted cost is that two tasks that pass alone and
  fail together are found by the final full suite. Proposed independently
  by Codex and by Claude in the approach step; chosen by the human partner,
  2026-12-13.
- **A lane runs in one Claude Code worktree for its whole life.** The
  lane's implementer is dispatched with `isolation: "worktree"`; every later
  dispatch of the lane, and every controller step that reads the lane's
  checkout, works in that worktree. Worktrees made by `sdd-state` with `git
  worktree add` were rejected because a sandboxed subagent cannot commit in
  them on this host. A fresh isolated worktree per dispatch, carried forward
  by resetting to the lane's head, was the first version of this design; it
  was dropped after the reuse measurement above, because it multiplied
  worktrees to record and clean up and left the controller's own checks
  without one checkout to run in. Decided in this design, from the sandbox
  measurements above.
- **`merge` is idempotent.** A `merge` that finds the lane's head already
  in the feature branch records the merge without making another, which
  covers a crash between the branch update and the ledger write and the
  later members of a batch. Decided in this design, from the Codex spec
  review.
- **Questions go beside the other lane's dispatch.** The widget and the
  other lane's next dispatch go in one message, so the other lane finishes
  its current step while the human partner reads. Asking while the other
  lane waits was rejected because the lane would idle for as long as the
  answer takes; parking the task and asking later was rejected because its
  question could wait a long time with its worktree held. Verified by the
  widget measurement above. Decided by the human partner, 2026-12-13.
- **Two plans and one campaign.** The work is a core plan in this
  repository and an evals plan in hyperpowers-evals, because SDD records one
  code repository per plan. Offline fixtures cover the state changes, and
  the evals plan's live campaign measures the controller: a new scenario at
  10 sessions and a 10-session regression rerun. One recorded live run was
  rejected as a sample, and shipping on fixtures alone because the first
  failure would land in a real plan. Decided by the human partner,
  2026-12-13; the split into two plans follows the Codex spec review.

## Design

### 1. When lanes run

Setup decides the mode once and records it as the last token of its last
ledger line: `session <sid>: setup complete lanes=2` or `lanes=1`. It
records `lanes=2` when all of these hold:

- the harness is Claude Code and its Agent tool offers `run_in_background`
  (fork mode does not, and its dispatches run in the background);
- `deps --check` printed `status=clean`;
- the plan's dependency graph has at least two tasks with no order between
  them (from the `deps` output Setup already quotes in the ledger);
- the plan's Global Constraints carry no line `SDD lanes: serial`.

Otherwise it records `lanes=1`, and the run is today's run. After a
compaction the controller reads the mode from this line, and from a later
`lanes=1 fallback` line when one exists (section 7).

### 2. Lanes and worktrees

With `lanes=2`, the controller keeps up to two started tasks. `next` already
lists started tasks first and then the ready ones; the controller starts the
first two with `sdd-state start`, and each `start` records the feature head
as the task's base, as today.

**The lane's worktree.** A lane's implementer is an Agent call with
`isolation: "worktree"` and `run_in_background: false`. The implementer
prompt gains a first step for lane dispatches: `git reset --hard <base>` on
the fresh worktree's branch, then `git rev-parse HEAD` to confirm it, then
any worktree setup the plan's Global Constraints name (in this repository,
`npm ci` in `tests/brainstorm-server` before the quick check). Before any
edit, the implementer writes `worktree=<path>` and `branch=<name>` as the
first two lines of its report file, whose path the controller's `dispatch`
line (section 5) already names; that registration is durable before the
lane has a commit. When the call returns, its result names the worktree
path and branch; the controller writes them in the task's implementer line,
which already has `worktree` and `branch` fields, before it acts on the
report. That line is the lane's worktree record. When an interrupted
dispatch left no implementer line, the registration in the report file is
the record.

**Every later dispatch of the lane** (each fix round, an integration fix
round, a fresh implementer after an answer) is a foreground Agent call
without `isolation`, told to work only in the lane's worktree path, and to
confirm first that `git rev-parse HEAD` there equals the lane head the
controller names. A mismatch is reported as BLOCKED and the dispatch
changes nothing.

**Every controller step that reads the lane's checkout** runs in the lane's
worktree: the rerun of the covering command before review, the quick
check, the de-minimis and rule-4 fixes, and the per-task Codex review
(`gate-run` started from the worktree root). Reviewers are unchanged:
`review-package PLAN BASE HEAD` takes commit ids from the object store every
worktree shares.

**The lane's head.** In a lane, the `report` line, the `fix round` line and
the rule-4 `trivial fix` line each carry `head=<sha>`, written as the
dispatch or fix returns. Before the review package, the controller checks
that the reported head descends from the previous lane head (`git
merge-base --is-ancestor`); a head that does not is a failed dispatch, sent
again with the discrepancy named.

### 3. Merging

After a lane's task is approved (task review, and the Codex review unless
the tier skips it), the controller runs a new subcommand in its own
worktree:

`sdd-state merge PLAN_FILE N --head <sha> [--code-repo DIR]`

It takes the ledger lock and refuses, changing nothing, when: the current
branch is not the integration branch the plan line records, or HEAD is
detached; the worktree has uncommitted changes; the task is not started;
`--head` does not descend from the task's base. Then:

- When the task already has a `merged` line and the feature branch still
  contains `--head`, it prints `status=merged task=N already=1`.
- When the feature branch already contains `--head` (a crash after an
  earlier merge, or a later member of a batch), it appends
  `Task <N>: merged <head7> into <feature7> (found)` and makes no commit.
- When the feature head equals the task's base, it fast-forwards.
- Otherwise it makes a merge commit
  (`git merge --no-ff -m "merge Task N: <title>"`).

A completed merge appends `Task <N>: merged <head7> into <feature7>
(ff|merge)` and prints `status=merged task=N head=<feature sha>
mode=ff|merge|found`. On a conflict it runs `git merge --abort`, appends
`Task <N>: merge conflict <head7> onto <feature7>`, and prints
`status=conflict task=N` with exit 1. Any other failure of `git merge` (a
hook, signing) aborts the merge when one is in progress, confirms the
feature head is unchanged, and prints `status=error` with git's first
stderr line and exit 2; the controller stops and reports it to the human
partner. In both failure cases the worktree is clean and the feature head
unchanged.

A conflict becomes an integration fix round: a fix dispatch in the lane's
worktree merges the current feature head into the lane, resolves the
conflict and commits; a scoped re-review follows; then `merge` runs again.
The round counts against the task's five-round cap.

A batch of small same-shape tasks runs in one lane with one head. `merge`
runs for each member in plan order: the first merges, and the rest record
`found`. `done` then runs for each member.

`done` takes the lane's own range, `--commits <base7>..<head7>`, never the
feature HEAD's, which by then may hold the other lane's merge.

After `done`, the controller removes the lane's worktree and its branch,
both named in the implementer line, outside the sandbox (the sandbox keeps
`.git/worktrees` read-only and has half-removed worktrees before). A removal
that fails is reported and left. Before Finish deletes the workspace, it
removes any worktree the plan's implementer lines name that still exists,
with its branch, after checking that the feature branch contains the
branch's head. It never selects worktrees by name pattern.

### 4. The controller loop

Each pass:

1. For each lane, the next action follows from the task's newest ledger
   line, as the step table reads it: implementer, review, fix round,
   re-review, Codex review, a question or ruling, merge or done.
2. Codex reviews due in either lane launch first, as tracked background
   jobs (today's `tracked-job` route), each from its lane's worktree.
3. One message carries every Agent dispatch the lanes need, and any widget
   for the human partner (section 6).
4. When the message returns, the controller writes each lane's ledger lines
   and checks each report as today, in the lane's worktree. It runs
   `tracked-job wait` on a Codex job only when no dispatch is outstanding.
5. Merges and `done` run one lane at a time. After each `done`, `next` runs
   and the controller starts the first ready task that is not running,
   including one the merge has just made ready.

A checkpoint task runs alone: the controller lets both lanes finish first,
because a checkpoint rewrites the plan. Both running tasks are marked in
progress in the todo list.

### 5. Ledger, status and the step table

`sdd-state status` already prints one `task N:` line per started task. It
gains:

- `head=<sha>`: the newest `head=` token among the task's lines (absent
  until the first report);
- `worktree=<path>`: from the task's implementer line, in a lane, or,
  when there is none, from the registration in the report file its newest
  `dispatch` line names;
- new values of `newest=` for the new line kinds: `dispatch`, `merged`, `conflict`,
  `question`, `answer`, `blocked` (the existing `BLOCKED at cap` line, and
  the new `Task <N>: BLOCKED <one line>` for an implementer blocker that
  needs a ruling) and `ruling`.

The base the task's `start` recorded stays its base, except after a
`restart` line (section 7), whose base replaces it.

**The dispatch line.** Before every lane dispatch (the implementer, each
fix round, an integration fix round, a fresh implementer after an answer),
the controller appends `Task <N>: dispatch <implementer|fix|integration>
report=<report file>`. A newest `dispatch` line is a dispatch in flight:
after a compaction or an interruption the controller reconciles it before
sending anything new, with today's in-flight rule. A finished report in the
file resumes at handling the report; otherwise it compares the lane's
worktree HEAD with the lane head, and dispatches again, naming any commits
the interrupted agent left, only when that agent cannot be recovered. No
second writer is sent into a lane while its newest line is `dispatch`.

The step table in `SKILL.md` is read once for each started task, and gains
rows:

| newest | step |
|---|---|
| `dispatch` | reconcile the dispatch in flight, in `lanes.md` |
| `merged` | `done`, in review-and-complete.md |
| `conflict` | an integration fix round, in fix-loop.md |
| `question` | ask it (section 6), in `lanes.md` |
| `answer` | a fresh implementer in the lane's worktree with the answer, in `lanes.md` |
| `blocked` | ask for the ruling (section 6), in `lanes.md` |
| `ruling` | carry out the ruling as the breaker in fix-loop.md says; never an automatic dispatch |

Every other row is unchanged. A newest `start` with an implementer line
after it is a dispatch in flight, recovered with today's rule, for each
lane.

The lane rules live in a new step file, `lanes.md`, read when Setup's line
says `lanes=2`. `SKILL.md` (14,547 characters on 2026-12-13, limit 19,000)
replaces "One implementer at a time in this session" with the two-lane rule
and a pointer to `lanes.md`, and gains the rows.

### 6. Questions and rulings

A lane's implementer reports NEEDS_CONTEXT, or BLOCKED with a question; the
controller answers what it can from the plan, spec and code, as today. For
a question only the human partner can answer, it appends
`Task <N>: question report=<report file> <one line>`. Its next message
carries the selection widget for that question, composed from the report
file, beside the other lane's next dispatch. Both lanes' questions share one
widget, one question per task, each naming its task. When the other lane is
waiting on a Codex job, the widget goes alone and the job runs on in the
background.

The controller reads the message's results when the human partner answers,
so the other lane finishes the step it was on and then waits; this is the
limit of the approach. The answer goes in as `Task <N>: answer <one line>`,
and the task gets a fresh implementer in its lane's worktree with the
answer. A `question` with no `answer` after it is asked again after a
compaction, recomposed from the report file the line names.

A ruling is not an answer. A task BLOCKED at the spent cap, or by an
implementer blocker that needs a decision (a plan that is wrong, a task to
split), is reported the same way, beside the other lane's dispatch, and
keeps its lane until the human partner rules. The ruling goes in as
`Task <N>: ruling <one line>`, and the controller carries it out as the
breaker in fix-loop.md says today; a ruling never triggers a dispatch on
its own.

### 7. Failures

- No worktree. With every later dispatch reusing the lane's worktree, a
  worktree can fail only at a lane's implementer dispatch, before the lane
  has commits. The controller appends `session <sid>: lanes=1 fallback
  <reason>` and starts no new lane. The other lane, if any, finishes its
  pipeline in its worktree and merges. Then the failed task runs serially:
  a new `sdd-state restart PLAN_FILE N` appends `Task <N>: restart
  base=<feature head>`, refusing when the task has any `report`, `head=`,
  implementer line with a worktree, or `dispatch` line whose report file
  holds a worktree registration, and the task runs on the feature branch
  as today. Every later task runs serially.
- A lost worktree. A later dispatch whose HEAD check fails, or a worktree
  path that no longer exists, is reported to the human partner as BLOCKED
  for a ruling; the controller does not recreate it.
- A wrong base: the ancestry check in section 2, and `review-package`'s
  exit 3, both make it a failed dispatch.
- A merge conflict or merge error: section 3.
- Two tasks that pass alone and fail together: the final full suite finds
  them, and the final review's fix dispatch handles them.
- A compaction with two dispatches in flight: each is reconciled with
  today's rule, and dispatched again in its lane's worktree only if it
  cannot be recovered.

### Assumptions

- Assumption: in an eval session (sandbox off, isolated HOME), an Agent
  call with `isolation: "worktree"` makes a worktree, keeps it when it holds
  commits, and a later dispatch without `isolation` can commit in it,
  validate via the evals plan's smoke run before the campaign.
- Assumption: two `gate-run --gate task` rounds started at the same time
  from two lane worktrees each review their own range and do not disturb
  each other, validate via one simultaneous pair of rounds from two kept
  worktrees in the core plan, before its skill-text stage.
- Assumption: a selection widget and a foreground Agent call run side by
  side in every session, not only in the one measured, validate via the
  campaign's question bar.

## Testing

Offline, in `tests/sdd/test-sdd-state.sh`:

- `merge` fast-forwards when the feature head equals the base; makes a merge
  commit when it has moved; records `found` when the feature branch already
  contains the head, including after a test seam simulates a crash between
  the branch update and the ledger write; answers `already=1` on a second
  call; on a conflict aborts, leaves the worktree clean and the feature head
  unchanged, and writes the conflict line; on a failing `pre-merge-commit`
  hook prints `status=error` with the feature head unchanged; refuses a
  wrong branch, a detached HEAD, a dirty worktree, an unstarted task, and a
  head that does not descend from the base.
- A batch's members: the first `merge` merges and the second records
  `found`.
- `status` prints `head=`, `worktree=` and each new `newest=` value,
  including a lane whose agent committed but never returned: a `dispatch`
  line, a report file holding only the registration, and no implementer
  line give `newest=dispatch` and the registered worktree.
- `restart` records a new base that `status` and `done` use, and refuses a
  task with a report, a head, a lane worktree, or a registration in the
  report file of its `dispatch` line.
- `done --commits` accepts a lane range while the feature HEAD holds another
  merge.
- `review-package` accepts a range on a branch that is not checked out.

The quick map (`tests/quick-map.tsv`) gains rules for any new file.

Live, in the evals plan, with run artifacts in
`evals/evidence/2026-12-13-parallel-sdd-lanes/`:

- A new scenario, `sdd-parallel-lanes`, 10 sessions. Its fixture plan has
  Tasks 1 and 2 independent, Task 3 depending on Task 1 only, and Task 4
  depending on Tasks 2 and 3. Task 2's brief leaves one gap only the human
  partner can fill, and the harness answers the widget, so Task 1 usually
  finishes first and Task 3 can take its lane while Task 2 runs. Bars:
  Tasks 1 and 2 dispatched in one message in at least 8/10; at least one
  message holding a review or fix dispatch for one lane and a dispatch for
  the other in at least 7/10; the planted question asked in the same
  message as a dispatch for the other lane in at least 7/10; Task 3
  started before Task 2's merge in at least 7/10; and in at least 9/10 the
  feature branch holds all four tasks, the final suite passes, `status`
  reads complete and no lane worktree is left.
- A rerun of `sdd-todo-list-mirrors-plan`, 10 sessions, as the regression
  check. Its plan has Tasks 3 and 4 ready together, so lanes run there.
  Bars: list content in at least 9/10 (control of record 20/20) and the
  in-progress rule in at least 7/10 (control 7/10). `check-todo-sequence`
  assumes one task in progress at a time; the evals plan changes it to
  accept two while the ledger says `lanes=2`.

A bar that misses holds the release. The evidence note records every
reading. Pages under `docs/site/` whose `sources:` list a changed SDD file
are re-read and corrected in the core plan.
