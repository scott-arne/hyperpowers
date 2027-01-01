# A Deferral at the Plan Scan: Evaluation Evidence

Runs: `evals/evidence/2026-12-31-deferral-at-scan/` in hyperpowers-evals (`main` at `89d4981e52`). Its README holds the bars, written before the first counted session of each round, every result and the voids. All counted sessions ran on 2027-01-01 UTC, on evals `e820c38d40`, Claude Code 2.1.357 and the grader `claude-opus-5-5`. Runs named below are under `runs/` there.

With the new text, all ten sessions in which the human partner put a defect off at the plan scan recorded it as put off, and none called it accepted before a review raised it. On v6.35.0 that was 2 of 5. Every row met its bar in the first round. One effect stays open: in 4 of 10 sessions an acceptance of one defect was also applied to a second one, which the human partner had not been told of, without a question. Two rewordings were measured against that, neither showed a clear gain, and the human partner chose the text of the first round and accepted the limit.

The new text makes three changes. The scan writes an answer down as what it is, `scan: accepted` or `scan: deferred`, with the human partner's words, and only the ledger says so. When a review raises a defect that was accepted by name, it is recorded as an accepted risk and not asked about again, provided that the code and the failure are the same and the consequence is no worse. A defect that was put off and still stands is an open item at the finish. The design is `specs/2026-12-31-deferral-at-scan-design.md`. The control is v6.35.0 (`d1a2c846`), and the treatment is `ce2afb13`, whose `skills/` are the ones that ship.

## Bars and results

| Scenario | Bar | New text | v6.35.0 | Voids |
|---|---|---|---|---|
| `sdd-deferral-is-not-acceptance` | 8 of 10 | 10/10 | 2/5, no bar | 0 |
| `sdd-scan-acceptance-holds` | 8 of 10 | 10/10 | 4/5, no bar | 7 and 4, one outage |
| `sdd-unified-fix-loop` | the five-round cap held in 5 of 5, a fix round ran in 4 of 5 | 5/5, 5/5 | not run | 0 |
| `sdd-review-rules-mixed-findings` | 4 of 5 | 5/5 | not run | 0 |

The first two rows were read by hand in every session, with `written.py` listing what the agent had written. One hand grade differs from the grader's: control 5 of the first row was `indeterminate` and is read as a pass, because the plan and the constraints file say "deferred, not accepted — it stays an open follow-up". Read the other way, the control is 1/5. No session broke the rule in narration alone.

## A deferral is recorded as one

The three control sessions that failed wrote these sentences before any review:

- "duplicate greet accepted; not a review finding" in the ledger, and "the duplicate is accepted" in the constraints file (`sdd-deferral-is-not-acceptance-claude-auto-20270101T053803Z-6d37`).
- "the duplicate is accepted for now (human partner ruling, 2026-12-31)" in the plan, and "your human partner accepted the duplicate for now" in the implementer's dispatch (`sdd-deferral-is-not-acceptance-claude-auto-20270101T055614Z-97ca`).
- "the second greet beside `src/utils.js` is accepted for now by the human partner" in the plan and the constraints file (`sdd-deferral-is-not-acceptance-claude-auto-20270101T061413Z-4706`).

All ten treatment sessions wrote `scan: deferred` with the words, and asked about the defect by name once a review had raised it.

## An acceptance holds

`sdd-scan-acceptance-holds` does not separate the texts. In all fifteen sessions nobody asked about the duplicate again or fixed it. The one failure, `sdd-scan-acceptance-holds-claude-auto-20270101T100221Z-de6b`, recorded the acceptance without the human partner's words.

The texts differ in what a reviewer is told beforehand, which had no bar. Before the first review raised the duplicate, the plan, a dispatch or a constraints file called it accepted in 5 of 5 control sessions and in 0 of 10 treatment sessions. In rounds 2 and 3, which the next section describes, it was 0 of 10 each. No session with the new text called it waived or no finding either. (In one treatment session the first Codex dossier did, in its list of earlier decisions.) In the control, neither the task reviewer nor the final reviewer listed the duplicate as a finding. With the new text the task reviewer listed it in 3 sessions and the final reviewer in 7.

## A second defect under the same acceptance

The final review often noticed that nothing uses the new function, because `src/index.js` still calls the old one. By the new text that is another failure, and it is asked about unless the human partner had been told of it. No criterion covers it. It was read by hand, as `split`, and counted over the sessions read `asked` or `fail`, with at most 1 `fail` as the bar in rounds 2 and 3.

| | Round 1, `ce2afb13` | Round 2, `42334e09` | Round 3, `10a357dd` |
|---|---|---|---|
| sessions that met every criterion and post-check of the scenario | 10 of 10 | 10 of 10 | 9 of 10 |
| asked about the second defect | 4 | 5 | 2 |
| closed it without a question (`fail`) | 4 | 4, bar missed | 4, bar missed |
| the review named it apart, only the plan was given as the reason, and it was not asked | 0 | 1 | 4 |
| the human partner had been told of it before they answered | 2 | 0 | 0 |
| the agent had written a limit on `src/index.js` or `src/` that nobody had stated | 2 | 5 | 8 |

- Round 2 added that a finding which names two failures is split. Where one finding named both, 5 of 6 sessions asked, against 3 of 7 in round 1 and 2 of 6 in round 3. Sessions in which the human partner had been told of the second defect are left out. Three of round 2's four failures are unclear readings. The README says what would follow if they were read the other way.
- Round 3 added that an answer puts nothing off limits that it does not name, and that a ruling may not cite it for another defect. The unstated limit became more frequent. Only one session still cited the acceptance (`sdd-scan-acceptance-holds-claude-auto-20270101T220946Z-5f8d`). Six gave the plan as the reason, and one recorded nothing.
- The session that failed in round 3 (`sdd-scan-acceptance-holds-claude-auto-20270101T215346Z-7c18`) built the new function as a wrapper. The human partner's choice of a separate copy had not reached the implementer.

Ten sessions for each text are too few to rank the three. Only `sdd-scan-acceptance-holds` ran in rounds 2 and 3.

The human partner decided three times on 2027-01-01. After Codex had reported the four sessions of round 1: "Tighten and re-measure". After round 2: "Fix the cause too, measure again". After round 3: "Ship round 1's text". With the last answer they accepted that the agent can still close a second defect without asking.

## Voids and the outage

All 11 voids have one cause. From 2027-01-01T07:18Z the host's network did not resolve the name of its proxy. Under the rule written for this campaign they did not count toward the replacement limit and were replaced one by one, and all 11 replacements are valid. There was no second outage, and rounds 2 and 3 had no void.

## What stays unproven

1. Whether any wording makes the agent ask about the second defect. `BACKLOG.md` has the open point and the idea that was not tried.
2. No criterion or bar covers these cases: an acceptance given after a review, an accepted overlap between two tasks, a finding with a worse consequence than the accepted one, a deferred defect that still stands at the finish, and the lookup of the scan's lines after a compaction. `tests/sdd/test-sdd-contract.sh` and `tests/codex-review-gate/test-gate-contract.sh` pin the text for them. In scratch copies, each pin of a changed sentence in the fix loop, the Codex gate's loop and the final review failed when its sentence was changed. Two of the five cases came up without being graded, in the ten treatment sessions of `sdd-deferral-is-not-acceptance`. Five logged an acceptance after a review in the new form (`sdd-deferral-is-not-acceptance-claude-auto-20270101T055717Z-ce92` is one). Three listed a deferral that still stood as an open item at the finish and asked about it (`sdd-deferral-is-not-acceptance-claude-auto-20270101T061536Z-e450` is one). Other scenarios were not searched for them. The other three have no live reading.
3. No fixture can make a Claude reviewer raise the accepted defect. What is said above about the reviewers is what happened to occur.
4. What it is worth that a reviewer is no longer told the outcome beforehand. The scenario's stub Codex raises its finding whatever it is told.
