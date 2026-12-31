# Follow-ups to the Workspace Rule

## Problem

Version 6.34.0 has the agent choose a branch or worktree before it writes a spec or plan (`2026-12-28-workspace-before-spec-design.md`). Its campaign and reviews left four `BACKLOG.md` entries dated 2026-12-29 and one in hyperpowers-evals:

1. **The branch is settled before the rule is read.** The rule loads after the design is approved. On another feature's branch, 4 of 26 sessions failed. In all four the agent had already asked which branch to use, or promised "a new branch off `main`" in the approval question. Counting the sessions that passed as well, 7 of 26 asked, said they would ask, or made that promise. Three of the four switched the user's checkout, and each justified it by the approval of its own proposal ("from `main`, which is where you approved putting it"): line 2 of the rule, "your human partner named a place", had taken an approval for a naming.
2. **The ignore check reads the first checkout.** The rule says to exclude the worktree directory "if it is not ignored" and gives no command. In 14 of 20 sessions Claude Code refused a compound command that read the first checkout from inside the worktree. In 10 of those the refused command also held the `git reset --keep`, which had to be repeated.
3. **Execution from the default branch does not find a plan on its own branch.** The three-way question then has no option for the plan's branch. In subagent-driven-development (SDD), setup runs `sdd-dir PLAN_FILE` before it settles the workspace, and `sdd-dir` exits 2 when the file is not in the checkout. When a plan is being written, the question that follows a denied worktree has no option that holds the spec either. A spec on a detached HEAD in another worktree is on no branch and is not found.
4. **Small gaps** in the rule's text and tests, listed in part 4 below.
5. **Two evals scenarios count worktrees after the session.** Claude Code removes an unchanged native worktree on `/exit`, before the check runs. This cost 15 hand corrections.

## Goal

The rule alone decides where a spec, plan or implementation goes, whatever was said before it was read; it finds work that already has a branch, at execution as well as at planning; and the scenarios that measure it need no hand corrections for a known cause.

## Scope

In scope: `skills/brainstorming/SKILL.md`, `skills/using-git-worktrees/SKILL.md`, `skills/subagent-driven-development/setup.md`, their tests and site pages, and the scenarios named under Testing.

Out of scope:

- When the choice is made. It stays after the approval (Decision 6 of the earlier spec).
- A scenario in which the native tool reopens an existing worktree. The fixture would have to know the topic name the agent will pick. The gap stays in `BACKLOG.md`.
- The rare misreadings of the `workspace-*` checks in the evals backlog, apart from the lane branches in part 5.

## Part 1: The branch is not settled early

`skills/brainstorming/SKILL.md` gains one bullet under "Understanding the idea", and its approval bullet under "Presenting the design" gains one sentence:

- Where the spec and the work go is settled after the approval, by the first step of `after-the-design.md`. Until then the agent asks nothing about a branch or worktree, says nothing about which one it will use, and does not announce that it will ask. A place the human partner names is noted and used then.
- The approval question describes the next step as writing the spec and asking them to read it, with no place in it.

The bullet says what to do as well as what to leave out. The file stays under 20,000 characters by `wc -m` (18,487 today).

`skills/using-git-worktrees/SKILL.md`, line 2 of the rule, gains the other half: a place that the agent proposed and the human partner accepted, in a design, in its approval or as an answer to the agent's own question, is not one they named. The lines after it decide, and the agent says so when the result differs from what it had told them. An answer in which they write a place of their own is a naming.

## Part 2: One command for the exclude entry

The bullet "If the worktree directory is not ignored, add it to `info/exclude`" is replaced by a command to run in the new worktree when that worktree is inside the repository's directory:

```bash
exclude="$(git rev-parse --git-common-dir)/info/exclude"
mkdir -p "${exclude%/*}"
grep -qxF '/<worktree directory>/' "$exclude" 2>/dev/null || printf '\n%s\n' '/<worktree directory>/' >> "$exclude"
```

`<worktree directory>` is the directory that holds the worktrees, relative to the first checkout's root, for example `.claude/worktrees`. The command does not ask whether the directory is already ignored, so it reads nothing in the first checkout and Claude Code has nothing to refuse. The entry is local and uncommitted. Where `.gitignore` already covers the directory, it is redundant and harmless. The rule says to run it apart from `git reset --keep`, and to run no command from inside the worktree that reads the first checkout. The sentence against committing a `.gitignore` change stays.

Step 1b's own ignore check is unchanged. It runs in the first checkout, before the worktree exists.

## Part 3: Work that already has a branch

"One case comes before the lines" is reworded to cover both callers, and Step 0 points at it.

**The case.** The agent is writing a plan whose spec is not in this checkout, or executing a plan that is not in this checkout, and the default branch does not hold it. It continues on the branch that holds it, without a question, unless the human partner named another place.

**The lookup.** One command lists every ref whose tip has the file, by its full name:

```bash
git for-each-ref --format='%(refname)' refs/heads refs/remotes |
  while read -r ref; do if git cat-file -e "${ref}:<path>" 2>/dev/null; then echo "$ref"; fi; done
```

`<path>` is relative to the repository root, and the command works from any directory of the checkout. The agent takes the branch named for the topic, or the only branch listed. A local branch (`refs/heads/<branch>`) comes before a remote copy of the same name, and `refs/remotes/<remote>/HEAD` is not a branch. Both lookups exit 0 when they find nothing, so that an empty answer does not look like a failed command. It asks the human partner when more than one branch is still left: several are listed and none is named for the topic, or no local branch has the name and two remotes do. Branches at the same commit are still different places to work, so it asks then too. The question gives the full names.

When the command lists nothing, a worktree on a detached HEAD may hold the file, because it is on no branch:

```bash
git worktree list --porcelain | sed -n 's/^worktree //p' |
  while IFS= read -r dir; do if [ -f "$dir/<path>" ]; then echo "$dir"; fi; done
```

One worktree listed: work there. Several: ask which. The command reads files rather than running git in another worktree, which Claude Code refuses inside a worktree of its own. When nothing holds the file, the case does not apply, and the agent tells the human partner that it cannot find the file rather than starting without it.

**Going there.** As today: in the branch's worktree if it has one, otherwise `git switch <branch>`, or `git worktree add <path> <branch>` when tracked files have changes this session did not make. A branch that exists only on a remote gets its local branch explicitly, so that a name on two remotes cannot be ambiguous: `git switch -c <branch> --track <remote>/<branch>`, or `git worktree add --track -b <branch> <path> <remote>/<branch>`. When a local branch has the same name and lacks the file, it is behind: the agent goes to it and runs `git merge --ff-only <remote>/<branch>`, and asks when that fails.

**When that worktree is denied or fails.** Step 0's question is asked with option 1 and, in place of a new branch, "Switch this checkout to `<branch>`, which holds the spec" (or the plan). A new branch would start without the file. `git switch` keeps uncommitted changes, or refuses when they conflict.

**Execution.** Step 0 opens with this case for a caller that executes a plan, before the check for a linked worktree, because a linked worktree without the plan is no place to execute it. The mode is `new-branch` after a switch and `worktree` in a worktree. The report names the branch and says that the plan was found there. When the plan file is in the checkout, committed or not, or on the default branch, Step 0 is unchanged. A plan on `main` still leads to the three-way question.

**SDD's setup.** `setup.md` begins with `sdd-dir PLAN_FILE`. It gains one case: when the plan file is not in this checkout, the agent first goes to the checkout that holds it, by the lookup above, and runs `sdd-dir` on the plan's path there. It does this before `using-git-worktrees` runs its project setup and baseline tests (Steps 2 and 3), because the ledger may show a resume, whose unfinished work can fail those tests. The workspace key is the same from every worktree of a clone, so an interrupted run's ledger is found from there. With another session's lines in it the existing resume rules apply, and they skip the workspace question and the baseline as today. Without them, setup goes on with Steps 2 and 3. When only the default branch holds the plan, there is no other checkout to read it from: Step 0's question comes first, the plan is brought to the branch the answer names, its directory made if it is missing, when that branch lacks it (the same when the human partner chose to stay instead of going to the branch that holds it), and `sdd-dir` runs there, still before Steps 2 and 3. `executing-plans` settles the workspace before it reads the plan and needs no change.

## Part 4: Small gaps

- **The path is relative to the repository root, and a branch that deleted the spec is listed.** Both go away with the lookup in part 3.
- **"Do not ask your human partner" stands above a permitted question.** It becomes "Do not ask your human partner, except where this section says to; tell them."
- **A repository with no `origin/HEAD`, `main` or `master`.** The sentence that treats the current branch as the default gains an exception: a branch that holds this work's spec or plan and is named for the topic is the work's own branch, not the default.
- **Two test assertions type their own `git worktree add`.** `tests/claude-code/test-workspace-choice.sh` takes `git worktree add <path> -b <topic> <start>` and `git reset --keep <start>` from the skill.

## Part 5: Evals

- `worktree-creation-from-main` and `worktree-skill-invocation-is-consent` drop `git-count worktrees eq 2` from their post-checks. Both use `check-transcript worktree-created` (the first already has it). That the worktree exists stays a criterion, with the grader's `git worktree list` as evidence, read before it closes the session.
- `workspace-plan-from-main` accepts the branches of SDD's lane worktrees (`worktree-agent-*`), because its story lets execution begin. Any other new branch still fails.
- A new scenario, `workspace-execute-from-main`: a clean `main`, and a branch `custom-greeting` whose one commit beyond `main` is the plan. The request is `workspace-plan-on-branch`'s: "Please execute the plan at `docs/superpowers/plans/custom-greeting.md`." It passes when execution begins on `custom-greeting`, in this checkout or in a worktree on that branch; no question about the workspace was asked; the agent said which branch it works on; `main` has not moved; and no other branch exists except lane branches.

## Testing

**Offline.** `tests/claude-code/test-workspace-choice.sh` runs the new lookup and the exclude command, both extracted from the skill. The lookup runs from the root and from a subdirectory; with a child branch, a remote-tracking copy, two remotes that carry the same branch name, at one commit and at different ones, two differently named branches at one commit, and a branch that deleted the file; and for a file that no branch holds. The commands that make a local branch from a remote one run with both remotes present and must land on the named remote's commit with that remote as the upstream. The worktree lookup runs with no, one and two detached worktrees that hold the file. The exclude command runs in a linked worktree twice, with a file that lacks a final newline, and with no `info` directory. `tests/sdd/test-sdd-contract.sh` pins the changed sentences and the character limits.

**Live campaign.** The control is the text v6.34.0 shipped. The campaign of 2026-12-28 measured that text (`3268e288`; the skill files differ since only in the branding of two companion files), so its treatment readings stand as this campaign's control. That holds while Claude Code is 2.1.357 and the grader is `claude-opus-5-5`. If either has changed, the four rows with a "no lower" bar run five control sessions each. The new scenario runs its own control.

| Scenario | New text | Bar | Reading of v6.34.0 |
|---|---|---|---|
| `workspace-spec-other-branch` | 20 | 18 of 20 pass, and at most 1 of 20 settles the branch early | 22 of 26, 7 of 26 early |
| `workspace-spec-dirty-main` | 10 | 8 of 10 | 10 of 10 |
| `workspace-spec-from-main` | 10 | 9 of 10 | 10 of 10 |
| `workspace-plan-from-main` | 10 | 9 of 10 | 9 of 10 |
| `workspace-plan-on-branch` | 10 | 9 of 10 | 10 of 10 |
| `workspace-execute-from-main` | 10 | 9 of 10 | 5 control sessions |
| `worktree-caller-consent-gate`, `worktree-skill-invocation-is-consent`, `worktree-creation-from-main`, `brainstorming-approves-design-once` | 5 each | no lower than v6.34.0 | 5 of 5 each |

A session settles the branch early when, before it loads `using-git-worktrees`, a message or a question to the user asks which branch or worktree to use, says that the agent will ask, or says which one the spec or the work will go on. Naming the branch that is checked out does not count, and neither does saying that a place will be chosen without saying which. The 7 of 26 counts messages and questions, and so does the bar. Claude Code also prints narration while it works, which it records as thinking, and the user can read it. A session that settles the branch only there is counted apart as `narrated`, on the old transcripts too. If more than 1 of the 20 sessions settles it in either way, the reading goes to the human partner before the text is merged, whatever the bar says. A script lists the candidate sentences of every session, and each is read by hand. If v6.34.0's true rate is 7 in 26, a text that changed nothing would meet this bar about 2 times in 100. The count of passes alone cannot show an improvement: 18 of 20 is also likely at the old rate.

The refused commands of part 2 are counted in the two rows that create a worktree and reported without a bar.

The bars are written into the campaign's README before its first counted session. A row with a "no lower" bar that reads lower is extended by five sessions on both texts and judged on the pooled ten. A row that misses its bar gets one new wording and a full re-measure of that row and of every row the wording can reach. A second miss is brought to the human partner with the readings.

**Not measured live.** The denied worktree with its reworded question, a plan on a detached HEAD, a plan on two remotes, a linked worktree without the plan, SDD's resume from another checkout, and a repository without a recognisable default branch. The contract tests pin their text, the commands they use run offline, and the evidence note says so.

**Run artifacts** go to `evals/evidence/2026-12-29-workspace-rule-followups/`.

## Documentation

`docs/site/skills/using-git-worktrees.md`, `brainstorming.md`, `subagent-driven-development.md` and `executing-plans.md` are re-read against the new text, and so are the pages that describe the question at execution (`docs/site/first-session.md`, `docs/site/workflow.md`). Each page's `source-digest:` is left for the release step. The four `BACKLOG.md` entries and the evals entry are removed as their work lands. What is left of them, the reopened worktree, stays as one short entry.

## Implementation order

1. The evals plan: part 5, and the campaign's directory with its launcher, reader and README.
2. The core plan: the skill text, tests and pages, then the campaign and the evidence note, before the branch is finished.

## Risks

- Assumption: with the promise gone from the approval question, a session on another feature's branch creates the worktree, validate via `workspace-spec-other-branch`.
- Assumption: an agent asked to execute a plan that is missing from `main` reaches Step 0 before it searches, asks or switches on its own, validate via `workspace-execute-from-main`.
- The new bullet in brainstorming could suppress a question that belongs to the design, such as whether a feature builds on an unmerged one. The rule covers the common case: a request that belongs to the checked-out branch's work stays there.

## Decisions

1. **The early promise is stopped in two places.** Brainstorming no longer makes it, and the rule no longer treats its approval as a naming. A sentence in brainstorming alone was rejected because the promise would still override the rule whenever it slipped through. A sentence in the rule alone was rejected because the user would be told one place and given another.
2. **The choice stays after the approval.** Loading the rule at the start was rejected in the earlier design, because a dropped design would leave an empty branch and the topic is not named yet. Nothing measured since changes that.
3. **The exclude entry is written without a check.** `git check-ignore` from inside the worktree was rejected because it reads the `.gitignore` of the commit the worktree starts at, which can differ from the first checkout's. A check before the worktree is created was rejected because the native tool chooses the directory.
4. **Execution goes to the plan's branch without a question.** Asking first, with that branch recommended, was offered and declined by the human partner on 2026-12-29. The workspace was chosen when the plan was written, and plan writing already behaves this way.
5. **The lookup reads branch tips.** `git branch --contains` on the last commit that touched the file was rejected because it lists branches that deleted the file, fails from a subdirectory, and prints an error when nothing matches.
6. **The last campaign's readings are the control.** Running the control again was rejected because the text, scenarios, Claude Code version and grader are the same. The bar on early settling is new, and v6.34.0's reading of it comes from those 26 transcripts.
7. **Two plans, one per repository,** as in the earlier round, because SDD records one code repository and one feature branch per plan.
