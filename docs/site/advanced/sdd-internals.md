---
sources: skills/subagent-driven-development hooks/session-start hooks/hooks.json hooks/sdd-stop-guard hooks/lib/stop-guard.mjs skills/finishing-a-development-branch/settle-open-items.md docs/hyperpowers/specs/2026-10-20-portable-sdd-dossiers-design.md docs/hyperpowers/specs/2026-10-23-sdd-stop-guard-design.md hooks/sdd-dispatch-guard hooks/lib/dispatch-guard.mjs docs/hyperpowers/specs/2026-11-10-sdd-dispatch-guard-design.md
source-digest: 5da33e0102f3
---
# How subagent-driven development keeps its place

This page covers the files and scripts behind {doc}`../skills/subagent-driven-development`: where a run keeps its state, what the ledger records, how briefs and review packages move work between agents, how risk tiers, model choice, and the fix-loop cap work, when a turn may end mid-plan, and how a run resumes after compaction. The loop itself is in the skill page. This page covers the mechanics that let it survive an interruption.

## The workspace

Each plan owns a workspace, a directory holding that plan's ledger, task briefs, reports, review packages, claims, and tier-skip summary. At the start of a run the controller runs two scripts from the skill's `scripts/` directory.

- {source}`skills/subagent-driven-development/scripts/sdd-state` with `sync PLAN_FILE` fetches the repository's state branch and prints a status line.
- {source}`skills/subagent-driven-development/scripts/sdd-dir` with the plan path prints the workspace path.

The workspace is inside a state checkout: a linked worktree of an orphan branch named `hyperpowers/state`, kept once per clone under `${XDG_CACHE_HOME:-~/.cache}/hyperpowers/state/<key>/plans/<plan-slug>-<hash8>/`. The key hashes the clone's common git directory, so every worktree of that clone shares the checkout, and the workspace name derives from the plan's repo-relative path, so it is the same on every host. The skill gives two reasons for the location. The cache is outside the working tree, so nothing in it can be committed with your code. It is also off Claude Code's protected paths, so writing there never triggers a permission prompt.

The ledger, reports, notes, and claims are committed to the state branch by `sdd-state snapshot PLAN_FILE`. Briefs and review packages are ignored there and regenerate. When `sdd-dir` reports `backend=plain` on stderr, the state branch is unavailable on this host, so the workspace lives in a plain cache directory and does not travel. The controller then tells you once and continues.

The design for the state branch and its hand-off between machines is in {source}`docs/hyperpowers/specs/2026-10-20-portable-sdd-dossiers-design.md`.

### Sync outcomes

`sdd-state sync` prints one status. The skill continues on `up-to-date`, `fast-forwarded`, `merged`, `ahead`, `created`, `absent`, `no-remote`, `assumed-absent`, and `plain`. It continues on the local checkout on `offline`, and appends a `state: sync offline` line to the ledger once the ledger exists. The other statuses stop the run until you answer a question or `sync` succeeds:

- `offline-no-state`, or `needs-sync` from `sdd-dir`: this host has no dossier and cannot learn whether the remote holds one. You get online, or confirm that no remote dossier exists.
- `diverged`: the controller presents both tips and the printed merge command as a question and never merges on its own.
- `busy`: one retry after the other session's writes settle, then a question.
- `foreign`: the branch at that name is not a hyperpowers state branch. The remedy is a different branch name in the git config key `hyperpowers.stateBranch`.
- `remote-finished`: another host finished a plan whose workspace here holds ledger lines the branch lacks. For this plan, you decide whether to snapshot those lines or discard them.

The controller pushes the state branch only when you ask for a hand-off to another host, through `sdd-state handoff PLAN_FILE --push`, and it never pushes on its own initiative. Before a hand-off, it relays any uncommitted plan, uncommitted code, detached head, or shallow clone it finds, with the exact commands, and does not report the run as ready to pull.

## The ledger

The ledger is `progress.md` in the workspace. Its first line records the plan's repo-relative path (`# SDD ledger — plan: <path>`), written with a no-clobber write so two sessions that both saw no ledger cannot overwrite each other. A ledger whose first line resolves to a different plan means the workspace is corrupt, and the controller stops and tells you.

The ledger is the recovery map. The skill says that after compaction the controller trusts the ledger and `git log` over its own recollection, because the commits the ledger names exist in git even when the context no longer remembers them. These are the lines it holds:

- A plan line naming the plan's integration branch, written by `sdd-state register`.
- A session line with the mode, the branch the session is on (a task branch, or detached), the integration branch it integrates, and its toplevel, appended again whenever the session moves to a new task branch or detaches, plus a `tasks` line if you assigned this session specific tasks, and a `session <sid>: setup complete` line as Setup's last action.
- The pre-flight scan table, one row per pair of tasks that share a file or interface and one per task.
- For each task: the implementer's agent identity with its model, session, worktree, and branch, a `report` line when the implementer's report arrives, a `review` line with the verdict and the reviewer's id after each task review or scoped re-review, a `codex gate round` line after each per-task Codex gate round, each fix round (`Task N: fix round R/5 (...)`), deferred minor findings (`Task N: minor (deferred): ...`), the task's gate directory when a Codex gate ran, an `approved <full id>` line for the head the reviewers saw, a `merged` line once the task is on the integration branch, and the completion line (`Task N: complete (commits <base7>..<head7>, review clean)`).
- A `jobdir=` line for each tracked job, written by `tracked-job new`.
- A hand-back line for each turn ended by a question, a BLOCKED report, or your request to stop, written by `sdd-state handback`.
- A `Decisions listing:` block and a `Decision extractor:` line when the plan has a spec. A checkpoint task, or a final-review fix that alters a decision, appends a new `Decisions listing:` block, and an extractor dispatched again after a Codex final-gate fix appends a new `Decision extractor:` line; the newest block or line is the one in force, and an earlier one is never edited.
- For a checkpoint task, a `Task N: checkpoint approved: <your words>` line and a `Task N: checkpoint amend base <blob>` line naming the plan blob its amendment was written against.
- In Final Review, an `open item listed: <n>: ...` line per open item before the first question, and an `open item: <n> <fix-now|after|defer|dismiss>: ...` line per answer as it arrives, so a compaction loses neither.
- Tier lines, described below.
- The task dependency graph that `sdd-state deps` prints, quoted after the scan table.

On resume, a task with a completion line is done and is never re-dispatched. A task with a `merged` line and no completion line resumes at its completion line and is never re-dispatched. A task whose newest line is a `fix round` line, or a blocking `review` line after one, resumes at the next round; a round whose `review` line approves goes on to the gate, since a scoped re-review's `review` line is written after its round's `fix round` line. A task whose last line is its implementer identity is a dispatch in flight: the controller reconciles that agent first, on a harness without `run_in_background` (Claude Code's fork mode among them) resumes it by its recorded id, and dispatches a takeover only if it cannot be recovered. A task whose newest line is its `report` line has a finished implementer: the controller dispatches nothing and resumes at handling the report. The controller appends to the ledger with a quoted heredoc when another session may be live, because an edit that rewrites the file would drop a line another session appended in between.

The controller does not write the completion line by hand. `sdd-state complete PLAN_FILE N --commits <base7>..<head7>` appends it and snapshots the workspace, and the controller repeats the command until it prints `status=complete`. `busy` and `error` are retried. `unknown-task` (the number is not a task of the plan every session reads, the copy on the plan ref rather than the working tree's), `no-workspace`, and a usage error stop the run. A plan whose task graph does not parse prints `status=invalid`: the run cannot continue until the plan at the plan ref parses again, so the controller surfaces it instead of retrying. After the pre-flight scan and before the final review, the controller runs `sdd-state snapshot` itself, so a hand-off or a crash loses at most the task in flight. A snapshot outcome of `none` or `error` stops the run until a snapshot succeeds.

## Several sessions on one plan

Several sessions can work one plan at once, and the sessions of sibling plans of one spec can share an integration branch. The ledger and the state branch are what they share.

- `sdd-state register PLAN_FILE --session <sid> --integration <branch>` records the plan's integration branch before anything is claimed. It refuses when the plan already runs on another branch, when a sibling plan of the spec does, or when the branch is being merged and deleted. A later session of a running plan starts its worktree detached at the integration head and never checks the integration branch out.
- `sdd-state next PLAN_FILE --session <sid>` names the claimable tasks in plan order, this session's own first. A task is claimable when every task on its `**Depends on:**` line has a completion line, and a plan with no such lines is read as serial. A completion line counts only when it is the marker itself, with at most a list marker or emphasis around it: a quoted `> Task N: complete` or a `Task N: complete-not-yet` does not. The stop guard counts open tasks by the same rule. When nothing is claimable it prints `status=none` with a reason: `complete`, `assigned-complete`, `held`, or `blocked`.
- `sdd-state claim PLAN_FILE N --session <sid>` takes the task and prints its task branch and its base. The controller checks the branch out and dispatches one implementer on it. A task held by another session is ordinary while `next` offers another, and the controller takes a held task over only on your explicit yes to a question that names the holder.
- When the task is approved, the controller appends `Task N: approved <full id>`, and `sdd-state merge-back` merges that commit into the integration branch. It answers `conflict` (the controller merges the integration branch into the task branch, has one implementer resolve it, re-reviews, and retries), `checked-out`, `not-approved`, `blocked` (an amendment put a prerequisite under the claim), or `not-holder` (the claim is no longer this session's). After a merge, the session detaches at the merged head, deletes the task branch with `git branch -d`, and runs `sdd-state complete`.
- When `next` says `complete`, `sdd-state claim PLAN_FILE final --session <sid>` takes the final train. Its holder checks the integration branch out once, in its own worktree, under a lease on the branch, and runs the final review, the settlement of open items, the final Codex gate, and Finish. A session that finds the train held by another session, or by a sibling plan's lease, hands back.
- `sdd-state amend PLAN_FILE --from <file> --base <blob>` changes a plan's task graph while the plan runs, and is how a conflict between tasks that the scan found gets settled and how a checkpoint task adds its stage's tasks. The plan ref, which every session reads, takes the edit; editing the plan file in one worktree does not. `--base` names the plan blob the edited copy was made from: `status=stale` means another session amended the plan after that copy, and a checkpoint then starts its amendment again from the new blob.

The plan's grammar, parsed by `hp_plan_graph` in `sdd-common.sh`, accepts `## Stage N: <name>` headings, which group tasks for the board and do not order them: a task's order comes from its `**Depends on:**` line alone. A task headed `### Task N: Checkpoint: <question>` must carry a `**Kind:** checkpoint` line, and a kind line without that heading is a parse error. `sdd-state board` ends a held checkpoint task's `held` line with `kind=checkpoint`, which is how the step table routes the holder to `checkpoint.md`.

A checkpoint task is run by the controller itself, with you, on the normal claim, merge-back and complete lifecycle, with no implementer or task reviewer. Checkpoints run one at a time, because writing-plans makes each checkpoint after the first depend on the one before it: each appends to the spec's `## Decisions` list, and in the split layout each commits the spec in the one plan checkout every session shares. In that layout (the plan in another repository than the code), the checkpoint's spec commit lands on the plan ref in the plan's repository, every `sdd-state` call takes `--code-repo`, and the code task branch gets no commit, so merge-back reports `already=1`.

The waiting board lets you find the session that needs you among several. Before a session asks you a question, hands back BLOCKED, meets an empty frontier, or stops on a merge conflict, it posts a record with `sdd-state wait PLAN_FILE --session <sid> --kind <question|tasks|merge|gate|handoff> --note "<one line>"`, and clears it on resume with `--clear`. A successful claim also clears the session's record, the owner's retry of its own claim included, unless the record names a merge conflict the session still has to resolve. `sdd-state board PLAN_FILE` prints one line per session, and a session that holds a claim and posts nothing shows as quiet after half an hour.

## Task briefs and review packages

Two scripts keep requirements and diffs out of the controller's context by writing them to files that other agents read.

- {source}`skills/subagent-driven-development/scripts/task-brief` with `PLAN_FILE N` extracts one task's text from the plan into `task-N-brief.md` in the workspace and prints `wrote <path>: <N> lines`. It refuses a task whose text runs into a code fence that never closes (exit status 4, no brief written, the fence's line named on stderr), because such a fence hides every later task heading and the brief would carry the rest of the plan. The dispatch prompt points the implementer at that path as its requirements, with the exact values to use verbatim. The skill says never to make a subagent read the whole plan.
- {source}`skills/subagent-driven-development/scripts/review-package` with `PLAN_FILE BASE HEAD` writes the commit list, the stat, and the full diff with extended context to one file. The controller records `BASE` before it dispatches the implementer, as the fork point of the task branch from the integration branch (`git merge-base HEAD refs/heads/<integration branch>`), and the skill says never to use `HEAD~1`, which drops all but the last commit of a multi-commit task. The script exits 3 when the range is empty or `HEAD` is not a descendant of `BASE`.

The implementer writes its full report to a file named after the brief (`task-N-report.md`) and returns only a status, commits, a one-line test summary, and concerns. The controller treats that report as a claim: it re-runs the named covering command itself, and a misreported result is a failed task. The task reviewer receives three paths (brief, report, review package) plus a file of the global constraints that bind the task. The per-task Codex gate takes that same global-constraints file.

## Risk tiers

Each plan task declares a tier (`low`, `standard`, or `high`) on a line under its heading, and the brief carries it. The tier changes one thing: whether the per-task Codex review runs. {doc}`codex-gates` covers the conditions for skipping it. Two parts live in the SDD files:

- The controller raises a tier when an escalation trigger fires and never lowers a declared tier. Each escalation or fallback is a ledger line of the form `Task N: tier declared <...> -> effective <standard|high> (<trigger>)`. A missing or unparseable tier line becomes `declared none -> effective standard (missing tier line)`.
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
- The re-review covers the fix diff only. It returns ADDRESSED, NOT ADDRESSED, or DECLINED for each finding, and a decline counts only when the re-reviewer confirms its file and line evidence.
- Minor findings never enter the loop. They go to the ledger as deferred, and the final review triages them. Each deferred minor the final reviewer does not mark must-fix is an open item that you settle in Final Review (fix now, defer to `BACKLOG.md`, dismiss, or, for an item that changes no code, after the branch action), as {source}`skills/finishing-a-development-branch/settle-open-items.md` describes. Fix-now items ride the final review's one fix wave.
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

{source}`hooks/hooks.json` registers a `Stop` hook, {source}`hooks/sdd-stop-guard`, with its logic in {source}`hooks/lib/stop-guard.mjs`. When a turn is about to end, the hook looks for a ledger that belongs to this session and reads its plan. A turn end on an unfinished plan is allowed when a background subagent launched in the turn has not reported back, when the ledger has a hand-back line from this turn, when this session published its own waiting record during the turn, or when the last message reads as a question or a BLOCKED report. A waiting record counts when its `session=` is this session's and its `since=` is a whole-second UTC time at or after the second of the prompt that started the turn. The hook reads `since=` and never the file's modification time, because a state-branch sync rewrites an old record and gives it a fresh one. A record from an earlier turn, another session's record, or a malformed `since=` does not count. A record the hook cannot read is an allow logged as `hook-error`, and an allow on a good record is logged as `waiting-record`. Otherwise the hook refuses it. With one of this session's tracked jobs or a background shell still running, the refusal names it (another session's jobs do not count) and tells the controller to watch it with `tracked-job wait`. With nothing live, it tells the controller to take its next step in this turn, or to run `sdd-state handback` if it is handing back. The hook refuses at most twice in a row per plan, and the count resets after any allow. Anything it cannot read (the plan, a job record, its own log, or the transcript of a very long turn) makes it allow the turn end. It logs every decision to `stop-guard.jsonl` in the workspace. The design is in {source}`docs/hyperpowers/specs/2026-10-23-sdd-stop-guard-design.md`.

{source}`hooks/hooks.json` also registers a `PreToolUse` hook for `Agent` and `SendMessage`, {source}`hooks/sdd-dispatch-guard`, with its logic in {source}`hooks/lib/dispatch-guard.mjs`. It refuses the two calls that end the controller's turn while a subagent works: an `Agent` call with `run_in_background: true`, and a `SendMessage` to one of this session's own subagents, an agent id its own `Agent` results recorded. It refuses only the controller of a session with a plan ledger, and only outside fork mode, which it reads from the session's own `Agent` results: one that came back in the foreground shows the harness honours `run_in_background: false`. The decision extractor's background dispatch passes; the hook recognizes it by the template's opening sentence. The refusal tells the controller to dispatch again in the foreground, or, for a resume, to dispatch a fresh foreground subagent with the brief path, the report-file path and what it meant to send. A subagent's own calls, a session with no plan, a fork-mode session, and anything the hook cannot read pass. There is no refusal cap, because the foreground dispatch is always available. Each decision past the first payload checks is logged to `~/.cache/hyperpowers/dispatch-guard/<session>.jsonl`. The design is in {source}`docs/hyperpowers/specs/2026-11-10-sdd-dispatch-guard-design.md`.

## Resuming after compaction

The skill's `SKILL.md` is a controller under 19,000 characters, so the copy Claude Code re-attaches after a compaction, which keeps the first 20,000 characters, is whole. The step text lives in six files beside it: `setup.md`, `task-loop.md`, `review-and-complete.md`, `fix-loop.md`, `final-and-finish.md`, and `checkpoint.md`. A step file read before the compaction does not survive it, so the controller prints the board and the ledger lines of its task and its Setup, never the whole ledger, and the controller's step table maps the newest of those lines it names to the one step file to read; a line it does not name, such as a deferred minor or the gate directory, leaves the step unchanged. The `setup complete`, `report`, `review`, and `codex gate round` lines exist for that table. The table's first row covers the one state with no ledger to read: once `sdd-state finish` has printed `finished`, the workspace is gone, so a resumed controller does not run Setup or recreate the ledger and instead continues with {doc}`../skills/finishing-a-development-branch` from the hand-off message it sent. A session holding a task whose board `held` line ends `kind=checkpoint` reads `checkpoint.md`, which carries its own resume rule: the `checkpoint approved` line, the spec commit, the newest `Decisions listing:` block and the new tasks on the plan ref show which step is next, and mid-amendment the newest `checkpoint amend base` line names the base to publish the copy against. `fix-loop.md` carries the mid-loop resume rule, so a session resumed in a fix loop continues at the next round without opening Setup. Rules that hold in every step, such as the foreground dispatch and the five-round cap, are stated once, in `SKILL.md`.

Three things bring a controller back to its place.

- The step table above, and the step file it names, read in full before the next action, along with any other skill the controller is following whose re-attached copy is cut short.
- On Claude Code, the session-start hook adds a line when a session resumes after compaction in a repository that has a ledger. {doc}`triggering` describes it.
- The ledger's resume rules above, which tell the controller which task is done, mid-loop, or in flight.

The skill also covers a decision extractor, a background subagent that drafts notes for the decision records. The controller records its task id and output path in the ledger before any other call, because after a compaction that line is the only record of them.

## Finish

At the end the controller removes the plan's directory from the checkout with `sdd-state finish PLAN_FILE --session <sid>`. Finish refuses with `live-jobs`, removing nothing, while a tracked job it names is still live, and with `not-holder` or `no-final-claim` when this session does not hold the final train. On success it prints `receipt=<path>`, a copy of the ledger, the stop guard's log, and the job records kept under the user cache, and the controller names that path in its closing message. `sdd-state prune --receipts --days N` lists receipts older than N days, and removes them with `--apply`. The skill says the branch history keeps the workspace, so an evidence note can cite it with `git show <sha>:plans/<ws>/<file>`. That citation resolves only in a clone that has the state branch, and the controller pushes the branch only on a hand-off. Nothing inside the checkout is reclaimed automatically, and `sdd-state prune --repo <dir>` lists and removes idle plan directories only when asked.

Finish leaves the branch lease in place. {doc}`../skills/finishing-a-development-branch` marks the branch closing before a merge and releases the lease after whichever option you chose; when the final ends with a hand-back instead, the controller detaches its worktree and runs `sdd-state lease PLAN_FILE --release --session <sid>` as its last action.
