# Backlog Round Two: Evaluation Evidence

**Spec:** `docs/hyperpowers/specs/2026-12-02-backlog-round-two-design.md`, A4 to A6.

**Plan:** `docs/hyperpowers/plans/2026-12-02-backlog-round-two.md`.

**Runs:** `evals/evidence/2026-12-02-backlog-round-two/` in hyperpowers-evals.

**Arms:** control, released 6.21.0 (`20d4c7d6`); stage1, the usability Stage 1 treatment head (`62954a1b`); treatment `e863c197` for A4 (both readings), and `9b090d36` (Task 3's changes restored after the A4 re-measure; its skills tree equals `e863c197`'s) for A5 and A6. Coding agent `claude-auto` on `claude-opus-5-5`, grader `claude-opus-5-5`, Claude Code 2.1.333, harness `73b16ca9` for A4's first reading and `542e8243` for its re-measure.

## Summary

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
