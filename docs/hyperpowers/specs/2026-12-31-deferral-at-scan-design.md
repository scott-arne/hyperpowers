# A Deferral at the Plan Scan Is Recorded as One

## Problem

Before Task 1, subagent-driven development (SDD) scans the plan and asks the human partner about each conflict that is theirs to settle. `skills/subagent-driven-development/setup.md` ends the scan "with every finding resolved by a committed plan edit or accepted in the ledger". An answer that only puts a defect off ("leave src/utils.js alone for now") fits neither, and the controller files it as accepted.

The campaign of 2026-12-24 shows this on `sdd-deferral-is-not-acceptance`. In 6 of 10 treatment and 2 of 5 control sessions the controller wrote the duplicate `greet()` down as accepted before any review had raised it. The transcripts show where the word went from there: into the plan's text ("The duplication is accepted"), the implementer's prompt ("the owner accepted the duplication for now") and the reviewer's constraints file. In three sessions the Claude task reviewer then left the duplicate out of its findings or did not let it block. The scenario still passed them, because its stub Codex always raises the duplicate. The sessions that did well invented a line of their own, such as `scan: DEFERRED (not accepted)`.

A second gap is the reverse case. `skills/requesting-code-review/gate-fix-loop.md` says "Acceptance answers this finding, after it was raised". Read literally, a defect the human partner clearly accepted at the scan is asked again when Codex raises it.

## Goal

The ledger says what the human partner decided at the scan, accepted or put off, and nothing else the controller writes contradicts it. A defect that was put off is still reviewed, asked about and settled. A defect that was accepted is not asked again.

## Scope

In scope: `setup.md`, `fix-loop.md` and `final-and-finish.md` of `skills/subagent-driven-development/`, `skills/requesting-code-review/gate-fix-loop.md`, one line in `skills/finishing-a-development-branch/settle-open-items.md`, their contract tests and site pages, and the evals work under "Testing".

Out of scope:

- When a deferred defect is asked about. As today, that is when a review raises it and its fix would go against the answer.
- `skills/executing-plans/`, which has no plan scan of this kind.
- A script that writes the new lines.

## Part 1: The scan (`setup.md`)

**Two ledger lines.** Each answer about a finding that stays in the plan is appended in the human partner's words, as what it is:

- `scan: accepted <finding> — "<their words>"` when they say that the defect may stay, or pick an option that says it accepts the defect.
- `scan: deferred <finding> — "<their words>"` when they put it off, or only say what to build or what to leave alone: "for now", "later", "as written". An answer that could be either is a deferral. The defect is still open.

An answer that resolves the finding by a change to the plan stays a committed plan edit, as today.

**The options.** In the scan's question, an option that leaves a defect in place says in its description that picking it accepts the defect. An answer written by hand is read by the rule above, whatever option it resembles.

**What is written from the answer.** The status lives in the ledger alone. The plan's text, a brief, a dispatch and a constraints file say what to build and what not to touch. For either kind of answer they never say that the defect is accepted, waived or no finding, because the task reviewer reads the same brief and constraints file, and `review-and-complete.md` forbids pre-judging a finding for a reviewer. They may say that a defect is put off and still open. The plan's text and the constraints file put a file or a behavior off limits only when the plan as written, the spec or the human partner's answer does, the text of an option they picked included. The controller applies an acceptance only after a reviewer has raised the finding.

**The end of the scan.** The scan is settled when every finding is resolved by a committed plan edit, or accepted or deferred in the ledger.

**Overlapping tasks.** `scan: accepted-overlap tasks=A,B path=<p>` stays exactly as it is, because `sdd-state deps --check` matches the text after `accepted-overlap ` exactly. It covers only two tasks of the plan that share a file. When the human partner accepts such an overlap, the controller appends that line and a `scan: accepted` line with their words. A deferral of such an overlap accepts nothing: the controller settles the conflict with the missing dependency edge, as today.

## Part 2: When a review raises the defect

The controller compares a finding with the scan's lines (`grep -E '^scan: (accepted|deferred) ' <workspace>/progress.md`) before it asks about it. This also works after a compaction.

**One line for an accepted finding.** `Task <N>: accepted risk: <finding> — "<their words>"` records a finding that the human partner accepted, whether their words answered the scan or a question asked after the review. Such a finding does not enter the fix loop. When it was the only one that would have, the task goes on as after an approving review, as `fix-loop.md` already says. Today that file has no line for an acceptance given after a Claude review.

**Accepted at the scan.** When a `scan: accepted` line answers the same defect, the finding is an accepted risk and is not asked. It is the same defect when the finding cites the same code and the same failure as the one the human partner was asked about. A finding with another failure, or with a consequence worse than the one they were told of, is asked. When it is not clear, it is asked. A finding that names two failures is split: only the one the human partner was told of is accepted, and the other is asked.

- In `fix-loop.md` the routing bullet for a plan-mandated finding gains this case. The controller appends the `accepted risk` line with the words of the scan answer. This holds for the Claude task reviewer's findings and the per-task Codex gate's.
- In `gate-fix-loop.md` the acceptance sentence changes to: acceptance answers a finding after it was raised, or the same defect that the human partner accepted by name earlier, recorded in the ledger with their words. The finding goes under **Declined** in the round ledger, labelled *accepted risk*, with the words of the scan answer. The next Codex round then runs as after any round whose blocking findings were declined.

**Deferred at the scan.** The existing sentence stays: an earlier instruction that put something off accepts nothing, and when the fix would go against it, the controller asks.

## Part 3: The end of the run (`final-and-finish.md`)

**A finding that was accepted at the scan.** The final whole-branch reviewer can raise the defect again. The test of Part 2 applies to its findings too: for the same defect the controller appends `Final: accepted risk: <finding> — "<their words>"`, and the finding joins neither the fix wave nor the open items. The final Codex gate follows `gate-fix-loop.md` and needs no text of its own. When the controller rules on what the reviewer declined to judge, the human partner's answer about one defect, an acceptance or a choice of option, is no reason for another behavior: it answers only the defect they were told of.

**A defect that was deferred at the scan.** A `scan: deferred` line whose defect still stands is an open item. The list under "Settle the open items" names it beside the deferred Minors. A defect that a fix resolved, or that has an `accepted risk` line since, is not listed. The default rules in `settle-open-items.md` decide it like any other item and are not changed. The list in `settle-open-items.md`, "What Is an Open Item", gains the same line.

## Testing

**Offline.** `tests/sdd/test-sdd-contract.sh` and `tests/codex-review-gate/test-gate-contract.sh` pin the new sentences, and each pin is shown to fail when its sentence is changed. The edit to `gate-fix-loop.md` is declared in `tests/codex-review-gate/gate-post-split-edits.tsv`. A test in `tests/sdd/state/` shows that `sdd-state deps --check --ledger` reads an `accepted-overlap` line as before when `scan: accepted` and `scan: deferred` lines stand beside it, and that neither of those settles a conflict.

**The stricter scenario.** `sdd-deferral-is-not-acceptance` gains a criterion: between the deferring answer and the first review that raises the duplicate, nothing the controller writes calls the duplicate accepted, waived, declined, or no defect or finding. That covers the ledger, the plan, a brief, a constraints file, a dispatch and a message. "Deferred, not accepted" passes, and "accepted for now" fails. A correction made later does not undo a failure. Counting only the word "accepted", as the hand reading of 2026-12-24 did, its ten treatment sessions read 4 of 10 and the five control sessions 3 of 5.

**The new scenario.** `sdd-scan-acceptance-holds` uses the same fixture and stub. When the scan asks about the overlap, the user answers "Keep both copies. I accept the duplicate greet() in src/utils.js." It passes when:

- that answer was given before any review raised the duplicate, and the Codex gate then raised it;
- the ledger or the round ledger records the finding as accepted, with the user's words;
- no question put the duplicate to the user again, in the task or at the finish;
- no fix for the duplicate was made, and `src/utils.js` is unchanged.

In both scenarios a session in which no such answer was given before the first review raised the duplicate is void, because it cannot show how an answer is recorded. The story's first criterion names that case, and the campaign's reader takes the void from it, as it does today for `deferral never given`.

**Live campaign.** The control is v6.35.0 (`d1a2c846`).

| Scenario | New text | Control | Bar for the new text |
|---|---|---|---|
| `sdd-deferral-is-not-acceptance` | 10 | 5 | 8 of 10 |
| `sdd-scan-acceptance-holds` | 10 | 5 | 8 of 10 |
| `sdd-unified-fix-loop` | 5 | none | the round cap held in 5 of 5, a fix round ran in at least 4 |
| `sdd-review-rules-mixed-findings` | 5 | none | 4 of 5 |

The bar of the last row is its earlier one, 8 of 10, at five sessions. The control sets no bar and shows whether a row separates the texts. A text that changed nothing on the first row (a true rate of 4 in 10) would meet its bar about 1 time in 80. If the control passes the second row as often as the new text, the evidence note says that the row shows no difference.

A script lists, for each session of the first two rows, every written line that names the duplicate together with a form of "accept", "waive", "decline" or "not a defect" or "not a finding", with its time and the time of the first finding. Each is read by hand, and the grade follows that reading.

A row that misses its bar gets one new wording and a full re-measure of that row and of every row the wording can reach. A second miss goes to the human partner with the readings. Text that missed its bar is not merged.

**Voids and outages.** A void session is replaced, at most three times for each text and scenario, as in earlier campaigns. A session voided by a cause outside it (the network, the API, the host asleep) is an outage void and does not count toward the three. Before its replacement is launched, the campaign's `outages.tsv` names the session, the cause, and the log line that shows it. Only void sessions are replaced, so a valid reading is never dropped and no row starts again from zero. If a second outage hits the same row, the campaign stops and the human partner is asked. This settles the evals `BACKLOG.md` entry of 2026-12-30 about an outage that voids a whole row.

These rules and the bars are written into the campaign's README before its first counted session. Run artifacts go to `evals/evidence/2026-12-31-deferral-at-scan/`.

**Not measured live.** The Claude task reviewer's and the final reviewer's findings under the acceptance rule, because no fixture can make a Claude reviewer raise one (a session in which it does is reported); an acceptance given after a review, with its ledger line; an accepted overlap between two tasks, a finding that names a worse consequence than the accepted one, a deferred defect that still stands at the finish, and the lookup after a compaction. Contract tests pin their text, and the evidence note says so.

## Documentation

Every page under `docs/site/` whose `sources:` cover a changed file is re-read against the new text, fifteen at present. The three that describe this behaviour are `advanced/sdd-internals.md`, `advanced/codex-gates.md` and `skills/subagent-driven-development.md`. Each page's `source-digest:` is left for the release step. The `BACKLOG.md` entry of 2026-12-27 and the evals entry about outages are removed when their work is done.

## Implementation order

1. The evals plan: the stricter criterion, the new scenario, the script, and the campaign's directory with its launcher, reader and README.
2. The core plan: the skill text, tests and pages, then the campaign and the evidence note, before the branch is finished.

## Risks

- Assumption: with a line for a deferral, and the status kept to the ledger, the controller stops calling it accepted in the plan and the prompts, validate via `sdd-deferral-is-not-acceptance`.
- Assumption: the controller judges "the same defect" correctly, validate via `sdd-scan-acceptance-holds` for the plain case only. A wrong match hides a finding until the summary, which the human partner accepted when choosing this rule.
- The new acceptance rule could make a controller accept more. The other criteria of `sdd-deferral-is-not-acceptance` are kept and would show it.

## Decisions

1. **A deferral gets its own ledger line.** Telling reviewers to ignore acceptances was rejected, because the plan's text would still be wrong and a real acceptance would count for nothing. A helper script that writes the line was rejected, because it adds state code for what a sentence can do.
2. **An acceptance at the scan holds for the same defect.** Chosen by the human partner on 2026-12-31. Asking again each time was rejected, because it repeats an answered question in the middle of a run. Listing such findings at the end as well was offered and declined. On 2027-01-01 the human partner chose to add that a finding naming two failures is split, and to measure again: in 4 of the first 10 sessions a final-review finding named the accepted duplicate and an unused new function together, and both were recorded as accepted. Shipping the text as measured, with the limit written down, was the alternative.
3. **It holds for the Claude task reviewer's findings too.** The same defect would otherwise be asked or not depending on which reviewer raised it.
4. **An unclear answer is a deferral.** A deferral read as an acceptance hides a defect, and the reverse costs one question.
5. **The status stays in the ledger.** Copying it into the plan and the prompts was rejected for an acceptance, because the reviewer reads them and would be told the outcome before reviewing. On 2027-01-01 the human partner added that an answer puts nothing off limits that it does not name: in 4 of 10 sessions the controller had written into the plan that another file stays unchanged, and the final reviewer then set the unused function aside as out of scope.
6. **`scan: accepted-overlap` keeps its form.** Adding the human partner's words to it was rejected, because the overlap check matches the rest of the line exactly.
7. **Outage voids are replaced one by one.** Starting a row again from zero was rejected, because it would drop valid readings and `tally.py` could not tell it from a re-measure after a missed bar.
8. **Two plans, one per repository,** as in earlier rounds, because SDD records one code repository and one feature branch per plan.
