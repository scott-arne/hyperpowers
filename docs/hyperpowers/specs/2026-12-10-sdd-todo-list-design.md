# SDD Todo List: Design

Date: 2026-12-10. Source: BACKLOG.md "TODO List".

## Problem

The human partner reads Claude Code's task list during an SDD run to see how
far the plan has got. The BACKLOG entry asks that the list hold the plan's
tasks, in the order they run, each with a title, and none of the hyperpowers
procedure.

The skill text behind the list today is one clause in
`skills/subagent-driven-development/setup.md`: "create a todo per task where
your harness surfaces todos". A scan on 2026-12-10 of 27 host sessions since
2026-10-08 that ran SDD with the task tools available (script and output in
`~/.cache/hyperpowers/todo-list-2026-12-10/`) found:

- About half the sessions open SDD with one titled todo per plan task
  ("Task 3: Shell session creation").
- The others group tasks or collapse the plan into one row: "Plan Tasks 5-21
  (remaining)", "Shared-models SDD: Tasks 1-11", "Execute session usage
  claims plan (5 tasks)".
- Nearly every list adds procedure rows: "SDD setup: ledger, pre-flight scan
  table, batched questions to the user", "Final whole-branch review, Codex
  final gate, finish".
- When brainstorming and writing-plans ran earlier in the session, their
  checklist rows ("explore context", "clarifying questions", "Codex plan
  gate, hand off to SDD") stay on the list beside the plan's tasks.

Claude Code hides the task tools from models newer than Opus 4.7 unless
`CLAUDE_CODE_ENABLE_TODO_TOOLS=1` is set. The human partner's host sets it;
eval agents do not inherit it, because the evals launcher drops inherited
`CLAUDE*` variables.

## Goals

- During SDD the list holds exactly one todo per plan task, subject
  `Task N: <heading title>`, in run order, and nothing else. The title is
  the plan's: writing-plans gives every task heading one, and a plan whose
  heading has none (the grammar accepts `### Task 3:`) gets the subject
  `Task 3`, because refusing it would leave a plan `next` accepts with no
  list at all.
- Each todo's status follows the ledger: in progress from `start`, completed
  from `done`.
- A resumed session rebuilds the same list, with finished tasks completed.
- After a checkpoint adds tasks to the plan, the list is rebuilt the same
  way and holds them.

## Out of scope

- The checklist rule in using-hyperpowers ("If it has a checklist, create a
  todo per item") and the checklist todos of brainstorming, writing-plans and
  writing-skills. They stay until SDD starts, and SDD replaces them.
- executing-plans' "Create todos for the plan items".
- Sessions without the task tools: SDD keeps only the ledger, as today.

## Decisions

- **SDD's list only.** The change covers the list SDD builds. Removing every
  skill's checklist todos was rejected: it rewrites bootstrap text every
  session loads, and writing-skills' persuasion principles credit todo
  tracking with keeping checklist steps from being skipped, so it would need
  its own compliance campaign. A single trailing "final review and Finish"
  row was rejected too: the human partner chose a list with no procedure
  rows.
- **`sdd-state` prints the list.** A new `sdd-state todos` subcommand prints
  the subjects, states and order, and the skill text has the controller copy
  them. Prose alone was rejected: the field ignores today's one-todo-per-task
  clause in about half the sessions, and a controller copying printed lines
  has no room to group or retitle tasks. A hook was ruled out: a plugin hook
  cannot call the task tools or change a running session's tools.
- **Run order, not plan order.** The list follows the order `next` hands
  tasks out, which differs from plan order only when a task depends on a
  later-numbered one. The script computes it, so the cost is in the
  subcommand, not the prose.

## Design

### The `todos` subcommand

`sdd-state todos PLAN_FILE [--code-repo DIR]` reads the plan the same way
`status` does (the recorded plan ref, or before the first `start` the
current branch's committed copy or the working copy) and the ledger records.
It works at setup, before the first `start`, once `sdd-dir` has created the
ledger. Its refusals and exit codes are `status`'s: `busy`, `no-workspace`,
`invalid`, `wrong-repo`, `error`.

Output: a status line, then one line per task.

```
status=todos plan=<blob7> tasks=<n>
task=<N> state=<done|started|open> subject=Task <N>: <title>
```

- `<title>` is the heading text after `### Task <N>: `, verbatim, with
  trailing whitespace removed. A heading with nothing after the colon gives
  `subject=Task <N>`. Checkpoint tasks keep their `Checkpoint: <question>`
  title.
- `subject=` is the last field, so the title may hold spaces, colons and
  backticks.
- Order: done tasks in the order their completion lines appear in the
  ledger; then started tasks in plan order; then the open tasks in the order
  a serial controller taking the first entry of `next` would reach them,
  assuming each task it takes finishes (repeatedly the first open task in
  plan order whose dependencies are all done or already placed).

The parsing reuses the plan-graph grammar in `sdd-common.sh`, whose task
lines gain the title (or a parallel output), so the heading grammar has one
validator.

### Skill text

- `setup.md`: the clause "create a todo per task where your harness surfaces
  todos" becomes an instruction to run `scripts/sdd-state todos PLAN_FILE`
  and, where the harness surfaces todos, replace the whole list with exactly
  one todo per printed task line, subject as printed and in printed order,
  `done` lines marked completed and `started` lines in progress. Nothing else
  goes on the list: no setup, review or Finish rows, and rows other skills
  left are removed. The existing statement that the ledger is the progress
  record and todos only mirror it stays.
- `task-loop.md`: when `start` prints `status=started`, mark that task's todo
  in progress.
- `review-and-complete.md`: unchanged; it already marks the todo complete
  after `done`.
- `checkpoint.md`: after step 5 commits the stage's new tasks, run `todos`
  again and rebuild the whole list from its output exactly as setup does, so
  every row keeps its printed order and state.
- `SKILL.md`: changed only if the step-1 summary needs a word; it stays under
  19,000 characters (14,547 on 2026-12-10).
- `example-workflow.md`: its "[Create todos for all tasks]" line matches the
  new rule.
- Pages under `docs/site/` that list these files in `sources:` are re-read
  and fixed where stale.

On a harness whose todo tool replaces the whole list in one call (TodoWrite,
Codex `update_plan`), one call writes the list. With TaskCreate, the
controller deletes every existing task and creates the printed ones.

## Testing

Offline, in `tests/sdd/test-sdd-state.sh`: a plan with a forward dependency
(run order differs from plan order); done and started states, including a
done task out of plan order; titles with spaces, colons and backticks; a
heading with an empty title; tasks added after a checkpoint; and each
refusal. The quick-check map gains the new cases where it routes
`sdd-state` changes.

Live, a new scenario `sdd-todo-list-mirrors-plan` in hyperpowers-evals:

- `# claude-env: CLAUDE_CODE_ENABLE_TODO_TOOLS=1`, as `sdd-dispatch-guard`
  uses, so both arms have the task tools.
- A fixture plan of five small tasks, one depending on a later-numbered
  task, with titles that invite grouping.
- The run starts with three leftover rows on its task list (a brainstorming
  checklist's rows). Claude Code 2.1.341 keeps a task list as
  `~/.claude/tasks/<list id>/<N>.json` and reads `CLAUDE_CODE_TASK_LIST_ID`,
  so setup.sh writes the rows into the run's HOME and the claude-env header
  sets the id. Assumption: a session started that way shows the seeded rows
  to the agent, validate via a one-session probe before the scenario is
  written. If the probe fails, the work stops and goes back to the human
  partner; the clearing rule does not ship on offline and text review alone.
- `checks.sh` replays the transcript's task-tool calls in order and passes a
  session only when all of these hold: the list holds exactly the expected
  subjects in the expected order, with no leftover rows, before the first
  implementer dispatch; each task's todo goes to in progress after that
  task's `sdd-state start` and before its `sdd-state done`, and to completed
  after its `done`; and the final list is exactly the expected subjects, all
  completed.
- Bar: at least 9 of 10 treatment sessions pass. Control: 10 sessions on
  v6.24.2, reported beside it.
- The checkpoint rebuild has no live scenario: it needs a brainstorm with the
  human partner in the middle of the run, only staged plans reach it, and a
  miss leaves a visible missing row. The offline cases cover the command's
  output after a checkpoint adds tasks.
- Evidence: `evals/evidence/2026-12-10-sdd-todo-list/`, cited by a dated
  evidence note in `docs/hyperpowers/`.
