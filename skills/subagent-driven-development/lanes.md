## Lanes: two at once

Part of [SKILL.md](SKILL.md); the rules there hold in this step.

A lane is one started task, or one batch (below), taken through its whole
pipeline in its own worktree: implementer, task review, fix rounds, the
per-task Codex gate, merge and `done`. With `lanes=2`, up to two lanes run side by side. Every
per-task rule of the other step files holds in each lane on its own: the
task's brief, report file, model, risk tier, gate dir, ledger lines, todo
marks, round cap and breaker. This file says what lane mode changes; for
each lane, also read the step file the table in SKILL.md names.

### When lanes run

Setup decides the mode once, under the conditions [setup.md](setup.md)
lists, and writes it as the last word of its last ledger line:
`session <sid>: setup complete lanes=2` or
`session <sid>: setup complete lanes=1`. With `lanes=1` the run is serial
and this file does not apply, except to a task with a `dispatch` line after its newest `start` or `restart` line: an earlier session started it as a lane, and it finishes under this file, which is why the step table sends `newest=dispatch` here.

A plan whose code lives in another repository than the plan runs `lanes=1`: an Agent call with `isolation: "worktree"` makes its worktree in the session's repository, so a lane implementer would work in the plan's repository, not the code repository.

A later `session <sid>: lanes=1 fallback <reason>` line (Failures, below)
ends lane mode for new work. After a compaction, read the mode from these
two lines; the step table's grep prints both.

### The loop

`scripts/sdd-state next PLAN_FILE` names started tasks first, then the ready
ones. Start the tasks of the first two lanes it names (a checkpoint waits, as Checkpoints says) with `scripts/sdd-state start PLAN_FILE N`,
all before any dispatch, so all record the feature head as their base.
Mark each task's todo in progress when its `start` prints `status=started`:
while two lanes run, every task in them has its todo in progress. A task with no partner
still runs as a lane, in its own worktree. Then, on each pass:

1. For each lane, find its next action from its task's newest ledger line,
   as the step table reads it: implementer, review, fix round, re-review,
   Codex gate round, a question or ruling, merge or `done`.
2. Launch the Codex gate rounds due in either lane first, each as its own
   tracked job from its lane's worktree (Codex gate rounds, below). Both
   lanes' rounds may start together: the Codex companion keeps a separate
   job store for each worktree.
3. Send one message holding every Agent dispatch the lanes need, each in
   the foreground, then the selection widget for any question or ruling
   (Questions and rulings, below). The widget is always the last call of
   the message.
4. When the message returns, write each lane's ledger lines and handle each
   report as its step file says, running the controller's checks in that
   lane's worktree. Run `tracked-job wait` on a Codex job only when no lane
   has a dispatch or a widget to send, so a lane waiting on its review never
   holds the other lane back.
5. Run merges and `done` one lane at a time. After each `done`, run `next`
   and start the first task it names that is not running in a lane, a task
   the merge has just made ready included, so the free lane is refilled
   before the next pass.

### The lane's worktree

A lane lives in one Claude Code worktree from its implementer until its
removal after `done`.

- **The implementer** is an Agent call with `isolation: "worktree"`. Its
  prompt carries the lane block of [implementer-prompt.md](implementer-prompt.md):
  reset the new worktree's branch to the task's base, confirm it with
  `git rev-parse HEAD`, run any worktree setup the plan's Global
  Constraints name, and write `worktree=<path>` and `branch=<name>` as the
  first two lines of its report file before any edit. That registration is
  the lane's record until the call returns.
- **When the call returns,** its result names the worktree path and
  branch. Write them in the task's implementer line,
  `Task <N>: implementer <agent-id> (model <model>, session <sid>, worktree <path>, branch <name>)`,
  before the `report` line and before you act on the report. Every later
  implementer line of the task repeats that worktree and branch, because
  `status` prints the newest one as `worktree=`. A result that names no
  worktree means Claude Code removed one that held no changes, as after a
  question asked before any edit: write the implementer line without the
  worktree and branch, and the task's next implementer is again an isolated
  dispatch from the task's base, with a new report file.
- **Every later dispatch of the lane** (each fix round, an integration
  round, a fresh implementer after an answer while the lane has its
  worktree) is an Agent call without `isolation`, told to work only in the
  lane's worktree path and to confirm first that `git rev-parse HEAD` there
  equals the lane head you name. On a mismatch it reports BLOCKED and
  changes nothing.
- **Every controller step that reads the lane's checkout** runs in the
  lane's worktree: the rerun of the covering command, the quick check, the
  de-minimis and rule-4 fixes and their commits, and the per-task Codex
  gate. Run each as `(cd <worktree path> && <command>)`, so your shell stays
  in your session's checkout, where every `sdd-state` call runs. Reviewers
  need no worktree: `scripts/review-package PLAN_FILE BASE HEAD` reads the
  commits from the object store every worktree shares.

### Dispatch lines and descriptions

Before every dispatch of a lane's writer (the implementer, each fix round,
an integration round, a fresh implementer after an answer), append
`Task <N>: dispatch <implementer|fix|integration> report=<report file>`.
A batch's dispatch appends that line once for each batched task, so every
member routes as a lane.
A newest `dispatch` line (`newest=dispatch`) is a dispatch in flight, and no
second writer goes into the lane while it is newest. After a compaction or
an interruption, reconcile it before you send anything new, with the
in-flight rule in [task-loop.md](task-loop.md): when the report file holds
the report that dispatch was asked for, resume at handling the report;
otherwise compare `git rev-parse HEAD` in the lane's worktree with the lane
head (`head=`, or, before the first report with a commit, the `base=` that
`status` prints), and dispatch again only when the interrupted agent cannot
be recovered, naming any commits it left.
Read the worktree path from the task's newest implementer line, or from the
registration in the report file before that line exists (a lane in flight at
a fallback has only its `dispatch` line and its registration). `status`'s
`worktree=` only says the lane has one: its value is encoded (a space as
`%20`) and cannot be used as a path. A task that fell back
before its implementer ran has a `restart` line, which `status` reads as
`newest=start` (Failures, below).

Every Agent call of a lane, writers and reviewers alike, has the
`description` `Task <N> <role>`, the role one of `implementer`, `review`,
`fix`, `re-review` or `integration`: `Task 3 implementer`,
`Task 3 re-review`. Write it exactly: with two lanes in one message, it is
how the transcript tells the lanes apart.

### The lane head

In a lane, the `report` line, the `fix round` line and the rule-4
`trivial fix` line each carry the lane head as a word of its own,
`head=<sha>`, written when the dispatch or fix returns:
`Task <N>: report <status> head=<sha> <one line>`. Take the head from
`git -C <worktree path> rev-parse HEAD`; it must be the last commit the
report names. A report with no commit carries no `head=`.

Before you generate the review package, check that the reported head
descends from the previous lane head, the task's base on the first report:
`git merge-base --is-ancestor <previous lane head> <reported head>`, from
any worktree. A head that fails the check, like a `review-package` exit 3,
is a failed dispatch: dispatch it again in the lane's worktree, naming the
discrepancy.

### Codex gate rounds

Run each lane's per-task gate as [review-and-complete.md](review-and-complete.md)
says, with every gate command (the gate dir, the dossier, `gate-run`)
started from the lane's worktree root. Launch the round as
`tracked-job run <jobdir> -- bash -c 'cd <worktree path> && exec <the gate-run command>'`,
with its job named for the task (`codex-task<N>-r<R>`). Each task keeps its
own gate dir and its own `Task N gate dir:` line.

### Merging

When a lane's task is approved (the task review, and the per-task Codex gate
unless its tier skips it or the breaker's first case completes it; a review your human partner told you to skip counts as approved), merge it from your session's checkout, which is
on the feature branch, never from the lane's worktree:
`scripts/sdd-state merge PLAN_FILE N --head <sha>`, with the approved lane
head (add `--code-repo <dir>` in the split layout). Its answers:

- `status=merged task=N head=<feature sha> mode=ff|merge|found`: the lane
  is in the feature branch, by a fast-forward, a merge commit, or found
  there already. Go on to `done`.
- `status=merged task=N already=1`: an earlier call recorded the merge, on a
  resume. Go on to `done`.
- `status=conflict task=N` (exit 1): `merge` aborted, wrote
  `Task <N>: merge conflict <head7> onto <feature7>`, and left the feature
  branch as it was. Run an integration fix round
  ([fix-loop.md](fix-loop.md)): a dispatch in the lane's worktree
  (`dispatch integration`, description `Task <N> integration`) merges the
  current feature head into the lane, resolves the conflict and commits; a
  scoped re-review of its commits follows; then `merge` runs again. The
  round counts against the task's cap.
- `status=error` (exit 2): git refused the merge for another reason, such
  as a hook or signing, an untracked file the merge would overwrite, or a
  failed `git merge --abort` after a conflict, and printed its first stderr
  line (for the file, git's line naming it); the feature head is unchanged.
  Append
  `Task <N>: BLOCKED merge error: <that line>` and ask for a ruling.
- `status=wrong-branch expected=<branch> actual=<branch|detached>`
  (exit 2): you ran it from a checkout that is not on the feature branch.
  Run it again from your session's checkout; when that checkout is itself
  off the feature branch, append `Task <N>: BLOCKED merge refused: <the line>`
  and ask for a ruling.
- `status=dirty` (exit 2): your session's checkout has uncommitted changes
  to tracked files, or a merge in progress, which `git status --short` may
  not list: a merge is in progress when
  `git rev-parse -q --verify MERGE_HEAD` succeeds. Never stash, reset, abort
  or discard them: append
  `Task <N>: BLOCKED merge refused: uncommitted changes` with the
  `git status --short` list, or `Task <N>: BLOCKED merge refused: merge in
  progress`, and ask for a ruling.
- `status=not-descendant task=N` (exit 2): `--head` does not descend from
  the task's base. Pass the `head=` that `status` prints for the task; when
  that head is refused too, the lane has a wrong base: report it BLOCKED for
  a ruling.
- `busy` (exit 3): run it again.
- `status=not-started task=N` (exit 4), `status=wrong-repo` (exit 9), or any
  other answer: stop and show its line and stderr.

`done` takes the lane's own range, `--commits <base7>..<head7>` with the
merged lane head, never the feature head's range, which may hold the other
lane's merge.

After `done`, remove the lane's worktree and its branch, both named in the
task's implementer line, outside the sandbox (inside it `.git/worktrees` is
read-only, and a removal can stop halfway): `git worktree remove <path>`,
then `git branch -d <branch>`. Never remove your session's own toplevel
(`git rev-parse --show-toplevel`) or delete the feature branch, the
exclusions of Finish step 2: a task restarted after a fallback names those
in its implementer line, and it completes as a serial task, with no
removal. A removal that fails is reported to your human partner and left.
Finish removes any lane worktree still left
([final-and-finish.md](final-and-finish.md)).

A batch of small same-shape tasks ([task-loop.md](task-loop.md)) takes one
lane, with one worktree and one head. Run `merge` for each member in plan
order: the first merges, and the rest record `found`. Then run `done` for
each member with the shared range.

### Questions and rulings

Answer what you can from the plan, the spec and the code, as task-loop.md
says. For a question only your human partner can answer, append
`Task <N>: question report=<report file> <one line>`, and put the selection
widget for it, composed from the report file, last in your next message,
after the other lane's next dispatch. Claude Code skips a call listed after
the widget, and runs a dispatch listed before it while the question is on
screen. Both results return once your human partner has answered and the
dispatch is done, so the other lane finishes the step it was on and then
waits. The widget keeps your turn
open: it needs no `handback` line. Both lanes' questions share one widget,
one question per task, each naming its task. When the other lane is waiting
on a Codex job, the widget goes alone and the job runs on.

Append the answer as `Task <N>: answer <one line>`, and give the task a
fresh implementer with the answer (`dispatch implementer`): in its lane's
worktree when the task's newest implementer line names one, otherwise a
new isolated dispatch from the task's base with a new report file, as The
lane's worktree says. A `question` line with no `answer` after it is asked again
after a compaction, recomposed from the report file it names.

A ruling is not an answer. A task BLOCKED at the spent cap (the breaker
writes `Task <N>: BLOCKED at cap — ...`), or by a blocker only your human
partner can decide (a plan that is wrong, a task to split, a merge refusal
above, a lost worktree), is asked the same way, after the other lane's
dispatch, and keeps its lane until they rule; write the second kind as
`Task <N>: BLOCKED <one line>`. Append the ruling as
`Task <N>: ruling <one line>`, and carry it out as the breaker in
[fix-loop.md](fix-loop.md) says. A ruling never triggers a dispatch on its
own.

### Failures

- **No worktree.** An isolated dispatch can fail only at a lane's
  implementer, before the lane has commits: the Agent call returns an error
  and the implementer never runs. Append
  `session <sid>: lanes=1 fallback <reason>` and start no new lane. The
  other lane, if any, finishes its pipeline in its worktree and merges. A
  lane still in flight when the run falls back has only its `dispatch` line
  and its registration, and recovery finds it from those, as Dispatch lines
  says.
  Then run `scripts/sdd-state restart PLAN_FILE N` for the failed task:
  `status=restarted task=N base=<sha>` gives it the feature head as its
  base, and it runs serially on the feature branch from step 1 of
  task-loop.md, as does every later task. `status=has-work task=N` (exit 2)
  means the task did work in a lane: report it BLOCKED for a ruling. `busy`
  is run again; any other answer stops you, with its line and stderr.
- **A lost worktree.** A later dispatch that reports a HEAD mismatch, or a
  lane worktree path that no longer exists, is a blocker for a ruling
  (`Task <N>: BLOCKED lost worktree <path>`). Do not recreate the worktree.
- **A wrong base** is a failed dispatch (The lane head, above).
- **A merge conflict or a merge error** follows Merging, above.
- **Two tasks that pass alone and fail together** are found by the final
  full suite, and the final review's fix dispatch handles them.
- **A compaction with two dispatches in flight:** reconcile each lane's
  dispatch as Dispatch lines says, and dispatch again in its lane's
  worktree only when it cannot be recovered.

### Checkpoints

A checkpoint task runs alone, because it rewrites the plan. When the first
task `next` names that is not running is a checkpoint
(`### Task N: Checkpoint:`), start nothing new: let the running lanes
finish, through merge and `done`, then start the checkpoint and run it as
[checkpoint.md](checkpoint.md) says. Lanes start again from `next` after its
`done`.
