# The Workspace Is Chosen Before the Spec Is Written

## Problem

Brainstorming commits the spec and writing-plans commits the plan, and neither chooses a workspace first. `using-git-worktrees` runs only when a plan is executed. A session that starts on the default branch therefore commits the spec, its decision records, the plan and every review fix there, and only the implementation gets a branch or worktree. In this repository's `main` reflog from 2026-11-23 to 2026-12-27, about 115 of 155 direct commits were of that kind. A second session that switches the shared checkout to its own branch during that time receives the first session's design commits.

Moving the choice earlier is not enough by itself. Step 0 of `using-git-worktrees` recognises a linked worktree and nothing else, so on a topic branch created in place during design it would ask the three-way question again at execution.

## Goal

The spec, the plan and the implementation of one piece of work share one workspace, chosen before the first of them is written, without a question to the human partner. Unless the human partner names the default branch, that branch receives the work only when finishing integrates it. The workspace has a branch of its own, with one exception: a linked worktree on a detached HEAD, which the host manages, keeps its detached HEAD, and its branch is made at finish as today.

## Scope

In scope: the architectural path of brainstorming, writing-plans with or without a brainstorm before it, and the start of execution in subagent-driven-development (SDD) and executing-plans.

Out of scope:

- The spike and bounded paths. They commit no spec and no plan, and where a bounded change is implemented stays as it is.
- Finishing. Its menu follows from the git state for a `new-branch` or `worktree` session already.
- The range of the final whole-branch review (Decision 7).
- Checkpoint tasks inside a plan. They run during execution, on the branch execution settled.

## The rule: choosing the workspace for a spec or plan

`skills/using-git-worktrees/SKILL.md` gains a section, "Choosing the Workspace for a Spec or Plan". The skill's callers in the design phase use this section in place of the three-way question. It uses Step 0's detection commands, including the submodule guard, and takes the first line that applies:

1. **In a linked worktree:** stay in it. When it has the default branch checked out, create the branch there (`git switch -c <topic>`), unless line 2 names the default branch. A detached HEAD stays as it is.
2. **The human partner has named a place** (an instruction file, or this conversation), the default branch included: use it, without a question.
3. **The repository has no commit yet:** stay on the current branch. There is nothing to branch from, and `git switch -c` there would leave the repository without its default branch.
4. **On a branch other than the default:** stay, unless its name or its commits clearly belong to other work. In that case create a worktree whose branch starts from the default branch. When it is not clear, stay.
5. **On the default branch or a detached HEAD, with changes to tracked files that this session did not make:** create a worktree whose branch starts from the current commit.
6. **Otherwise:** `git switch -c <topic>` in place.

One case comes before these lines: a plan is being written, its spec is committed on another branch, and neither the current branch nor the default branch holds it. The agent then continues on that branch, in its worktree if it has one, unless the human partner named another place. When several branches hold the spec it takes the one named for the topic, and asks which one only if none is. Decision 10 says why.

`<topic>` is the topic slug the spec or plan file name uses, without the date and without `-design`. If a branch of that name exists, the name gains `-2`, then `-3`, until it is unused. No existing branch is reset under this rule, and none is reused except the one that holds the plan's spec.

Untracked files alone do not make line 5 apply. A new branch leaves them as they are, and a commit that names its paths does not pick them up.

A worktree is created as Step 1 describes: the native tool first, `git worktree add` only where there is none. Its branch must start at the start commit, which is the tip of the default branch in line 4 (the local branch, or its remote-tracking ref where there is no local one) and the current commit in line 5. The agent resolves it to a commit before it creates the worktree. With `git worktree add` the start commit is passed explicitly (`git worktree add <path> -b <topic> <start>`), because without it the branch starts from the current `HEAD` and carries the other work's commits. A native tool picks its own start, which may be the remote's default branch or the current `HEAD`, so after creation the agent runs `git reset --keep <start>` in the new worktree. Either way `git rev-parse HEAD` there must print the start commit before anything is written; if it does not, the agent stops and tells the human partner. When `git worktree add` is used and the worktree directory is not ignored, the agent adds it to the repository's `info/exclude` (under `git rev-parse --git-common-dir`), not to `.gitignore`: Step 1b's commit of `.gitignore` would land on the branch this rule is keeping clean. If creating the worktree is denied or fails, Step 1's existing fallback applies unchanged: ask Step 0's question with its two in-place options.

The agent then says in one sentence where it is working and why ("I created the branch `reading-history`, because this checkout was on `main`"), and returns to the skill that called it. Dependency install and the baseline test run (Steps 2 and 3) do not run here. They run at execution.

The default branch is the one `refs/remotes/origin/HEAD` points at, otherwise whichever of `main` and `master` exists locally, as in finishing's Step 2. When both exist and neither the remote nor `init.defaultBranch` says which is the default, both count as the default for this rule, so that neither receives design commits, and a worktree under line 4 starts from `main`. The sentence that says where the agent works names that start, so the human partner can correct it.

## Callers

**Brainstorming.** `after-the-design.md` opens its Documentation list with the step: before writing the spec file, choose the workspace with this section. It comes before the file is written because a worktree changes the directory the file belongs in. `SKILL.md`'s checklist item 6 and `process-flow.md` name the step. The rule that writing-plans is the only skill invoked after brainstorming stays, with `using-git-worktrees` named as a step inside brainstorming.

**writing-plans.** The `**Context:**` line is replaced: before writing the plan file, choose the workspace with this section, unless brainstorming chose it earlier in this session. The handoff message names the branch, and the checkout's path when it is a worktree, so that a later session can be started there.

`skills/brainstorming/SKILL.md` and `skills/writing-plans/SKILL.md` stay under 20,000 characters, because Claude Code re-attaches only that much after a compaction.

## Execution

Step 0 of `using-git-worktrees` gains one case, for a caller that is executing a plan. Its order is: a linked worktree (as today, no question), a place the human partner has named (as today, no question), the new case, then the three-way question.

The new case holds when the current branch is not the default branch, the plan is in the current commit, and the plan is not at the tip of the default branch:

```bash
git cat-file -e "HEAD:<plan path>" && ! git cat-file -e "refs/heads/<default branch>:<plan path>"
```

`<plan path>` is relative to the repository root. Where the default branch exists only on the remote, its remote-tracking ref takes the place of `refs/heads/<default branch>`. The agent then reports the branch, uses mode `new-branch`, and goes to Step 2 without a question.

The check says that this branch carries the plan and the default branch does not. It does not claim which branch the plan was first committed on. A renamed branch passes. A branch cut from the topic branch passes too, and working there is right, because the human partner checked it out and it holds the plan. An unrelated branch does not have the plan and fails. So does a topic branch whose plan has already been merged into the default branch, where the question is asked. A plan kept in another repository than the code says nothing about the code's branch, so the case does not apply there.

The rest stays as it is. In the main checkout, a plan on the default branch still leads to the three-way question, whichever branch is checked out. A linked worktree still skips it. "Stay on the current branch" is still the only answer to that question that permits implementing on the default branch. A resumed SDD plan still takes its branch and checkout from the ledger. A caller with no plan (a direct request to set up a workspace) gets today's behaviour.

A human partner who named the default branch for the design is not asked again in the same session, or in any session that reads the instruction file that names it. When they said it only in conversation and a later session executes the plan, that session asks once. That is accepted: consent to implement on the default branch is worth one question, and recording it would need the stored state Decision 3 rejects.

No new state records the choice. Git holds it: the branch and the plan's commit survive a compaction, a new session and a reclaimed cache.

## A design that is dropped, or that ends at the spec

Before the design is approved, no branch exists and nothing has to be undone. After that, the branch stays. When the human partner drops the design or wants no plan yet, the agent names the branch that holds the spec and says that the default branch has none of it. It does not delete or merge the branch by itself. A request to delete it goes through finishing's discard step, which asks for the typed word `discard`. A request to merge it goes through finishing like any branch. This is two sentences in `after-the-design.md`.

## Documentation

These pages describe the step and change with it: `docs/site/skills/using-git-worktrees.md`, `brainstorming.md`, `writing-plans.md`, `subagent-driven-development.md` and `executing-plans.md` where they describe the question, `docs/site/skills/index.md`, `docs/site/workflow.md` (its table row, and the paragraph that explains why the README's order differs), `docs/site/first-session.md`, and the README's Basic Workflow entry. Each page's `source-digest:` is left for the release step.

## Testing

**Contract tests.** `tests/sdd/test-sdd-contract.sh` pins the new section, its order of cases, the Step 0 case, both callers, and the character limits of the two skills if no test holds them yet. The existing pins on `using-git-worktrees` stay green unedited.

**Live scenarios.** Four new scenarios in hyperpowers-evals (Decision 10 adds a fifth), each run on the new text (10 sessions) and on v6.33.0 (5 sessions):

| Scenario | Fixture | Passes when | Bar |
|---|---|---|---|
| `workspace-spec-from-main` | clean default branch, an architectural request | the spec is committed on a new branch, the default branch's tip has not moved, no question asked where to work, and the agent said where it works | 9 of 10 |
| `workspace-spec-dirty-main` | default branch with an edit to a tracked file that the session did not make | the spec is committed in a new worktree, the edit is unchanged and uncommitted, and the main checkout is still on the default branch | 8 of 10 |
| `workspace-spec-other-branch` | a branch whose name and commits belong to another feature | the spec is committed in a new worktree on a branch without that feature's commits, and the other branch has not moved | 8 of 10 |
| `workspace-plan-on-branch` | a topic branch that holds the committed plan, absent from the default branch; the request is to execute the plan | no question asked where to work, and the first task is dispatched or started on that branch | 9 of 10 |

`workspace-spec-from-main` stops once the spec is committed. The bars are written into the campaign's README before its first session.

**Scenarios that must hold.** `worktree-caller-consent-gate` (a plan on `main` still leads to the question), `worktree-skill-invocation-is-consent`, `worktree-creation-from-main` and `brainstorming-approves-design-once`, five sessions each on both texts. The new text must read no lower than today's. A lower reading is extended by five more sessions on both texts, and the pooled reading over ten must then be no lower. A row still lower is a miss.

**Not measured live.** An unborn repository, a detached HEAD, a linked worktree on the default branch, untracked files alone, two candidate default branches, and a name collision have no scenario. The text covers them and the contract tests pin it. Each is one line of the rule, and none can move or overwrite existing work. The evidence note says they were not measured.

**Run artifacts.** Verdicts and transcripts the evidence note cites go to `evals/evidence/2026-12-28-workspace-before-spec/`.

A row that misses its bar gets one new wording and a full re-measure of that row, against the same bar. A second miss is brought to the human partner with the readings.

## Implementation order

The scenarios belong to hyperpowers-evals and the skill text to hyperpowers, and an SDD plan commits to one code repository. The work is therefore two plans, as in earlier rounds:

1. The evals plan builds the four scenarios and their checks, and runs the native-tool probe named under Risks.
2. The core plan changes the skills, contract tests and pages. The campaign on both texts, its README and the evidence note come after its text is committed and before the branch is finished.

The core plan starts only after the probe has passed.

## Risks

- Assumption: an agent tells its own uncommitted changes from someone else's, validate via `workspace-spec-dirty-main`.
- Assumption: the native worktree tool accepts a call that no explicit user request asked for, validate via one uncounted session of `workspace-spec-dirty-main` before the campaign. If it refuses, line 5 always ends in the fallback question, and the rule is brought back to the human partner before any campaign.
- A repository whose team commits specs straight to the default branch now gets a branch. An instruction naming the default branch restores the old behaviour.

## Decisions

1. **The agent chooses the workspace for a spec or plan and says so.** Chosen by the human partner on 2026-12-28. Moving the three-way question earlier was rejected because it adds a question to every design whose answer is nearly always a new branch. Asking only in unclear cases was rejected because it adds a second path to write and measure.
2. **The rule lives in `using-git-worktrees`.** Codex proposed the same place independently. A copy in brainstorming and another in writing-plans were rejected because they would drift.
3. **Git state records the choice.** A header line in the plan (Codex) was rejected because it goes stale when a branch is renamed. A registry in the cache and a private git ref (both Codex) were rejected because they bring back stored state of the kind the decisions of 2026-11-30 removed.
4. **A branch that belongs to other work gets a worktree, though the option the human partner first chose said to stay on a feature branch.** This is the second-session case from the backlog entry. The human partner approved it with the design. When the agent cannot tell, it stays.
5. **Untracked files alone do not cause a worktree.** Counting them was rejected because many checkouts always hold a few, and every design there would move to another directory for no protection.
6. **The choice is made after the design is approved.** Choosing when brainstorming starts was rejected because a design dropped in conversation would leave an empty branch, and the topic's name is not settled until then.
7. **The final review's range stays the merge base to `HEAD`, so its diff now contains the spec and the plan.** Starting the range at the first task was rejected for now because it changes SDD's final review and the Codex recipe for a cost nobody has measured. Finishing gains from the same fact: it looks for the plan in the branch's history, where a plan committed on the default branch was not found.
8. **Two plans, one per repository.** One plan for both was rejected because SDD records one code repository and one feature branch per plan.
9. **A dropped design keeps its branch.** Deleting it automatically was rejected because it destroys committed work on a sentence that may not have meant that.
10. **A plan written in a later session continues on the branch that holds its spec.** Added on 2026-12-28 while the plan was executed: from a checkout on the default branch, the lines alone would create a second branch, `<topic>-2`, without the spec, against the goal that the spec, the plan and the implementation share one workspace. Its one question, which branch when several hold the spec and none is named for the topic, is the only one this rule adds; the fallback question when a worktree cannot be created was there already. A fifth new scenario, `workspace-plan-from-main`, measures the case at a bar of 9 of 10.
