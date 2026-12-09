## Execute Choice

Part of hyperpowers:finishing-a-development-branch: Step 5's steps for each option. Read the one for the chosen option before carrying it out. "The menu above" is Step 4's menu, and Step 6 (Cleanup Workspace) is in SKILL.md.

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
