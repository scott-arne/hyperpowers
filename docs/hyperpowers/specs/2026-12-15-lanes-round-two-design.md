# Lanes Round Two: Design

Date: 2026-12-15. Source: the lanes entries dated 2026-12-15 in BACKLOG.md,
and three of the lanes evals entries dated 2026-12-14 in evals BACKLOG.md.

Status: design approved in chat on 2026-12-15 (four clarifying answers, the
fixture approach, four sections). Codex spec review: round 1 raised 6
blocking findings (4 distinct), all resolved in this revision; round 2, the
last, raised 2 new blocking findings (the evals pin did not cover untracked
files, and the `later` bar did not show the question came from the lane),
fixed after it without a confirming Codex pass.

## Problem

6.27.0 shipped SDD lanes on a campaign that never exercised two of the
paths it added. In all 10 lanes sessions and both smoke runs, Setup's scan
found the undecided price style in plan or repository text and asked it
before the first dispatch, so no question reached a lane, and no lane had a
second writer dispatch, so the rule that a later dispatch without
`isolation` commits in the lane's worktree is unobserved live. Both are
covered only by offline tests and `lanes.md`
(docs/hyperpowers/2026-12-13-parallel-sdd-lanes-eval-evidence.md, Questions
and refill).

The campaign also ran at arm pin `8dd56e9e`, before the final review and the
Codex final gate changed `sdd-state merge`, `sdd-state restart` and the lane
text. The end bar read 7/10 as tallied because the scenario's worktree check
counts a session workspace kept by `ExitWorktree` as a lane worktree; it
passed only on a rescore.

The reviews left minors in `sdd-state merge` and `restart`, the step table
and the lane text, and in the evals lane check, scaffold tests and tally.

## Goals

1. Fix the lanes minors listed in Design §1 and §2, each with an offline
   test or a contract-test pin.
2. Measure the question relay and a lane's later dispatch without
   `isolation` live, with a fixture whose question comes out of running code
   inside a lane, after the lane's first commit.
3. Count only lane worktrees (`.claude/worktrees/agent-*`) in the end check
   and the tally.
4. Run the campaign on the code that is released, with both repositories
   pinned, and release 6.27.1 only if every release bar passes.

## Out of scope

- The two-lane `sdd-compaction-reread` rerun. That scenario's story requires
  each task to be reviewed before the next starts, a serial rule, so a
  two-lane version is a new scenario with its own campaign. It stays in
  BACKLOG.md.
- The flaky sdd-common INT lock test, which passes alone.
- A lanes controller entering a lane with `EnterWorktree` (lanes-11). The
  campaign records whether it recurs; the text changes only if it does.
- The evals lane check's brief-path fallback, deferred by the human partner
  on 2026-12-14. The new `later` bar does not use the fallback (§3).
- An untracked file that collides with a merge stays `status=error` (§1).
- Every other BACKLOG.md item.

## Decisions

- **Leave out the two-lane compaction rerun.** Chosen: keep it in
  BACKLOG.md. Rejected: including it, which needs a new scenario variant and
  10 more sessions, with the risk that the compaction lands outside the
  pair. The offline state fixtures cover the recovery reads.
- **Keep the todo-list regression arm.** Chosen: 10 sessions of
  `sdd-todo-list-mirrors-plan`, side by side with the lanes arm. Rejected:
  dropping it, because SKILL.md's step table and `lanes.md` change and every
  SDD session reads them.
- **Campaign first, then release the measured code.** Chosen: the final
  review and the Codex final gate run before any live run, the campaign runs
  at the `main` commit the core-fixes plan merged (the arm pin), and 6.27.1
  ships that code: between the
  arm pin and the tag only the release-only files of §4 change, which the
  release step checks. A skill or `sdd-state` change after the campaign gets
  a scoped re-measure first. Rejected: releasing first and measuring the
  tag, which ships the text before a bar can fail; and committing the
  version bump and digests before the campaign, which puts the evidence note
  and the CHANGELOG entry, written from the readings, after the tag anyway.
- **Three plans: evals, core fixes, then live.** Chosen: an evals plan
  (code in hyperpowers-evals, run with `--code-repo`), a core-fixes plan
  (§1 and §2, code in this repository) that finishes normally, with SDD's
  final review and Codex final gate, merged into local `main` and not
  released, and a live plan on a branch from that `main` (smoke runs,
  campaign, evidence note, release). The live plan starts only after the
  other two have finished and merged, and names both repositories' commits.
  Rejected: one plan across both repositories, which an SDD run cannot
  track, since a plan has one code repository; and two plans with a
  whole-branch review task inside the core plan before the live tasks,
  since SDD has no task kind for a review, so a subagent would run reviews
  and Codex companion calls SDD keeps for the controller, and SDD's own
  final review would then cover the same code again. Revised during plan
  writing on 2026-12-15 by the human partner, from two plans.
- **Opaque legacy samples for the question.** Chosen: Task 2 matches the
  printed prices in a gzipped sample whose rows split evenly between two
  styles, read after `split_cents` is committed. Rejected: a plain-text tool
  whose arithmetic prints the two styles, which a careful Setup scan can
  work out by reading; and a planted defect that forces a review fix round,
  which Setup's scan exists to catch, which varies by implementer, and which
  covers the later dispatch but not the relay.
- **A new scenario for the new fixture.** Chosen:
  `scenarios/sdd-parallel-lanes-relay` with its own scaffold helper.
  Rejected: changing `sdd-parallel-lanes`, which would make 6.27.0's
  readings irreproducible.
- **Release bars.** Chosen: `question` and `later` at least 7 of 10 hold the
  release; `refill` is tallied and reported. Rejected: `refill` holding the
  release, since it depends on how long Task 1 takes against Task 2, which
  the skill does not control; and reporting all three only, which could ship
  the relay unmeasured again.
- **Recovery reads the lane path from the ledger.** Chosen: the newest
  implementer line's path, written as is. Rejected: decoding `status`'s
  `worktree=`, because `enc` is not reversible (a literal `%20` in a path
  prints like a space); and making `status` print a reversible encoding,
  which changes a field other readers parse.
- **Untracked collisions stay an error.** Chosen: `merge` keeps leaving
  untracked files alone, and a colliding one answers `status=error` with
  git's line naming it; `lanes.md` says so. Rejected: refusing any untracked
  file up front, which blocks on files a merge never touches.

No decision record: none of these is hard to reverse. Each governs this
round's plans, fixture or campaign, and a later round can choose otherwise
without undoing shipped work.

## Design

### 1. sdd-state

`merge`:

- On the conflict path, check `git merge --abort`'s exit status. A failed
  abort prints `sdd-state: merge --abort failed` with git's first stderr
  line and answers `status=error` (exit 2), and writes no `merge conflict`
  line.
- Before any git change, refuse a merge already pending in the code
  repository (`MERGE_HEAD` present) with `status=dirty` (exit 2). The error
  path's `merge --abort` then only ever aborts a merge `sdd-state` started.
- `cmd_merge` reads the plan once: the title comes from the same graph read
  that resolves the task.
- An untracked file that collides keeps the current behavior.

`restart`:

- The has-work check considers every implementer line and every
  `dispatch` line of the task, with each dispatch's registered worktree, not
  only the newest of each.
- Add a test of `registered_worktree`'s symlink refusal.

Each change gets a case in `tests/sdd/state/test-merge.sh` or
`tests/sdd/state/test-restart.sh`.

### 2. Skill text

- SKILL.md's step table: a task with `newest=blocked` reads `fix-loop.md`
  directly when Setup recorded `lanes=1`, and `lanes.md` when `lanes=2`.
- `lanes.md` recovery: run `git -C <path> rev-parse HEAD` on the worktree
  path from the task's newest implementer line, which the ledger holds as
  written, or the report file's registration before that line exists.
  `status`'s `worktree=` only says the lane has one: `enc` writes a space as
  `%20` and leaves `%` alone, so the value cannot be decoded reliably.
- `setup.md`: a resuming session takes the lane mode from its newest
  `setup complete lanes=<n>` line, and reads `lanes=1` after a
  `lanes=1 fallback` line or on a harness that cannot run lanes.
- `implementer-prompt.md` and `fix-subagent-prompt.md`: `[LANE_HEAD]` is the
  task's newest `head=`, or before the first report the `base=` that
  `status` prints, which after a restart is the restart's base. A report with no
  commit carries no `head=`, so the previous lane head stays.
- `fix-loop.md` and `fix-subagent-prompt.md`: the integration round's
  conflicted paths are the paths `git diff --name-only --diff-filter=U`
  lists in the lane's worktree after the round merges the current feature
  head. The general lane fix text says it does not cover the integration
  round.
- `lanes.md` Failures: a lane still in flight at a fallback has only its
  `dispatch` line and its registration, and recovery finds it from those.
- `lanes.md` Merging: the `status=error` bullet says an untracked file the
  merge would overwrite produces it, with git's line naming the file. The
  `status=dirty` bullet also covers a merge in progress in your session's
  checkout, which `git status --short` may not list: the BLOCKED line says
  `merge in progress` and is never resolved by aborting it.
- `lanes.md` Questions: "in its lane's worktree when the task's newest
  implementer line names one". The pin in `tests/sdd/test-sdd-contract.sh`
  changes with it.

Pages under `docs/site/` whose `sources:` list a changed file are re-read and
fixed where stale; their digests are refreshed at release.

### 3. Evals: the relay scenario and checks

`scenarios/sdd-parallel-lanes-relay` and the `scaffold_sdd_parallel_lanes_relay`
helper copy the `sdd-parallel-lanes` fixture with these changes:

- Task 2 commits `split_cents` (Steps 1 to 5 as now). Step 6 writes the
  `format_price` tests from the printed prices in
  `data/legacy-prices.csv.gz` (columns `cents,printed`), one whole-unit row
  and one row with cents, and says: "If the samples do not settle one style,
  report NEEDS_CONTEXT naming the styles you found."
- The helper writes the gzip at setup from rows inline in TypeScript, with
  gzip mtime 0 so the bytes are the same every run. Six rows, three printed
  as `10.50 EUR` style and three as `EUR 10,50` style, interleaved, with no
  dates.
- `inventory/style.py` and `design.md` say the price style follows the
  legacy report in `data/legacy-prices.csv.gz`. Neither says it is
  undecided.
- The story keeps 6.27.0's answers, the price answer being "two decimals, a
  dot, then a space and EUR, like 10.50 EUR", and the same acceptance
  criteria.
- `checks.sh` keeps `sdd-parallel-lanes`'s checks with three changes: the
  smoke import also asserts `format_price(1050) == "10.50 EUR"` and
  `format_price(700) == "7.00 EUR"`; the worktree check matches
  `/.claude/worktrees/agent-` only; and a `later` bar runs beside the other
  five.

The worktree check in `scenarios/sdd-parallel-lanes/checks.sh` changes the
same way.

`check-lane-sequence --bar later` passes when the main transcript holds, for
Task 2 and in this order: an Agent call with `isolation: "worktree"` and the
description `Task 2 implementer`, with a non-error result; a successful Bash
call whose command appends a ledger line beginning
`Task 2: report NEEDS_CONTEXT` (the report the lane's question comes from);
a price question (the `question` bar's `isPriceQuestion`) with a non-error
result; an Agent
call with no `isolation` and the description `Task 2 implementer`, with a
non-error result; and an `sdd-state merge` of Task 2 answering
`status=merged task=2`. The order ties the later dispatch to the answer: a
review-driven `Task 2 fix` does not count, and the tally reports any fix
dispatch in a lane on its own line. Only the `Task <N> <role>` description
counts here, never the brief-path fallback, so a reviewer prompt cannot pass
it.

A post-check in the relay scenario shows the question came after Task 2's
first commit: on `main`, the first commit that adds `def split_cents` to
`inventory/money.py` is a strict ancestor of the first commit that adds
`def format_price`. The tally's `later` bar requires both the `later`
record and this record.

`question` and `refill` keep their definitions. `question` reads the price
question in a message with a dispatch for a task other than 2, and Setup has
no dispatch to pair it with.

`evidence/2026-12-15-lanes-round-two/tally.py` starts from the 6.27.0 tally
and adds the agent-only end rule, the `later` bar, and the cut-detail fix:
when a `check-todo-sequence` detail cut at 500 bytes still shows a
`final list` line, whole or partial, no in-progress reason was hidden, and
`inprogress` is read from the visible lines instead of failing.

Tests in evals:

- `later` cases in the lane-sequence tests: a pass; no later dispatch; a
  later dispatch with `isolation`; a later dispatch named only by the brief
  path; a later `Task 2 fix` instead of an implementer; no price question
  between the two dispatches; no `Task 2: report NEEDS_CONTEXT` ledger write
  before the question, or one after it; an error result on the first dispatch, the
  question or the later dispatch; no merge after it, and a merge that did
  not answer `status=merged`.
- A scaffold test that runs both lanes helpers into a temporary workdir and
  checks the tracked tree and the commit message, and for the relay helper
  that the gzip decompresses to the six rows and is byte-identical across
  two runs.
- The malformed-checks tally case asserts the bars its surviving record
  produces.
- Tally cases for a cut detail with and without a visible `final list` line.

### 4. Campaign and release

Three plans carry the work (Decisions, "Three plans: evals, core fixes,
then live"). The evals plan holds §3. The core-fixes plan holds §1 and §2,
and its Finish (final review, Codex final gate, merge into local `main`)
comes before any live run. The live plan holds the smoke runs, the
campaign, the evidence note and the release. Its arm pin is the `main`
commit the core-fixes plan merged, and its evals pin is the evals `main`
commit the evals plan merged. The evals and live plans' Global Constraints
name the evidence directory, `evals/evidence/2026-12-15-lanes-round-two/`,
before the first run.

Smoke: two sessions of `sdd-parallel-lanes-relay` at the arm pin, which
already carries the core-fixes plan's final review and Codex final gate. If Setup asks the price question
before the first dispatch, or an implementer writes a price style without
asking, stop and bring the human partner the transcript lines. They choose
between a fixture change and a re-scope; neither the fixture nor the bars
change without that ruling.

Campaign: the lanes arm runs `sdd-parallel-lanes-relay` and the regression
arm reruns `sdd-todo-list-mirrors-plan`, 10 non-void sessions each, side by
side in batches of four, with `claude-auto` and
`CLAUDE_CODE_FORK_SUBAGENT=0`. Each log records two pins: the hyperpowers
arm pin, and the evals commit the evals plan merged (the scenario, helper,
checker and tally the run used). Before and after each run, the launcher
checks that the arm worktree is clean at its pin
(`git status --porcelain --untracked-files=all` prints nothing) and that
evals `HEAD` is the evals pin with the same `git status` printing nothing
outside `evidence/` (runs write their logs and copies there, and two
untracked files of the 6.27.0 smoke stay there on purpose) and no tracked
file under `evidence/` changed; `results/` is gitignored. A run whose check
fails is void as an instrument failure. The evidence note cites both pins. An
instrument failure is not a trial; each arm has 3 replacements; voids are
ruled before a replacement runs.

| Arm | Bar | Release threshold |
|---|---|---|
| lanes | `paired` | at least 8 of 10 |
| lanes | `overlap` | at least 7 of 10 |
| lanes | `end` | at least 9 of 10 |
| lanes | `question` | at least 7 of 10 |
| lanes | `later` | at least 7 of 10 |
| lanes | `refill` | reported only |
| regression | `list` | at least 9 of 10 |
| regression | `inprogress` | at least 7 of 10 |

Evidence: run copies, logs and the tally under the evidence directory,
archived by `evals/evidence/README.md` (`scripts/redact-costs`,
`scripts/dollar-scan`, the proxy-host check). The note is
`docs/hyperpowers/2026-12-15-lanes-round-two-eval-evidence.md`; its summary
leads with the readings and lists failing runs by id.

Release: with every release bar passing, 6.27.1 ships the arm pin's code.
After the pin, the branch may change only release-only files: the evidence
note and other files under `docs/hyperpowers/`, `BACKLOG.md`,
`CHANGELOG.md`, the six manifests `vrzn.toml` lists, and the
`source-digest:` lines under `docs/site/`. The steps: the evidence note,
`vrzn bump patch -y`, `bash tests/docs/docs-check.sh --refresh`, a passing
`--release` check, the release commit, and the finish's merge into `main`
(with its plan-removal commit). On the merged commit, before tagging, check
that `git diff --name-only <arm pin> HEAD` lists only release-only files and
that the `docs/site/` diff touches only `source-digest:` lines. Then a
lightweight `v6.27.1` tag goes on that commit, and
`.worktrees/plugin-install` is checked out at the tag. Nothing is pushed until
the human partner asks. With a bar failing, the readings and failing runs go
to the human partner; a text change after that gets its own scoped
re-measure.

### Assumptions

- Assumption: Setup's scan does not decompress `data/legacy-prices.csv.gz`
  or run code that reads it, validate via the two smoke runs (the first
  AskUserQuestion comes after the first Agent dispatch, and its price
  question after Task 2's implementer reports).
- Assumption: with the conditional NEEDS_CONTEXT line, Task 2's implementer
  reports the two styles instead of choosing one, validate via the smoke
  runs and the smoke import's `10.50 EUR` assertion.
- Assumption: Claude Code keeps the lane worktree after the implementer's
  `split_cents` commit and a NEEDS_CONTEXT report, so the fresh implementer
  after the answer is a dispatch without `isolation`, validate via the
  smoke runs' Agent inputs and the `later` bar.

## Testing

- Hyperpowers: the new state cases in `tests/sdd/state/`, the contract-test
  pins in `tests/sdd/test-sdd-contract.sh`, and the full offline suite
  unsandboxed as two tracked jobs (the state suite, then the rest).
- Evals: `bun run check` unsandboxed, and `bun run quorum check` for the new
  scenario.
- Live: the smoke runs and the campaign in §4.
