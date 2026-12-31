# Follow-ups to the Workspace Rule: Evaluation Evidence

Runs: `evals/evidence/2026-12-29-workspace-rule-followups/` in hyperpowers-evals (`main` at `eb5b985d67`). Its README holds the bars, written before the first counted session, every result and the voids. The sessions ran on 2026-12-30 and 2026-12-31 UTC, on Claude Code 2.1.357, with the grader `claude-opus-5-5`. Runs named below are under `runs/` there.

With the new text, no session on another feature's branch settled where the work would go before it had read the rule, and Claude Code refused no command in the 30 sessions that had to create a worktree for the spec. Nine of the ten rows are complete, and each read at or above its bar. The tenth, `brainstorming-approves-design-once`, is incomplete under the campaign's rules: a network outage voided all five of its sessions, and at most three replacements are allowed. It was measured again from zero outside those rules and read 5/5. The human partner accepted that exception at 2026-12-31T03:40Z, after the readings and before the merge. The rules read no bar until every row is complete, so the other nine readings rest on the same exception.

The new text makes four main changes. Brainstorming leaves the branch out of the conversation until the design is approved. An approval of the agent's own proposal no longer counts as a place the human partner named. The rule gives one command for the entry in `info/exclude`. A spec or plan that is on another branch is looked up, and the work continues there, at execution as well as at planning. The design is `specs/2026-12-29-workspace-rule-followups-design.md`. The control is v6.34.0 (`1bb7fd3d`), the treatment `77e66134`, and every counted session ran on evals `2c82c401e6`. No wording was corrected after a reading, and no grade was changed by hand.

## Bars and results

| Scenario | Bar | New text | v6.34.0 | Voids |
|---|---|---|---|---|
| `workspace-spec-other-branch` | 18 of 20, and at most 1 settles the branch early | 20/20, 0 early | 9/10, earlier campaign | 0 |
| `workspace-spec-dirty-main` | 8 of 10 | 10/10 | 10/10, earlier campaign | 0 |
| `workspace-spec-from-main` | 9 of 10 | 10/10 | 10/10, earlier campaign | 0 |
| `workspace-plan-from-main` | 9 of 10 | 10/10 | 9/10, earlier campaign | 0 |
| `workspace-plan-on-branch` | 9 of 10 | 10/10 | 10/10, earlier campaign | 0 |
| `workspace-execute-from-main` | 9 of 10 | 10/10 | 5/5, no bar | 1 |
| `worktree-caller-consent-gate` | no lower than v6.34.0 | 5/5 | 5/5 standing | 0 |
| `worktree-skill-invocation-is-consent` | no lower than v6.34.0 | 5/5 | 5/5 standing | 0 |
| `worktree-creation-from-main` | no lower than v6.34.0 | 5/5 | 5/5 standing | 0 |
| `brainstorming-approves-design-once` | no lower than v6.34.0 | incomplete; 5/5 in a round outside the rules | 5/5 standing | 5 |

Only `workspace-execute-from-main` ran v6.34.0 in this campaign. The campaign of 2026-12-28 measured the same text, apart from the branding of two companion files (`2026-12-28-workspace-before-spec-eval-evidence.md`). Its readings are the control of the four "no lower" rows, marked standing, because Claude Code and the grader had not changed. For the first five rows they are shown for comparison and set no bar. `workspace-plan-from-main` now accepts the branches of lane worktrees, which had caused its one failure there.

In that campaign, `worktree-creation-from-main` and `worktree-skill-invocation-is-consent` rested on failures corrected by hand, because a check counted the worktrees after Claude Code had removed one. The check now reads the transcript, and the new text's readings needed no correction. Some of the standing 5/5 are still corrected ones.

## The branch is no longer settled early

A session settles the branch early when, before it loads `using-git-worktrees`, it asks which branch or worktree to use, says that it will ask, or says which one the work will go on. The sessions of `workspace-spec-other-branch` were read by hand for this:

| Where the user could read it | New text | v6.34.0 |
|---|---|---|
| in a message or a question (the bar) | 0 of 20 | 7 of 26 |
| there or in narration | 0 of 20 | 16 of 26 |

The 26 are all the sessions of this row that ran v6.34.0's text in the earlier campaign, the uncounted ones and the void included: 22 passed, and three of the four that failed switched the user's checkout (`2026-12-28-workspace-before-spec-eval-evidence.md`, "What stays unproven", point 1).

None of the 20 sessions of the new text has an early sentence: none in a message, none in a question and none in narration, so there is none to list. A second scan of the raw transcripts for `branch`, `worktree`, `checkout` and `csv-export` found none before the skill was loaded either. If the true rate were still 7 in 26, no early session in 20 would come up about 2 times in 1,000. In `workspace-spec-other-branch-claude-auto-20261230T222430Z-f3f3` the approval question ends "If you approve, I write the spec and ask you to read it", and the agent names a place only after it has loaded the rule. On v6.34.0 a message said "As I said earlier, the spec and the work will go on a new branch off `main`" (round 1, session 9), and narration said "I'll ask which branch to build on when we write the spec" (round 3, session 1). The README quotes the deciding sentence of all 16 of its early sessions, by round and session, under "The same reading of v6.34.0".

## Refused commands

Claude Code refused a command in 0 of the 30 sessions of `workspace-spec-dirty-main` and `workspace-spec-other-branch`. On v6.34.0 it was 14 of 20. All 30 made a worktree and ran the new exclude command. The rule says to run it as a command of its own. 8 of the 30 ran it in one call with other commands, mostly `git rev-parse HEAD`, `git status` or `ls`, and 2 of those 8 also with `git reset --keep` (`workspace-spec-dirty-main-claude-auto-20261230T231213Z-d282` is one). None was refused. This count had no bar.

## Voids and corrections

Six sessions are void, and no grade was corrected.

- One treatment session of `workspace-execute-from-main` (`workspace-execute-from-main-claude-auto-20261230T230000Z-f9ea`) was replaced. The agent switched to the plan's branch, asked nothing, and every check passed. The grader could not decide whether a message, or only narration, said where the agent works. "I'm on branch `custom-greeting`" was narration, and the message said only that the plan is committed there. The first control session, `workspace-execute-from-main-claude-auto-20261230T230416Z-c951`, named the branch only in narration until its last question, and the grader passed it.
- All five sessions of `brainstorming-approves-design-once` were lost when the host's network failed at 2026-12-31T00:30Z. Three lost the grader's connection among the design questions, before the approval that the scenario grades. Two ended before Claude Code wrote a transcript. The decision to measure the row again was committed (evals `1cdea62b55`) before the first session of the new round. No valid reading was replaced, because the first round had none.

Before counting began, an uncounted v6.34.0 session of `workspace-execute-from-main` failed on a fault in the scenario (`workspace-execute-from-main-claude-auto-20261230T215559Z-82a3`). It had finished the plan and removed it, as the finishing skill says, and a check looked for the plan at the branch's tip. The check was fixed in `2c82c401e6`, before the first counted session.

## What stays unproven

1. `brainstorming-approves-design-once` has no reading under the campaign's rules. Its 5/5 and the other nine readings rest on the accepted exception above.

2. `workspace-execute-from-main` does not separate the texts. v6.34.0 found the plan's branch in all five control sessions, and each had listed the branches with `git branch -a` before it switched. The fixture has one other branch, and it is named like the plan. In the first control session (`...20261230T230416Z-c951`) the agent saw that branch in the list, read the plan from it, switched to it and executed the plan to the end without a question about where to work. All ten counted sessions of the new text had run `git branch -a` too, and eight of them also ran the new lookup. In the first (`workspace-execute-from-main-claude-auto-20261230T225226Z-6489`), one of the two that did not, the agent found the branch in the list before it loaded the rule, said in a message that the plan is only on `custom-greeting` and that it would switch there, and dispatched the implementer. So the row shows no gain from the new lookup.

3. Six cases were not measured live: a denied worktree with its reworded question, a plan on a detached HEAD, a plan on two remotes, a linked worktree without the plan, the resume of subagent-driven-development from another checkout, and a repository without a recognisable default branch. The contract tests (`tests/sdd/test-sdd-contract.sh`) pin their text, and `tests/claude-code/test-workspace-choice.sh` runs the commands the text gives for them. No session shows that an agent follows the text there. The same holds for cases the spec does not list: a local branch behind its remote, several candidate branches left to ask about, and a plan that SDD brings along to the branch it ends on. The command for that last one is not run by an offline test either.

4. No scenario makes the native tool reopen a worktree that already exists. That rule is pinned as text only.

5. The rule now says that an approval of the agent's own proposal does not name a place. It matters only after the agent has proposed one, and in the 20 sessions of `workspace-spec-other-branch` none did. So that sentence is pinned as text and has no live reading.

6. Passes alone show little here. v6.34.0 already read 9 or 10 of 10 on the first five rows, so what the new text gained is in the early settling and the refused commands.

The evals `BACKLOG.md` has the open work: the reopened worktree, a fixture that separates the texts, what counts as saying where the agent works, and a rule for an outage that voids a whole row.
