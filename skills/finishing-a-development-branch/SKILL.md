---
name: finishing-a-development-branch
description: Use when implementation is complete, all tests pass, and you need to decide how to integrate the work
---

# Finishing a Development Branch

## Overview

**Core principle:** Settle open items → Verify tests and remove the plan → Detect environment → Present options → Execute choice → Clean up.

**Announce at start:** "I'm using the finishing-a-development-branch skill to complete this work."

**REQUIRED SUB-SKILL:** Use hyperpowers:communication for the test-failure report and the PR description. The option menus below are asked through the selection widget, as hyperpowers:communication's asking.md describes, with each option's wording kept.

## Before Step 1: Settle Open Items

Every open item gets a decision before the branch action: follow
[settle-open-items.md](settle-open-items.md).

When this skill was not invoked from SDD, find the plan and the spec first
(Step 1, item 1), so the owed work they name is among the items. Then settle:
fix-now items are fixed before Step 1.

Invoked from SDD, settlement already ran in Final Review. Carry the hand-off
message's `open item:` lines into your hand-back, and its `late item:` lines
to Step 4.

## Step 1: Verify Tests and Remove the Plan

A finished plan leaves the tree here: once the suite is green, the plan file
is removed with `git rm` and that removal is committed on the branch, before
any merge or push. Git history keeps the plan, and the spec stays as it is.
Work with no plan has nothing to remove: for it, this step is the test run
alone.

1. **Find the plan and the spec.** Start from the repository root:

   ```bash
   cd "$(git rev-parse --show-toplevel)"
   ```

   Then fix the fork point, in every case, because the steps below search
   from it (the base branch is whatever this work forked from,
   usually named in the plan, the conversation, or the branch's upstream;
   when it is not already known, ask now, before anything below runs: "This
   branch split from <your best guess> - is that correct?"):

   ```bash
   MERGE_BASE=$(git merge-base <base-branch> HEAD)
   ```

   The subagent-driven-development hand-off names both. Otherwise read the
   branch's history, not its tree, so a plan an earlier finish already
   removed is still found:

   ```bash
   git log --diff-filter=A --name-only --format= "$MERGE_BASE"..HEAD -- '*/plans/*.md'
   ```

   Exactly one plan is the plan; read its `**Spec:**` header from the commit
   that added it (`git show <sha>:<path>`). More than one: ask your human
   partner which applies. A plan whose Spec header is missing or `none` has
   no spec, and nothing below needs one. No plan: there is nothing to
   remove; a spec the branch's history added or changed
   (`git log --diff-filter=AM --name-only --format= "$MERGE_BASE"..HEAD -- '*/specs/*.md'`)
   is still read for the owed work it names.
2. **Take a scratch directory** from
   `../requesting-code-review/scripts/codex-review-dir`, one per finish; the
   suite's log and exit file live in it.
3. **Run the suite.** Run the project's full test suite (`npm test` /
   `cargo test` / `pytest` / `go test ./...`) and wait for its result in
   this turn, unless SDD already ran it (the last paragraph of this item):
   - A suite expected to finish within 10 minutes runs in the foreground,
     with an explicit timeout of at least its expected runtime and at most
     600000 ms.
   - A suite that may run longer starts through your harness's tracked
     background option (`run_in_background` on Claude Code, with a timeout
     above its expected runtime), never with a trailing `&` or `nohup`, as
     `<suite> > <dir>/suite.log 2>&1; echo $? > <dir>/suite.exit`. `<dir>`
     is the scratch directory from item 2. Then block on one
     `bash <this skill's directory>/scripts/wait-exit <dir>/suite.exit --max-ms 540000`
     call with a 600000 ms tool timeout, repeated only while it prints
     `running`, never a sleep or short poll; `exited code=0` is a green
     suite; any other code is a failing suite, read from `<dir>/suite.log`.
     A launch whose timeout passes with no exit file is a failing suite too.

   Ending the turn while the suite runs leaves an editor such as Zed
   showing the session idle, and there the result goes unreported until
   your human partner types.

   Invoked from SDD with a hand-off line `Full suite: green at <sha>` whose
   `<sha>` is the current `HEAD` (`git rev-parse HEAD`), the suite already
   ran, once, as a tracked job in SDD's Final Review: do not run it again,
   and go on as after a green suite. A hand-off without that line, or a
   `HEAD` that has moved since, runs the suite here.
4. **If tests fail**, report the failures and stop — the menu comes after a
   green suite. The plan stays.

   ```
   Tests failing (<N> failures). Must fix before completing:

   [Show failures]
   ```

5. **If tests pass** and the branch has a plan, remove the plan: when the
   plan file is still in the tree (a finish restarted after its removal
   commit finds it gone and skips this), remove it and commit the removal
   alone, in the repository that holds it:

   ```bash
   top=$(git -C "$(dirname <plan>)" rev-parse --show-toplevel)
   rel=$(git -C "$(dirname <plan>)" rev-parse --show-prefix)$(basename <plan>)
   git -C "$top" rm -q -- "$rel"
   git -C "$top" commit -q -m "docs: remove finished plan <plan file name>" -- "$rel"
   ```

   The message is that one line and nothing else: no second `-m`, no
   trailer, no attribution or `Co-Authored-By` line, whatever the harness
   suggests. If `git rm` refuses (the plan has uncommitted edits, or is not
   tracked), show the refusal and ask your human partner whether to commit
   the plan first or leave it in the tree; `-f` is never used. If the commit
   fails (a hook, an index conflict, anything), show the failure, stop, and
   run the same commit again once the cause is cleared: nothing is merged or
   pushed while the removal is merely staged. Continue to Step 2.

## Step 2: Detect Environment

```bash
GIT_DIR=$(cd "$(git rev-parse --git-dir)" 2>/dev/null && pwd -P)
GIT_COMMON=$(cd "$(git rev-parse --git-common-dir)" 2>/dev/null && pwd -P)
# Capture now, while still inside the workspace — Step 5 changes directory
# before cleanup (Step 6) needs this value
WORKTREE_PATH=$(git rev-parse --show-toplevel)
```

The skill that called you may pass the session's mode (`current-branch`,
`new-branch`, or `worktree`): subagent-driven-development reads it from the
ledger's `session` line before the workspace is finished, executing-plans
carries it from the branch question. A passed `new-branch` or `worktree`
changes nothing here: the environment rows below govern them as they do
today. A passed `current-branch` selects one of the two `current-branch`
rows and the environment rows do not apply to it; on the default branch it
also skips Step 3 and Step 6, on any other branch Step 3 and Step 6 run as
for the standard menu.
The repository's default branch is the branch `refs/remotes/origin/HEAD`
points at when that ref exists; otherwise whichever one of `main` and
`master` exists as a local branch; when both exist, the one
`init.defaultBranch` names, and when it names neither, ask your human
partner which is the default before choosing a row; when neither exists,
the `init.defaultBranch` value, otherwise `master`:

```bash
CURRENT_BRANCH=$(git branch --show-current)
DEFAULT_BRANCH=$(git symbolic-ref --short refs/remotes/origin/HEAD 2>/dev/null | sed 's|^origin/||')
if [ -z "$DEFAULT_BRANCH" ]; then
  HAVE_MAIN=$(git show-ref --verify -q refs/heads/main && echo yes) || true
  HAVE_MASTER=$(git show-ref --verify -q refs/heads/master && echo yes) || true
  CONFIGURED=$(git config --get init.defaultBranch) || true
  if [ "$HAVE_MAIN" = yes ] && [ "$HAVE_MASTER" = yes ]; then
    case "$CONFIGURED" in main|master) DEFAULT_BRANCH=$CONFIGURED ;; *) DEFAULT_BRANCH="" ;; esac
  elif [ "$HAVE_MAIN" = yes ]; then DEFAULT_BRANCH=main
  elif [ "$HAVE_MASTER" = yes ]; then DEFAULT_BRANCH=master
  else DEFAULT_BRANCH=${CONFIGURED:-master}
  fi
fi
```

This determines which menu to show and how cleanup works:

| State | Menu | Cleanup |
|-------|------|---------|
| `GIT_DIR == GIT_COMMON` (normal repo) | Standard 3 options | No worktree to clean up |
| `GIT_DIR != GIT_COMMON`, named branch | Standard 3 options | Provenance-based (see Step 6) |
| `GIT_DIR != GIT_COMMON`, detached HEAD | Reduced 2 options (no merge) | Externally managed — leave in place |
| mode `current-branch` passed, `$CURRENT_BRANCH` is `$DEFAULT_BRANCH` | Reduced 2 options (push, keep) | None: no branch and no worktree were created |
| mode `current-branch` passed, any other branch | Standard 3 options | Option 1 deletes the merged branch as usual; no worktree to remove |
| `$DEFAULT_BRANCH` is empty (both `main` and `master` exist, `init.defaultBranch` names neither) | Ask your human partner which is the default, then read this table again | Decided by the row their answer selects |

## Step 3: Determine Base Branch

Skip this step when mode `current-branch` was passed and `$CURRENT_BRANCH`
is `$DEFAULT_BRANCH`: there is no merge and no base to confirm. A
`current-branch` session on any other branch needs its base like any
feature branch.

The base branch is the one Step 1 confirmed: whatever this work forked
from, usually named in the plan, the conversation, or the branch's
upstream. When Step 1 did not ask, confirm it here the same
way (ask "This branch split from <your best guess> - is that correct?").
Confirm before merging: merging into the wrong base is expensive to undo.

## Step 4: Present Options

**Late items first.** Before the message that presents the options, settle each
late item (the hand-off's `late item:` lines, and any open item that appeared
since settlement) per settle-open-items.md ("Late Items"), and commit any
deferred entries. The menu is not shown until each is decided.

**When Step 1 removed the plan,** the options question says so in one
sentence: the plan's path, the commit that removed it, and that git history
keeps it.

**Normal repo and named-branch worktree — present exactly these 3 options:**

```
Implementation complete. What would you like to do?

1. Merge back to <base-branch> locally
2. Push and create a Pull Request
3. Keep the branch as-is (I'll handle it later)

Which option?
```

**Mode `current-branch` on the default branch — present exactly these 2 options:**

```
Implementation complete on <branch>. What would you like to do?

1. Push <branch>
2. Keep as-is (I'll handle it later)

Which option?
```

**Detached HEAD — present exactly these 2 options:**

```
Implementation complete. You're on a detached HEAD (externally managed workspace).

1. Push as new branch and create a Pull Request
2. Keep as-is (I'll handle it later)

Which option?
```

Ask the menu through the selection widget: the menu's first line is the
question, and each numbered line is one option, with its wording kept and
its number dropped. The widget stands on its own, as communication's asking
rules say: the question also says what they need to choose (the branch, the
base, the test result), each option's description says what it buys and
what it costs, and in the widget the recommended option comes first,
labelled "(Recommended)", its description opening with the reason. The
integration decision stays theirs: wait for their answer. On a harness
without a widget, present the menu exactly as written. Every option comes
from the list above. Discarding the work happens only in response to your
human partner explicitly asking for it (see "If your human partner asks to
discard the work" below).

## Step 5: Execute Choice

Once the chosen option completes, run the after-the-branch-action items
(settle-open-items.md, "After the Branch Action"); an option that fails or
stops on conflicts runs none of them, and the hand-back lists them as owed.
A failed item is still owed in the base checkout's `BACKLOG.md`, uncommitted.

### Mode current-branch on the default branch

The two-option menu above maps to: option 1 pushes exactly this branch,
`git push <remote> <branch>:<branch>` (add `-u` when the branch has no
upstream yet), where `<remote>` is the first of `git config
branch.<branch>.pushRemote`, `git config remote.pushDefault`, `git config
branch.<branch>.remote`, and `origin` that is set; no merge and no pull
request; report the branch pushed and the remote. Option 2 is "Option 3:
Keep As-Is" below, whose report names no worktree in this mode. Options 1
and 2 of the standard menu do not apply, and Step 6 does not run: nothing
was created.

### Option 1: Merge Locally

```bash
# Get main repo root for CWD safety
MAIN_ROOT=$(git -C "$(git rev-parse --git-common-dir)/.." rev-parse --show-toplevel)
cd "$MAIN_ROOT"

# Merge first — verify success before removing anything
git checkout <base-branch>
git pull
git rev-parse HEAD   # the base tip before the merge; on the first run, keep the sha it prints
git merge <feature-branch>

# Verify tests on merged result
<test command>
```

If tests fail on the merged result: stop, leave the worktree and branch in
place, and investigate — nothing has been pushed, so the merge is local
and recoverable. Once the cause is fixed, run the block above again, but
keep the sha its first run printed: after a completed merge, a rerun prints
the merged tip.

If your human partner decides against the merge instead, put the base
branch back first, from the main checkout. Below, `<sha>` is the one the
block's first run printed. If `git branch --show-current` does not print
`<base-branch>`, run `git switch <base-branch>`; if that fails, stop and
report. A merge stopped on conflicts is still in progress: run
`git merge --abort`. Next, if `git rev-parse refs/heads/<base-branch>` does
not print `<sha>`, ask your human partner "Reset <base-branch> to <sha>, its tip
before the merge? This discards the merge and any uncommitted changes in
the main checkout." Run `git reset --hard <sha>` only on their explicit
yes; without one, leave the base as it is and report. Then confirm the
checkout is settled (`git branch --show-current` prints `<base-branch>`,
`git rev-parse refs/heads/<base-branch>` prints `<sha>`, and `git status`
shows no merge in progress and a clean tree); if it is not, stop and
report.

Once the merged result is green: clean up the worktree (Step 6), then
delete the branch. When Step 6 leaves the worktree in place and it still
has the feature branch checked out, detach it first, because git refuses
to delete a branch checked out in any worktree:

```bash
git -C "$WORKTREE_PATH" switch --detach   # only when that worktree remains
git branch -d <feature-branch>
```

### Option 2: Push and Create PR

```bash
git push -u origin <feature-branch>
# From a detached HEAD, name the new branch on the remote:
# git push origin HEAD:refs/heads/<new-branch>
```

Then create the pull/merge request against <base-branch> with the forge's
tooling — its CLI if one is available, or the creation URL most forges
print when you push — following the repo's PR template and conventions if
present, and report the URL to your human partner.

Keep the worktree — your human partner iterates on PR feedback there.

### Option 3: Keep As-Is

Report: "Keeping branch <name>. Worktree preserved at <path>."

### If your human partner asks to discard the work

This path exists only as a response to an explicit request to discard. If the branch to discard is the default
branch (mode `current-branch` on `$DEFAULT_BRANCH`), refuse: never detach or
delete the default branch. Tell your human partner and hand back. Otherwise
confirm first:

```
This will permanently delete:
- Branch <name>
- All commits: <commit-list>
- Worktree at <path>

Type 'discard' to confirm.
```

Wait for that exact confirmation. When it arrives:

```bash
MAIN_ROOT=$(git -C "$(git rev-parse --git-common-dir)/.." rev-parse --show-toplevel)
cd "$MAIN_ROOT"
```

Read the branch's deferred `BACKLOG.md` entries first and clean up a
worktree (Step 6); then, in this order (settle-open-items.md, "Discard"):

```bash
git switch <base-branch>   # normal repo: this checkout has the branch
git -C "$WORKTREE_PATH" switch --detach <base-branch>   # a linked worktree Step 6 kept
# now append the entries to BACKLOG.md here, uncommitted
git branch -D <feature-branch>
```

## Step 6: Cleanup Workspace

**Runs for the standard menu's Option 1 and confirmed discards; never after the push-or-keep menu of mode `current-branch` on the default branch.** Options 2 and 3 always
preserve the worktree. Both callers have already changed directory to the
main repo root — worktree removal must run from outside the worktree —
and use the `GIT_DIR`/`GIT_COMMON`/`WORKTREE_PATH` values captured in
Step 2, from before that directory change.

**If `GIT_DIR == GIT_COMMON`:** Normal repo, no worktree to clean up. Done.

**If `WORKTREE_PATH` is under `.worktrees/` or `worktrees/`:** Superpowers
created this worktree — we own cleanup:

```bash
git worktree remove "$WORKTREE_PATH"
git worktree prune  # Self-healing: clean up any stale registrations
```

**If removal is refused** (`contains modified or untracked files`): the
worktree holds files that exist nowhere else — uncommitted plans, notes,
or scratch work. Never `--force` on your own initiative. Show your human
partner what is at stake and ask:

```bash
git -C "$WORKTREE_PATH" status --porcelain -uall
```

```
Worktree removal refused — these files were never committed:

<file list>

1. Commit them to <branch> before cleanup
2. Move them into <main repo root>
3. Delete them (unrecoverable)

Which?
```

Carry out the choice, then remove the worktree.

**Otherwise:** The host environment owns this workspace — leave it in
place. If your platform provides a workspace-exit tool, use it.

## Quick Reference

| Option | Merge | Push | Keep Worktree | Cleanup Branch |
|--------|-------|------|---------------|----------------|
| 1. Merge locally | yes | - | - | yes |
| 2. Create PR | - | yes | yes | - |
| 3. Keep as-is | - | - | yes | - |
| Push current branch (mode current-branch) | - | yes | n/a | - |
| Discard (explicit request only) | - | - | - | yes (force) |

## Common Rationalizations

| Excuse | Reality |
|--------|---------|
| "Tests passed earlier this session" | Run the suite on the tree you are about to integrate. A green run only proves the tree it ran on. |
| "They obviously want it merged" | Integration is your human partner's decision. Present the menu and wait. |
| "They seem done with this feature — I'll offer to discard it" | The menu is complete as written. Discard happens only when your human partner asks for it in so many words. |
| "'Yeah, get rid of it' counts as confirmation" | Only the typed word `discard` authorizes deletion. |
| "The PR is up, so the worktree is clutter now" | PR feedback gets fixed in that worktree. It stays until the work lands. |
| "This other worktree looks stale — I'll clean it too" | Clean up only worktrees under `.worktrees/` or `worktrees/`. Everything else belongs to the host. |
| "Removal refused — `--force` is just finishing the cleanup" | The refusal means files exist only in that worktree. `--force` destroys them permanently. Show your human partner and ask. |
| "The merged-result failure is probably flaky" | A failing merged result stops everything. Branch and worktree stay put while you investigate. |
| "The base branch is obviously main" | Confirm the fork point or ask. Merging into the wrong base is expensive to undo. |
| "The push was rejected — force-push will fix it" | A rejected push means the remote moved. Investigate; force-push only on your human partner's explicit request. |
| "I'll remove the plan after the merge" | The plan's removal rides the branch. Remove it and commit in Step 1, after the green suite, then present the menu. |
