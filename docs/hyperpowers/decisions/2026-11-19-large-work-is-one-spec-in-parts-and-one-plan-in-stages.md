# Large work is one spec in parts and one plan in stages

- Status: accepted
- Spec: docs/hyperpowers/specs/2026-11-19-usability-asking-showing-finishing-design.md (decision 9)
- Recorded: 2026-11-25; notes from the branch diff by a subagent at finish; plan docs/hyperpowers/plans/2026-11-19-usability-asking-showing-finishing.md removed at finish

## Decision

**Large work is one spec in parts and one plan in stages.** Brainstorming
decomposes a large request into parts of one spec, and writing-plans
writes one plan with `## Stage N: <name>` headings, tasks numbered across
the plan, and the usual `Depends on:` lines. SDD's continuous-execution
rule already carries it across stage boundaries. Separate plans remain
for when the human partner asks for them and for slices run in parallel
sessions, so the 2026-10-27 decision "A slice is a separate plan under one
spec" stands. Rejected: keeping per-sub-project cycles, which is
request 5.

## What implementation changed

Brainstorming and its spec self-review now decompose a large request into parts of one spec, and `skills/writing-plans/SKILL.md` writes one plan with `## Stage N:` headings. `hp_plan_graph` in `sdd-common.sh` accepts the stage headings, and `tests/sdd/test-plan-stages.sh` covers them. The sdd-two-stage-no-stop scenario read 10/10 against 10/10.
