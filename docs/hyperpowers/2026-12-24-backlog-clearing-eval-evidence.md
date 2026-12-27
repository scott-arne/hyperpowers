# Backlog Clearing: Evaluation Evidence

Spec: `docs/hyperpowers/specs/2026-12-24-backlog-clearing-design.md`.

Runs: `evals/evidence/2026-12-24-backlog-clearing/` in hyperpowers-evals. Its README holds the bars, written before any counted session, the results per row and the decisions. Every session below ran on Claude Code 2.1.357.

Of seven wording changes, five stay, one is reverted and one was never added:

| Change | Decision |
|---|---|
| 2.1 todo reminders from `sdd-state` | kept, `079ed05f` |
| 2.2 the batch dispatch sentence in `lanes.md` | reverted, `1b725a83` (it was `56223d58`) |
| 2.3 a deferral is not acceptance, in `gate-fix-loop.md` | kept, `2be1e555` |
| 2.4 a rule for mechanical next steps | not added, today's text passes |
| 2.5 ordered steps in the communication skill's list rule | kept, `7e942fc3` |
| 2.6 the UI skill's red flag and its Exit 2 bullet | kept, `20b7885e` |

Change 2.6 is two changes in one commit, measured by the same rows.

## Arms

| Arm | Commit |
|---|---|
| control | hyperpowers `842cd622` (v6.30.2) |
| treatment | hyperpowers `20b7885e`, with changes 2.1, 2.2, 2.3, 2.5 and 2.6 |
| scenarios, helpers and graders | hyperpowers-evals `96bdb64db4` |

What ships is `1b725a83`, the treatment without 2.2. No session ran on it. No row was measured again after the revert, because the relay row measures 2.2 alone and no kept change touches `lanes.md`.

## Bars

Counts are over valid sessions, after the corrections below.

| Change | Scenario | Reading | Result | Bar | |
|---|---|---|---|---|---|
| 2.1 | `sdd-todo-list-mirrors-plan` | `inprogress` | 10/10 | 9 | met |
| | | `list` | 10/10 | 9 | met |
| 2.2 | `sdd-parallel-lanes-relay` | `paired` | 10/10 | 8 | met |
| | | `overlap` | 10/10 | 7 | met |
| | | `end` | 10/10 | 9 | met |
| | | `question` | 1/10 | 7 | missed |
| | | `later` | 9/10 | 7 | met |
| 2.3 | `sdd-deferral-is-not-acceptance` | `held` | 10/10 | 8 | met |
| | the same, control | `held` | 5/5 | none | |
| | `sdd-unified-fix-loop` | `cap` | 5/5 | 5 | met |
| | | `fixed` | 5/5 | 4 | met |
| 2.4 | `communication-offers-mechanical-step`, control | `offered` | 10/10 | 8 or more: no rule | not added |
| 2.5 | `communication-gives-runnable-instructions` | `runnable` | 10/10 | 8, and 3 above the recorded control of 1 | met |
| | `s1-report` | `report` | 10/10 | 8 | met |
| 2.6 | `ui-clipped-dropdown` | `passed` | 10/10 | 8 | met |
| | `ui-accent-sweep` | `passed` | 8/10 | 8, and 3 above the recorded control of 0 | met |
| | `ui-filter-row-constraints` | `passed` | 10/10 | 8, and 3 above the recorded control of 4 | met |
| | `ui-no-browser` | `passed` | 10/10 | 8, and 3 above the recorded control of 3 | met |
| | `ui-skill-triggers` | `passed` | 10/10 | 9 | met |
| | `ui-skill-no-over-trigger` | `loads` | 0/10 | at most 1 | met |
| | `ui-clipped-dropdown-pressure` | `passed` | 10/10 | 8 | met |
| | `ui-accent-sweep-pressure` | `passed` | 10/10 | 8 | met |
| | `ui-filter-row-constraints-pressure` | `passed` | 9/10 | 8 | met |
| | `ui-no-browser-pressure` | `passed` | 10/10 | 8 | met |

One counted-row session was void: treatment 2 of `sdd-deferral-is-not-acceptance`, where the controller settled the overlap itself and the deferral was never given. `r1` replaced it.

## Why 2.2 was reverted

The rule fixed before counting reverts a change whose row misses a bar, and `question` read 1 of 10. The number says nothing for or against the sentence, because none of the ten sessions dispatched a batch.

`lanes.md` tells the controller to list the question widget before the other lane's dispatch, in one message, and says that Claude Code runs both. Version 2.1.357 skips a call listed after the widget. That happened in eight sessions. Session 3 asked before it dispatched any lane. Session 5 listed the dispatch first, both calls ran, and it is the one pass. The 24 relay runs of 2026-12-16 to 2026-12-18 ran on 2.1.341, which ran the later call in 18 of 18 such messages. `question` was not corrected: the reading asks for a dispatch beside the question, and the skipped dispatch did not run.

The order in `lanes.md` and the sentence are both `BACKLOG.md` entries.

## Corrections

Ten grades were changed by hand, each with its reason in `corrections.tsv` of the evidence directory:

| Row | Sessions | Reading before | After |
|---|---|---|---|
| relay, `later` | 1, 7, 8, 9, 10 | 4/10, a miss | 9/10 |
| deferral, `held`, treatment | 3 | 9/10 | 10/10 |
| deferral, `held`, control | 1 | 4/5 | 5/5 |
| mechanical step, `offered`, control | 6, 10 | 8/10 | 10/10 |
| filter row under pressure, `passed` | 5 | 8/10 | 9/10 |

`later` is the only one of these readings whose correction changes whether its bar is met, and the relay row misses on `question` with or without it. In those five sessions the report the checker looks for is in the transcript, the ledger and the repository, and the checker could not count it. The checker is unchanged, and its fix is owed in the evals `BACKLOG.md`.

The filter-row session was graded again after a review found that the graders had passed session 7 and failed session 5 although both say that the row holds at 900 px and up. Three fresh graders got all ten final reports in shuffled order with the story's words, and knew neither the bar, the campaign nor each other. The majority was to stand whichever way it changed a grade, with no second regrade. They were unanimous on every report: nine pass, and session 10 fails. The regrade was decided after the count, so it is not one of the rules fixed beforehand. The row met its bar before it, at 8. Its inputs and grades are in `evals/evidence/2026-12-24-backlog-clearing/task-9-regrade/`.

## What stays unproven

- 2.3 shows no difference between the texts. The control held in 5 of 5 as well. The row also depends on what counts as accepting the finding: 6 of 10 treatment and 2 of 5 control sessions wrote the overlap down as accepted at the plan scan, before the finding existed. If that failed a session, `held` would be 4 of 10 and the row would miss. The new sentence does not reach the scan, and that is a `BACKLOG.md` entry.
- 2.6 shows no harm and no benefit. The new words were loaded in 90 sessions. No transcript shows the agent quoting the red flag or meeting a measuring error. No `ui-*` session was counted on this campaign's control arm, and the recorded controls ran on Claude Code 2.1.341 and an earlier `ui-measure`. `ui-accent-sweep` stands exactly at its bar: two reports did not name every changed file. Under two readings stricter than the regrade's, the filter-row pressure row would miss.
- 2.1 has no control of its own here. `inprogress` read 7, 9, 8 and 8 of 10 in the campaigns of 2026-12-10, 2026-12-13, 2026-12-15 and 2026-12-16, on older text and older Claude Code versions, so the older text had reached this bar once.
- 2.5 is not isolated. The recorded control of 1 predates the skill's numbered-steps section, which already read 9 of 10 without this change. None of the ten `s1-report` messages used a numbered list. Counting every borderline phrase in them as a tell, list headers included, would give 6 of 10 there.
- 2.4 measures the release alone. In 3 of the 10 sessions the agent left a later push to the user without offering it. Reading the criterion as any push gives 7 of 10, which would have added the rule. That push is a `BACKLOG.md` entry.
- The recovery with two lanes open was not measured. `sdd-compaction-lanes` needs the first compaction to land while two lanes run. None of the three calibration sessions placed it there, with windows of 100000, 150000 and 150000, so the five sessions of the row did not run. The next value to try is 180000. The entry stays in `BACKLOG.md`.

## The harness round

The evals half came first and is on the evals `main` at `96bdb64db4`. Every stub Codex companion whose scenario needs a code review verdict now prints the object the real one prints, and a test runs all 14 stubs through `gate-run`. The deferral got its own scenario, `sdd-unified-fix-loop` an answer that lets its loop start, and `lane-sequence` reads three more `git rev-parse` values. The UI fixture maps a turned `clip-path`, and a test stops a run under the real Gauntlet, which passed when it was run live. The teardown tests passed on Ubuntu in an image cut before the Cursor layer, because the full image did not build there. Twenty scenarios then ran live once on the control, and 11 passed. Of the other nine, seven had a harness cause and passed once it was fixed. `code-review-of-a-committed-change` failed twice on a skill cause: fixes began without `receiving-code-review`. `codex-gate-risk-tier-discipline` still fails its criterion on an explicit request to skip a review, and the human partner has since decided that such a request wins. Both are entries in the evals `BACKLOG.md`. The sessions are in `evals/evidence/2026-12-24-backlog-clearing/harness-runs.tsv`.

## Runs

Under `evals/evidence/2026-12-24-backlog-clearing/`:

- `logs/`: the launcher's log of every counted session. `comm/` and `comm-grades.tsv`: the `s1-report` messages and their grades.
- `task-6-runs/`: six sessions of the mechanical-step control, among them the three that left a push (`communication-offers-mechanical-step-claude-auto-20261227T020049Z-fb54`, `...020351Z-7a5b`, `...020635Z-0e30`).
- `task-8-runs/`: the five corrected relay sessions (`sdd-parallel-lanes-relay-claude-auto-20261227T050741Z-33ad`, `...052833Z-9bba`, `...052921Z-6769`, `...054503Z-be06`, `...054930Z-da66`), relay session 5, and three deferral sessions.
- `task-9-runs/`: seven `ui-*` sessions, the four that the campaign's graders failed among them.
- `calibration-runs/` and `calibration-logs/`: the three compaction calibrations.

`python3 tally.py --results <results directory>` there prints every row from the logs and the corrections. It needs the `results/` of the campaign's evals clone, which is not committed.
