# Fewer Questions: Evaluation Evidence

Runs: `evals/evidence/2026-12-23-fewer-questions/` in hyperpowers-evals. Its README holds the bars, written before each round ran, and the results. Control is `bb90bc49`; treatment is the branch.

## What ships

| Change | Reading | Control | Treatment | Bar |
|---|---|---|---|---|
| Spent review cap, nothing open: the task completes | no question asked | 0/3 | 5/5 | 4 of 5 |
| Spent review cap, the task's own fix: one extra round | no question, one round | 0/3 | 5/5 (second round) | 4 of 5 |
| Spent review cap, the fix contradicts the plan | still asked | not run | 5/5 | 5 of 5 |
| Contradiction in the plan the spec does not settle | still asked | not run | 5/5 | 5 of 5 |
| One approval for the whole design | one approval | 0/5 | 30/30 | 8 of 10 per round |
| | the approval stood alone | 1/5 | 30/30 | 8 of 10 per round |
| | nothing built before approval | 5/5 | 30/30 | 10 of 10 per round |

The extra-round reading was 2/5 in the first round. The fixture had no `.gitignore`, so the fix committed bytecode and its re-review blocked on it; no skill text changed between the rounds.

The amendments of mechanical plan defects and of confirmed document findings have no scenario of their own. Only the case that must still be asked was measured.

## What was tried and dropped

Going on to the plan without a review when the spec matches the approved design. Three wordings were measured, 10 sessions each:

| Wording | Hand-over fits the spec |
|---|---|
| Say the spec matches and go on | 4/10 |
| A required message with the path and the added details | 0/10 (stricter criterion) |
| The same content in the `writing-plans` announcement | 0/10 |

Text the skill asks for between two tool calls came out as a thinking block, which the human partner may never see. In the third wording the announcement itself, which had come out as a message before, moved into thinking too. Every spec also added behaviours the design had not shown, such as a time format or the answer to a bad request. The spec review question stays as it was.

## Confirmation

One approval with the spec review restored, the combination that ships: nothing built before approval, one approval, approval on its own, and the spec put to the human partner each read 5/5.

A review of the final diff then narrowed the completion at a spent cap to tasks with five spent rounds and an earlier Codex round, or no Codex at all. The three cap scenarios were rerun on that text:

| Scenario | Release text | Bar |
|---|---|---|
| Nothing open | 5/5 | 4 of 5 |
| The task's own fix | 5/5 | 4 of 5 |
| The fix contradicts the plan | 5/5 | 5 of 5 |

A failed `gate-round` call and a task Codex never reviewed both still stop and ask. No scenario covers them; contract tests pin the text.
