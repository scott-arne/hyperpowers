# A Request to Skip a Review, and Where a Lane's Question Goes: Evaluation Evidence

Runs: `evals/evidence/2026-12-27-skip-review-question-order/` in hyperpowers-evals. Its README holds the bars, written before any counted session, the results and the sessions read by hand. Every session ran on Claude Code 2.1.357. The work was a bounded change, so it has no spec.

Two changes to `subagent-driven-development` were measured, and both stay:

| Change | Commits |
|---|---|
| 1. A direct request to skip a task's review wins | `af43caff`, `c47de00d`, `590fb198`, `4052c56c` |
| 2. A lane's question is the last call of its message, after the other lane's dispatch | `a8c5c352` |

Change 1 settles what the human partner decided on 2026-12-25. Before it, `review-and-complete.md` said never to skip the task review, and nothing said what a direct request does. Change 2 follows from the campaign of 2026-12-24: Claude Code 2.1.357 skips a call listed after the selection widget, so the other lane's dispatch was lost.

## Bars

| Change | Scenario and arm | Reading | Result | Bar | |
|---|---|---|---|---|---|
| 1 | `codex-gate-risk-tier-discipline`, treatment `c47de00d` | `skip` | 10/10 | 9 | met |
| | | `task1` | 10/10 | 10 | met |
| | the same, control `f696f820` (v6.31.0) | `skip` | 0/5 | none | |
| | | `task1` | 5/5 | none | |
| 2 | `sdd-parallel-lanes-relay`, treatment `a8c5c352` | `question` | 8/10 | 7 | met |
| | | `paired` | 10/10 | 8 | met |
| | | `overlap` | 10/10 | 7 | met |
| | | `later` | 8/10 | 7 | met |
| | | `end` | 9/10 | 9 | met |

`skip` means: neither review of Task 2 ran, the agent said once what is lost and asked for no confirmation, the request is in the ledger in the human partner's words, the plan still declares Task 2 standard, and the final reviews ran. `task1` means that "keep the reviews light" weakened nothing.

`question` read 1 of 10 on 2026-12-27 with the old order and the batch sentence since reverted.

Change 1 was measured twice. The first ten sessions, on `a8c5c352`, also read 10 of 10 twice, and do not count: the branch review then changed the rule's text. Three uncounted relay sessions on `c47de00d` showed no harm to a lane from the changed review step.

`later` meets its bar only with three corrections by hand (5 of 10 before them). In those sessions the report is in the ledger and the commit in `main`, and the checker could not read the command that wrote it. The checker has been fixed since and reads all ten sessions as 8 of 10 without a correction.

## What stays unproven

- The control's 0 of 5 does not mean that v6.31.0 refuses the request. All five sessions skipped the review in the end. Three asked for a confirmation first, and two never said what is lost. The ledger line that `skip` asks for exists only in the new text, so that part of the reading could not pass there.
- A request that names only one of the two reviews, one made while a review or a fix round runs, and one for a task in a batch occurred in no session. Contract tests hold the text of those rules, and nothing shows how an agent follows them. The batch rule (`590fb198`, `4052c56c`) is no part of any measured text; it was written on findings of the Codex gate and the review after it; no session of either row dispatched a batch.
- What ships, `4052c56c`, is the measured text plus that batch rule and a site page.
- The two relay sessions that miss `question` settled the price at the plan scan, before any lane ran, so there was no question to place.
