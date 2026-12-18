# Lanes Cleanup: Design

Date: 2026-12-16. Source: the lanes entries dated 2026-12-16 in BACKLOG.md
and the lanes entries dated 2026-12-16 in evals BACKLOG.md.

Status: design approved in chat on 2026-12-16 (five clarifying answers,
three sections). Codex spec review round 1 raised 5 blocking findings,
all resolved in this revision; round 2, the last, confirmed them and raised
1 new blocking finding (the tag fallback could pick a commit without the
release changes), fixed after it without a confirming Codex pass. Amended during planning
on 2026-12-16 after the Codex plan review: the `later` lookup (Decisions),
the tag-after-merge order, and the Python test command.

## Problem

6.27.1 measured the question relay and a lane's later dispatch live, and
left these gaps:

- SDD has no rule for a plan whose code lives in another repository. An
  Agent call with `isolation: "worktree"` makes the lane's worktree in the
  session's repository, so a lane implementer would edit the wrong
  checkout. The lanes round two evals plan avoided it only by running
  `lanes=1`.
- The core reviews left small gaps in `sdd-state merge`, `start_info` and
  the routing text after a `lanes=1` fallback.
- The evals reviews left gaps in the `later` check, the relay scenario's
  tests, the tally and the launcher.
- A five-session regression launcher outlasted Claude Code's 2-hour limit
  on a background task. quorum got SIGTERM and left no `verdict.json`,
  because it writes a stopped verdict only on SIGINT.
- Main carries 5f548d26, unmeasured and unreleased. It tells implementers
  and fix subagents to take a change out for a RED check by copying the
  file into the plan workspace and back, not with `git checkout --`,
  `git restore` or `git stash`. Ask rules stopped those commands for
  approval about nine times in two weeks of the human partner's
  transcripts, and a stray stash once swallowed a subagent's whole work.

## Goals

1. Setup records `lanes=1` when the plan and the code live in different
   repositories.
2. Close the 2026-12-16 lanes leftovers listed in Design §1 and §2, each
   with an offline test or a contract-test pin.
3. Keep every campaign launcher under the 2-hour limit, and make a launcher
   that is killed anyway leave a stopped verdict.
4. Show in one campaign that 5f548d26 and this round's changes do no harm
   to the lanes and regression sessions, and release 6.27.2 only if every
   release bar passes. The campaign does not exercise the split-layout
   condition or the fallback and BLOCKED routing; offline tests and
   contract pins cover those.

## Out of scope

- Lane worktrees created in the code repository for a split layout
  (Decisions).
- A live fix round inside a lane (BACKLOG "No live fix round inside a
  lane"). It needs a fixture whose review reliably blocks a lane's task.
- The replay `cloneWorkspace` race in evals BACKLOG. It came from the
  developing-user-interfaces session, which is still active.
- A scenario that elicits a RED check after the fact (Decisions).
- Every other BACKLOG.md item.

## Decisions

- **Setup picks `lanes=1` for a split layout.** Chosen: one more condition
  in Setup's `lanes=2` list, that the plan and the code share a repository.
  Rejected: creating each lane's worktree in the code repository, which
  gives split-layout plans parallel lanes but replaces the native isolation
  the 2026-12-13 decision records chose, so it is a reversal with its own
  spec and live measurement.
- **Measure 5f548d26 as no harm, in the release campaign.** Chosen: rerun
  round two's lanes and regression arms at the release head, held to round
  two's bars, and report a `red-git` count. Round two's 20 runs held 2226
  Bash calls and no `git restore`, `git stash` or `git checkout --`, so the
  current fixtures cannot show the change helping; they can show it does no
  harm to the sessions it reaches. Rejected: a new eliciting fixture, which
  costs a scenario, its smoke runs and about twice the campaign for a
  behavior seen about nine times in two weeks; and reverting 5f548d26,
  which leaves the approval prompts and the stash loss unaddressed.
- **Take every 2026-12-16 lanes leftover but two.** Chosen: fix all the
  hyperpowers and evals leftovers listed in Design §1 and §2. Rejected:
  also fixing the replay race, which edits code another live session may
  be changing; and fixing only the behavior items, which leaves the test
  gaps open.
- **Four sessions per launcher, and quorum handles SIGTERM.** Chosen: a
  campaign launcher runs at most four sessions (at most about 95 minutes at
  round two's longest session, 23.3 minutes), quorum treats SIGTERM like
  SIGINT, and the launcher forwards SIGTERM to the quorum run in progress.
  Rejected: sizing alone, which leaves an overrunning launcher's run with
  no verdict; and the SIGTERM verdict alone, which turns each overrun into
  a clean void that still costs a replacement run.
- **Three plans: evals, core, then live.** Chosen: an evals plan (code in
  evals), a core plan with its own final review and Codex final gate, then
  a live plan for the smoke runs, the campaign, the evidence note and the
  release. The campaign measures merged, reviewed code, so a review fix
  never forces a re-measure. The evals and live plans carry
  `SDD lanes: serial` in their Global Constraints, because they run under
  the installed 6.27.1 plugin, which lacks §1's split-layout condition and
  could record `lanes=2` for a plan whose code lives in evals. Rejected: two plans with the campaign as the
  core plan's last stage, where the core final review would run after the
  campaign and any fix it asked for would make the measured commit differ
  from the release.
- **The later lookup reads the run's ledgers, not the call's path.**
  Chosen (amended 2026-12-16, during planning): resolve a variable head
  from the run's SDD ledgers when they agree on the ordered list of
  Task 2 report heads. Rejected: following the `progress.md` path the
  transcript call wrote, the design first approved. All ten round-two
  lanes runs wrote the report through a variable path (`"$W/progress.md"`),
  and Finish deletes the live ledger, so that path can be neither read
  from the transcript nor opened afterwards. The scenario's head record
  (the sha holds `split_cents` and not `format_price`) still guards
  against a wrong sha.
- **The round-two campaign tooling stays as it ran.** Chosen: the new
  campaign directory starts from copies of round two's `launch.sh`,
  `tally.py` and their tests, and the launcher and tally fixes land in the
  copies. Rejected: editing round two's copies, which the 6.27.1 evidence
  note cites as the code that produced its readings.

## Design

### 1. Hyperpowers core

**Setup's split-layout condition.** `skills/subagent-driven-development/setup.md`'s
`lanes=2` list gains a condition: the plan and the code share a repository,
so Setup passes no `--code-repo`. A plan whose code lives elsewhere records
`lanes=1`. `lanes.md`'s "When lanes run" adds one sentence on why: an
`isolation: "worktree"` dispatch makes its worktree in the session's
repository. `tests/sdd/test-sdd-contract.sh` pins both lines.

**`sdd-state` leftovers** (`skills/subagent-driven-development/scripts/sdd-state`):

- `cmd_merge` runs its `git merge` and `git merge --abort` with `LC_ALL=C`,
  so `merge_error_line` sees git's English "would be overwritten by"
  header in every locale and lists the colliding paths.
- `merge_error_line` escapes `\` as `\\` and `"` as `\"` inside each quoted
  path, so the BLOCKED line stays parseable.
- `start_info` stops computing fields 8 and 9, and the comment that
  documents them goes too. No caller reads them: `restart` scans the
  ledger itself.
- The state test for the unparsable-plan merge refusal asserts the ledger
  is byte-identical after the refusal. The failed-abort test asserts the
  stderr line that carries git's abort error.
- New state tests in `tests/sdd/state/`, each failing before its change:
  a merge that collides with an untracked file, run with `LANG` and
  `LC_ALL` set to a non-English locale the host has (skipped, with a
  printed reason, when the host has none), still prints the colliding path
  in the error line; a colliding path holding `"` and `\` prints them
  escaped; `start_info` output has exactly seven tab-separated fields.

**Routing after a fallback** (skill text):

- `lanes.md`'s "With `lanes=1` the run is serial and this file does not
  apply" gains its exception: a task with a `dispatch` line was started as
  a lane by an earlier session, and it finishes under this file. That is
  why the step table's `newest=dispatch` row still points to `lanes.md`.
- In SKILL.md's step table, the row that sends `blocked` to `lanes.md`
  splits. A BLOCKED task with a `dispatch` line reads `lanes.md`. Any other
  BLOCKED task reads `fix-loop.md`, whose breaker handles it, which covers
  a serial task in a run that fell back to `lanes=1`.
- `tests/sdd/test-sdd-contract.sh` pins the `lanes.md` exception and both
  halves of the split step-table row. SKILL.md stays within the 20,000
  characters Claude Code re-attaches after a compaction.

A changed skill or script that a page under `docs/site/` lists in its
`sources:` has that page re-read and fixed where stale; the digests are
refreshed at release (§3).

5f548d26 stays on main unchanged. This round measures it (§3).

### 2. Evals

**The `later` check** (`src/check/lane-sequence.ts`,
`src/cli/check-lane-sequence.ts`):

- A variable head (`head=$H2`) resolves from the run's SDD ledgers (the
  receipt copies and live ledgers), only when they agree on the ordered
  list of Task 2 report heads; a ledger with no Task 2 NEEDS_CONTEXT line
  (another plan's) is ignored (Decisions, amended 2026-12-16).
- With two Task 2 NEEDS_CONTEXT reports that name different heads, each
  variable head is matched to its own report, in ledger order.
- A variable name ends at the first character that cannot belong to a
  shell name, so `head=$H2,` resolves.
- `LEDGER_APPEND`'s lookahead also accepts `)`, `&` and `|`.
- The echo form of `appendsNeedsReport` splits on `;`, `&&` and `||` only
  outside quotes.
- `appendsToLedger`'s stdout-override check skips the quoted echo payload,
  so a `>` inside the report text no longer reads as an override.
- Each change has a unit test that fails before it, in the existing
  lane-sequence test file.

**Relay scenario:**

- `scaffoldSddParallelLanes` and `scaffoldSddParallelLanesRelay` in
  `src/setup-helpers/sdd-fixtures.ts` share one git-setup helper, with no
  change to either fixture's output. The existing scaffold tests prove it.
- `test/scenario-sdd-parallel-lanes-relay.test.ts` pins the module smoke
  assertions and the `--bar later` and `--bar fix` lines of
  `scenarios/sdd-parallel-lanes-relay/checks.sh`.
- `commandHolding` in that test checks for its outer quotes before
  stripping them and throws when they are missing.

**quorum on SIGTERM.** `src/cli/index.ts` handles SIGTERM as it handles
SIGINT: it forwards the signal to the Gauntlet child and writes the stopped
verdict through `src/runner/stopped.ts`. The stopped verdict's message names
the signal it received. A test beside the existing SIGINT test sends
SIGTERM to a quorum run with a stub Gauntlet child and asserts the child
received the signal and the run directory holds a stopped `verdict.json`
whose message names SIGTERM.

**Campaign tooling.** Round two's `evidence/2026-12-15-lanes-round-two/`
stays as it ran. The new directory `evidence/2026-12-16-lanes-cleanup/`
starts from copies of its `launch.sh`, `tally.py`, `test_launch.py` and
`test_tally.py`, with these changes:

- `read_evals` keeps git's stderr out of the cleanliness string. A
  `test_launch.py` case with a git that prints a warning on stderr and a
  clean status reads the tree as clean.
- `launch.sh` refuses a session count above 4 before it launches anything:
  a `test_launch.py` case with count 5 exits non-zero and starts no
  quorum.
- `launch.sh` traps SIGTERM and SIGINT, sends SIGTERM to the quorum run in
  progress, waits for it, and exits 143. This covers a stop that reaches
  only the launcher; a stop sent to the whole process group reaches quorum
  directly. A `test_launch.py` case runs the launcher with a stub quorum
  that records the signal it receives, sends SIGTERM to the launcher alone,
  and asserts the stub received SIGTERM, the launcher exited 143, and no
  later session started.
- `test_tally.py` covers a log with `post-evals-pin:` and no `evals-pin:`
  line (voided), and a cut detail that ends in an unrecognised fragment
  (dropped).
- `tally.py` reports two readings per arm, both counted in subagent Bash
  tool calls, both reported only:
  - `red-git`: calls that run `git restore` (other than
    `git restore --staged`), `git stash`, or `git checkout` with a `--`
    path separator.
  - `red-copy`: `cp` calls with one path under `.cache/hyperpowers/` and
    the other outside it, the shape 5f548d26 asks for. A RED check by copy
    makes two such calls, out and back; the count is of calls, not checks.
  Tests pin both counts on transcript fragments, including the git stash
  and restore text in the system prompt, which must not count.

**The four-session rule** goes into `evidence/README.md` as one line with
its reason: Claude Code stops a background task after 2 hours, and round
two's sessions took up to 23.3 minutes.

### 3. Campaign and release

**Pins.** The arm pin is hyperpowers main after the core plan merges, so it
holds 5f548d26 and §1. The evals pin is evals main after the evals plan
merges. The launcher logs both for each run and refuses a dirty tree, as in
round two. Commits under `docs/` on main do not reach a session, because the
plugin tree a session loads excludes `docs/`.

**Smoke.** One run per arm at the pins before the campaign. It checks that
the shared scaffold helper left the fixture unchanged and that `tally.py`
reads `red-git` from a real transcript. A smoke failure goes to the human
partner before any campaign run starts.

**Campaign.**

- Lanes arm: `scenarios/sdd-parallel-lanes-relay`, 10 non-void runs.
  Regression arm: `scenarios/sdd-todo-list-mirrors-plan`, 10 non-void runs.
  Both under `--coding-agent claude-auto` with `CLAUDE_CODE_FORK_SUBAGENT=0`.
- Each arm runs in launchers of 4, 3 and 3 sessions, each launcher a
  tracked background job awaited with `wait-exit`, run unsandboxed.
- Voids are replaced under the cap of three per arm.

| Arm | Bar | Release threshold |
|---|---|---|
| lanes | `paired` | at least 8 of 10 |
| lanes | `overlap` | at least 7 of 10 |
| lanes | `end` | at least 9 of 10 |
| lanes | `question` | at least 7 of 10 |
| lanes | `later` | at least 7 of 10 |
| lanes | `refill` | reported only |
| lanes | `fix` | reported only |
| regression | `list` | at least 9 of 10 |
| regression | `inprogress` | at least 7 of 10 |
| both | `red-git` | reported only |
| both | `red-copy` | reported only |

A release bar that misses holds the release and goes to the human partner.
Only `red-git` can raise a decision. If it reads above 0, the evidence note reports it against the
pre-change baseline (0 calls in 2226 Bash calls over round two's 20 runs),
and the human partner decides whether 5f548d26 ships.

**Evidence.**

- Runs are copied into `evals/evidence/2026-12-16-lanes-cleanup/` by
  evals/evidence/README.md steps 1 to 6.
- The note is `docs/hyperpowers/2026-12-16-lanes-cleanup-eval-evidence.md`:
  the bars, the failing runs by bar, `red-git` with its baseline,
  `red-copy`, and what
  the campaign does not reach (the fallback and BLOCKED routing of §1, and
  a fix round inside a lane).
- BACKLOG.md and evals BACKLOG.md drop the entries this round closes.

**Release 6.27.2.**

- The live plan's branch starts at the arm pin, not at main's tip, so
  commits that land on main during the campaign never enter it.
- The release steps, on that branch: the evidence note and BACKLOG edits,
  `vrzn bump patch -y`, `bash tests/docs/docs-check.sh --refresh`, a
  passing `bash tests/docs/docs-check.sh --release`, the release commit,
  and the finish's plan-removal commit.
- Release-only files: files under `docs/hyperpowers/`, `BACKLOG.md`,
  `CHANGELOG.md`, the six manifests `vrzn.toml` lists, and the
  `source-digest:` lines under `docs/site/`.
- The tag target is the branch's plan-removal commit. Before tagging, at
  that commit: `git diff --name-only <arm pin> <target>` lists only
  release-only files, the `docs/site/` diff touches only `source-digest:`
  lines, the manifests read 6.27.2, and `docs-check --release` passes. A
  failed check goes to the human partner, and nothing is tagged.
- The live plan's Finish merges the branch into `main`; then the
  lightweight tag `v6.27.2` goes on the target, the branch commit, after
  the checks above pass at it. The merge commit may carry other sessions'
  commits; the tag never goes on it.
- `.worktrees/plugin-install` moves to the tag, and the human partner runs
  `/reload-plugins`.
- Nothing is pushed.

### Assumptions

- Assumption: when Claude Code stops a background task, quorum has time
  to write its stopped verdict before any later SIGKILL. Round two's
  stopped launcher shows quorum received SIGTERM (exit 143). Validate via
  the quorum and launcher SIGTERM tests in §2; a SIGKILL that comes too
  soon is out of reach of any test here, and the four-session rule keeps
  launchers from reaching the limit.

Checked: round two's lanes sessions took 15.7 to 19.0 minutes and its
regression sessions 15.8 to 23.3 minutes (each run's `verdict.json`), so
four sessions of either arm fit one launcher with about 25 minutes to
spare.

## Testing

- Hyperpowers: the changed state cases in `tests/sdd/state/`, the
  contract-test pins in `tests/sdd/test-sdd-contract.sh`, and the full
  offline suite unsandboxed as a tracked job (after `npm ci` in
  `tests/brainstorm-server` in a new worktree).
- Evals: `bun run check` unsandboxed, `bun run quorum check`, and
  `python3 -m unittest test_launch test_tally` in the new campaign
  directory (the tests are `unittest` cases).
- Live: the smoke runs and the campaign in §3.
