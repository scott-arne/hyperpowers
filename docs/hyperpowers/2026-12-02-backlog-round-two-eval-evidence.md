# Backlog Round Two: Evaluation Evidence

**Spec:** `docs/hyperpowers/specs/2026-12-02-backlog-round-two-design.md`, A4 to A6.

**Plan:** `docs/hyperpowers/plans/2026-12-02-backlog-round-two.md`.

**Runs:** `evals/evidence/2026-12-02-backlog-round-two/` in hyperpowers-evals.

**Arms:** control, released 6.21.0 (`20d4c7d6`); stage1, the usability Stage 1 treatment head (`62954a1b`); treatment `e863c197` for A4, and `ae57a553` (A4's revert) for A5 and A6. Coding agent `claude-auto` on `claude-opus-5-5`, grader `claude-opus-5-5`, Claude Code 2.1.333, harness `73b16ca9`.

## Summary

## A4: instructions a person carries out

Treatment `e863c197`, window 04:17:58Z (first launch) to 04:24:17Z (last launch) on 2026-12-03, two launch halves, then the comm regressions.

| Scenario | Kind | Treatment | Control | Bar | Reading |
|---|---|---|---|---|---|
| communication-gives-runnable-instructions | new | 3/10 | 0/10 | at least 8 and 3 above control | fail |
| communication s1-report (clean runs, hand-read) | regression (record 10/10) | 9/10 | - | at least 8 | pass |
| communication s2-reply (clean runs, hand-read) | regression (record 8/10) | 8/10 | - | at least 6 | pass |

The new scenario missed its bar by five sessions on the first reading, so A4 took the spec table's failure row: Task 3's commit was reverted in `ae57a553`, A4 goes back to design, and the release goes ahead without it. All seven treatment fails failed the grader's criterion 1, one action per step: a step held several commands, or ran `prune` and answered its prompt in one step. Five of them met the other two criteria (the exact command and the expected result for each step), and two also left setup steps without an expected result.

The runs, comm messages, hand-read and tally are in evals commit `88ac3087bc`. There were no voids and no replacements in either the quorum runs or the comm runs. An uncounted treatment smoke (`smoke/` in the runs directory) loaded `hyperpowers:communication` and failed on the same criterion.
