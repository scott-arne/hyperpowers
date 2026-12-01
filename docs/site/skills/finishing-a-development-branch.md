---
sources: skills/finishing-a-development-branch skills/requesting-code-review/scripts/codex-review-dir skills/subagent-driven-development/SKILL.md skills/subagent-driven-development/setup.md skills/subagent-driven-development/task-loop.md skills/subagent-driven-development/review-and-complete.md skills/subagent-driven-development/fix-loop.md skills/subagent-driven-development/final-and-finish.md skills/executing-plans/SKILL.md skills/using-git-worktrees/SKILL.md skills/communication/showing.md docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md
source-digest: c74c2fdb2c16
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

**Before Step 1: settle open items.** Development is not done while an item is still open, so every open item gets your decision before the branch action, and the menu is not shown until each has one. An open item is a deferred minor finding the final reviewer did not mark must-fix, the final reviewer's own Minor findings, a finding a review left open, or owed work the plan or spec names (a release, a live check, a follow-up). Outside {doc}`subagent-driven-development`, the agent finds the plan and the spec first, so their owed work is among the items, and settles before Step 1 runs the suite. Under SDD, settlement already ran inside Final Review, and this skill carries the hand-off's answers into its hand-back. The agent numbers the items and asks each through the selection widget, as {doc}`communication` describes, with its recommendation first:

- **Fix now:** fixed in this session before Step 1 (outside SDD), or added to the final review's one fix wave (SDD).
- **After the branch action:** done once your chosen option completes. It is offered only for an item that changes no code on the branch, such as a release or a live check, because a code change made after the merge, push or pull request would land without the final review.
- **Defer:** appended as a new entry to `BACKLOG.md` at the repository root and committed on the branch, with only that file in the commit. The agent asks before creating the file, and asks before committing when it already holds uncommitted changes.
- **Dismiss:** dropped, with your reason.

Under SDD each answer is written to the ledger as it arrives, so a compaction cannot lose it. The supporting file `settle-open-items.md` holds these rules.

**1. Verify tests and remove the plan.** The agent first finds the plan and the spec, and confirms the branch's fork point with you if it is not already known. It then runs the full test suite and waits for the result in the same turn: in the foreground when the suite finishes within 10 minutes, and otherwise as a tracked background command whose exit file it watches with repeated `scripts/wait-exit` calls, so an editor such as Zed shows the session working. When subagent-driven-development hands off a `Full suite: green at <sha>` line for the current `HEAD`, the suite already ran there as a tracked job, and the skill does not run it again. If tests fail, it reports the failures, leaves the plan in place, and shows no menu. If they pass, it removes the plan file with `git rm` and commits that removal alone on the branch, so the plan leaves the tree before any merge or push and git history keeps it. It never forces the removal: when the plan has uncommitted edits it shows you the refusal and asks. Work with no plan has nothing to remove, and this step is only the test run. When the hand-off names a plan workspace (SDD), the agent first records where the plan's repository and plan path are, because the removal deletes the plan file and Step 6 can remove the worktree, and the lease commands below need those paths.

**2. Detect the environment.** The agent compares the git directory with the common git directory and works out the repository's default branch. The mode the calling skill passes (`current-branch`, `new-branch`, or `worktree`) and the environment pick the menu and the cleanup. A detached HEAD in a linked worktree gets a reduced menu with no local merge. A caller-passed mode `current-branch` on the default branch gets push or keep.

**3. Determine the base branch.** It confirms the branch this work forked from before any merge, because merging into the wrong base is expensive to undo.

**4. Present options.** Late items come first: items that appeared after settlement (the fix wave's re-review leftovers, the Minor findings of a final-reviewer re-run, the final Codex gate's medium and low notes) are each asked the same way, without fix now, since a fix at that point would bypass the final review. When Step 1 removed the plan, the options question says so in one sentence: the plan's path, the commit that removed it, and that git history keeps it. Under SDD, the agent first prints the board. When another open plan has this branch as its integration branch, the merge option is withheld in a menu that offers one: the three-option menu shows it as unavailable, names the open plan, and accepts only the pull request and keep options. The two-option menus (a session that stayed on the default branch, and a detached HEAD) have no merge option and are shown unchanged, with the open plan named. The menu is asked through the widget: its first line is the question, which also says what you need to choose (the branch, the base, the test result), and each numbered line is an option with its wording kept, a description of what it buys and costs, and the recommended option first. On a harness without a widget the menu is shown exactly as written. The standard menu has three options: merge back to the base branch locally, push and create a pull request, or keep the branch as is. Discard is not on the menu. It happens only if you ask for it explicitly, and then the agent requires you to type `discard` to confirm.

**5. Execute the choice.** Once the chosen option completes, the agent runs the items you answered "after the branch action"; an option that fails or stops on conflicts runs none of them, and the hand-back lists them as still owed. Under SDD, merge first marks the branch closing under its lease, and any answer but `closing` stops it before the merge. Merge runs the tests again on the merged result and stops, leaving the branch and worktree in place, if they fail; the branch stays marked closing until the lease is released, so new claims on it are refused meanwhile. If you decide against the merge after it started, the agent restores the base branch, and resets it to its pre-merge tip only on your explicit yes. A pull request pushes the branch, creates the request with the forge's tooling, and reports the URL. Keep reports the branch and worktree path. Under SDD, each option ends by detaching the session's worktree where it holds the integration branch and releasing the branch lease as its last action.

**6. Clean up.** After a merge or a confirmed discard, the agent removes a worktree under `.worktrees/` or `worktrees/` with `git worktree remove` and then prunes. The merge deletes the branch with `git branch -d`, which refuses to delete a branch that is checked out, so under SDD the worktree is detached first. A discard under SDD takes the same sibling-plan check as a merge, and deletes nothing while another plan is open on the branch. Pull request and keep both preserve the worktree. If removal is refused because the worktree holds uncommitted files, the agent never forces it: it shows you the files and asks whether to commit them, move them, or delete them. A worktree outside those directories belongs to the host environment and stays.

## Why it exists

The skill's rationalizations table lists the failures it prevents. Tests that passed earlier say nothing about the tree about to be integrated. Integration is your decision and not the agent's. A discard needs the typed word `discard`. A rejected push means the remote moved, so a force-push needs your explicit request. And the plan's removal rides the branch, so the tree that is merged or pushed no longer carries a finished plan. How design decisions are recorded is on the {doc}`../advanced/decision-records` page.

## Pros

- Tests run on the tree you are about to integrate, and again on the merged result before a local merge finishes.
- The menu is fixed and short, and nothing is discarded unless you type `discard`.
- Cleanup never uses `--force` without asking, so files that exist nowhere else are not lost.
- A finished plan leaves the tree in a commit of its own, so the branch you merge carries the code and the spec, and git history keeps the plan.

## Cons and costs

- Settlement asks you about every open item before the menu, so a branch with many deferred findings means many questions, up to four per widget call.
- The agent may need to ask you about the fork point and which plan applies. A branch with several loose ends produces several questions before you reach the menu.
- A session working on the default branch in mode `current-branch` gets only push or keep, and a detached HEAD gets no local merge, so the choices you see depend on how the work started.
- The plan file is deleted from the tree at finish. It stays in git history, so reading it later means `git show` on the commit before its removal.

## Skipping or overriding

The plan's removal has no switch: git history keeps the plan, and `git show <removal commit>^:<plan path>` prints it. To choose differently from the menu, say so when it is shown. To discard, ask for it in so many words and then type `discard`. The skill has no switch to turn it off. If you want to integrate by hand, tell the agent so before the finish step.

## Works with

- {doc}`subagent-driven-development` invokes this skill at the end of a run with the mode, the plan, and the spec. Its Final Review runs this skill's `settle-open-items.md` and passes the answers and any late items in the hand-off.
- {doc}`executing-plans` invokes it at its last step and passes the mode `using-git-worktrees` reported.
- {doc}`using-git-worktrees` creates the workspace this skill cleans up, and reports the mode this skill routes on.
- {doc}`communication` is the skill the agent uses for the test-failure report and the pull request description. The open items and the option menus are asked through the selection widget its `asking.md` describes, with each menu option's wording kept.

## Under the hood

- {source}`skills/finishing-a-development-branch/SKILL.md` is the skill.
- {source}`skills/finishing-a-development-branch/settle-open-items.md` holds the settlement rules: where it runs, what counts as an open item, the four options, the ledger lines, `BACKLOG.md` entries, and the after-the-branch-action items.
- {source}`skills/requesting-code-review/scripts/codex-review-dir` supplies the per-finish scratch directory that holds the suite's log and exit file.
