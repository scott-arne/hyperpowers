# Evidence: offline tests, and live before-and-after evals in three families at 10 sessions per arm, with regression runs

- Status: accepted
- Spec: docs/hyperpowers/specs/2026-11-19-usability-asking-showing-finishing-design.md (decision 11)
- Recorded: 2026-11-25; notes from the branch diff by a subagent at finish; plan docs/hyperpowers/plans/2026-11-19-usability-asking-showing-finishing.md removed at finish

## Decision

**Evidence: offline tests, and live before-and-after evals in three
families at 10 sessions per arm, with regression runs.** The arms are
released 6.19 and the branch head, 10 sessions per arm per scenario. A
new-behavior scenario passes when the branch scores at least 8 of 10
and at least 3 above the control; a regression scenario passes when the
branch is no more than 2 below its control of record. A result short of
either bar by one session is inconclusive: that scenario gets 10 more
sessions per arm, combined with the first 10, and the bars become at
least 16 of 20 and at least 6 above the control, or no more than 4 below
the control of record. A combined result still short is reported to the
human partner as inconclusive, with no further runs unless they decide
otherwise. Void attempts follow the evals repository's rules.
The communication scenario and brainstorming's boundary scenarios run
again because their tuned text changes. Rejected: 5 per arm, because three changes edit tuned text
(communication's core principle, brainstorming's decomposition rule,
finishing's diff rule) and a regression there would hide inside a small
sample. Decided by the human partner, 2026-11-19.

## What implementation changed

Ran as specified, in three stages at 10 sessions per arm with extensions to 20 where the bar was missed by one. New-behavior scenarios all passed (asking 8/10 vs 2/10, finish-records-diff-viewer 10/10 vs 0/10, show-screenshot-companion 10/10 vs 0/10, sdd-final-settles-open-items 10/10 vs 0/10). Two regression scenarios ended inconclusive and were reported: communication s3-design-review (9/20 against 10/20, bar 16) and the b1 sentinel (3/20 against 9/20, bar 9, and below the record of 13/20); b1 went to the final review and into `BACKLOG.md`. The controls were also rerun on a newer Claude Code (2.1.331 for Stage 3), which the evidence note records.
