---
name: subagent-driven-development
description: Use when executing implementation plans with independent tasks in the current session
---

# Subagent-Driven Development

Execute plan by dispatching a fresh implementer subagent per task, a task review (spec compliance + code quality) after each, and a broad whole-branch review at the end.

**Why subagents:** You delegate tasks to specialized agents with isolated context. By precisely crafting their instructions and context, you ensure they stay focused and succeed at their task. They should never inherit your session's context or history — you construct exactly what they need. This also preserves your own context for coordination work.

**Core principle:** Fresh subagent per task + task review (spec + quality) + broad final review = high quality, fast iteration

**Narration:** between tool calls, narrate at most one short line — the
ledger and the tool results carry the record.

**REQUIRED SUB-SKILL:** Use hyperpowers:communication for anything you write to your human partner in this skill: the pre-flight question, an escalation, a BLOCKED hand-back.

**Continuous execution:** Do not pause to check in with your human partner between tasks. Execute all tasks from the plan without stopping. While the plan has tasks left, a turn ends in exactly three cases: a BLOCKED status you cannot resolve; a question only your human partner can answer, asked in that message (ambiguity that genuinely prevents progress is such a question); or, on a harness that cannot wait in the foreground, tracked work still running, named in that message. A message that names your next step is followed by that step's tool call in the same turn. "Tasks 1 and 2 are done. Moving to Task 3." followed by a turn end is a stop: your human partner reads it as work in progress, and nothing resumes it until they type. Completing the last task does not end the plan: it opens the final whole-branch review, and the plan ends only after Finish. Each permitted turn end, and "your human partner asked you to stop", is written to the ledger in the same message that ends the turn: run `scripts/sdd-state handback PLAN_FILE --reason "<why>"` (add `--session <sid>` on a harness without `CLAUDE_CODE_SESSION_ID`; `busy` or `error` is retried, and without the line the guard falls back to reading your last message). Write that line only for a question only your human partner can answer, a BLOCKED report, or their request to stop; finishing the tasks is never a reason for it. On Claude Code the SDD stop guard refuses a turn end it can prove is premature, two consecutive attempts per plan, the count resetting after any allow, with this message: "SDD stop guard: plan <plan path> is not finished (<state>; nothing tracked is live). Take the next step now, in this turn. If you are handing back to your human partner (a question only they can answer, a BLOCKED report, or they asked you to stop), run scripts/sdd-state handback PLAN_FILE --session <sid> --reason "<why>" and end the turn with that message." (with a live job the first sentences name the job and say to watch it with `tracked-job wait`). When you meet it, take the next step; writing a question you do not need answered to get past it is the stop it exists to prevent, and the log records every allow. "Should I continue?" prompts and progress summaries waste their time — they asked you to execute the plan, so execute it.

**Tracked work only:** anything that outlives one tool call starts through your harness's tracked background option (`run_in_background` on Claude Code); never start it with a trailing `&`, `nohup`, `setsid`, `disown`, or a script that detaches a process. The harness never reports on such a process, so nothing wakes you when it ends, and a turn you end to wait for it does not resume.

**After every context compaction:** this file fits within the 20,000 characters Claude Code re-attaches, so the copy you hold is whole. A step file you read before the compaction does not survive it. Before your next action, print `scripts/sdd-state status PLAN_FILE` and the ledger lines the step table names (your task's and your Setup's, never the whole ledger), find your step in the table, and Read that step file in full, along with any other skill you are following whose re-attached copy is cut short.

**One host, one controller:** Supported setup: one host, one controller session per plan, and the human partner's own repositories. A later session on the same host takes a plan up after the earlier one has ended, by running `scripts/sdd-state status PLAN_FILE` (Setup says how); a session on another host, or a second session while the first is live, is unsupported.

## When to Use

```dot
digraph when_to_use {
    "Have implementation plan?" [shape=diamond];
    "Tasks mostly independent?" [shape=diamond];
    "Stay in this session?" [shape=diamond];
    "subagent-driven-development" [shape=box];
    "executing-plans" [shape=box];
    "Manual execution or brainstorm first" [shape=box];

    "Have implementation plan?" -> "Tasks mostly independent?" [label="yes"];
    "Have implementation plan?" -> "Manual execution or brainstorm first" [label="no"];
    "Tasks mostly independent?" -> "Stay in this session?" [label="yes"];
    "Tasks mostly independent?" -> "Manual execution or brainstorm first" [label="no - tightly coupled"];
    "Stay in this session?" -> "subagent-driven-development" [label="yes"];
    "Stay in this session?" -> "executing-plans" [label="no - parallel session"];
}
```

**vs. Executing Plans (parallel session):**
- Same session (no context switch)
- Fresh subagent per task (no context pollution)
- Review after each task (spec compliance + code quality), broad review at the end
- Faster iteration (no human-in-loop between tasks)

## The Process

Each step's full text is in its own file beside this one. Read a step's file when you enter the step; after a compaction, the step table below names the one to read.

1. **Setup** ([setup.md](setup.md)): find the plan's workspace with `scripts/sdd-dir`, settle where the work happens (hyperpowers:using-git-worktrees), append your session line to the ledger, read the plan and the spec, run the pre-flight scan, and commit the plan on the feature branch. Setup's last action appends `session <sid>: setup complete lanes=<1|2>`.
2. **Take a task and dispatch** ([task-loop.md](task-loop.md); [lanes.md](lanes.md)): with `lanes=2`, up to two lanes run at once, each in its own worktree from its implementer to its merge (lanes.md, "The lane's worktree"), and each merges into the feature branch once approved; with `lanes=1`, dispatch the implementer on the feature branch. `scripts/sdd-state next PLAN_FILE` names the task; `scripts/sdd-state start PLAN_FILE N` records its base. Answer the implementer's questions and handle its report.
3. **Review the task** ([review-and-complete.md](review-and-complete.md)): generate the review package and dispatch the task reviewer. Blocking findings go to step 4; a finding that conflicts with the plan text goes to your human partner first.
4. **Fix loop** ([fix-loop.md](fix-loop.md)): fix rounds, each with a scoped re-review, under the shared cap in the rules below. When no finding is left open, go back to review-and-complete.md for the gate.
5. **Codex task gate and completion** ([review-and-complete.md](review-and-complete.md)): unless the task's effective tier is low or your human partner told you to skip it, run the per-task Codex gate (blocking findings re-enter step 4). Then run `scripts/sdd-state done PLAN_FILE N --commits <base7>..<head7>`; any status but `done` stops. Then step 2.
6. **Final review and Finish** ([final-and-finish.md](final-and-finish.md)): when `next` prints `status=complete`, dispatch the final reviewer on the feature branch (one fix dispatch, one scoped re-review) and the Codex final gate, run the full suite once as a tracked job, delete the workspace, then use hyperpowers:finishing-a-development-branch.

## After a compaction: the step table

Print `scripts/sdd-state status PLAN_FILE` and the ledger lines of your task and your Setup (`grep -E '^(Task <N>:|session <sid>: (setup complete|lanes=1 fallback))' <workspace>/progress.md`, with one `Task <N>:` for each started task, none when `status` lists none); `scripts/sdd-dir PLAN_FILE` prints the workspace. Do not Read the whole ledger after a compaction: it grows with the plan. `status` prints one `task N:` line per started task, and its `newest=` names the kind of that task's newest `start`, `report`, `review`, `fix round`, Codex gate round, `dispatch`, `merged`, `merge conflict` (`conflict`), `question`, `answer`, `BLOCKED` (`blocked`) or `ruling` line; the ledger lines you printed say whether that line approves or blocks; a line it does not name, such as a deferred minor or the gate directory, leaves your step unchanged, and so does an implementer line, which leaves `newest=` as it was. Then Read the step file this table names:

| State | Step file |
|---|---|
| you ran `scripts/sdd-state finish` and it printed `finished`: the workspace is gone, and this row wins over every row below | none: do not run Setup and do not recreate the ledger; continue with hyperpowers:finishing-a-development-branch, from the hand-off message you sent (mode, plan, spec, receipt path) |
| no ledger in the workspace, or no `setup complete` line of this session in it | [setup.md](setup.md) |
| `status` lists a started task headed `### Task N: Checkpoint:` in the plan; this row wins over the task rows below | [checkpoint.md](checkpoint.md) |
| `status` lists no started task, and a task is not done (`next=` names it) | [task-loop.md](task-loop.md) |
| the started task's newest line is its `start` or `report` line (`newest=start` or `newest=report`) | [task-loop.md](task-loop.md) |
| its newest line is a `review` or Codex gate line approving it | [review-and-complete.md](review-and-complete.md) |
| its newest line is a `fix round` line, or a `review` or Codex gate line with blocking findings | [fix-loop.md](fix-loop.md) |
| a started task's newest line is `dispatch` (`newest=dispatch`), `question` or `answer`, or `blocked` when the task has a `dispatch` line after its newest `start` or `restart` line | [lanes.md](lanes.md) |
| its newest line is `blocked` (`newest=blocked`) and the task has no `dispatch` line after its newest `start` or `restart` line | [fix-loop.md](fix-loop.md) |
| its newest line is a `merged` line (`newest=merged`) | [review-and-complete.md](review-and-complete.md) |
| its newest line is a `merge conflict` line (`newest=conflict`) or a `ruling` line | [fix-loop.md](fix-loop.md) |
| every task is done (`final=ready`) | [final-and-finish.md](final-and-finish.md) |

Read the table once for each started task. A state the table does not cover reads [task-loop.md](task-loop.md), and you record that in the ledger.

`scripts/sdd-state start` and `done` write a task's `start` and `complete` lines themselves. The table reads these other ledger lines, so write each one where its step says:

- `session <sid>: setup complete lanes=<1|2>`, Setup's last action;
- `Task <N>: report <status> <one line>`, after an implementer's report;
- `Task <N>: review <approved|blocking> <reviewer id> <one line>`, after a task review or scoped re-review;
- `Task <N>: codex gate round <R> <approved|blocking> <one line>`, after each per-task Codex gate round.

## Rules for every step

These hold in every step file. Where a step file and this section differ, this section governs.

- Tasks with a `Task <N>: complete` line are DONE — do not re-dispatch them. Conversation memory does not survive compaction. After compaction, trust the ledger and `git log` over your own recollection.
- Dispatch implementer, task-reviewer, fix-round, re-review and final-reviewer subagents with `run_in_background: false`. Your next step always depends on the result, and a foreground call keeps your turn open, which is what an editor such as Zed shows as the session working. A background dispatch ends the turn while the subagent runs, and the editor shows the session idle.
- Run a covering command expected to finish within 10 minutes in the foreground, with an explicit timeout of at least its expected runtime and at most 600000 ms. A command that may run past 10 minutes is a tracked job; [task-loop.md](task-loop.md), "Waiting on subagents and long commands", gives its commands and watch budget.
- At most two lanes run at once in this session (a batch is one lane), and only when Setup recorded `lanes=2` ([lanes.md](lanes.md)); otherwise one implementer at a time. Never run a second controller session on the plan while this one is live.
- A task is in lane mode, wherever a step file says so, when Setup recorded `lanes=2` or the task has a `dispatch` line after its newest `start` or `restart` line (a lane an earlier session started, which finishes as a lane under `lanes=1`); only `lanes=2` starts a new lane.
- Never fix findings yourself in the controller session — your context stays clean for coordination, and controller fixes skip review. The one exception is the de-minimis fix in [fix-loop.md](fix-loop.md).
- The default rules in [fix-loop.md](fix-loop.md) decide every finding of a task review, scoped re-review or per-task Codex gate: rules 1 to 4 reach every finding, a reviewer-labelled Minor and an approving review's notes included, so a trivial one is the de-minimis fix, made at once with no extra review round; a Minor they leave is a deferred minor, never a fix round, so an approving review stays approving, unless rule 3 sends a note into the loop as a related critical.
- The task reviewer's blocking findings and the per-task Codex gate's blocking findings form one loop with ONE shared cap of **five rounds per task**: the gate does not run a count of its own.
- At the spent cap the breaker in [fix-loop.md](fix-loop.md) decides: a task with no finding open that Codex has reviewed completes, a finding whose fix is the task's own gets one extra round, once, and anything else stops dispatching and goes to your human partner as BLOCKED.

## Model Selection

Match the model to the task's difficulty rather than defaulting. Two rules are
defaults you will get wrong by omission, so they stay here: **always specify
the model explicitly when dispatching a subagent** — an omitted model inherits
your session's, usually the most capable and most expensive — and **a mid-tier
model is the floor for reviewers and for implementers working from prose
descriptions**, whatever the schedule pressure. The cheapest tier is for a
single-file mechanical change whose task names its exact files, interfaces and test assertions; a task's risk tier does not choose its model. The per-role guidance, the complexity
signals, and the fix-loop escalation rule are in
[model-selection.md](model-selection.md).

## Risk Tiers (per-task Codex gate applicability)

Tiers are `low`, `standard`, `high`, declared per task in the plan. A task
skips the per-task Codex gate only when it is declared low and neither
trigger fired at any point during execution: a reviewer finding of
Important or higher raises the task to standard, and work that touches a
surface on the high rubric raises it to high. That skip is recorded
durably. The Claude task reviewer and the final whole-branch train never
tier off. When any task did skip, write `tier-skips.md` in this plan's
workspace; Final Review hands its path to the final reviewer and the final
Codex gate. What leaves a tier alone, the missing-tier fallback, and the
exact ledger line shape are in [risk-tiers.md](risk-tiers.md) — read it
before dispatching any task declared low.

A direct request from your human partner to skip a task's review wins over
every rule in this skill. It names the review or the task: "skip Task 2's
review". Pressure alone ("keep the reviews light", "we're behind") skips
nothing. Read [risk-tiers.md](risk-tiers.md), "A review your human partner
tells you to skip", before you answer the request: it says what to tell
them, what is skipped and what to record.

## Common Rationalizations

The excuses that show up mid-run and what is actually true:
[common-rationalizations.md](common-rationalizations.md). Read it the moment you
catch yourself justifying a shortcut.

## Example Workflow

A complete worked run, dispatch through finish:
[example-workflow.md](example-workflow.md).
