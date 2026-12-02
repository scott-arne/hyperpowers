# Backlog Sweep: Design

Date: 2026-12-01. One spec in four parts, built as two plans: Parts 1, 2
and 4 in this repository, Part 3 in the hyperpowers-evals repository.

## Problem

BACKLOG.md holds about 26 open entries from the usability plan (2026-11-24)
and the workflow audit remediation's Plan A (2026-12-01). Most are small,
mechanical test and tooling defects; a few name Plan B or Plan C of the audit
remediation as their home; two need an investigation before anyone knows the
fix; eight are in the hyperpowers-evals repository. Left alone, the entries
that belong to Plans B and C are easy to miss when those plans are written,
and the small defects stay open indefinitely because no plan owns them.

## Goals

- Fix every entry that has a mechanical fix. A change in behavior gets a
  test that fails before the fix. An edit with no behavior (a comment, a
  documentation line, a test rename, removing committed scratch files) is
  verified by reading its diff.
- Find the cause of the three state-suite failures and settle the `show`
  difftool question, and act on what is found within the bound Decision 5
  sets.
- Close the eight hyperpowers-evals cleanups.
- Hand every entry whose home is Plan B or Plan C to the audit spec as a
  named input, so writing those plans picks them up.
- Leave every BACKLOG.md entry either carrying a status line that says
  where it went, or still needing a decision from the human partner.

## Out of scope

The three settlement paths (each needs a design choice and its own eval);
the b1 router attribution run and the usability fix-wave re-measure (live
campaigns); parallel tasks under one controller (deferred in the
parallel-development spec). The human partner decides on these separately,
after this work. No skill text changes, so no skill eval is owed.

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
   30-second timeout, for two crafted trees: one with a `..` entry and one
   with an entry whose name starts with `/`. A guard goes into `show` only
   if git hands the tool either kind of path. Rejected: adding the guard
   unconditionally, because it would be untested defensive code against a
   case git may already refuse.
5. **State-suite failures are fixed here only when the fix is small and in
   code Plan B keeps.** Plan B keeps the plain backend and `sdd-dir`, and
   rewrites `tests/sdd/state`. The fix is made here when the fault is in a
   script or test this repository owns, Plan B keeps that file, the fix
   changes no skill text, and it fits one plan task. A fault in a test Plan B
   deletes becomes a Plan B input. Any other result (a larger fix, a skill
   text change, a fault outside this repository) is written up with its
   evidence and taken to the human partner before anything is changed.
6. **The duplicate quick-map rules get a comment.** Merging the lines would
   also work; the comment is the smaller change and is what the entry asks.
7. **The evals cleanups are their own plan.** SDD binds a plan to one code
   repository (`code_repo_arg` in `sdd-state` refuses another), so Part 3
   runs as a second plan whose code repository is `evals/`, with its own
   branch, reviews and finish. Its plan file lives in this repository's
   `docs/hyperpowers/plans/`, as for any plan whose code lives elsewhere.
   Rejected: committing evals changes from a hyperpowers plan's tasks,
   because those commits would have no range for the reviews to read.
8. **A launch with no record takes only the grader-void reason.** A launch
   that left no `verdict.json` cannot show that no agent started, and the
   evals void rule exempts a setup void from the replacement cap only
   because no agent started. Today `check_reasons` lets such a launch be
   filed as setup-void and escape the cap.
9. **`skill-called` treats several arguments as alternatives.** 32 calls
   in 32 checked-in scenarios, one each, pass two namespace aliases of one skill
   (`superpowers:X hyperpowers:X`), meaning either one. The verb now checks
   every argument and passes when any of them was called; its detail names
   the one that matched, or all of them when none did. Rejected: failing an
   extra argument, because it would break those 32 scenarios; requiring
   all, because no caller means that.

## Part 1: Test and tooling fixes

- `tests/docs/test-changelog-version.sh` reads a vrzn.toml `file` key
  written with double or single quotes and with an optional trailing `#`
  comment. Fixture cases cover both forms and fail before the change.
- `tests/run-quick.sh` accepts a `RUN_QUICK_JOBS` value only in the form
  `[1-9][0-9]*`; `0`, `00` and `05` are rejected with the existing message
  and exit 2.
- `tests/run-quick.sh` removes `tests_*.log` and `tests_*.rc` from its
  output directory before it runs, so a reused directory holds only this
  run's records.
- `tests/run-quick/test-run-quick-run.sh` gains cases for the job-count
  forms, the stale-log removal, and the removal of a log directory
  run-quick made itself after an all-pass run.
- `tests/quick-map.tsv` gets a comment above the second `.codex-plugin/*`
  and `package.json` rules saying the duplication is deliberate (no
  behavior change; verified by its diff and by
  `tests/run-quick/test-quick-map.sh` still passing).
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

The four test-only items (show-forge, show-diff, plan-stages, the refresh
fixture) add coverage for code that already works; each new case is shown
to fail against a deliberately broken copy of the code it covers, then
passes against the real one.

## Part 2: Investigations

**State-suite failures.** `tests/sdd/state` test-creation, test-hostile-tree
and test-verify-handoff fail checks in the `sdd-dir` plain-backend
materialization, identically at d72aa600 and at the Plan A head. The
investigation follows systematic debugging, running only those three files.
The unconfirmed Node 26.14.0 lead is checked first. Its output is a root
cause stated with the evidence, then one of the three outcomes in Decision 5.

**`show` and difftool.** A probe repository holds two commits whose trees
carry a crafted entry, built with `git hash-object -t tree --literally`: one
named `..`, one named with a leading `/`. With `diff.tool` set to a stub
that lists the directories it was given and exits 0, `show diff` runs under
`timeout 30` against each. The probe records, for each tree, whether git
refuses it, what names reached the stub, and whether anything was written
outside the difftool's temporary directory. If either kind of name reaches
the tool, `cmd_diff` skips the difftool and reports `viewer=files` when any
name in its name list has a `..` component or a leading `/`, with a test in
`tests/communication/test-show-diff.sh` that fails before the change.
Otherwise the BACKLOG entry closes citing the probe's results.

## Part 3: hyperpowers-evals cleanups

A separate plan (Decision 7). Paths are relative to `evals/`.

Behavior changes, each with a test that fails first:

- `evidence/2026-11-19-usability/tally.py`: a refused fourth grader-void
  row's origin is recorded, so a later row with the same origin exits with
  the repeated-origin message. Test in `test_tally.py`.
- `tally.py` `check_reasons`: a launch with no record (`proc_reading`
  returns `void`) accepts only `grader-void` (Decision 8); the module
  docstring's "takes either void reason" is corrected. Test in
  `test_tally.py`. The tally is re-run over the committed stage manifests,
  and its output must be unchanged; a changed output is reported to the
  human partner before the commit.
- `evidence/2026-11-19-usability/archive-runs.sh` `shape()` recognizes three
  more null-Gauntlet records, by the same fields tally.py's docstring uses:
  `stopped` (`error.stage` is `stopped`), `pre-check` (`error` null with a
  failed pre-phase check record, or `error.stage` is `checks`), and
  `exception` (any other `error.stage`). `check()` requires, for all three,
  `verdict.json` and no `.git` entries. For `pre-check`, it also requires
  `phase.json` and `provenance.json`, no `gauntlet-agent/` directory and no
  transcript, as for a setup void. For `stopped` and `exception`, nothing
  more is required: the CLI's SIGINT handler can write the stopped verdict
  after the run directory exists and before the first phase is written
  (`src/cli/index.ts`, `onSigint`), and the first `writePhase()` runs inside
  the `runInner()` call whose catch writes the exception verdict
  (`src/runner/index.ts`), so neither is sure to have `phase.json`. A
  transcript and Gauntlet files are kept if present and not required, since
  either kind of record can come at any point in a run.
  `evidence/README.md` step 4 describes the three shapes. Test: a new
  fixture script beside `archive-runs.sh` that builds one run directory per
  shape, including a stopped run and an exception run with no `phase.json`,
  and checks `check()` accepts each, and rejects each with a required file
  removed or (for `pre-check`) with a transcript added.
- `src/check/verbs.ts` `verbSkillCalled`: every argument is checked as an
  alternative and the check passes when any was called (Decision 9).
  Tests in `test/check-transcript.test.ts`: a call matching only the second
  argument passes (this fails today), one matching neither fails and names
  both. The `skill-called` row in `docs/scenario-authoring.md` shows the
  `<skill> [<alias>...]` form.

Edits with no behavior, verified by their diff:

- The `test_tally.py` test whose name no longer matches its assertion is
  renamed to match.
- The committed `comm/todo-*.txt` scratch files are removed.
- The usability evidence README lists the transcript-less control router
  p8.
- `task-5-runs/probe.md` records the 250 ms polling decision beside the
  nohup decision.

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
open with no new status line.

## Testing

Each Part 1 and Part 2 change runs its own suite, then
`bash tests/run-quick.sh` over the branch. Part 3 runs `bun run check` and
`bun run quorum check` in the evals repository, `python3 -m unittest test_tally` from
`evidence/2026-11-19-usability/`, and the new archive fixture script. No full offline suite run
is planned beyond what finishing requires.
