---
sources: skills/subagent-driven-development hooks/session-start hooks/hooks.json hooks/sdd-stop-guard hooks/lib/stop-guard.mjs skills/finishing-a-development-branch/settle-open-items.md docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md docs/hyperpowers/specs/2026-10-23-sdd-stop-guard-design.md hooks/sdd-dispatch-guard hooks/lib/dispatch-guard.mjs docs/hyperpowers/specs/2026-11-10-sdd-dispatch-guard-design.md
source-digest: 02285a6223d6
---
# How subagent-driven development keeps its place

This page covers the files and scripts behind {doc}`../skills/subagent-driven-development`: where a run keeps its state, what the ledger records, how briefs and review packages move work between agents, how risk tiers, model choice, and the fix-loop cap work, when a turn may end mid-plan, and how a run resumes after compaction. The loop itself is in the skill page. This page covers the mechanics that let it survive an interruption.

## The workspace

Each plan owns a workspace, a directory holding that plan's ledger, task briefs, reports, review packages, job records, and tier-skip summary. At the start of a run the controller runs {source}`skills/subagent-driven-development/scripts/sdd-dir` with the plan path, which creates the workspace and its ledger when they are missing and prints the workspace path.

The workspace is a plain directory under `${XDG_CACHE_HOME:-~/.cache}/hyperpowers/sdd/<key>/plans/<plan-slug>-<hash8>/`, with the repository lock beside it at `sdd/<key>.lock`. The key hashes the clone's common git directory, so every worktree of that clone shares the workspace, and the workspace name derives from the plan's repo-relative path. When the plan lives in another repository than the code, `sdd-dir` also leaves a pointer under the code repository's key, so a reader that knows only the working directory still finds the ledger. The skill gives two reasons for the location. The cache is outside the working tree, so nothing in it can be committed with your code. It is also off Claude Code's protected paths, so writing there never triggers a permission prompt.

Nothing in the workspace is committed or pushed, and it stays on the host that ran the plan. The skill states its limits as "Supported setup: one host, one controller session per plan, and the human partner's own repositories." A later session on the same host takes a plan up after the earlier one has ended; a session on another host, or a second session while the first is live, is not supported. Part 4 of {source}`docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md` gives the reasons.

## The ledger

The ledger is `progress.md` in the workspace. Its first line records the plan's repo-relative path (`# SDD ledger — plan: <path>`), which `sdd-dir` writes under the repository lock when the ledger is missing. The line goes to a temporary file first and is linked into place only once it is complete, and `sdd-dir` refuses a ledger whose first line is not an identity line, such as an empty one, rather than letting records be appended to it. A ledger whose first line resolves to a different plan means the workspace is corrupt, and the controller stops and tells you.

The ledger is the recovery map. The skill says that after compaction the controller trusts the ledger and `git log` over its own recollection, because the commits the ledger names exist in git even when the context no longer remembers them. These are the lines it holds:

- A `plan:` line, appended by the plan's first `sdd-state start`, naming the feature branch, the code repository's toplevel, the branch and directory the plan is committed in, and the spec.
- A session line with the mode, the feature branch every task commits on, and the checkout's toplevel (`session <sid>: mode <current-branch|new-branch|worktree> on <branch> at <toplevel> started <UTC>`), and a `session <sid>: setup complete` line as Setup's last action.
- The pre-flight scan table, one row per pair of tasks that share a file or interface and one per task, and a `scan: accepted-overlap` line for each overlap you accepted.
- For each task: a `Task N: start base=<sha> tier=<tier> brief=<path>` line written by `sdd-state start`, the implementer's agent identity with its model, session, worktree, and branch, a `report` line when the implementer's report arrives, a `review` line with the verdict and the reviewer's id after each task review or scoped re-review, a `codex gate round` line after each per-task Codex gate round, each fix round (`Task N: fix round R/5 (...)`), deferred minor findings (`Task N: minor (deferred): ...`), the task's gate directory when a Codex gate ran, and the completion line (`Task N: complete (commits <base7>..<head7>)`) written by `sdd-state done`.
- A `jobdir=` line for each tracked job, written by `tracked-job new`.
- A hand-back line for each turn ended by a question, a BLOCKED report, or your request to stop, written by `sdd-state handback`.
- For a checkpoint task, a `Task N: checkpoint approved: <your words>` line.
- In Final Review, an `open item listed: <n>: ...` line per open item before the first item is decided, and an `open item: <n> <fix-now|after|defer|dismiss>: ...` line per answer as it arrives (`open item: <n> <disposition> (rule <k>): ...` when a default rule decided it), so a compaction loses neither.
- A `Final: ruling: <entry> -> <ruling>` line for each entry of the final reviewer's "Declined to judge" list, a `Final: trivial fix <one line>; commit <a7>` line for each rule-4 fix of a whole-branch item that belongs to no task, and, once the full suite passes, `Full suite: green at <sha>`.
- Tier lines, described below.
- The task dependency graph that `sdd-state deps` prints, quoted after the scan table.

On resume, `sdd-state status` names the tasks that are done, started and next, and the kind of each started task's newest line. A task with a completion line is done and is never re-dispatched. A task whose newest line is a `fix round` line, or a blocking `review` line after one, resumes at the next round; a round whose `review` line approves goes on to the gate, since a scoped re-review's `review` line is written after its round's `fix round` line. A started task whose last line is its implementer identity is a dispatch in flight: the controller reconciles that agent first, on a harness without `run_in_background` (Claude Code's fork mode among them) resumes it by its recorded id, and dispatches a takeover only if it cannot be recovered. A task whose newest line is its `report` line has a finished implementer: the controller dispatches nothing and resumes at handling the report. A task whose reviews and gate approved but that has no completion line resumes at `done`. The controller appends to the ledger with a quoted heredoc, because an edit that rewrites the file would drop a line a helper such as `sdd-state` or `tracked-job` appended in between.

The controller does not write the `start` or completion lines by hand. `sdd-state start PLAN_FILE N` checks that every task on the task's `**Depends on:**` line is done, appends the `start` line, and prints `status=started task=N base=<sha>`. For a task already started it appends nothing and prints the recorded base with `resumed=1`; for a done task it prints `already-done`; for a task with an unfinished predecessor it prints `status=blocked waiting=<list>`. The plan's first `start` appends the `plan:` line, and refuses with `plan-not-committed` while the plan is not committed on the plan repository's branch (the recorded plan ref, which in a split layout is not the code feature branch), because `sdd-state` reads the committed plan, never the working copy. `sdd-state done PLAN_FILE N --commits <base7>..<head7>` appends the completion line, and the controller repeats it until it prints `status=done`: `busy` is retried, and `not-started`, `unknown-task`, `no-workspace`, `wrong-repo` and a usage error stop the run.

## Taking tasks in order

`sdd-state next PLAN_FILE` names the tasks to take: a started task first, then the tasks whose predecessors are all done, in plan order, and `status=complete` once every task is done. A task is ready when every task on its `**Depends on:**` line has a completion line, and a plan with no such lines is read as serial. A completion line counts only when it is the marker itself, with at most a list marker or emphasis around it: a quoted `> Task N: complete` or a `Task N: complete-not-yet` does not. The stop guard counts open tasks by the same rule. A plan whose task graph does not parse makes `next` print `status=invalid`: the run cannot continue until the committed plan parses again, so the controller surfaces it instead of retrying. `sdd-state status PLAN_FILE` prints the same state on one line (`done=`, `started=`, `next=`, and `final=open` or `final=ready`), then one line per started task with its base, its tier, and the kind of its newest ledger line, which is what the step table reads after a compaction.

Every task commits on the feature branch in the session's worktree, and there is no task branch. `start` records that branch's head as the task's base, so the review package covers exactly the task's commits. A batch of small same-shape tasks starts every task before its one dispatch, so they share one base, and each task is completed with the batch's shared range.

The plan's grammar, parsed by `hp_plan_graph` in `sdd-common.sh`, accepts `## Stage N: <name>` headings, which group tasks and do not order them: a task's order comes from its `**Depends on:**` line alone. A task headed `### Task N: Checkpoint: <question>` must carry a `**Kind:** checkpoint` line, and a kind line without that heading is a parse error. The step table sends a started checkpoint task to `checkpoint.md`.

A checkpoint task is run by the controller itself, with you, on the normal `start` and `done` lifecycle, with no implementer or task reviewer. Checkpoints run one at a time, because writing-plans makes each checkpoint after the first depend on the one before it: each appends to the spec's `## Decisions` list. A checkpoint adds its stage's tasks by editing the plan file and committing it on the branch, then checks the new graph with `sdd-state deps --check`. In the split layout (the plan in another repository than the code), the checkpoint's spec and plan commits land on the plan's branch in the plan's repository, every `sdd-state` call takes `--code-repo`, and the code repository gets no commit, so the completion range is the base alone (`<base7>..<base7>`).

## Task briefs and review packages

Two scripts keep requirements and diffs out of the controller's context by writing them to files that other agents read.

- {source}`skills/subagent-driven-development/scripts/task-brief` with `PLAN_FILE N` extracts one task's text from the plan into `task-N-brief.md` in the workspace and prints `wrote <path>: <N> lines`. It refuses a task whose text runs into a code fence that never closes (exit status 4, no brief written, the fence's line named on stderr), because such a fence hides every later task heading and the brief would carry the rest of the plan. The dispatch prompt points the implementer at that path as its requirements, with the exact values to use verbatim. The skill says never to make a subagent read the whole plan.
- {source}`skills/subagent-driven-development/scripts/review-package` with `PLAN_FILE BASE HEAD` writes the commit list, the stat, and the full diff with extended context to one file. The controller takes `BASE` from the `base=` that `sdd-state start` prints, the feature branch's head when the task started, and the skill says never to use `HEAD~1`, which drops all but the last commit of a multi-commit task. The script exits 3 when the range is empty or `HEAD` is not a descendant of `BASE`.

The implementer writes its full report to a file named after the brief (`task-N-report.md`) and returns only a status, commits, a one-line test summary, and concerns. The controller treats that report as a claim: it re-runs the named covering command itself, and a misreported result is a failed task. The task reviewer receives three paths (brief, report, review package) plus a file of the global constraints that bind the task. The per-task Codex gate takes that same global-constraints file.

## Risk tiers

Each plan task declares a tier (`low`, `standard`, or `high`) on a line under its heading, and the brief carries it. The tier changes one thing: whether the per-task Codex review runs. {doc}`codex-gates` covers the conditions for skipping it. Two parts live in the SDD files:

- The controller raises a tier only for the two triggers, a reviewer finding of Important or higher and work on a high-rubric surface, and never lowers a declared tier. Each escalation or fallback is a ledger line of the form `Task N: tier declared <...> -> effective <standard|high> (<trigger>)`, ending `(important finding)` or `(high-rubric surface)` for the two triggers. A missing or unparseable tier line becomes `declared none -> effective standard (missing tier line)`.
- When any task skipped its gate, the controller writes `tier-skips.md` in the workspace, one line per skip, and hands its path to the final reviewer and the final Codex review.

A batch of small same-shape tasks sent to one subagent takes the highest tier among them, so batching low-tier tasks never creates a skip.

## Model selection

The controller names a model on every dispatch, because an omitted model inherits the session's. The rules in {source}`skills/subagent-driven-development/model-selection.md`:

| Role | Model |
|---|---|
| Implementer with the complete code in the task text, and single-file mechanical fixes | Cheapest tier |
| Implementer working from prose, and reviewers | Mid-tier model as the floor, scaled to the diff's size, complexity, and risk |
| Multi-file integration and judgment | Standard model |
| Architecture and design tasks, and the final whole-branch review | Most capable available model |
| Fix-loop rounds 4 and 5 | At least one tier above the implementer that got stuck |

The file's reason for the mid-tier floor is turn count: the cheapest models routinely take two to three times the turns on multi-step work, which can cost more overall.

## The fix loop and its cap

A task's blocking findings come from the task reviewer, from the controller's own resolution of the reviewer's "cannot verify" items, and from the per-task Codex review. They share one cap of five rounds per task. A round is one fix dispatch, or one small controller-applied fix that the skill limits to at most three lines in one file with no new logic, plus one scoped re-review.

- Rounds 1 to 3 stay on the original implementer's model. On Claude Code outside fork mode, the controller dispatches a fresh implementer in the foreground on the model recorded in the ledger's identity line, with the brief path, the report path, and the open findings verbatim. On a harness without foreground dispatch, including Claude Code's fork mode, it resumes the original implementer with the findings.
- Rounds 4 and 5 dispatch a fresh implementer on a more capable model, given the brief path, the report path, and the findings.
- The re-review covers the fix diff only. It returns ADDRESSED, NOT ADDRESSED, or DECLINED for each finding, and a decline counts only when the re-reviewer confirms its file and line evidence. A new finding in a mechanism an earlier round already fixed is recorded as a Minor unless it is reachable in the supported setup.
- Before the loop, the default rules in {source}`skills/finishing-a-development-branch/settle-open-items.md` decide each finding that would enter it (spec gaps, Critical and Important findings, confirmed gaps, blocking Codex findings): a trivial fix within the same three-line bounds is the controller's own, with no round spent and no re-review (`Task N: trivial fix (rule 4) ...`), and one beyond them enters the loop; an item a later task resolves, or one already resolved, is dismissed with a ledger line; an unrelated critical is asked; the findings the rules fix enter the loop. A finding the reviewer labels Minor, a Codex medium or low note, and a finding matching the Minor rules never enter the loop. It goes to the ledger as deferred, and the final review triages it. Each deferred minor the final reviewer does not mark must-fix is an open item that Final Review settles with the other Minors, by one question to you (fix now or defer to `BACKLOG.md`) unless a standing instruction answers it, as the same file describes. Fix-now items ride the final review's one fix wave.
- A finding that conflicts with the plan's text goes to you before any fix is dispatched.

For a Codex round in this loop, the controller passes `gate-round` the number of non-gate fix rounds the task has used, and the script derives the ceiling from the cap. When round five, or a Codex round at the spent cap, still leaves blocking findings, the controller stops, ledgers `Task N: BLOCKED at cap`, and reports the open findings to you with the rounds spent and the evidence.

## Turn ends and the stop guard

While the plan has tasks left, the skill allows a turn to end in three cases: a BLOCKED status the controller cannot resolve, a question only you can answer, or, on a harness that cannot wait in the foreground, tracked work still running. A question, a BLOCKED report, and your request to stop are each written to the ledger with `sdd-state handback PLAN_FILE --reason "<why>"` in the message that ends the turn. Finishing the last task is not a reason: it opens the final review, and the plan ends at Finish.

On Claude Code the controller waits in the foreground. It dispatches implementers, reviewers, fix rounds, re-reviews, and the final reviewer with `run_in_background: false`, and runs a covering command expected to finish within 10 minutes in the foreground. A command that may run longer is a tracked job, managed by {source}`skills/subagent-driven-development/scripts/tracked-job`:

- `tracked-job new PLAN_FILE <name> --budget-ms <budget>` allocates the job and writes its `jobdir=` line in the ledger.
- `tracked-job run <jobdir> -- <command>` runs the command in its own process group, launched through the harness's background option.
- `tracked-job wait <jobdir> --max-ms 600000`, called repeatedly in the foreground, reports `running`, `exited code=<n>`, `lost`, or `lost-unswept`.
- `tracked-job stop <jobdir>` ends a job and sweeps what is left of its process group.

The watch budget for one job is three times the plan's stated runtime for it, or 60 minutes when the plan states none, capped at 7200000 ms on Claude Code.

{source}`hooks/hooks.json` registers a `Stop` hook, {source}`hooks/sdd-stop-guard`, with its logic in {source}`hooks/lib/stop-guard.mjs`. When a turn is about to end, the hook looks for a ledger that belongs to this session and reads its plan. A turn end on an unfinished plan is allowed when a background subagent launched in the turn has not reported back, when the ledger has a hand-back line from this turn, or when the last message reads as a question or a BLOCKED report. Otherwise the hook refuses it. With one of this session's tracked jobs or a background shell still running, the refusal names it (another session's jobs do not count) and tells the controller to watch it with `tracked-job wait`. With nothing live, it tells the controller to take its next step in this turn, or to run `sdd-state handback` if it is handing back. The hook refuses at most twice in a row per plan, and the count resets after any allow. Anything it cannot read (the plan, a job record, its own log, or the transcript of a very long turn) makes it allow the turn end. It logs every decision to `stop-guard.jsonl` in the workspace. The design is in {source}`docs/hyperpowers/specs/2026-10-23-sdd-stop-guard-design.md`.

{source}`hooks/hooks.json` also registers a `PreToolUse` hook for `Agent` and `SendMessage`, {source}`hooks/sdd-dispatch-guard`, with its logic in {source}`hooks/lib/dispatch-guard.mjs`. It refuses the two calls that end the controller's turn while a subagent works: an `Agent` call with `run_in_background: true`, and a `SendMessage` to one of this session's own subagents, an agent id its own `Agent` results recorded. It refuses only the controller of a session with a plan ledger, and only outside fork mode, which it reads from the session's own `Agent` results: one that came back in the foreground shows the harness honours `run_in_background: false`. The refusal tells the controller to dispatch again in the foreground, or, for a resume, to dispatch a fresh foreground subagent with the brief path, the report-file path and what it meant to send. A subagent's own calls, a session with no plan, a fork-mode session, and anything the hook cannot read pass. There is no refusal cap, because the foreground dispatch is always available. Each decision past the first payload checks is logged to `~/.cache/hyperpowers/dispatch-guard/<session>.jsonl`. The design is in {source}`docs/hyperpowers/specs/2026-11-10-sdd-dispatch-guard-design.md`.

## Resuming after compaction

The skill's `SKILL.md` is a controller under 19,000 characters, so the copy Claude Code re-attaches after a compaction, which keeps the first 20,000 characters, is whole. The step text lives in six files beside it: `setup.md`, `task-loop.md`, `review-and-complete.md`, `fix-loop.md`, `final-and-finish.md`, and `checkpoint.md`. A step file read before the compaction does not survive it, so the controller prints `sdd-state status` and the ledger lines of its task and its Setup, never the whole ledger, and the controller's step table maps the newest of those lines it names to the one step file to read; a line it does not name, such as a deferred minor or the gate directory, leaves the step unchanged. The `setup complete`, `report`, `review`, and `codex gate round` lines exist for that table. The table's first row covers the one state with no ledger to read: once `sdd-state finish` has printed `finished`, the workspace is gone, so a resumed controller does not run Setup or recreate the ledger and instead continues with {doc}`../skills/finishing-a-development-branch` from the hand-off message it sent. A started task headed `### Task N: Checkpoint:` sends the controller to `checkpoint.md`, which carries its own resume rule: the `checkpoint approved` line, the spec commit and the plan commit that adds the stage's tasks show which step is next, and an uncommitted edit of the plan file is that commit under way. `fix-loop.md` carries the mid-loop resume rule, so a session resumed in a fix loop continues at the next round without opening Setup. Rules that hold in every step, such as the foreground dispatch and the five-round cap, are stated once, in `SKILL.md`.

Three things bring a controller back to its place.

- The step table above, and the step file it names, read in full before the next action, along with any other skill the controller is following whose re-attached copy is cut short.
- On Claude Code, the session-start hook adds a line when a session resumes after compaction in a repository that has a ledger. {doc}`triggering` describes it.
- The ledger's resume rules above, which tell the controller which task is done, mid-loop, or in flight.

## Finish

Before that, the controller runs the project's full suite once as a tracked job, after the final review and the final Codex gate, and records `Full suite: green at <sha>`. At the end the controller removes the plan's directory from the cache with `sdd-state finish PLAN_FILE`. Finish refuses with `open-tasks tasks=<list>`, removing nothing, while a started task has no completion line, and with `live-jobs` while a tracked job it names is still live. On success it prints `status=finished backend=plain receipt=<path>`. The receipt is a copy of the ledger, the stop guard's log, and the job records, kept under the user cache, and the controller names its path in the closing message. `sdd-state prune --receipts --days N` lists receipts older than N days, and removes them with `--apply`. Nothing else removes a workspace.
