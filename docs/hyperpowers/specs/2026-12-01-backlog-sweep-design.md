# Backlog Sweep: Design

Date: 2026-12-01. One spec in four parts, built as one plan.

## Problem

BACKLOG.md holds about 26 open entries from the usability plan (2026-11-24)
and the workflow audit remediation's Plan A (2026-12-01). Most are small,
mechanical test and tooling defects; a few name Plan B or Plan C of the audit
remediation as their home; two need an investigation before anyone knows the
fix; eight are in the hyperpowers-evals repository. Left alone, the entries
that belong to Plans B and C are easy to miss when those plans are written,
and the small defects stay open indefinitely because no plan owns them.

## Goals

- Fix every entry that has a mechanical fix, each with a test that fails
  before the fix.
- Find the cause of the three state-suite failures and of the `show`
  difftool question, and act on what is found.
- Close the eight hyperpowers-evals cleanups.
- Hand every entry whose home is Plan B or Plan C to the audit spec as a
  named input, so writing those plans picks them up.
- Leave BACKLOG.md listing only entries that still need a decision from the
  human partner.

## Out of scope

The three settlement paths (each needs a design choice and its own eval);
the b1 router attribution run and the usability fix-wave re-measure (live
campaigns); parallel tasks under one controller (deferred in the
parallel-development spec). The human partner decides on these separately,
after this plan. No skill text changes, so no skill eval is owed.

## Decisions

1. **Entries are routed by the plan that owns their files.** An entry whose
   files Plan B or Plan C rewrites is added to the audit spec as an input to
   that part and not fixed here. Rejected: fixing them now, because Plan B
   removes `sdd-state amend` and rewrites the SDD finish text, so the fix
   would be discarded within one plan.
2. **The skill-size entry closes without a change.** `tests/skill-size/test-skill-size.sh`
   already fails any exception name outside the starting three, so adding a
   name needs two edits in one file, which review sees. Rejected: a stricter
   check against git history, because it guards against the person editing
   the test itself.
3. **The plan-removal retry and run-quick untracked-file entries close
   without a change.** Both fail safe: the retry fails loudly on empty
   variables, and the untracked-file behavior is documented. Changing the
   finishing skill's text would need an eval for no observed failure.
4. **The `show` difftool question is settled by a bounded probe.** A stub
   `diff.tool` records the directories it was given and exits, under a
   30-second timeout. A guard goes into `show` only if the probe shows git
   handing the tool a path with a `..` or absolute component. Rejected:
   adding the guard unconditionally, because it would be untested defensive
   code against a case git may already refuse.
5. **State-suite failures are fixed here only if the fault survives Plan B.**
   Plan B keeps the plain backend and `sdd-dir`, and rewrites
   `tests/sdd/state`. A fault in kept code is fixed in this plan; a fault in
   a test Plan B deletes becomes a Plan B input.
6. **The duplicate quick-map rules get a comment.** Merging the lines would
   also work; the comment is the smaller change and is what the entry asks.

## Part 1: Test and tooling fixes

Each item gets a failing test first, then the fix.

- `tests/docs/test-changelog-version.sh` reads a vrzn.toml `file` key
  written with double or single quotes and with an optional trailing `#`
  comment. Fixture cases cover both forms.
- `tests/run-quick.sh` rejects a `RUN_QUICK_JOBS` value with a leading zero
  (`0`, `00`, `05`) as not a positive integer.
- `tests/run-quick.sh` removes `tests_*.log` and `tests_*.rc` from its
  output directory before it runs, so a reused directory holds only this
  run's records.
- `tests/run-quick/test-run-quick-run.sh` gains cases for the job-count
  check, the stale-log removal, and the removal of a log directory
  run-quick made itself after an all-pass run.
- `tests/quick-map.tsv` gets a comment above the second `.codex-plugin/*`
  and `package.json` rules saying the duplication is deliberate.
- `tests/docs/docs-check.sh --refresh` writes the rewritten page back over
  the original (`cat tmp > page`, then removes the temporary file), so the
  page keeps its file mode.
- The `--refresh` case in `tests/docs/test-docs-check.sh` fails on a
  non-zero refresh exit, uses a fixture with two stale pages, checks the
  refresh count and that each page now passes, and checks that a page with
  mode 755 keeps it.
- `tests/communication/test-show-forge.sh`: the negative case fails when it
  did not run its check, and the visit loop checks that Chrome is still
  alive after its last sleep.
- `tests/communication/test-show-diff.sh` covers the two-revision
  `<A> <B>` form.
- `tests/sdd/test-plan-stages.sh` runs its malformed fixtures without
  `--meta` as well, and adds a case with a Kind line between a stage heading
  and the next task heading.

## Part 2: Investigations

**State-suite failures.** `tests/sdd/state` test-creation, test-hostile-tree
and test-verify-handoff fail checks in the `sdd-dir` plain-backend
materialization, identically at d72aa600 and at the Plan A head. The
investigation follows systematic debugging, running only those three files.
Its output is a root cause stated with the evidence. Then, per Decision 5,
either a fix with a regression check in kept code, or a Plan B input in the
audit spec. The unconfirmed Node 26.14.0 lead is checked first.

**`show` and difftool.** A probe repository holds a commit whose tree has a
`..` entry, built with `git mktree` or `git hash-object -t tree --literally`.
With `diff.tool` set to a stub that lists the directories it was given and
exits 0, `show diff` runs under `timeout 30`. The probe records whether git
refuses the tree, and whether anything was written outside the difftool's
temporary directory. If a `..` or absolute path reaches the tool,
`cmd_diff` skips the difftool and reports `viewer=files` when any name in
its name list has such a component, with a test in
`tests/communication/test-show-diff.sh`. Otherwise the BACKLOG entry closes
citing the probe.

## Part 3: hyperpowers-evals cleanups

Committed in the evals repository, under
`evidence/2026-11-19-usability/` unless noted:

- `tally.py` adds a refused fourth grader-void row to its replacement set,
  so a later row from the same origin is caught by the repeated-origin
  check; a test covers it.
- The `test_tally` test whose name no longer matches its assertion is
  renamed to match.
- `archive-runs.sh` `shape()` recognizes stopped, pre-check and
  runner-exception runs.
- The committed `comm/todo-*.txt` scratch files are removed.
- `check_reasons` rejects setup-void for a launch with no record.
- The evidence README lists the transcript-less control router p8.
- `task-5-runs/probe.md` records the 250 ms polling decision beside the
  nohup decision.
- `check-transcript skill-called` checks every argument it is given, not
  only the first.

## Part 4: Routing and closing

The audit spec (`2026-11-30-workflow-audit-remediation-design.md`) gains a
"BACKLOG inputs" list at the end of Part 4, Part 5 and Part 6:

- Part 4: the full offline suite no longer fits one 2-hour tracked job (the
  state suite is the long part); the checkpoint's stale retry and controller
  steps have no behavioral test, and their `amend` path goes away;
  `task-loop.md` should say how to fix a plan when `task-brief` exits 4 once
  `amend` is gone; any state-suite finding Part 2 hands over.
- Part 5: the full suite runs twice when run-quick falls back; the
  `Full suite: green at <sha>` line is not a resume guard; the full suite
  runs in the sandboxed background while the brainstorm-server suite needs
  an unsandboxed shell; the six SDD wording slips.
- Part 6: brainstorming's record instruction does not spell out the
  `# <title>`, blank line, paragraph layout; old-form record directories
  miss records the index does not list.

BACKLOG.md: each fixed entry gets a `Status (YYYY-MM-DD):` line naming the
commit, and each routed or closed entry one naming its new home or the
decision above, matching the file's existing status lines. The settlement
paths, the two live campaigns and parallel tasks under one controller stay
open.

## Testing

Each Part 1 and Part 2 change runs its own suite, then
`bash tests/run-quick.sh` over the branch. The evals changes run the evals
unit tests for the files touched. No full offline suite run is planned
beyond what finishing requires.
