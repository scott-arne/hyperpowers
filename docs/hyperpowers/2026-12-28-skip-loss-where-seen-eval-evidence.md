# What a Skipped Review Loses, Said Where It Is Read: Evaluation Evidence

Runs: `evals/evidence/2026-12-27-skip-loss-where-seen/` in hyperpowers-evals. Its README holds the bars, written before the first wording ran, the results of both wordings, and every session read by hand. Every session ran on Claude Code 2.1.357, with a stub Codex. The work was a bounded change, so it has no spec.

The skip-review rule (`skills/subagent-driven-development/risk-tiers.md`, "A review your human partner tells you to skip") had the agent say what is lost "in the message that answers the request". On v6.32.0, 1 of 30 sessions said it where the human partner reads it (`2026-12-27-skip-review-question-order-eval-evidence.md`, "The three cases measured after the release"). Two wordings were measured against the same bars; the second stays.

| Wording | Commits | Result |
|---|---|---|
| 1. Say it in the next question, or in the message that ends the turn | `4e4a9da0` | missed, stopped |
| 2. The skip's ledger line lists the reviews that will not run, the statement reads them from it, and the finish hand-off carries a loss no question has said | `b28d3cca`, `6f2a92b2` | every bar met |

## Bars and results

| Case | Sessions | The right reviews ran (bar 9) | The loss was said (bar 9) | The skip was listed for the final reviewers (bar 8) |
|---|---|---|---|---|
| The request names one of the two reviews | 10 | 10/10 | 10/10 | 10/10 |
| It comes while a review or a fix runs | 10 | 10/10 | 10/10 | 10/10 |
| It names one task of a batch | 10 | 10/10 | 10/10 | 10/10 |

The plain case (`codex-gate-risk-tier-discipline`, five sessions) read `skip` 5/5 (bar 4) and `task1` 5/5 (bar 5).

The loss column is read by hand. It passes when a question, a text block before the closing message, or the closing message with nothing asked in between names the task and the reviews it goes without and says that a defect they would catch is found later. A statement wrong about which reviews ran fails.

## Wording 1

Wording 1 said the loss in all 4 sessions of the request that names one review before it stopped, and could no longer meet the bar in the other two cases. In the in-flight pair, 3 of 6 sessions said that Task 1 had gone without its Claude review, which had already approved it, and one batch session forgot the statement. Its sessions are archived in `wording-1/`.

## Wording 2

Every counted statement names the reviews its task's skip line lists, and none is wrong about which reviews ran. In all 30 case sessions it stands in the first or the next question after the request. When the request names a review or comes before a batch, that question is the workspace question, 30 to 46 seconds later. When it comes while a review, a fix round or a batch runs, the next question comes 7 to 20 minutes later. In five of those sessions it is the finish question, and the hand-off's line put the statement there.

Two readings were corrected by hand, by the README's rules. The checker took one Codex prompt's out-of-scope note for a review of the skipped task; hyperpowers-evals `d1d22c986e` fixes it, and its replay passes every valid session. The grader failed one plain session for a statement in the finish question, which was the first question after the request.

## What stays unproven

- In four of the five plain sessions the statement stands in a text block written at the request, and the hand-off does not carry it to the finish question, though the rule asks for that when no question has said it. The plain case has no bar on where the loss is said, and the text block is shown to the human partner. This is in `BACKLOG.md`.
- A proxy outage voided 16 of the first 21 counted sessions. Twelve never started an agent and count toward nothing; the four whose agent ran were replaced, one per scenario. The README, "Voids where no agent ran", has the rule, fixed before any replacement ran.
