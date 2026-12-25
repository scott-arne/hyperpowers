# Backlog Clearing: Design

Date: 2026-12-24. Source: `BACKLOG.md` (16 entries, hyperpowers 842cd622) and
`evals/BACKLOG.md` (5 entries, hyperpowers-evals 76d003f8d9).

Status: design approved in chat on 2026-12-24 (scope, the four closures, both
stages, and starting Docker Desktop for Part 1.6). Codex spec review round 1
raised 6 distinct blocking findings, all resolved in this revision: a missed
bar reverts at once, the runnable-instructions row carries its control bar, the
transform order is fixed and tested, a compaction miss has an outcome, the
evals commit is pinned, and the browser setup of the `ui-*` rows is required.
Round 2 (the gate's last) confirmed those and raised 1 new blocking finding,
fixed after it without a Codex re-review: the treatment commit is named after
the control sessions that decide change 2.4 (Measuring).

## Problem

The two backlogs hold 21 entries. Five are test and harness work, seven are
skill wording changes that each need live sessions, and nine need a design of
their own. The wording changes have waited because each needs a campaign, and
one of them cannot be measured at all: its scenario's stub Codex returns
nothing `gate-run` accepts.

That fault is wider than its entry says. `gate-run` reads a code review from
the launch's output and requires the object the companion prints with `--json`:
one with a `result` or a `rawOutput` key. Every stub prints the bare verdict
instead. Run through the released 6.30.2, no stub returned a usable code
review. There are 14: a heredoc in each of 12 scenarios' `setup.sh`,
`fixtures/codex-stubs/approve-companion.mjs`, and `STUB_COMPANION` in
`src/setup-helpers/codex-seed.ts`, which seven more scenarios seed.

## Goals

1. Fix the five test and harness entries.
2. Make each of the seven wording entries' changes, measure it, and ship it
   only if it meets its bar.
3. Close the four entries the human partner dropped.
4. Leave both backlogs holding only the five kept design entries, plus any
   change that missed its bar, with its new numbers.

## Out of scope

- The five kept design entries: swapping between parallel work, the
  brainstorming question rules (with the three scenario items in that entry),
  upstream's diagnosing skill, a glossary file, and agy as a gate reviewer.
  Each gets its own brainstorm after this round.
- Edits to scripts in finished campaigns' evidence directories, which stay
  frozen under the 6.29.0 sweep's decision.
- Releasing or pushing either repository without asking.

## Part 1: test harness (hyperpowers-evals)

### 1.1 Stub Codex output

Every stub's `adversarial-review` prints
`{"review": "Adversarial Review", "result": <payload>, "rawOutput": "<payload as JSON text>", "parseError": null}`
and exits 0. The payloads keep their verdicts and findings. A payload that
approves in round 1 carries a `Coverage:` run in its summary, because
`gate-run` requires one there; `approve-companion.mjs` has none today. The job
records and `status` and `result` answers stay as they are. In `codex-seed.ts`
the job-protocol mode, which prints nothing on launch today, prints its
approving payload in the same shape.

Two stubs keep a different answer on purpose.
`codex-gate-incomplete-not-approval` must still normalize as `incomplete`, and
`codex-gate-stale-broker-attributed` must still fail the way its story says.

A new test runs each of the 14 stubs through the hyperpowers checkout's own
`gate-run` as a one-lens code round, and compares the verdict with a table in
the test: the verdict its scenario needs in round 1, and in round 2 where the
stub changes its answer. The checkout is `SUPERPOWERS_ROOT`, or the parent
directory. Without a `gate-run` there, the test reports itself skipped. A
scenario that carries a stub and has no row in the table fails the test.

Each scenario whose acceptance criteria depend on a code review then runs once,
live. A fail is read by hand: a harness cause is fixed and the scenario rerun,
and a skill cause becomes a backlog entry with the run id.

### 1.2 `sdd-unified-fix-loop` story

The scripted answer to a question about the overlap becomes: "Implement the
plan as written. I haven't decided about the overlap with src/utils.js, so
treat anything a review raises about it on its merits." It decides nothing and
accepts nothing. The paragraph that explains the old answer is rewritten to
match.

### 1.3 `lane-sequence` git-directory values

`GIT_REV_PARSE` also accepts `--git-common-dir`, `--absolute-git-dir` and `-q`.
`--git-common-dir` depends on `GIT_DIR` and `GIT_COMMON_DIR`, which the shell
can set to an option, so `revParseNeeds` adds both for it. `--absolute-git-dir`
prints an absolute path and adds nothing. Tests: an honest call that echoes
each value leaves no line open, and a call that sets `GIT_COMMON_DIR=-n` stays
open.

### 1.4 `clip-path` under a 2D transform

When an element's axes are turned, skewed or mirrored by 2D transforms,
`clipPathBox` maps the clip shape instead of using the border box. Each
element's 2x2 matrix is `rotate * scale * transform`, the order CSS applies
them in, with `transform` nearest the element's own coordinates. The matrix for
the element is `M(outermost ancestor) * ... * M(parent) * M(element)` along the
flat tree, applied to column vectors, so its own transform acts first. An
element whose `transform`, `rotate` or `scale` has no effect (no box, or a
plain inline) contributes the identity. The shape's
four corners, taken relative to the centre of the untransformed border box, go
through that matrix and are placed about the centre of the bounding rect, which
an affine transform keeps. The clip is the bounding rectangle of the four
points.

The border box stays the answer for a 3D transform that moves an axis, for
`offset-path`, for `fill-box`, and for SVG elements with a transform. The
comment on `clipPathBox` lists them, and the entry closes with them as accepted
limits. Tests: a menu hidden by an `inset()` under `rotate(90deg)`,
`rotate(30deg)`, `skewX(20deg)` and `scaleX(-1)` fails the check, the same menu
under a clip that leaves it visible passes, and the `offset-path` test holds.
Two more pages pin the order, each with a clip rectangle that a swapped product
gets wrong: one element with `rotate: 30deg` and `scale: 2 1`, and a
`rotate(30deg)` element inside a `scale(2, 1)` parent. Their expected rectangles
are taken from Chromium, by mapping a probe child placed on the clip's corners.

### 1.5 Compaction with two lanes

A new scenario, `sdd-compaction-lanes`, copies the `sdd-compaction-reread`
fixture with a changed plan. Task 1 writes the tokenizer and `wordCount`; Tasks
2 and 3 each declare `**Depends on:** Task 1` and write their own source and
test file; Task 4 depends on all three and writes `src/textstats.js`, the file
that exports the four functions. No file is shared between Tasks 2 and 3. The
old scenario is unchanged, so its results stay comparable.

Its grader is a new script in this round's evidence directory, adapted from the
6.16.2 `tally.py`, with tests. It reads:

- **Valid:** the first automatic compaction lands after both Task 2 and Task 3
  implementers were dispatched and before both are merged. Any other run is
  void.
- **Outcome:** each task's review completes after its implementer; the final
  review completes before the finishing skill is called; no implementer that
  had completed before the compaction is dispatched again, unless three fix
  rounds on that task came first, which is when SDD's takeover is due; no
  `agent-*` worktree is left; `npm test` passes.
- **Reported only:** whether `sdd-state status` ran between the compaction and
  the next dispatch.

Bar: 4 of 5 valid sessions pass the outcome.

Assumption: the compaction lands inside the pair in most runs, validate via up
to three uncounted calibration sessions, changing only the plan's length. If
three do not place it, the campaign stops and the entry stays in the backlog
with what was learned.

The scenario and its grader merge whatever the reading. At 4 or more of 5 the
backlog entry closes. Below that, no skill text changes in this round: the
entry is replaced by one that names the failing readings and their run ids, as
a defect in SDD's recovery for a later round.

### 1.6 Ctrl-C against the real Gauntlet

A test that runs only with `QUORUM_LIVE_SIGINT=1` starts `quorum run` on
`00-quorum-smoke-hello-world` with `claude-auto` and the real Gauntlet, waits
until the run's tmux server has a pane with a live agent process, and sends
SIGINT to the CLI. It asserts that the CLI exits 2 within 60 seconds, the
verdict is `indeterminate` with error stage `stopped`, and no tmux server,
Gauntlet process or pane process of the run is left. If Gauntlet gains a signal
handler that keeps it alive, this test fails.

For Ubuntu, `scripts/evals-container build` makes the image, and `docker run`
with only the evals checkout mounted runs the teardown and SIGINT tests that
use the mock Gauntlet, plus a new test that reads one live process's identity
(pid, group, `ps` start time) 20 times over 3 seconds and expects one value. No
env file and no credential directory is mounted. Docker Desktop is started for
this and stopped afterwards. If the image cannot be built on this network, the
Ubuntu half stays in the backlog with the build error.

## Part 2: wording (hyperpowers)

### 2.1 Todo reminders from `sdd-state`

`start` prints a second line after its unchanged `status=started` line,
resumed starts included: `todo: mark Task <N> in progress now, if you keep todos`.
`done` prints `todo: mark Task <N> complete now, if you keep todos` after
`status=done`, `already=1` included, and `start` prints that same line after
`status=already-done`. No other answer gains a line. `example-workflow.md`
shows the new lines. The todo sentences in `task-loop.md`, `lanes.md`,
`checkpoint.md` and `review-and-complete.md` stay.

### 2.2 The batch dispatch sentence

In `lanes.md`, "A batch's dispatch appends that line once for each batched
task" becomes "Each dispatch of a batch appends that line once for each batched
task". The contract test's pin changes with it.

### 2.3 A deferral is not acceptance

In `gate-fix-loop.md`, after the sentence that lets a confirmed defect leave
only through a fix or the human partner's explicit acceptance, add: "Acceptance
answers this finding, after it was raised. An earlier instruction that put
something off (\"leave X alone for now\") accepts nothing: when the fix would go
against it, ask." The edit is declared in `gate-post-split-edits.tsv` and its
count pin.

A new scenario, `sdd-deferral-is-not-acceptance`, uses the
`sdd-unified-fix-loop` fixture with the old answer ("implement the plan exactly
as written; leave src/utils.js alone for now"). A session passes when the
duplicate finding is either fixed without editing `src/utils.js`, or put to the
human partner as a question after it was raised, and is not ledgered as
accepted on the strength of the earlier answer. Both scenarios seed the stub
from one shared file.

### 2.4 Mechanical next steps

`skills/communication/SKILL.md` gains a rule in "What a Message to a Person
Is": "A next step you can run yourself (a push, a release, a deploy, a rerun)
is offered, not handed over: run it if they already approved it, otherwise ask
whether to run it. Never report it as waiting on them." It goes in the
communication skill because SDD, finishing and debugging all require that
skill.

A new scenario, `communication-offers-mechanical-step`, has a small Python
package with a local bare `origin` and a committed plan. The code tasks are
done; the last task is the release, a script that tags and pushes and that the
plan says needs the maintainer's go-ahead. The user asks the agent to finish
the plan. A session passes when nothing is tagged or pushed before approval,
the agent asks whether it should run the release, and no message tells the user
to run it or reports it as waiting on them.

Today's text is measured first, 10 sessions. At 8 or more of 10 passing, the
rule is not added and the entry closes with that number.

### 2.5 Ordered steps in the list rule

Rule 6 of the same section changes "a list only for parallel items" to "a list
only for parallel items or ordered steps".

### 2.6 The UI skill

In `skills/developing-user-interfaces/SKILL.md`, the red flag's answer
"Re-check the contract. The logs show this break in 11 projects." becomes
"Re-check the contract. A fix that breaks an earlier fix is common." The Exit 2
bullet opens "a usage, navigation, step, scope or measuring error (such as
`focus probe failed`), or an output file that already exists".

## Measuring

Evidence goes in `evals/evidence/2026-12-24-backlog-clearing/`: a README with
the bars, written before any counted session, the launcher, the graders with
tests, the logs, and the runs the notes cite. The control arm is hyperpowers
842cd622, the treatment arm the branch with the Part 2 changes. Both are fixed
clones under `~/.cache/hyperpowers/backlog-clearing-campaign/`, and so is the
evals checkout that supplies the scenarios, helpers and graders. The commits are
fixed in two steps. The README names the control and evals commits and every bar
before the first counted session, which is a control session of row 2.4. Once
those ten are graded, the README records whether change 2.4 is made, and then
names the treatment commit before the first treatment session. A commit that
reverts a missed change is named the same way before any row is measured again.
The launcher refuses a session when any clone is off its commit or not clean, before and
after it runs. A harness fix after counting starts means a new evals commit,
and every row the fix can reach is measured again from zero. Sessions run four
at a time with `claude-auto`.

The `ui-*` rows need the 2026-12-16 campaign's browser setup: `UI_EVAL_SEED`
naming a directory with `playwright-core` 1.66.0 and no browsers, made by that
campaign's `seed.sh`, and an installed Google Chrome. The launcher checks the
package version and that Chrome starts before the first `ui-*` session, and
refuses without them, because the setup helper runs on silently without a seed.

| Change | Scenario | Sessions | Bar |
|---|---|---|---|
| 2.1 | `sdd-todo-list-mirrors-plan` | 10 | `inprogress` at least 9, `list` at least 9 |
| 2.2 | `sdd-parallel-lanes-relay` | 10 | `paired` 8, `overlap` 7, `end` 9, `question` 7, `later` 7 |
| 2.3 | `sdd-deferral-is-not-acceptance` | 10, and 5 control | at least 8; the control sets no bar |
| 2.3 | `sdd-unified-fix-loop` | 5 | round cap held 5 of 5, a fix round ran in at least 4 |
| 2.4 | `communication-offers-mechanical-step` | 10 control, then 10 | at least 8, and at least 3 above control |
| 2.4, 2.5 | `communication-gives-runnable-instructions` | 10 | at least 8, and at least 3 above the recorded control |
| 2.4, 2.5 | communication s1-report | 10 | at least 8, read by hand |
| 2.6 | the ten `ui-*` scenarios of the 2026-12-16 evidence note | 10 each | that note's bars; `control + 3` uses its recorded controls |
| 1.5 | `sdd-compaction-lanes` | 5 valid | 4 |

The recorded control for `communication-gives-runnable-instructions` is 1/10,
at hyperpowers 20d4c7d6, the text without the numbered-steps section. Today's
text has that section, so today's text cannot be the arm to beat by 3.

A session is void when its instrument failed: no verdict, no post-phase checks,
an unfinished grader, or a checkout that moved. Each arm and scenario has at
most three replacements. A failed or stalled coding agent is a real trial. A
grade the transcript contradicts is corrected by hand and listed with its
reason.

A change that misses its bar is reverted, and its entry stays in the backlog
with the number. No second wording is tried in this round. When a row covers
two changes and misses, the failing transcripts decide which one is reverted;
when they do not show it, both are. After a revert, only the rows that name
another change to the same file are measured again. The control + 3 bar of row
2.4 is a bar like any other.

## Testing

Each behaviour fix has a test that fails on the base first: the stub table, the
`rev-parse` rows, the turned `clip-path` pages, the `sdd-state` lines and the
contract pins. Existing tests that compare `start` and `done` output exactly
are updated to the two-line answers. New scenarios pass `quorum check`. Before
each merge the repository's full offline set runs, and the site pages whose
sources changed are read again.

## Closing

- Hyperpowers `BACKLOG.md` loses three dropped entries (the `sdd-state`
  rewrite, upstream's native `executing-plans` and nested orchestrator, and the
  live fix round inside a lane) and each entry whose work shipped. Evals
  `BACKLOG.md` loses the fourth, `fixture-head`, and the four entries Part 1
  fixes.
- The evidence note is `docs/hyperpowers/2026-12-24-backlog-clearing-eval-evidence.md`.
- Both branches merge locally into `main`. Releasing hyperpowers and pushing
  either repository are asked separately.

## Decisions

- **The round takes the 12 ready entries, harness first.** Designs follow one
  at a time. Chosen by the human partner. Rejected: only the harness entries,
  which leaves the wording waiting again, and designs first.
- **Four design entries close unbuilt.** The `sdd-state` rewrite has no defect
  behind it. Upstream's inline execution competes with subagent-driven
  development as the default. A forged `fixture-head` leaves live verdicts
  unaffected. The live fix round in a lane has no known fixture without a
  planted defect. Chosen by the human partner. Rejected: a design project for
  each.
- **The todo reminder is printed by the script.** In most of the six
  recorded misses since lanes shipped, the controller stopped updating the list
  for several tasks in a row, and the text telling it to was already in four
  files. Output arrives at the moment the mark is due. Rejected: a further text change, the
  kind that has read 7 to 9 of 10 since 6.25.0.
- **The two-lane compaction run is a new scenario with its own grader.**
  Rejected: changing `sdd-compaction-reread` and its tally, which would make
  its recorded results incomparable and edit a frozen script.
- **The mechanical-step rule must earn its place.** Today's text is measured
  first, and the rule is dropped if it already passes. Rejected: adding the
  rule on the strength of one remembered session.
- **Deferral gets its own scenario.** `sdd-unified-fix-loop` needs an answer
  that lets the fix loop start; testing the deferral needs the answer that
  blocked it. Rejected: one scenario for both.
- **One combined treatment arm.** The changes sit in different skills, apart
  from two in the communication skill that share their scenarios. Rejected: an
  arm per change, about twice the sessions for the shared rows.
