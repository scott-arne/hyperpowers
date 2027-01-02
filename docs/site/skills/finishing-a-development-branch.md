---
sources: skills/finishing-a-development-branch skills/requesting-code-review/scripts/codex-review-dir skills/subagent-driven-development/SKILL.md skills/subagent-driven-development/setup.md skills/subagent-driven-development/task-loop.md skills/subagent-driven-development/review-and-complete.md skills/subagent-driven-development/fix-loop.md skills/subagent-driven-development/final-and-finish.md skills/executing-plans/SKILL.md skills/using-git-worktrees/SKILL.md skills/communication/showing.md docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md
source-digest: cdc53bac5bc2
---
# finishing-a-development-branch

`finishing-a-development-branch` closes out finished work: it gets your decision on every open item, runs the tests, removes the finished plan from the tree, shows you a short menu (merge, pull request, or keep), carries out your choice, and removes the worktree after a local merge or a confirmed discard (a pull request or keep leaves it in place).

:::{card} At a glance
**Category:** Process · **Triggers on:** implementation is complete, all tests pass, and you need to decide how to integrate the work · **Hands off to:** none; it ends the workflow · **Harness notes:** the menus are asked through the harness's selection widget, and shown as numbered lists where there is none
:::

## When it triggers

The skill's description says to use it when implementation is complete, the tests pass, and you need to decide how to integrate the work. {doc}`subagent-driven-development` and {doc}`executing-plans` both invoke it as their last step, so it usually starts without a request from you.

Example requests:

- "I'm done with this branch. How do we land it?"
- "Wrap this up and open a pull request."
- "Merge this back to main locally."

## What it does

The agent announces the skill. The core sequence is: settle open items, verify tests and remove the plan, detect the environment, present options, execute your choice, clean up.

**Before Step 1: settle open items.** Development is not done while an item is still open, so every open item gets a decision before the branch action, and the menu is not shown until each has one. An open item is a deferred minor finding the final reviewer did not mark must-fix, the final reviewer's own Minor findings, a finding a review left open, a defect you put off at the plan scan that still stands (no fix resolved it and you have not accepted it), or owed work the plan or spec names (a release, a live check, a follow-up). Outside {doc}`subagent-driven-development`, the agent finds the plan and the spec first, so their owed work is among the items, and settles before Step 1 runs the suite. Under SDD, settlement already ran inside Final Review, and this skill carries the hand-off's answers into its hand-back. The agent numbers the items and decides each by ten default rules, unless your instructions say otherwise, the first matching rule deciding: an unrelated critical finding is asked; an item a later task of the plan resolves is dismissed, naming the task; a related critical is fixed; a trivial fix that alters no behaviour (a typo, a name, a comment) is made at once with no extra review round; an item recommended for fixing is fixed; an item matching the Minor rules goes to the Minors bucket; unused code a review catches is removed; an item already resolved is dismissed; a correct cosmetic item that affects the user is fixed and any other is dismissed; and a hardening or good-practice finding is fixed when the agent agrees with it and asked otherwise. The Minors are settled together with one question, fix them now or record them in `BACKLOG.md`, unless a standing instruction of yours answers it; fixed Minors are one commit per subsystem, and a follow-up plan for them is not offered. Only what no rule decides is asked, each item through the selection widget, as {doc}`communication` describes, with the agent's recommendation first, the impact of the choice and the cost of not fixing:

- **Fix now:** fixed in this session before Step 1 (outside SDD), or added to the final review's one fix wave (SDD).
- **After the branch action:** done once your chosen option completes. It is offered only for an item that changes no code on the branch, such as a release or a live check, because a code change made after the merge, push or pull request would land without the final review.
- **Defer:** appended as a new entry to `BACKLOG.md` at the repository root and committed on the branch, with only that file in the commit. The agent creates the file without asking when it does not exist, and asks before committing when it already holds uncommitted changes. An entry's `Source:` links the spec; on a branch with no spec it is the plan, and with no plan either, the branch name and head commit.
- **Dismiss:** dropped, with your reason.

Settlement also removes each `BACKLOG.md` entry the branch's work completed, in a commit on the branch, and deletes the file when its last entry goes. Under SDD each decision and answer is written to the ledger as it is made, with the rule number when a rule decided it, so a compaction cannot lose it. The supporting file `settle-open-items.md` holds these rules.

**1. Verify tests and remove the plan.** The agent first finds the plan and the spec, and confirms the branch's fork point with you if it is not already known. It then runs the full test suite and waits for the result in the same turn: in the foreground when the suite finishes within 10 minutes, and otherwise as a tracked background command whose exit file it watches with one blocking `scripts/wait-exit` call, repeated only while it reports `running`, so an editor such as Zed shows the session working. When subagent-driven-development hands off a `Full suite: green at <sha>` line for the current `HEAD`, the suite already ran there as a tracked job, and the skill does not run it again. If tests fail, it reports the failures, leaves the plan in place, and shows no menu. If they pass, it removes the plan file with `git rm` and commits that removal alone on the branch, so the plan leaves the tree before any merge or push and git history keeps it. It never forces the removal: when the plan has uncommitted edits it shows you the refusal and asks. Work with no plan has nothing to remove, and this step is only the test run.

**2. Detect the environment.** The agent compares the git directory with the common git directory and works out the repository's default branch. The mode the calling skill passes (`current-branch`, `new-branch`, or `worktree`) and the environment pick the menu and the cleanup. A detached HEAD in a linked worktree gets a reduced menu with no local merge. A caller-passed mode `current-branch` on the default branch gets push or keep.

**3. Determine the base branch.** It confirms the branch this work forked from before any merge, because merging into the wrong base is expensive to undo.

**4. Present options.** Late items come first: items that appeared after settlement (the fix wave's re-review leftovers, the Minor findings of a final-reviewer re-run, the final Codex gate's medium and low notes) are each decided by the same rules, and the late Minors join the Minors question. Everything that comes out fix now gets one fix before the menu, reviewed by one fresh reviewer filled from the code-reviewer template of {doc}`requesting-code-review`, since SDD's workspace is gone by then. The suite runs again after any late fix, a trivial one included, and a failing suite stops before the menu; whatever that fix leaves open, or any new finding its review raises, is listed for you in the menu question rather than fixed again. When Step 1 removed the plan, the options question says so in one sentence: the plan's path, the commit that removed it, and that git history keeps it. The menu is asked through the widget: its first line is the question, which also says what you need to choose (the branch, the base, the test result), and each numbered line is an option with its wording kept, a description of what it buys and costs, and the recommended option first. On a harness without a widget the menu is shown exactly as written. The standard menu has three options: merge back to the base branch locally, push and create a pull request, or keep the branch as is. When your instructions already name how to integrate a finished branch (merge locally, say), the agent carries out that option without the menu and says in one sentence which instruction chose it. A standing choice never discards work, and one the current menu does not offer (a local merge on a detached HEAD, say) falls back to the menu. Before carrying out a standing choice, the agent settles the late items as it would for the menu, and the sentence that names the instruction also says when Step 1 removed the plan; a late item still undecided falls back to the menu, and a failing suite stops as it does before the menu. Discard is not on the menu. It happens only if you ask for it explicitly, and then the agent requires you to type `discard` to confirm.

**5. Execute the choice.** Once the chosen option completes, the agent runs the items you answered "after the branch action"; an option that fails or stops on conflicts runs none of them, and the hand-back lists them as still owed. An item that fails, under any branch action, becomes an uncommitted "still owed" entry in the base checkout's `BACKLOG.md`, appended once and beside any uncommitted change already there, and the hand-back lists it. Merge runs the tests again on the merged result and stops, leaving the branch and worktree in place, if they fail. If you decide against the merge after it started, the agent restores the base branch, and resets it to its pre-merge tip only on your explicit yes. A pull request pushes the branch, creates the request with the forge's tooling, and reports the URL. Keep reports the branch and worktree path.

**6. Clean up.** After a merge or a confirmed discard, the agent removes a worktree under `.worktrees/` or `worktrees/` with `git worktree remove` and then prunes. The merge deletes the branch with `git branch -d`, and a discard with `git branch -D`. Before that delete, a discard reads the deferred entries the branch committed to `BACKLOG.md`, moves every checkout off the branch (in a normal repository the main checkout switches to the base branch, so its `BACKLOG.md` is the base's; the switch would carry uncommitted and untracked changes onto the base, so the agent first shows you `git status --porcelain` when it lists any and asks whether to go on), and then appends the entries to the main checkout's `BACKLOG.md`, uncommitted, naming them in the hand-back. Pull request and keep both preserve the worktree. If removal is refused because the worktree holds uncommitted files, the agent never forces it: it shows you the files and asks whether to commit them, move them, or delete them. A worktree outside those directories belongs to the host environment and stays.

## Why it exists

The skill's rationalizations table lists the failures it prevents. Tests that passed earlier say nothing about the tree about to be integrated. Integration is your decision and not the agent's. A discard needs the typed word `discard`. A rejected push means the remote moved, so a force-push needs your explicit request. And the plan's removal rides the branch, so the tree that is merged or pushed no longer carries a finished plan. How design decisions are recorded is on the {doc}`../advanced/decision-records` page.

## Pros

- Tests run on the tree you are about to integrate, and again on the merged result before a local merge finishes.
- The menu is fixed and short, and nothing is discarded unless you type `discard`.
- Cleanup never uses `--force` without asking, so files that exist nowhere else are not lost.
- A finished plan leaves the tree in a commit of its own, so the branch you merge carries the code and the spec, and git history keeps the plan.

## Cons and costs

- Settlement asks you about each open item the default rules leave undecided, plus one question for all the Minors, so a branch with many such items means many questions, up to four per widget call.
- The agent may need to ask you about the fork point and which plan applies. A branch with several loose ends produces several questions before you reach the menu.
- A session working on the default branch in mode `current-branch` gets only push or keep, and a detached HEAD gets no local merge, so the choices you see depend on how the work started.
- The plan file is deleted from the tree at finish. It stays in git history, so reading it later means `git show` on the commit before its removal.

## Skipping or overriding

The plan's removal has no switch: git history keeps the plan, and `git show <removal commit>^:<plan path>` prints it. To skip the menu, say in your instructions how to integrate a finished branch (merge locally, say); the agent follows that choice and names the instruction. To choose differently from the menu, say so when it is shown. To discard, ask for it in so many words and then type `discard`. The skill has no switch to turn it off. If you want to integrate by hand, tell the agent so before the finish step.

## Works with

- {doc}`subagent-driven-development` invokes this skill at the end of a run with the mode, the plan, and the spec. Its Final Review runs this skill's `settle-open-items.md` and passes the answers and any late items in the hand-off.
- {doc}`executing-plans` invokes it at its last step and passes the mode `using-git-worktrees` reported.
- {doc}`using-git-worktrees` creates the workspace this skill cleans up, and reports the mode this skill routes on.
- {doc}`communication` is the skill the agent uses for the test-failure report and the pull request description. The open items and the option menus are asked through the selection widget its `asking.md` describes, with each menu option's wording kept.

## Under the hood

- {source}`skills/finishing-a-development-branch/SKILL.md` is the skill.
- {source}`skills/finishing-a-development-branch/execute-choice.md` holds Step 5's steps for each option: the default-branch push, the local merge with its test run and cancel route, the pull request, keep, and the discard path. Claude Code re-attaches `SKILL.md` whole after a context compaction but drops an earlier Read of this file, so the skill tells the agent to read it again before its next Step 5 action.
- {source}`skills/finishing-a-development-branch/settle-open-items.md` holds the settlement rules: where it runs, what counts as an open item, the ten default rules and the Minor rules, the four options, the Minors question, the ledger lines, deferred and completed `BACKLOG.md` entries, and the after-the-branch-action and discard paths.
- {source}`skills/requesting-code-review/scripts/codex-review-dir` supplies the per-finish scratch directory that holds the suite's log and exit file.
