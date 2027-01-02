---
sources: skills/using-git-worktrees skills/executing-plans/SKILL.md skills/subagent-driven-development/SKILL.md skills/subagent-driven-development/setup.md skills/subagent-driven-development/task-loop.md skills/subagent-driven-development/review-and-complete.md skills/subagent-driven-development/fix-loop.md skills/subagent-driven-development/final-and-finish.md skills/writing-plans/SKILL.md skills/finishing-a-development-branch/SKILL.md
source-digest: 5115d49806e6
---
# using-git-worktrees

`using-git-worktrees` settles where the work happens before it starts. It has two uses. Before a spec or plan is written, the agent chooses the branch or worktree itself. Before a plan is executed, it reuses an isolated workspace or a branch chosen earlier, otherwise asks you where to work, and then confirms the project's tests pass in that spot.

:::{card} At a glance
**Category:** Process · **Triggers on:** starting feature work that needs isolation from the current workspace, before a spec or plan is written, or before executing implementation plans · **Hands off to:** the skill that called it, which at execution records the mode it reports ({doc}`finishing-a-development-branch` later routes on that mode) · **Harness notes:** prefers the harness's native worktree tool; falls back to `git worktree add`
:::

## When it triggers

The skill's description says to use it when you start feature work that needs isolation from the current workspace, or before you execute an implementation plan. In practice {doc}`brainstorming` and {doc}`writing-plans` call it before they write their file, and {doc}`executing-plans` and {doc}`subagent-driven-development` call it in their first step, so you meet it more often through those skills than by asking for it.

Example requests:

- "Set up an isolated workspace for this feature."
- "Work on this in a worktree, not on my current branch."
- Any spec, plan, or plan execution, where the calling skill calls it for you.

## What it does

The agent announces that it is using the skill to settle where the work happens. What follows depends on which of the two uses it is.

### Before a spec or plan

The agent chooses the branch or worktree and does not ask you. It tells you in one sentence where it is working and why. The spec, the plan and the implementation then share one branch, and the default branch gets none of them until the work is finished. The agent takes the first of these six cases that applies:

1. **In a linked worktree:** it stays there. If the worktree has the default branch checked out, it creates a branch for the topic in it, unless you named the default branch. It leaves a detached HEAD as it is.
2. **You named a place,** in an instruction file or in the conversation, the default branch included: it uses that place. A place that the agent proposed and you approved (in the design, in its approval, or in answer to a question) is not one you named. The agent goes on to the next cases, and says so when the result differs from what it told you.
3. **The repository has no commit yet:** it stays on the current branch.
4. **On a branch other than the default:** it stays, unless the branch's name or commits clearly belong to other work. Then it creates a worktree from the tip of the default branch.
5. **On the default branch or a detached HEAD, with tracked changes this session did not make:** it creates a worktree from the current commit. Untracked files alone do not count.
6. **Otherwise:** it creates a branch in place, named for the topic of the spec or plan.

One case comes before these six. It covers a plan being written whose spec is not in this checkout, and a plan being executed that is not in this checkout. When the default branch does not hold the file either, the agent continues where the file is, without a question, unless you named another place. It takes the branch named for the topic, or the only one that holds the file, and a local branch before a remote's copy of it. It asks you which one only when more than one is still left. If no branch holds the file, it looks for a worktree that does, such as one on a detached HEAD, and asks which one if several do. When nothing holds the file, the agent says so and does not start.

It works in the branch's worktree if there is one, and otherwise switches to the branch. If only the remote's copy holds the file and the local branch of that name is behind, the agent fast-forwards the local branch, and asks you which to use if the two have diverged. When tracked files in this checkout have changes the session did not make, it adds a worktree instead of switching. If that is denied or fails, it asks one question with two options: stay on the current branch, or switch this checkout to the branch that holds the file.

The agent never resets an existing branch, and a worktree that a tool reopened is never reset. Before a spec or plan is written, no project setup or test run happens; both wait until the plan is executed.

### Before executing a plan

A plan that is on neither this branch nor the default branch is executed on its own branch, without a question, as the case above describes. The mode is `worktree` in a worktree and `new-branch` after a switch, or `current-branch` if you chose to stay. The agent then goes straight to project setup.

Otherwise the agent follows these steps.

1. **Detect existing isolation.** Before it creates anything, it compares the git directory with the common git directory and checks for a submodule, because the two differ inside a submodule too. If it is already in a linked worktree, it reports the path and branch (or a detached HEAD) and skips creation. The mode is `worktree`.
2. **Keep an earlier choice, or ask where the work happens.** In a normal checkout the agent does not ask when you named a place, in an instruction file or in the conversation. It also does not ask when the plan is on the current branch and not on the default one, because the branch was chosen when the plan was written; it stays there, with mode `new-branch`. Otherwise it asks one question with three options in this order: stay on the current branch, create a new branch in place, or create an isolated worktree. Choosing the current branch is explicit consent to work there, main or master included. The answer becomes the mode: `current-branch`, `new-branch`, or `worktree`.
3. **Create the worktree, if you chose one.** It prefers the harness's native worktree tool (a tool such as `EnterWorktree`, a `/worktree` command, or a `--worktree` flag), because native tools handle placement, branching, and cleanup. Only when no native tool exists does it run `git worktree add`. For that fallback it uses a directory you named, otherwise an existing `.worktrees/` or `worktrees/` directory, otherwise `.worktrees/` at the project root, and it checks that the directory is ignored by git, adding it to `.gitignore` and committing the change if it is not.
4. **Run project setup.** It detects the project type from files such as `package.json`, `Cargo.toml`, `requirements.txt`, `pyproject.toml`, or `go.mod` and runs the matching install or build.
5. **Verify a clean baseline.** It runs the project's tests. If they fail, it reports the failures and asks whether to proceed or investigate. If they pass, it reports ready.

The final report names the workspace (or the branch, when no worktree was created), the mode, the passing test count, and the feature it is ready to implement. The mode line is always present, because the calling skill records it.

If a native tool is denied or fails, or `git worktree add` is blocked by the sandbox, the agent does not fall back silently. It asks the three-way question with only the first two options, and the answer is the mode. It never reports `worktree` unless a worktree exists. This holds before a spec or plan too.

## Why it exists

Working directly in your current checkout mixes the agent's changes with whatever else is there, and a failing baseline makes every later failure ambiguous. The skill's rationalizations table gives the reasons for its checks: eyeballing misses harness-created isolation and submodules, bypassing a native tool creates state the harness cannot see or manage, an unignored worktree directory commits the whole tree into the repository, and tests run after the fact cannot say whether a failure was already there. The decision records are kept in `docs/hyperpowers/decisions/` and described in {doc}`../advanced/decision-records`.

## Pros

- Existing isolation is detected first, so the agent never nests a second worktree inside one.
- A spec or plan is written without a question about where to put it, and the default branch gets none of it until the work is finished.
- At execution, a plan that has a branch of its own is executed there without a question. When no branch was chosen for the plan earlier, you get a single, ordered choice (current branch, new branch, worktree), and a declared preference skips the question.
- Using the harness's native tool keeps the harness aware of the worktree it must manage.
- A baseline test run before work starts separates failures that were already there from failures the agent causes.
- The reported mode lets later skills handle the branch correctly when the work finishes.

## Cons and costs

- Before a spec or plan the agent picks the branch, so to work somewhere else you have to name the place.
- Setup and the baseline run take time before any real work starts, and a large project install or slow test suite makes that visible.
- The setup step is a short list of common project types. Other build systems get no automatic setup from this skill.
- A failing baseline stops the flow to ask you, which interrupts a plan that was meant to run unattended.
- In a sandboxed harness, creating the worktree can be refused, and you get the fallback question instead of a worktree.
- A worktree is another checkout on disk, and the setup step runs again inside it.

## Skipping or overriding

Tell the agent where to work in an instruction file or in your request ("work on the current branch", "create a new branch `feature-x`"), and it honors that without asking, both before a spec or plan and at execution. Choosing the current branch is a legitimate override when you want no isolation; the skill treats it as consent. At execution the baseline run always happens. What stays with you is the decision after a failure: the skill reports the failing tests and asks whether to proceed or investigate.

## Works with

- {doc}`executing-plans` calls it as step 1 and passes the mode on to {doc}`finishing-a-development-branch`.
- {doc}`subagent-driven-development` calls it first during setup and records the mode in its ledger.
- {doc}`brainstorming` calls it before it writes a spec.
- {doc}`writing-plans` calls it before it writes a plan, unless the agent already did for that spec in the session.
- {doc}`finishing-a-development-branch` routes on the mode this skill reports and cleans up worktrees under `.worktrees/` or `worktrees/`.

## Under the hood

{source}`skills/using-git-worktrees/SKILL.md` is the whole skill. It has no supporting files or scripts.
