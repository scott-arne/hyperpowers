---
name: using-git-worktrees
description: Use when starting feature work that needs isolation from current workspace or before executing implementation plans - ensures an isolated workspace exists via native tools or git worktree fallback
---

# Using Git Worktrees

## Overview

Settle where the work happens. Before a spec or plan is written, you choose the branch or worktree yourself (the next section). Before a plan is executed, detect an existing isolated workspace or a branch chosen earlier, otherwise ask your human partner to choose between the current branch, a new branch in place, and an isolated worktree, and report the mode. When the answer is a worktree, prefer your platform's native worktree tools and fall back to manual git worktrees only when no native tool is available.

**Core principle:** Detect existing isolation first. Then use native tools. Then fall back to git. Never fight the harness.

**Announce at start:** "I'm using the using-git-worktrees skill to settle where the work happens."

## Choosing the Workspace for a Spec or Plan

Use this section, not the question in Step 0, when you are about to write a spec (brainstorming) or a plan (writing-plans). The spec, the plan and the implementation then share one branch, and the default branch gets none of them until the work is finished.

Run Step 0's detection commands, submodule guard included. Take the first line that applies. Do not ask your human partner; tell them.

One case comes before the lines: you are writing a plan, its spec is committed on another branch, and neither this branch nor the default branch holds it. Continue on that branch, unless your human partner named another place. This lists the branches that hold it:

```bash
git branch -a --contains "$(git log --branches --remotes -1 --format=%H -- <spec path>)"
```

Use the branch's short name (`reading-history`, not `remotes/origin/reading-history`). If several are listed, take the one named for the topic; only if none is, ask your human partner which one. Work in its worktree if it has one. Otherwise run `git switch <branch>`, or `git worktree add <path> <branch>` when tracked files have changes this session did not make.

1. **You are in a linked worktree.** Stay in it. If it has the default branch checked out, run `git switch -c <topic>` there, unless your human partner named the default branch. Leave a detached HEAD as it is.
2. **Your human partner named a place,** in an instruction file or in this conversation, the default branch included. Use it. If it is a new worktree or a new branch, start it at the tip of the default branch when this branch belongs to other work, and at the current commit otherwise.
3. **The repository has no commit yet.** Stay on the current branch. A new branch here would leave the repository without its default branch.
4. **You are on a branch other than the default.** Stay, unless its name or its commits clearly belong to other work: then create a worktree that starts at the tip of the default branch. When it is not clear, stay.
5. **You are on the default branch or a detached HEAD, and tracked files have changes this session did not make.** Create a worktree that starts at the current commit. Untracked files alone do not count.
6. **Otherwise,** run `git switch -c <topic>`.

`<topic>` is the topic in the spec's or plan's file name, without the date and `-design`. If a branch or a worktree has that name, alone or with a tool's prefix such as `worktree-`, add `-2`, then `-3`, until the name is free. Never reset an existing branch, and reuse none except the one that holds the plan's spec.

The default branch is the one `refs/remotes/origin/HEAD` points at, otherwise whichever of `main` and `master` exists. When both exist, it is the one `init.defaultBranch` names. When that names neither, treat both as the default and start a worktree from `main`. When neither exists and nothing in the repository names another, treat the branch you are on as the default.

**Creating the worktree.** Resolve the start to a commit first (`<start>`; use the default branch's remote-tracking ref when there is no local branch). Then create the worktree as Step 1 says, with these differences:

- A native tool picks its own start and may name the branch itself. If it says that it created the worktree, run `git reset --keep <start>` there. If it reopened a worktree that already existed, change nothing in it: leave it without removing it, and ask the tool for the next free name.
- With git: `git worktree add <path> -b <topic> <start>`. Without `<start>` the branch carries the commits of the branch you are on.
- If the worktree directory is not ignored, add it to `info/exclude` under `git rev-parse --git-common-dir`. Do not commit a `.gitignore` change: it would land on the branch you are keeping clean.
- `git rev-parse HEAD` in the worktree must print `<start>` before you write anything. If it does not, stop and tell your human partner.

If the worktree is denied or fails, do what Step 1 says for that case: ask Step 0's question with options 1 and 2 only.

Say in one sentence where you are working and why: "I created the branch `reading-history`, because this checkout was on `main`." Then return to the skill that sent you here. Do not run Steps 2 and 3: they run when the plan is executed.

## Step 0: Detect Existing Isolation

**Before creating anything, check if you are already in an isolated workspace.**

```bash
GIT_DIR=$(cd "$(git rev-parse --git-dir)" 2>/dev/null && pwd -P)
GIT_COMMON=$(cd "$(git rev-parse --git-common-dir)" 2>/dev/null && pwd -P)
BRANCH=$(git branch --show-current)
```

**Submodule guard:** `GIT_DIR != GIT_COMMON` is also true inside git submodules. Before concluding "already in a worktree," verify you are not in a submodule:

```bash
# If this returns a path, you're in a submodule, not a worktree — treat as normal repo
git rev-parse --show-superproject-working-tree 2>/dev/null
```

**If `GIT_DIR != GIT_COMMON` (and not a submodule):** You are already in a linked worktree. Skip to Step 2 (Project Setup). Do NOT create another worktree.
The mode is `worktree`; report it with the branch state below.

Report with branch state:
- On a branch: "Already in isolated workspace at `<path>` on branch `<name>`."
- Detached HEAD: "Already in isolated workspace at `<path>` (detached HEAD, externally managed). Branch creation needed at finish time."

**If `GIT_DIR == GIT_COMMON` (or in a submodule):** You are in a normal repo checkout.

Has your human partner already declared where this work should happen (an
instruction file or this conversation naming a worktree, a new branch, or the
current branch)? If so, honor it without asking.

Otherwise, are you executing a plan that is in this repository, on a branch
other than the default (named as the section above says)? Then check whether
the plan is on this branch and not on the default one:

```bash
git cat-file -e "HEAD:<plan path>" &&
  git rev-parse -q --verify "refs/heads/<default branch>^{commit}" > /dev/null &&
  ! git cat-file -e "refs/heads/<default branch>:<plan path>"
```

`<plan path>` is relative to the repository root. Use the remote-tracking ref
when the default branch has no local one. When `main` and `master` both count
as the default, the check must succeed for each. If the check succeeds, the
workspace was chosen when the plan was written: stay on this branch without
asking, report it with mode `new-branch`, and skip to Step 2.

Otherwise ask one question with exactly these three options, in this order
(on Claude Code use the selection widget; elsewhere ask in plain text):

1. Stay on the current branch (`<current branch>`)
2. Create a new branch in place (`git switch -c <name>`; the name from the
   plan slug unless they give one)
3. Create an isolated worktree

The answer is the mode (`current-branch`, `new-branch`, or `worktree`); the
skill that called you records it in its ledger. Choosing "stay on the
current branch" is explicit consent to work there, main or master included.
For option 1 skip to Step 2; for option 2 create the branch, then skip to
Step 2; for option 3 continue with Step 1. Report the mode in every case.

## Step 1: Create Isolated Workspace

**You have two mechanisms. Try them in this order.**

### 1a. Native Worktree Tools (preferred)

Your human partner chose a worktree in Step 0. Do you already have a way to create one? It might be a tool with a name like `EnterWorktree`, `WorktreeCreate`, a `/worktree` command, or a `--worktree` flag. If you do, use it and skip to Step 2. If the tool is denied or fails, do not fall through to `git worktree add` and do not continue in the current checkout on your own: ask the Step 0 question again with options 1 and 2 only, and report that answer as the mode. The mode is `worktree` only once a worktree exists.

Native tools handle directory placement, branch creation, and cleanup automatically. Using `git worktree add` when you have a native tool creates phantom state your harness can't see or manage.

Only proceed to Step 1b if you have no native worktree tool available.

### 1b. Git Worktree Fallback

**Only use this if Step 1a does not apply** — you have no native worktree tool available. Create a worktree manually using git.

#### Directory Selection

Follow this priority order. Explicit user preference always beats observed filesystem state.

1. **Check your instructions for a declared worktree directory preference.** If the user has already specified one, use it without asking.

2. **Check for an existing project-local worktree directory:**
   ```bash
   ls -d .worktrees 2>/dev/null     # Preferred (hidden)
   ls -d worktrees 2>/dev/null      # Alternative
   ```
   If found, use it. If both exist, `.worktrees` wins.

3. **If there is no other guidance available**, default to `.worktrees/` at the project root.

#### Safety Verification (project-local directories only)

**MUST verify directory is ignored before creating worktree:**

```bash
git check-ignore -q .worktrees 2>/dev/null || git check-ignore -q worktrees 2>/dev/null
```

**If NOT ignored:** Add to .gitignore, commit the change, then proceed.

**Why critical:** Prevents accidentally committing worktree contents to repository.

#### Create the Worktree

```bash
# Determine path based on chosen location
path="$LOCATION/$BRANCH_NAME"

git worktree add "$path" -b "$BRANCH_NAME"
cd "$path"
```

**Sandbox fallback:** If `git worktree add` fails with a permission error (sandbox denial), tell your human partner the sandbox blocked worktree creation and ask the Step 0 question again with options 1 and 2 only. Their answer is the mode you report (`current-branch` or `new-branch`); a denied worktree is never reported as `worktree`. Then run setup and baseline tests in place.

## Step 2: Project Setup

Auto-detect and run appropriate setup:

```bash
# Node.js
if [ -f package.json ]; then npm install; fi

# Rust
if [ -f Cargo.toml ]; then cargo build; fi

# Python
if [ -f requirements.txt ]; then pip install -r requirements.txt; fi
if [ -f pyproject.toml ]; then poetry install; fi

# Go
if [ -f go.mod ]; then go mod download; fi
```

## Step 3: Verify Clean Baseline

Run tests to ensure workspace starts clean:

```bash
# Use project-appropriate command
npm test / cargo test / pytest / go test ./...
```

**If tests fail:** Report failures, ask whether to proceed or investigate.

**If tests pass:** Report ready.

### Report

```
<Worktree ready at <full-path> | Working in place on <branch>>
Mode: <current-branch|new-branch|worktree>
Tests passing (<N> tests, 0 failures)
Ready to implement <feature-name>
```

The first line claims a worktree only under mode `worktree`; under
`current-branch` and `new-branch` none was created, so name the branch the
work is happening on instead. The mode line is never omitted: the skill
that called you records it, and the finishing skill routes on it.

## Quick Reference

| Situation | Action |
|-----------|--------|
| Already in linked worktree | Skip creation (Step 0) |
| About to write a spec or plan | Choose it yourself and say so (Choosing the Workspace for a Spec or Plan) |
| Place named in instructions or in this conversation | Honor it, no question (Step 0) |
| Executing a plan that is on this branch and not on the default | Stay, no question, mode `new-branch` (Step 0) |
| No declared preference, plan on the default branch or no plan | Ask the three-way question (Step 0) |
| Answer: current branch | Work in place, mode `current-branch` |
| Answer: new branch | `git switch -c <name>`, mode `new-branch` |
| Answer: worktree | Step 1, mode `worktree` |
| In a submodule | Treat as normal repo (Step 0 guard) |
| Native worktree tool available | Use it (Step 1a) |
| Native tool denied or failed | Re-ask options 1 and 2; their answer is the mode, never `worktree` (Step 1a) |
| No native tool | Git worktree fallback (Step 1b) |
| `.worktrees/` exists | Use it (verify ignored) |
| `worktrees/` exists | Use it (verify ignored) |
| Both exist | Use `.worktrees/` |
| Neither exists | Check instruction file, then default `.worktrees/` |
| Directory not ignored | Add to .gitignore + commit; before a spec or plan, `info/exclude` and no commit |
| Permission error on create | Re-ask options 1 and 2; their answer is the mode, never `worktree` (Step 1b) |
| Tests fail during baseline | Report failures + ask |
| No package.json/Cargo.toml | Skip dependency install |

## Common Rationalizations

| Excuse | Reality |
|--------|---------|
| "I'm obviously not in a worktree — no need to check" | Run Step 0. Harness-created isolation and submodules both fool eyeballing; the detection commands settle it. |
| "`git worktree add` is quicker than hunting for a native tool" | A native tool (e.g. `EnterWorktree`) owns placement, branching, and cleanup. Bypassing it is the #1 mistake — it creates phantom state your harness can't see or manage. |
| "The worktree directory is surely ignored already" | Run `git check-ignore`. An unignored worktree directory commits the whole tree into the repo. |
| "Any directory name works" | Explicit instructions beat an existing project-local directory, which beats the `.worktrees/` default. |
| "The workspace is fresh — baseline tests can wait" | A dirty baseline makes every later failure ambiguous. Run the tests now; proceeding past failures is your human partner's call. |
| "They said current branch, so the consent rule does not apply to me" | It applies; that answer is the consent. Record the mode and work there; never switch branches on your own. |
