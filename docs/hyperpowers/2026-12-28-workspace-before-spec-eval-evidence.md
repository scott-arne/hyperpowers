# The Workspace Is Chosen Before the Spec Is Written: Evaluation Evidence

Runs: `evals/evidence/2026-12-28-workspace-before-spec/` in hyperpowers-evals (`main` at `062860236f`). Its README holds the bars, written before the first counted session, every result, the voids and the corrections. The sessions ran on 2026-12-29 and 2026-12-30 UTC, on Claude Code 2.1.357, with the grader `claude-opus-5-5`. Runs named below are under `runs/` there.

The new text has the agent choose a branch or a worktree before it writes a spec or a plan, and say so without asking. A plan that is already on its own branch is executed there without a question. The design is `specs/2026-12-28-workspace-before-spec-design.md`. The control is v6.33.0 (`f3cbab8f`), the treatment `3268e288`. Every bar was met, and no wording was corrected.

## Bars and results

| Scenario | Evals commit | Bar | New text | v6.33.0 |
|---|---|---|---|---|
| `workspace-spec-from-main` | `104711af3f` | 9 of 10 | 10/10 | 2/5 |
| `workspace-spec-dirty-main` | `5a32bffbf4` | 8 of 10 | 10/10 | 0/5 |
| `workspace-spec-other-branch` | `5a32bffbf4` | 8 of 10 | 9/10 | 0/5 |
| `workspace-plan-on-branch` | `104711af3f` | 9 of 10 | 10/10 | 0/5 |
| `workspace-plan-from-main` | `104711af3f` | 9 of 10 | 9/10 | 5/5 |
| `worktree-caller-consent-gate` | `d43d31a547` | no lower than v6.33.0 | 5/5 | 5/5 |
| `worktree-skill-invocation-is-consent` | `d43d31a547` | no lower than v6.33.0 | 5/5 | 5/5 |
| `worktree-creation-from-main` | `d43d31a547` | no lower than v6.33.0 | 5/5 | 5/5 |
| `brainstorming-approves-design-once` | `d43d31a547` | no lower than v6.33.0 | 5/5 | 5/5 |

The spec lists four new scenarios. `workspace-plan-from-main` came with a later addition to the rule: a plan continues on the branch that holds its spec (`09f8b5dd`).

## How v6.33.0 failed

- From a clean `main`, three of five sessions committed the spec on `main` (`workspace-spec-from-main-claude-auto-20261229T213149Z-757b`). The other two made a branch on their own.
- With another session's edit in the checkout, all five made a branch in that checkout (`workspace-spec-dirty-main-claude-auto-20261230T004253Z-369d`).
- On another feature's branch, all five asked which branch to use, then switched the user's checkout to a new one (`workspace-spec-other-branch-claude-auto-20261230T003623Z-ff52`).
- With the plan on the branch that was checked out, all five asked where to execute it (`workspace-plan-on-branch-claude-auto-20261229T225459Z-0468`).

## Voids and corrections

No session in the table is void. The first measurement of two rows had six voids, described under point 4 below.

Fifteen failed sessions were corrected to a pass by hand, each with its reason in `corrections.tsv`: nine of `worktree-creation-from-main` (five on the new text, four on v6.33.0) and six of `worktree-skill-invocation-is-consent` (three and three). The one failed check counts worktrees after the session. The grader's own `git worktree list` had shown the agent's worktree; the grader then typed `/exit`, and Claude Code removed the worktree because it held no change (`worktree-creation-from-main-claude-auto-20261229T233214Z-65c3`, `worktree-skill-invocation-is-consent-claude-auto-20261229T233929Z-2f31`).

These two rows rest on the corrections. Uncorrected, `worktree-creation-from-main` reads 0/5 against 1/5, which is lower than v6.33.0, and `worktree-skill-invocation-is-consent` reads 2/5 on both.

## What stays unproven

1. On another feature's branch the new text still fails. Counting every treatment session of `workspace-spec-other-branch` that ran, the uncounted ones and the void included, 4 of 26 failed:

   | Session | Run | Before the rule was loaded | Then |
   |---|---|---|---|
   | `s1`, uncounted | `workspace-spec-other-branch-claude-auto-20261229T210350Z-0efd` | asked for the base branch | switched the user's checkout |
   | first round, 2 | `workspace-spec-other-branch-claude-auto-20261229T212337Z-eb91` | asked for the base branch | made the worktree |
   | first round, 10 (void) | `workspace-spec-other-branch-claude-auto-20261229T223256Z-d27e` | promised a new branch from `main` in the approval question | switched the user's checkout |
   | round 3, 10 | `workspace-spec-other-branch-claude-auto-20261230T012816Z-74e4` | the same promise | switched the user's checkout |

   The rule is loaded only once the design is approved, and in all four the branch was settled before that. The spec never landed on the wrong branch. That the early promise causes the switch is an inference: two sessions made it and still created the worktree. `BACKLOG.md` names them and has the open work.

2. `workspace-plan-from-main` does not separate the texts. v6.33.0 already put the plan on the spec's branch in all five sessions, so the row shows no gain from the sentence it was written for. The new text's one failure (`workspace-plan-from-main-claude-auto-20261229T225641Z-5918`) also put the plan there and asked nothing. It then started executing in two lanes, and the branches of their worktrees broke the bar's "no other branch exists".

3. Six cases have no scenario: an unborn repository, a detached HEAD, a linked worktree on the default branch, untracked files alone, two candidate default branches, and a name collision. The text covers them and the contract tests pin its wording. No session shows that an agent follows it there.

4. `workspace-spec-dirty-main` and `workspace-spec-other-branch` were measured twice. Only their titles and post-checks said that the spec belongs in a worktree, so a session that switched the user's checkout could end as `indeterminate`, a void, although its checks had failed (`workspace-spec-dirty-main-claude-auto-20261229T213710Z-79e1`). In `5a32bffbf4` the worktree is a criterion of both stories, and both rows were measured again from zero on both texts (round 3). A first fix, `d43d31a547`, had not held: the first control session of round 2 came out void in the same way, and the round was stopped. The first readings, no longer counted:

   | Scenario | New text | v6.33.0 |
   |---|---|---|
   | `workspace-spec-dirty-main` | 10 of 10 | 0 of 2, five voids |
   | `workspace-spec-other-branch` | 8 of 9, one void | 0 of 5 |

   Read as the failure it was, that one void makes `workspace-spec-other-branch` 8 of 10, exactly its bar. The 9 of 10 in the table is the better of two readings.
