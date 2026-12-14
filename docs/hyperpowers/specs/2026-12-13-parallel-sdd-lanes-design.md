# Parallel SDD Lanes: Design

Date: 2026-12-13. Source: BACKLOG.md "Parallel development on the same
machine", item 1 (several tasks of one plan at once under one controller),
with the question relay.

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

Three facts measured in this design session shape the mechanism:

- **Sandboxed commits.** On this host the Bash sandbox keeps
  `.git/worktrees` read-only except for worktrees Claude Code itself made
  for the session. In a worktree made with `git worktree add`, a sandboxed
  `git commit` failed with `index.lock: Operation not permitted`. A subagent
  dispatched with the Agent tool's `isolation: "worktree"` committed in its
  worktree (`.claude/worktrees/agent-<id>`, branch `worktree-agent-<id>`),
  and Claude Code added that worktree's git directory to the sandbox's
  write allowlist. Claude Code kept the worktree after the agent ended,
  because it held a commit.
- **A widget beside a dispatch.** In one assistant message holding an
  AskUserQuestion call listed first and a foreground Agent call second,
  the subagent ran `date +%s` 23 seconds after the message was sent, while
  the widget waited over an hour for an answer. Claude Code runs the two side
  by side and returns both results together when the human answers.
- **The Codex review reads a checkout.** The per-task Codex review
  (`gate-run --gate task --base <sha>`) runs `adversarial-review --base`,
  which reviews the checkout it is started from, so a lane's Codex review
  runs from that lane's worktree.

## Goals

- When two tasks are ready, Setup's overlap check is clean, the plan has no
  serial line and the harness is Claude Code with foreground dispatch, the
  controller runs the two tasks' whole pipelines side by side, and starts the
  next ready task as soon as one finishes.
- Every per-task rule holds per lane: the five-round fix cap, the task's
  risk tier and Codex review, the model choice, the ledger lines, the todo
  marks.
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
- **A lane is carried by its head commit, in Claude Code's own worktrees.**
  Every code-writing dispatch uses `isolation: "worktree"` and first resets
  its fresh branch to the lane's recorded head; the ledger records the head
  after each report. Worktrees made by `sdd-state` with `git worktree add`
  were rejected because a sandboxed subagent cannot commit in them on this
  host; a persistent branch per lane was rejected because each fix round is
  a fresh agent with a fresh worktree, and a branch checked out in the
  previous agent's kept worktree cannot be checked out in the new one.
  Decided in this design, from the sandbox measurement above.
- **Questions go beside the other lane's dispatch.** The widget and the
  other lane's next dispatch go in one message, so the other lane finishes
  its current step while the human partner reads. Asking while the other
  lane waits was rejected because the lane would idle for as long as the
  answer takes; parking the task and asking later was rejected because its
  question could wait a long time with its worktree held. Verified by the
  second spike above. Decided by the human partner, 2026-12-13.
- **Fixtures and one campaign.** Offline fixtures cover the state changes,
  and a live campaign measures the controller's behaviour: a new scenario
  at 10 sessions and a 10-session regression rerun. One recorded live run
  was rejected as a sample, and shipping on fixtures alone because the first
  failure would land in a real plan. Decided by the human partner,
  2026-12-13.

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
compaction the controller reads the mode from this line.

### 2. Lanes and worktrees

With `lanes=2`, the controller keeps up to two started tasks. `next` already
lists started tasks first and then the ready ones; the controller starts the
first two with `sdd-state start`, and each `start` records the feature head
as the task's base, as today.

Every code-writing dispatch for a lane (the implementer, each fix round, an
integration fix round) is an Agent call with `isolation: "worktree"` and
`run_in_background: false`. The implementer and fix prompts gain a first
step for lane dispatches: `git reset --hard <lane head>` on the fresh
worktree's branch, then `git rev-parse HEAD` to confirm it, then any
worktree setup the plan's Global Constraints name (in this repository,
`npm ci` in `tests/brainstorm-server` before the quick check). The lane head
is the task's base for its implementer and the last recorded head for every
later dispatch. Each report names its new head.

Reviewers are unchanged: `review-package PLAN BASE HEAD` takes commit ids and
reads them from the object store every worktree shares. The per-task Codex
review runs `gate-run` from the lane's newest worktree, the one at the lane
head, because `adversarial-review` reviews its working checkout.

Before the review package, the controller checks that the reported head
descends from the lane head (`git merge-base --is-ancestor`); a head that
does not is a failed dispatch, sent again with the discrepancy named.

### 3. Merging

After a lane's task is approved (task review, and the Codex review unless
the tier skips it), the controller runs a new subcommand in its own
worktree, which holds the feature branch and has no edits:

`sdd-state merge PLAN_FILE N --head <sha> [--code-repo DIR]`

It takes the ledger lock, and refuses when the controller's worktree has
uncommitted changes, when the task is not started or already done, or when
`--head` does not descend from the task's base. When the feature head
equals the task's base it fast-forwards; otherwise it makes a merge commit
(`git merge --no-ff -m "merge Task N: <title>"`). It appends
`Task <N>: merged <head7> into <feature7> (ff|merge)` and prints
`status=merged task=N head=<feature sha> mode=ff|merge`. On a conflict it
runs `git merge --abort`, appends
`Task <N>: merge conflict <head7> onto <feature7>`, and prints
`status=conflict task=N` with exit 1; the controller's worktree is clean
and the feature head unchanged.

A conflict becomes an integration fix round: a fix dispatch in a fresh
worktree reset to the lane head merges the current feature head into it,
resolves the conflict and commits; a scoped re-review follows; then `merge`
runs again. The round counts against the task's five-round cap.

`done` then takes the lane's own range, `--commits <base7>..<head7>`, never
the feature HEAD's, which by then may hold the other lane's merge.

After `done`, the controller removes the lane's agent worktrees and their
`worktree-agent-<id>` branches, outside the sandbox (the sandbox keeps
`.git/worktrees` read-only and has half-removed worktrees before). A
removal that fails is reported and left. Finish lists any
`worktree-agent-*` branch whose head the feature branch already contains,
and removes it with its worktree.

### 4. The controller loop

Each pass:

1. For each lane, the next action follows from the task's newest ledger
   line, as the step table reads it: implementer, review, fix round,
   re-review, Codex review, merge or done.
2. Codex reviews due in either lane launch first, as tracked background
   jobs (today's `tracked-job` route).
3. One message carries every Agent dispatch the lanes need, and any widget
   for the human partner (section 6).
4. When the message returns, the controller writes each lane's ledger lines
   and checks each report as today. It runs `tracked-job wait` on a Codex
   job only when no dispatch is outstanding.
5. Merges and `done` run one lane at a time. After each `done`, `next` runs
   and the controller starts the first ready task that is not running,
   including one the merge has just made ready.

A batch of small same-shape tasks occupies one lane. A checkpoint task runs
alone: the controller lets both lanes finish first, because a checkpoint
rewrites the plan. The controller's de-minimis fix goes into the lane's
newest worktree, which Claude Code keeps because it holds commits, and the
new head goes in the ledger. Both running tasks are marked in progress in
the todo list.

### 5. Ledger, status and the step table

`sdd-state status` already prints one `task N:` line per started task. It
gains:

- `head=<sha>` on each started task's line: the newest `head=` token among
  that task's `report` and `fix round` lines, which gain the token (absent
  until the first report);
- `newest=merged`, `newest=conflict`, `newest=question` and
  `newest=answer` for the new line kinds.

The step table in `SKILL.md` is read once for each started task, and gains
rows: `newest=merged` goes to `done` in review-and-complete.md;
`newest=conflict` goes to fix-loop.md as an integration round;
`newest=question` (ask it) and `newest=answer` (dispatch a fresh
implementer with the answer) go to `lanes.md`. Every other row is
unchanged. A
newest `start` with an implementer line after it is a dispatch in flight,
recovered with today's rule, for each lane.

The lane rules live in a new step file, `lanes.md`, read when Setup's line
says `lanes=2`. `SKILL.md` (14,547 characters on 2026-12-13, limit 19,000)
replaces "One implementer at a time in this session" with the two-lane rule
and a pointer to `lanes.md`, and gains the four rows.

### 6. Questions only the human partner can answer

A lane's implementer reports NEEDS_CONTEXT or BLOCKED with a question; the
controller answers what it can from the plan, spec and code, as today. For
a question only the human partner can answer, it appends
`Task <N>: question <one line>`, and its next message carries the selection
widget for that question beside the other lane's next dispatch. Both lanes'
questions share one widget. When the other lane is waiting on a Codex job,
the widget goes alone and the job runs on in the background.

The controller reads the message's results when the human partner answers,
so the other lane finishes the step it was on and then waits; this is the
limit of the approach. The answer goes in as `Task <N>: answer <one line>`,
and the task gets a fresh implementer from its lane head with the answer. A
`question` with no `answer` after it is asked again after a compaction.

A lane BLOCKED at the spent cap, or by an implementer whose blocker needs a
ruling, keeps its lane until the human partner rules; it is reported the
same way, beside the other lane's dispatch.

### 7. Failures

- No worktree: when an isolated dispatch fails because Claude Code could not
  make the worktree, the controller appends
  `session <sid>: lanes=1 fallback <reason>`; the lane in flight finishes its
  pipeline, and every later task runs serially on the feature branch.
- A wrong base: the ancestry check in section 2, and `review-package`'s
  exit 3, both make it a failed dispatch.
- A merge conflict: section 3.
- Two tasks that pass alone and fail together: the final full suite finds
  them, and the final review's fix dispatch handles them.
- A compaction with two dispatches in flight: each is reconciled with
  today's rule, and dispatched again from its recorded head only if it
  cannot be recovered.

### Assumptions

- Assumption: an Agent call with `isolation: "worktree"` in an eval session
  (sandbox off, isolated HOME) makes a worktree and keeps it when it holds
  commits, validate via the plan's first live smoke run before the campaign.
- Assumption: `gate-run --gate task` started from an agent worktree reviews
  the lane's range and leaves no state that blocks the other lane's review,
  validate via one manual gate run from a kept agent worktree during the
  plan's sdd-state stage.
- Assumption: a selection widget and a foreground Agent call run side by
  side in every session, not only in the one measured, validate via the
  campaign's question bar.

## Testing

Offline, in `tests/sdd/test-sdd-state.sh`:

- `merge` fast-forwards when the feature head equals the base; makes a merge
  commit when it has moved; on a conflict aborts, leaves the worktree clean
  and the feature head unchanged, and writes the conflict line; refuses a
  dirty worktree, an unstarted or done task, and a head that does not
  descend from the base.
- `status` prints `head=` and `newest=merged`, `newest=conflict`,
  `newest=question` and `newest=answer`.
- `done --commits` accepts a lane range while the feature HEAD holds another
  merge.
- `review-package` accepts a range on a branch that is not checked out.

The quick map (`tests/quick-map.tsv`) gains rules for any new file.

Live, in hyperpowers-evals, with run artifacts in
`evals/evidence/2026-12-13-parallel-sdd-lanes/`:

- A new scenario, `sdd-parallel-lanes`, 10 sessions. Its fixture plan has
  Tasks 1 and 2 independent and Task 3 depending on both; Task 2's brief
  leaves one gap only the human partner can fill, and the harness answers
  the widget. Bars: Tasks 1 and 2 dispatched in one message in at least
  8/10; the planted question asked in the same message as a Task 1 dispatch
  in at least 7/10; the feature branch holds all three tasks, the final
  suite passes and `status` reads complete in at least 9/10.
- A rerun of `sdd-todo-list-mirrors-plan`, 10 sessions, as the regression
  check. Its plan has Tasks 3 and 4 ready together, so lanes run there.
  Bars: list content in at least 9/10 (control of record 20/20) and the
  in-progress rule in at least 7/10 (control 7/10). `check-todo-sequence`
  assumes one task in progress at a time; the plan changes it to accept two
  while the ledger says `lanes=2`.

A bar that misses holds the release. The evidence note records every
reading. Pages under `docs/site/` whose `sources:` list a changed SDD file
are re-read and corrected in the same plan.
