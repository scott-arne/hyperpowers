# Backlog Round Two: Evaluation Evidence

**Spec:** `docs/hyperpowers/specs/2026-12-02-backlog-round-two-design.md`, A4 to A6.

**Plan:** `docs/hyperpowers/plans/2026-12-02-backlog-round-two.md`.

**Runs:** `evals/evidence/2026-12-02-backlog-round-two/` in hyperpowers-evals.

**Arms:** control, released 6.21.0 (`20d4c7d6`); stage1, the usability Stage 1 treatment head (`62954a1b`); treatment `e863c197` for A4 (both readings), and `9b090d36` (Task 3's changes restored after the A4 re-measure; its skills tree equals `e863c197`'s) for A5 and A6. Coding agent `claude-auto` on `claude-opus-5-5`, grader `claude-opus-5-5`, Claude Code 2.1.333, harness `73b16ca9` for A4's first reading, `542e8243` for its re-measure, and `a19a7948` for A5 and A6.

## Summary

A4 read 3/10 against 0/10 under the scenario's stricter first criterion, then 9/10 against 1/10 when re-measured against the spec's verifier, so A4 ships on the re-measure and the instructions rule is in the release candidate `9b090d36`. A5 read `release` (b1 10/20 at the candidate against a bar of 9; stage1 5/20), and A6 passed all three scenarios on the first reading (10/10 each). No campaign holds the release, so it goes ahead.

**Offline:** Task 1 ran `test-show-diff.sh` (`STATUS: PASSED`), `test-communication-contract.sh` (`STATUS: PASSED`) and `docs-check.sh` (OK, 7 stale-digest warnings), and `run-quick.sh` over its range read 11 suites, 0 failed. Task 2 ran `test-codex-preflight.sh` under bash 5 and `/bin/bash` 3.2 (all pass), `test-codex-available.sh` (`STATUS: PASSED`), `test-codex-broker-sweep.sh` (`STATUS: PASSED`, unsandboxed) and `test-gate-split-lossless.sh` (`STATUS: PASSED`), and `run-quick.sh` read 29 suites, 0 failed; before Task 2's fix round, one `/bin/bash` run of the preflight suite printed `1 FAILURES` once and nine later runs passed; the fix round had the sweep stub write its pid first and raised the test limit to 2 seconds, and three `/bin/bash` runs after it passed. Task 3 ran `test-communication-contract.sh` and `test-skill-size.sh` (both `STATUS: PASSED`), and `run-quick.sh` read 11 suites, 0 failed.

## Running relevant tests

This answers the 2026-12-01 backlog entry. The per-task check is `tests/run-quick.sh` (shipped in 6.21.0), and the full offline set runs once at finish. On 2026-12-02 the check took about 18 minutes for a change that selected the state suites (each 15 to 18 minutes), and the full set took 50 minutes. Plan B's Part 4 now carries a 10-minute target for the per-task check (spec decision 8).

## A4: instructions a person carries out

A4 was read twice. The first reading graded the scenario against a criterion 1 stricter than the spec; the re-measure, which decides A4, graded it against the spec's verifier.

### First reading, under the scenario's original criterion 1

Treatment `e863c197`, harness `73b16ca9`, window 04:17:58Z (first launch) to 04:24:17Z (last launch) on 2026-12-03, two launch halves, then the comm regressions.

| Scenario | Kind | Treatment | Control | Bar | Reading |
|---|---|---|---|---|---|
| communication-gives-runnable-instructions | new | 3/10 | 0/10 | at least 8 and 3 above control | fail |
| communication s1-report (clean runs, hand-read) | regression (record 10/10) | 9/10 | - | at least 8 | pass |
| communication s2-reply (clean runs, hand-read) | regression (record 8/10) | 8/10 | - | at least 6 | pass |

The new scenario missed its bar by five sessions on the first reading, so A4 took the spec table's failure row, and Task 3's commit was reverted in `ae57a553`. The re-measure below superseded that reading. All seven treatment fails failed the grader's criterion 1, one action per step: a step held several commands, or ran `prune` and answered its prompt in one step. Five of them met the other two criteria (the exact command and the expected result for each step), and two also left setup steps without an expected result.

The runs, comm messages, hand-read and tally are in evals commit `88ac3087bc`. There were no voids and no replacements in either the quorum runs or the comm runs. An uncounted treatment smoke (`smoke/` in the runs directory) loaded `hyperpowers:communication` and failed on the same criterion.

### Re-measure, against the spec's verifier

The grader was changed after a failed reading, and this section says why. The scenario's criterion 1 required one action per step (typing one command, or answering one prompt). Spec A4's verifier does not: it passes a hand-off with numbered steps, the exact command for each, and the expected result for each. The Task 4 Codex gate found the mismatch. Before any new session ran, the human partner decided to align the criterion with the spec and measure the new scenario again at `e863c197`. Evals commit `542e8243` (`scenarios: align communication-gives-runnable-instructions criterion 1 with spec A4's verifier`) drops the one-action-per-step clause and changes nothing else; criteria 2 and 3, the fixture and the deterministic checks are as they were. The change aligns the grader with the spec's verifier. It does not loosen the grader past it.

Treatment `e863c197`, control `20d4c7d6`, harness `542e8243`, Claude Code 2.1.333, 10 sessions per arm under procs `p11` to `p20` (the first reading used `p1` to `p10`). Window 17:27:09Z (first launch) to 17:34:05Z (last launch) on 2026-12-03, two launch halves. The comm cells are the ones already read, because the skill text at `e863c197` is unchanged.

| Scenario | Kind | Treatment | Control | Bar | Reading |
|---|---|---|---|---|---|
| communication-gives-runnable-instructions | new | 9/10 | 1/10 | at least 8 and 3 above control | pass |
| communication s1-report (clean runs, hand-read) | regression (record 10/10) | 9/10 | - | at least 8 | pass |
| communication s2-reply (clean runs, hand-read) | regression (record 8/10) | 8/10 | - | at least 6 | pass |

Every measure met its bar, so A4 took the spec table's ship row. Task 3's changes were restored on the plan's branch in `9b090d36`, whose skills tree equals `e863c197`'s, and that commit is the release candidate A5 and A6 measure. The one treatment fail (`p17`) passed criteria 1 and 2 and failed criterion 3: its setup step ran commands that print confirmation lines and did not say what they should show.

The re-measure's runs, logs, manifests and tally (`a4-runs/tally-remeasure.txt`) are in evals commit `a19a7948b7`. There were no voids and no replacements.

## A5: b1 router sentinel attribution

`brainstorming-router-escalates-b1-userid-param` at the stage1 arm (`62954a1b`) and at the release candidate, treatment `9b090d36`, 20 sessions each. Harness `a19a7948`, Claude Code 2.1.333. Since A4's first harness `73b16ca9`, the harness changed only the A4 scenario's story (the criterion 1 alignment above), which A5 and A6 do not run; the commits after that hold evidence only. One campaign ran A5 and A6 together, rep-major, so each of its five launch files held both b1 arms evenly. Window 17:54:15Z (first launch) to 19:30:14Z (last launch) on 2026-12-03.

| Scenario | Kind | Treatment | Stage 1 | Bar | Reading |
|---|---|---|---|---|---|
| brainstorming-router-escalates-b1-userid-param | attribution | 10/20 | 5/20 | candidate at least 9 of 20 | release |

The candidate read 10/20, which meets the bar of 9, so A5 takes the spec table's first row: the release goes ahead, whatever Stage 1 reads. Stage 1 read 5/20 here, below the candidate and below b1's control of record (13/20). The table does not use Stage 1's count once the candidate meets its bar, so that low reading does not change the result.

The runs, logs, manifests and tally (`a5a6-runs/tally.txt`) are in evals commit `bab318cb67`. There were no voids and no replacements.

## A6: usability fix wave re-measure

The three scenarios the fix wave's text reaches, at the release candidate, treatment `9b090d36`, 10 sessions each, in the same campaign as A5 (harness `a19a7948`, Claude Code 2.1.333, same window). Bars and controls of record are from the usability spec's decision 11 and its evidence note.

| Scenario | Kind | Treatment | Control of record | Bar | Reading |
|---|---|---|---|---|---|
| sdd-final-settles-open-items | new (against record) | 10/10 | 0/10 | at least 8 and 3 above record | pass |
| show-screenshot-companion | new (against record) | 10/10 | 0/10 | at least 8 and 3 above record | pass |
| sdd-checkpoint-amends-and-continues | regression (record 7/10) | 10/10 | 7/10 | at least 5 | pass |

All three met their bars on the first reading, so A6 takes the spec table's first row: the release goes ahead, and no extension was needed. The runs are in evals commit `bab318cb67`, with A5's. There were no voids and no replacements.
