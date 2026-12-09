---
sources: skills/subagent-driven-development hooks/sdd-stop-guard hooks/lib/stop-guard.mjs skills/writing-plans/SKILL.md skills/finishing-a-development-branch/settle-open-items.md docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md docs/hyperpowers/specs/2026-08-09-risk-tiering-prompt-hygiene-design.md hooks/sdd-dispatch-guard hooks/lib/dispatch-guard.mjs
source-digest: ccc11840819f
---
# subagent-driven-development

`subagent-driven-development` (SDD) runs a written plan by dispatching a fresh implementer subagent for each task, or one subagent for a batch of small same-shape tasks, reviewing each task's result, and reviewing the whole branch at the end.

:::{card} At a glance
**Category:** Process · **Triggers on:** executing an implementation plan with independent tasks in the current session · **Hands off to:** {doc}`finishing-a-development-branch` · **Harness notes:** the Codex task and final gates, the stop guard and the dispatch guard run on Claude Code only; the skill degrades to its Claude reviewers when Codex is absent
:::

## When it triggers

The skill's description says to use it when executing implementation plans with independent tasks in the current session. In plain words, it runs once a plan exists and you want it carried out with subagents. {doc}`writing-plans` hands off to it by default.

Example requests:

- "Plan complete. Go ahead and build it."
- "Execute `docs/hyperpowers/plans/2026-11-05-export-flag.md`."
- "Resume the plan from where the last session stopped."

## What it does

The controller (your main session) coordinates and leaves implementation to subagents, apart from one narrow exception: it may apply a fix fully specified by a finding, of at most three lines in one file with no new logic, and a trivial one of these that alters no behaviour spends no fix round. Each task goes through the same loop.

**Setup.** The controller finds the plan's workspace with `scripts/sdd-dir` and reads its ledger, then settles where the work happens through {doc}`using-git-worktrees`. When the ledger already holds the lines of an earlier session that has ended, the run is a resume: the controller runs `scripts/sdd-state status`, skips the worktree question, and works in the checkout and on the branch the newest session line names. The workspace lives under your user cache, outside the working tree, so nothing in it can be committed with your code. It holds the plan's ledger (`progress.md`), task briefs, reports, and review packages. The ledger is the recovery map: it records when each task starts and completes, so a controller that loses its context to compaction resumes at the task in progress instead of redoing finished work. The controller commits the plan on the feature branch before the first task starts, because `sdd-state` reads the committed plan. It reads the plan and its spec, then scans the plan for conflicts between tasks and asks you about any it finds in one batched question before execution begins, through the selection widget as `asking.md` in {doc}`communication` describes: each question names its finding, and each option says what that resolution costs.

**Per task.**

1. The controller asks `scripts/sdd-state next` which task comes next and starts it with `scripts/sdd-state start`, which records the feature branch's head as the task's base. Every task commits on the feature branch in the session's worktree; there is no task branch. The controller extracts the task's text into a brief file with `scripts/task-brief`, and dispatches a fresh implementer subagent with the brief path, the relevant interfaces, the global constraints, and a report-file path. The implementer follows {doc}`test-driven-development`, commits, self-reviews, and returns a short status contract. It never dispatches subagents of its own.
2. The controller treats the report as a claim. It re-runs the named covering test command itself and compares the output against the report. A misreported result is a failed task.
3. The controller builds a review package with `scripts/review-package` (commit list, stat, and full diff in one file) and dispatches a task reviewer. The reviewer returns two verdicts: spec compliance and code quality. Both are required.
4. If either verdict has Critical or Important findings, the fix loop starts. It has a cap of five rounds per task. Rounds one to three stay on the original implementer's model: on Claude Code outside fork mode, a fresh implementer on that model, dispatched in the foreground with the brief, the report file, and the findings; elsewhere, the original implementer resumed with the findings. Rounds four and five dispatch a fresh implementer on a more capable model. Every round ends with a scoped re-review of the fix diff only. Before the loop, the controller decides each finding by the ten default rules in `settle-open-items.md`, the first matching rule deciding. Rules 1 to 4 reach every finding, a reviewer-labelled Minor and an approving review's notes included: an unrelated critical is asked, an item a later task resolves is dismissed, a related critical enters the loop, and a trivial fix within the de-minimis bounds the controller makes itself with no extra review round. A Minor those four leave joins the deferred Minors, so it never opens a fix round, and an approving review stays approving unless rule 3 sends a note into the loop as a related critical. For the other findings, a fix the controller recommends enters the loop, a finding matching the Minor rules joins the deferred Minors, an item already resolved is dismissed, and the other findings the rules fix enter the loop. A finding that conflicts with the plan's text goes to you to decide which governs. When round five still leaves blocking findings, the controller stops and reports the task BLOCKED to you.
5. On Claude Code, after the task reviewer approves, a per-task Codex code review runs unless the task is effective-low. Its blocking findings join the same five-round cap rather than getting a cap of their own.
6. When the reviews and the gate approve, the controller runs `scripts/sdd-state done` with the task's commit range, which appends the task's completion line to the ledger. It repeats `done` until it prints `status=done`.

**Checkpoint tasks.** A plan in stages (see {doc}`writing-plans`) can hold a checkpoint: a task headed `### Task N: Checkpoint: <question>` with a `**Kind:** checkpoint` line, a brainstorm in the middle of the plan for a stage whose design waits on what an earlier stage built. The controller runs it itself from `checkpoint.md`, with no brief, implementer or task reviewer. It starts the task as usual, asks the task's `**Asks:**` questions per `asking.md`, presents a short design for the stage, and waits for your approval. It then appends the design to the spec under the task's `**Spec section:**` heading and each decision after the last item of the spec's `## Decisions` list, and commits the spec. To add the stage's tasks, it writes them into the plan file (numbered after the plan's last task, each depending on the checkpoint), commits the plan on the branch, and checks the new graph with `scripts/sdd-state deps --check`. The task then completes like any other, and the controller starts the first of the new tasks in the same turn. Checkpoints run one at a time, because writing-plans makes each checkpoint after the first depend on the one before it. They also work when the plan lives in a different repository from the code: the spec and plan commits land on the plan's branch in the plan's repository, and the code repository gets no commit.

**One host, one controller.** The skill states its limits as "Supported setup: one host, one controller session per plan, and the human partner's own repositories." A later session on the same host takes a plan up after the earlier one has ended, through `scripts/sdd-state status`. A session on another host, or a second session while the first is live, is not supported. Within the session one implementer runs at a time. Tasks that name prerequisites on a `**Depends on:**` line wait for them, and a plan without those lines runs serially. {doc}`../advanced/sdd-internals` has the mechanics.

**Risk tiers.** Each plan task declares a tier. A task declared low skips the per-task Codex review unless one of two triggers fired during execution: a reviewer finding of Important or higher raises it to standard, and work that touches something on the high-risk list raises it to high. Nothing else raises a tier, and a low tier holds even when the plan's own Codex review did not run. The skip is recorded. The Claude task reviewer and the final review never tier off.

**Final review.** When every task is done, the controller runs the final review on the feature branch in its own worktree. It dispatches a whole-branch reviewer on the most capable available model, pointed at the ledger's deferred minors. Once it returns, the controller rules on each line of the reviewer's "Declined to judge" list and records each ruling in the ledger. Then, before any fix, it settles the open items, following `settle-open-items.md` in {doc}`finishing-a-development-branch`: each deferred minor the reviewer did not mark must-fix, the reviewer's own Minor findings, and owed work the plan or spec names. Its default rules decide most items, the Minors are settled together with one question, and you are asked only what no rule decides. Each item ends as fix now, defer, dismiss, or (for an item that changes no code) after the branch action, and each decision and answer is written to the ledger as it is made. Fixed Minors ride the fix wave as one commit per subsystem. If the review has Critical or Important findings, or you chose fix now for any item, one fix subagent gets the complete list and one scoped re-review follows. A review with only Minor findings, none answered fix now, has no fix wave. There is no second fix wave: anything the re-review leaves open is a late item, which finishing settles by the same rules before its menu, with one bounded fix. On Claude Code a final Codex review runs after that, with its own three-round backstop; the Minor findings of a final-reviewer re-run after a Codex-triggered fix, and the gate's medium and low notes, are late items too.

**Decisions the spec records.** When a task, a fix or a plan correction would reverse a decision in the spec's `## Decisions` list, the controller stops and asks you at that point. It names the decision by number and title, what would reverse it, and its recommendation. A correction to the plan that alters a decision is written only after you agree.

**Turn ends.** While the plan has tasks left, the controller ends its turn only for a BLOCKED status it cannot resolve, a question only you can answer, or, on a harness that cannot wait in the foreground, tracked work still running. It records a question, a BLOCKED report, or your request to stop with `scripts/sdd-state handback`. On Claude Code it waits for subagents and commands in the foreground, and it runs a command that may take longer than 10 minutes as a tracked job through `scripts/tracked-job`. A Stop hook, the SDD stop guard, refuses a turn end it can prove is premature, at most twice in a row per plan. {doc}`../advanced/sdd-internals` describes the guard.

**Full suite.** A task runs the project's quick check (`bash tests/run-quick.sh` in this repository, which picks suites from the changed paths, or the project's own test command when it names no quick check). When the quick check falls back to the full offline set, the implementer runs the suites the quick map names for its changed files instead. The full suite runs once, after the final review and the final Codex gate, as a tracked job, so a foreground call's time limit cannot end it. A green result is written to the ledger as `Full suite: green at <sha>` and handed to {doc}`finishing-a-development-branch`, which then does not run the suite again.

**Finish.** The controller copies every `open item:` answer and a `late item:` line for each late item into its hand-off message, removes the plan's workspace with `scripts/sdd-state finish`, verifies it is gone, and invokes {doc}`finishing-a-development-branch` with the mode, the plan, and the spec. Finish refuses while a started task has no completion line or a tracked job is still live. It leaves a receipt under your user cache, a copy of the ledger, the stop guard's log, and the job records, and the controller names its path in the closing message.

**Model selection.** The controller names a model for every dispatch, because an omitted model inherits the session's, usually the most expensive. A mid-tier model is the floor for reviewers and for implementers working from prose. The cheapest tier is for a single-file mechanical change whose task names its exact files, interfaces and test assertions; the task's risk tier does not choose the model. The final review takes the most capable model. {source}`skills/subagent-driven-development/model-selection.md` has the per-role guidance.

**After compaction.** The skill's `SKILL.md` is a short controller that Claude Code re-attaches whole after a compaction, and the step text lives in six files beside it. After every compaction the controller prints `scripts/sdd-state status` and the ledger lines of its task and its Setup, finds its step in the controller's step table, and reads that one step file before its next action (after Finish has removed the workspace, it continues with {doc}`finishing-a-development-branch` from its hand-off message rather than running Setup again), along with any other skill it is following whose re-attached copy is cut short.

## Why it exists

Controllers that lost their place after a compaction have re-dispatched whole completed task sequences, which the skill calls the most expensive failure it has observed. The ledger and the step table exist to prevent that. Fresh subagents keep each task's context small and focused, and they keep the controller's context free for coordination. Per-task review catches problems while they are cheap to fix, and the five-round cap stops a loop that is not converging. The decision records are kept in `docs/hyperpowers/decisions/` and described in {doc}`../advanced/decision-records`. Why the state serves one host and one controller is in Part 4 of {source}`docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md`, and the risk-tier design is in {source}`docs/hyperpowers/specs/2026-08-09-risk-tiering-prompt-hygiene-design.md`.

## Pros

- Each implementer starts with only its task, so context does not pile up across tasks.
- Every task gets a spec verdict and a quality verdict from a reviewer who did not write the code.
- The ledger lets a run survive compaction, and a later session on the same host can take up a plan an earlier one left unfinished.
- The controller re-runs covering tests instead of trusting reports.
- The fix loop is bounded, and an unresolved task surfaces to you instead of continuing silently.
- Risk tiers spend the per-task Codex review where the risk is.

## Cons and costs

- A run is many subagent dispatches: an implementer, a task reviewer, and often fix rounds and a Codex gate per task. It costs more tokens and wall-clock time than doing the work in one session.
- The skill is long. Its step text is spread over six files, and after every compaction the controller re-reads the step file its step table names.
- Tasks run one at a time: the skill forbids dispatching two implementers at once, and it supports one controller session per plan, so a plan does not run faster by opening more sessions.
- The plan must be good. A vague task produces an implementer that guesses, and the review loop then spends rounds on it.
- The ledger stays on the host that ran the plan. A plan cannot move to another machine mid-run.
- The Codex gates need the Codex plugin and run on Claude Code only.

## Skipping or overriding

If you want one agent to do the work in your session, say "execute inline" and the agent will use {doc}`executing-plans`. If a task is a small same-shape edit repeated across files, the skill batches those into one dispatch on its own. The skill does not let you skip the task review: it says never to skip it, and an implementer's self-review does not replace it.

## Works with

- {doc}`writing-plans` produces the plan and hands off to this skill by default.
- {doc}`using-git-worktrees` settles where the work happens during setup.
- {doc}`test-driven-development` is what implementer subagents follow for the task's tests.
- {doc}`requesting-code-review` supplies the final reviewer prompt and the Codex review gate.
- {doc}`finishing-a-development-branch` closes the run and removes the finished plan from the tree. Its `settle-open-items.md` sets how Final Review settles the open items.
- {doc}`executing-plans` is the inline alternative when you do not want subagents.
- {doc}`communication` governs the pre-flight question, escalations, and BLOCKED hand-backs, and its `asking.md` shapes the pre-flight question, a checkpoint's questions, and the open-item questions.

## Under the hood

- {source}`skills/subagent-driven-development/SKILL.md` is the controller: the process outline, the step table a resumed session reads, and the rules that hold in every step. {source}`skills/subagent-driven-development/setup.md`, {source}`skills/subagent-driven-development/task-loop.md`, {source}`skills/subagent-driven-development/review-and-complete.md`, {source}`skills/subagent-driven-development/fix-loop.md`, {source}`skills/subagent-driven-development/final-and-finish.md`, and {source}`skills/subagent-driven-development/checkpoint.md` hold the setup, the task loop, the task review and completion, the fix loop, the final review and finish, and the checkpoint steps.
- {source}`skills/subagent-driven-development/implementer-prompt.md`, {source}`skills/subagent-driven-development/task-reviewer-prompt.md`, {source}`skills/subagent-driven-development/re-review-prompt.md`, and {source}`skills/subagent-driven-development/fix-subagent-prompt.md` are the dispatch templates. Each carries the same short Shell Rules block, which names the shell mistakes subagents repeat: `echo ====` separator lines, polling with `sleep`, scratch files outside the plan workspace, `rm` on an unguarded variable path, and calling a deferred tool before loading its schema.
- {source}`skills/subagent-driven-development/risk-tiers.md` has the escalation triggers and the ledger line shapes.
- {source}`skills/subagent-driven-development/model-selection.md` is the per-role model guidance.
- {source}`skills/subagent-driven-development/common-rationalizations.md` lists the shortcuts that show up mid-run and why they fail.
- {source}`skills/subagent-driven-development/example-workflow.md` is a worked run from dispatch to finish.
- {source}`skills/subagent-driven-development/scripts/task-brief` extracts a task's text, and {source}`skills/subagent-driven-development/scripts/review-package` builds the diff file a reviewer reads.
- {source}`skills/subagent-driven-development/scripts/sdd-dir` prints the plan's workspace path, and {source}`skills/subagent-driven-development/scripts/sdd-state` names the next tasks, starts and completes them, prints the plan's status, checks the dependency graph, records hand-backs, and finishes the workspace. {source}`skills/subagent-driven-development/scripts/tracked-job` allocates, runs, watches, and stops tracked jobs. `sdd-common.sh` holds their shared code.
- {source}`hooks/sdd-stop-guard` is the Claude Code Stop hook, and {source}`hooks/lib/stop-guard.mjs` holds its logic.
- {source}`hooks/sdd-dispatch-guard` is the Claude Code PreToolUse hook that refuses a background `Agent` dispatch, or a `SendMessage` to one of the session's own subagents, while a plan is in progress outside fork mode, and {source}`hooks/lib/dispatch-guard.mjs` holds its logic.
