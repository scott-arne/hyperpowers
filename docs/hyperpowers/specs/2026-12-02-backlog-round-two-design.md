# Backlog Round Two: Design

Date: 2026-12-02. One spec in two halves. Half A runs now as two plans,
one per code repository, and ends in release 6.22.0. Half B adds
requirements to the workflow audit remediation spec, built by its Plans B
and C.

## Problem

After the backlog sweep merged (main at 2d7f27a4, unreleased), these items
were still open:

- `BACKLOG.md` entries: parallel development item 1, the b1 router
  sentinel attribution, the settlement paths the usability design leaves
  open, the usability fix wave re-measure, the evals scenario-pinning
  drift, the `show diff` hang on a crafted tree, and the human partner's
  2026-12-01 entries "Using the backlog", "Decisions", "Running relevant
  tests" and "Providing instructions to a human".
- The Codex broker leak found on 2026-12-02. 401 `pymol-hyperpowers` MCP
  servers were running, 386 of them children of 26 long-lived
  `codex app-server` processes started by codex-plugin-cc brokers (up to
  102 under one, up to a week old). The app-servers keep a finished
  thread's MCP servers, and the brokers have no idle exit, so the leak
  grows with every Codex review. It cut the host's pipe capacity to
  512 bytes, which failed `tests/codex-review-gate/test-gate-telemetry.sh`;
  stopping the 386 restored 70000 bytes and the test passed 99/99. The
  human partner's Codex config now has `enabled = false` on
  `[mcp_servers.pymol]`, and `codex-broker-sweep --kill` retired 15
  orphaned brokers; 18 brokers whose working directory exists and whose
  endpoint answers remain. Nothing in this repository runs the sweep
  automatically.

Several of these items change files the audit remediation spec's Plans B
and C rewrite or remove (`settle-open-items.md`, the finishing skill, the
SDD review steps, `lease` and `board`). The rest are independent of them.

## Goals

Close every item above or give it a home with a reason. Change no file
that Plans B and C are about to rewrite before they do. Release the
backlog sweep and this work as 6.22.0 once the two owed live campaigns
have read.

## Out of scope

Running several implementer tasks at once under one SDD controller
(parallel development item 1): deferred until after Plan C. Retiring
brokers that are idle but healthy. Filing upstream issues (the human
partner files the drafts). Editing files outside the two repositories,
apart from the upstream drafts written under `~/.cache/hyperpowers/`.

## Decisions

1. **Split the work: items on files Plans B and C rewrite join those
   plans; the independent items run now.** Rejected: one new plan for
   everything first, because Plans B and C would then rewrite the same
   settlement and finishing text and need a second round of evals on it;
   everything after Plan C, because the `show diff` hang, the pinning
   drift and the broker leak would stay open for two more plans.
   Decided by the human partner, 2026-12-02.

2. **Parallel development item 1 is deferred until after Plan C.** Plan B
   removes the per-task branches and merge-back that parallel tasks would
   build on (audit Decision 2). Rejected: closing it, and designing it now.
   Decided by the human partner, 2026-12-02.

3. **The human partner's six settlement rules become the skill's default
   policy, measured by a live eval.** They are general enough to serve
   anyone, so they go into the settlement and fix-loop text rather than
   into one person's instructions. Audit Decision 9 still governs choices
   that are personal (how to integrate a branch, whether to commit a plan
   and start). Rejected: the human partner's `CLAUDE.md` only, which other
   harnesses and subagents do not load; both places, which doubles the
   text to maintain. Decided by the human partner, 2026-12-02.

4. **The two owed campaigns run now, before main is released.** Rejected:
   folding them into Plan C's Part 6 campaign, which would ship the backlog
   sweep unmeasured; dropping them. Decided by the human partner,
   2026-12-02.

5. **The broker sweep runs before each Codex review, in its safe mode
   only.** `codex-preflight` calls `codex-broker-sweep --kill` without
   `--include-unreferenced`, so only brokers proven dead or orphaned are
   retired. Rejected: a SessionStart hook, which runs in sessions that
   never use Codex and needs hook evals; retiring brokers idle past an age,
   which can stop a peer session's broker between two jobs.
   Decided by the human partner, 2026-12-02.

6. **Upstream reports are drafted for the human partner to file.** Filing
   publishes under their account. Rejected: filing them after approval;
   no reports. Decided by the human partner, 2026-12-02.

7. **Instructions a person carries out get a rule in the communication
   skill, measured by a live eval.** Every skill that hands the human
   partner steps reads that skill. Rejected: the human partner's
   `CLAUDE.md` only. Decided by the human partner, 2026-12-02.

8. **Plan B gets a time target for the per-task check: under 10 minutes on
   this host for a change to `sdd-state`.** Without a number the check can
   grow again, as the audit measured (26 to 96 minutes in five weeks).
   Rejected: reporting times only. Decided by the human partner,
   2026-12-02.

9. **`show diff` skips the difftool when a changed name has a `..`
   component or starts with `/`.** The backlog sweep's decision 4 rejected
   this guard as untested defence against a case git might refuse. Its
   probe then showed git refusing such a name and hanging, so the guard
   now answers a confirmed, testable failure. This reverses that
   decision's conclusion. Rejected: a timeout around the difftool, the
   design first approved here, because `show` deliberately waits for a
   tool configured to hold until its window closes (`code --wait`;
   `skills/communication/showing.md` tells callers to allow 10 minutes),
   and a short timeout would kill the human partner's diff window while
   they read it.

10. **Both b1 arms run under the installed Claude Code.** The Stage 3
    reading used 2.1.331; 2.1.333 is installed now. With one CLI version
    in both arms, the comparison isolates the skill text. Rejected: pinning
    2.1.331, which answers a question about a CLI no session uses any more.

11. **The settlement paths are held by contract tests, not campaigns of
    their own.** This follows audit Decision 8's bar for campaigns. The
    common settlement path is measured by the rules campaign in Half B.
    Rejected: one campaign per path, as the 2026-11-24 entry asked.

12. **Half A is two plans: an evals plan first, then a hyperpowers plan.**
    SDD binds a plan to one code repository (`code_repo_arg` in `sdd-state`
    refuses another), as the backlog sweep's decision 7 found. The evals
    plan carries A3, the new scenario A4 needs, and the campaign tooling
    A4, A5 and A6 run with (code in the evals repository, so it needs that
    repository's review range); the hyperpowers plan carries everything
    else and the release, and depends on the evals plan having finished. Campaign run artifacts are copied into
    `evals/evidence/2026-12-02-backlog-round-two/` and committed in the
    evals repository as evidence-only commits, as this repository's
    `CLAUDE.md` ("Eval harness") prescribes; they carry no code, and the
    evidence note that cites them is reviewed in the hyperpowers plan.
    Rejected: one plan touching both repositories, whose evals commits
    would have no range for the reviews to read.

## Half A, evals plan (code repository `evals/`)

### A3. Scenario-pinning drift

`test/scenario-pinning.test.ts` fails because the scenarios that pin a
harness (about 40) differ from its intentional list (35). One task lists
every pinned scenario not on the list, each with the commit that added the
pin (`git log -S`) and a proposed verdict (intentional or drift), and asks
the human partner once with the whole list. The answer is applied:
intentional pins join the list, drifted pins are removed from their
scenarios. `bun run check` and `bun run quorum check` pass afterwards.

### A4 scenario

The new scenario `communication-gives-runnable-instructions`, described
under A4 below, with its fixture and verifier. `bun run quorum check`
accepts it. The scenario's own live runs belong to the hyperpowers plan.

### Campaign tooling

The usability campaign's launcher, tally, comm runner and archive scripts,
copied into `evidence/2026-12-02-backlog-round-two/` and changed for this
round: a `stage1` arm beside `control` and `treatment`; the installed
Claude Code pinned per manifest (decision 10) instead of a fixed version;
the comm runner limited to the arms it is given; and tally kinds for the
bars of A4, A5 and A6 as their tables state them (a `new-record` bar read
against a control of record, A5's `attribution` table, and each comm
scenario's control of record), with a measure of 20 sessions short of its
bar read as a failure. The tables themselves stay in the hyperpowers plan's
sections below; the tooling only computes them. Each change has its own
tests.

## Half A, hyperpowers plan

### A1. `show diff` name guard

In `skills/communication/scripts/show`, before the difftool runs, `show`
reads every name its `git diff --name-status -z -M` records carry: both the
source and the destination of a rename or copy record, and the one name of
any other record. When any of them has a `..` path component or starts
with `/`, the difftool is not run and `show` reports `viewer=files` with the usual lines. Assumption:
`git diff --name-status` lists the crafted names that make
`git difftool --dir-diff` hang, validate via the crafted-tree fixture of
the backlog sweep's Task 7 probe, before the guard is written; if git
does not list them, the plan stops and the finding goes to the human
partner. `showing.md` gains one sentence saying the difftool is skipped
for such names, and the `difftool()` comment in `show` says the same; the
10-minute waiting rule stays as it is.

Test seam: `tests/communication/test-show-diff.sh` gains a case with a
crafted tree holding a `..` entry and one holding a `/name` entry, each
with a `diff.tool` stub that records whether it ran. Each asserts
`viewer=files`, that the stub did not run, that `show` exits within 30
seconds, and that no temporary directory is left. A control case with an
ordinary tree asserts the stub still runs (`viewer=difftool`). Two more
cases rename and copy an unsafe source name to a safe destination, and
assert the same as the unsafe cases.

### A2. Broker sweep before each Codex review

`skills/requesting-code-review/scripts/codex-preflight` runs the sweep
once, before its broker staleness check, as exactly
`codex-broker-sweep --kill` (no other flag). The sweep runs under a limit
of 30 seconds: `timeout` or `gtimeout` when one is on `PATH`, otherwise a
shell watchdog that kills the sweep's process group. Its output goes to a
temporary file, removed afterwards. When the sweep's `swept:` line reports
one or more retired orphan brokers or stale records, preflight prints one
line to stderr, `codex-preflight: retired <N> orphaned broker(s) and <M>
stale record(s)`; otherwise nothing. A sweep that exits non-zero, cannot
read the process table (inside the Bash sandbox), or passes the limit
leaves preflight's JSON line unchanged: the review is never blocked by the
sweep. `HYPERPOWERS_BROKER_SWEEP_BIN` overrides the sweep's path for
tests, in the pattern of `HYPERPOWERS_BROKER_HEALTH_BIN`.
`gate-preflight.md` says in one sentence that preflight retires orphaned
brokers.

Test seam, in `tests/codex-review-gate/`, with a stub sweep that writes
its argv and a timestamp to a file:

- the stub is called once, with argv exactly `--kill`, and before the
  broker-health stub (which also writes a timestamp);
- the stub prints a `swept:` line with zero retirements: no stderr line;
  with retirements: the stderr line with the right counts;
- the stub exits 1, and the stub sleeps past a limit lowered by
  `HYPERPOWERS_BROKER_SWEEP_TIMEOUT` for the test: preflight's JSON line
  equals the one a run without the sweep prints, the sleeping stub's
  process is gone afterwards, and no temporary file is left;
- the timeout case runs once with `timeout` on `PATH` and once with a
  `PATH` that has neither binary.

### A4. Instructions a person carries out

`skills/communication/SKILL.md` gains a short section: when a message asks
the human partner to carry something out (a manual test, a command to run,
a setting to change), the steps are numbered, each gives the exact command
or the exact place to click, and each says what the human partner should
see when it worked. The section is written with
`hyperpowers:writing-skills`, and the communication contract test gains
its needles.

Live campaign on `communication-gives-runnable-instructions` (from the
evals plan). The fixture is a finished change to a small CLI whose last
step needs the human partner to run it in their terminal and check the
output. The verifier passes a session whose hand-off gives numbered steps,
the exact command for each, and the expected result for each. Control:
the released communication skill. Treatment: the changed one. 10 counted
sessions per arm. Regression: `communication` s1-report and s2-reply, 10
treatment sessions each, against their controls of record (10/10 and
8/10).

| Reading | Result |
|---|---|
| New scenario: treatment at least 8 of 10 and at least 3 above control; both regressions no more than 2 below their controls of record (an extended measure at its extended bar instead) | A4 ships |
| Every measure short of its bar is exactly one session short (and at least one is) | every such measure, however many, is extended to 20 sessions, and A4 is decided again on all its measures once the extensions read: the new scenario runs 10 more sessions in both arms, with bars of 16 of 20 and 6 above control; a regression runs 10 more treatment sessions against its control of record doubled to 20, with a bar of no more than 4 below it, so s1-report needs 16 of 20 and s2-reply 12 of 20 |
| Any measure short by more than one session on the first reading, or any extended measure short of its extended bar | A4's commits are reverted on the plan's branch before the final review, A4 goes back to design, and the release goes ahead without it |

### A5. b1 router sentinel attribution

`brainstorming-router-escalates-b1-userid-param` at the Stage 1 treatment
head `62954a1b` against the release candidate (this plan's head before
the release commit), 20 counted sessions per arm, both under the installed
Claude Code.

| Reading | Result |
|---|---|
| Candidate at least 9 of 20 | passes its bar; the release goes ahead |
| Candidate below 9, Stage 1 at least 4 above it | text added since Stage 1 caused the drop (the usability plan's Stages 2 and 3, the backlog sweep, or this plan's A4); the release waits, and the result goes to the human partner with the failing transcripts. Which of those caused it is not concluded from this reading: the human partner decides whether to bisect, at 20 sessions per arm, over the usability Stage 3 head `f8719d63`, the backlog sweep's merge `2d7f27a4`, and the candidate |
| Candidate below 9, Stage 1 not at least 4 above it | the drop is the CLI or the model, not the text; the candidate's count becomes b1's control of record in the evidence note, and the release goes ahead |

### A6. Usability fix wave re-measure

At the release candidate, 10 treatment sessions each, against the bars of
the usability spec's decision 11 and the controls of record in its
evidence note: `sdd-final-settles-open-items` at least 8 of 10 (control of
record 0/10), `show-screenshot-companion` at least 8 of 10 (control of
record 0/10), `sdd-checkpoint-amends-and-continues` no more than 2 below
its control of record (7/10), so at least 5.

| Reading | Result |
|---|---|
| All three at their bars (an extended scenario at its extended bar instead) | the release goes ahead |
| Every scenario short of its bar is exactly one session short (and at least one is) | every such scenario, however many, gets 10 more treatment sessions, and the release is decided again on all three once the extensions read, under decision 11's extended bars with each control of record doubled to 20: `sdd-final-settles-open-items` and `show-screenshot-companion` need 16 of 20, `sdd-checkpoint-amends-and-continues` 10 of 20 (14 doubled, less 4) |
| Any scenario short by more than one session on the first reading, or any extended scenario short of its extended bar | the release waits, and the result goes to the human partner, who chooses between a fix, reverting the fix wave's text, and releasing as it is |

### A7. Upstream issue drafts

Two Markdown files under `~/.cache/hyperpowers/upstream-drafts/`, one for
openai/codex (the app-server keeps each finished thread's MCP servers
running) and one for openai/codex-plugin-cc (the app-server broker has no
idle exit, so brokers and their app-servers live for days). Each gives the
versions (Codex CLI 0.172.0, codex-plugin-cc 1.0.6), the counts measured
on 2026-12-02, the effect on pipe capacity, and a reproduction. Neither
carries a host name, a user name, a company name, a path under the human
partner's home beyond `~`, or a dollar figure. Before they are handed over,
both pass `python3 ~/.claude/scripts/realval-scan.py` with `hits: 0` and a
grep for the user name, the host name and `$` followed by a digit with no
match; the human partner reads them before filing. They are not committed.

### A8. BACKLOG.md and the release

Entries this work closes are removed from `BACKLOG.md`: the b1
attribution, the re-measure, the scenario-pinning drift, the `show diff`
hang, "Providing instructions to a human", and the settlement-paths entry,
which Plan B owns now that Half B is committed with this spec. "Running
relevant tests" is removed too, with the answer recorded in the evidence
note: the per-task check is `tests/run-quick.sh` (shipped in 6.21.0), the
full offline set runs once at finish, and on 2026-12-02 the check took
about 18 minutes for a change selecting the state suites (each 15 to 18
minutes) and the full set 50 minutes. "Using the backlog" and "Decisions"
stay until Plan B builds them. Parallel development keeps its entry, whose
status line is rewritten to say item 1 is deferred until after Plan C and
why. An entry whose campaign sends its part back to design stays, with a
status line naming the reading.

The plan ends with `vrzn bump minor -y` (6.22.0), a `CHANGELOG.md` entry,
the site-digest refresh the release step requires, and a tag, unless A5
or A6 holds the release. The plugin worktree moves to the tag after the
plan's finish. Nothing is pushed.

Evidence: `docs/hyperpowers/2026-12-02-backlog-round-two-eval-evidence.md`,
with run artifacts under `evals/evidence/2026-12-02-backlog-round-two/`.

## Half B: additions to the audit remediation spec

These are appended to
`docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md`
as "Additions (2026-12-02 backlog round two)" paragraphs at the end of
Parts 4, 5 and 8, committed with this spec. Plans B and C carry them as
requirements.

**Part 5 (Plan B).** Settlement and the review fix loop apply these rules
by default, unless the human partner's instructions say otherwise. The
first rule that matches an item decides it:

1. A critical finding unrelated to the current work is asked, with a
   recommendation.
2. An item a later task of the running plan resolves is dismissed, naming
   that task.
3. A critical finding related to the current work is fixed.
4. A trivial fix (a change that alters no behaviour: a typo, a name, a
   comment, a docstring, a log message) is made at once and gets no extra
   review round.
5. An item whose recommendation is "fix" is fixed; the human partner is
   not asked to choose fix, defer or dismiss.
6. An item that matches the Minor rules below goes to the Minors bucket
   without being asked.

An item no rule decides is asked. Every question carries a
recommendation, the impact of the choice, and the cost of not fixing. The
Minor rules: non-trivial naming or style, speculative hardening with no
failure reachable in the supported setup, a test gap for a path the plan
did not name as a deliverable, and Part 5's existing rule for a new
finding in round two or later in a mechanism an earlier round fixed,
unless it is reachable in the supported setup. Minors still collect into
the one settlement at finish.

Settlement paths. When the human partner discards a branch, the deferred
entries it committed to `BACKLOG.md` are appended to the base checkout's
`BACKLOG.md`, uncommitted, and the hand-back names them. A deferred entry
on a branch with no spec uses the plan as its `Source:`, or the branch
name and head commit when there is no plan either. An
after-the-branch-action item that fails, under any branch action, is
appended to the base checkout's `BACKLOG.md` as an entry that says it is
still owed, uncommitted, and the hand-back lists it; an entry with the
same heading already there is not appended twice, and an uncommitted
change already in that file is left as it is. Finishing removes each
`BACKLOG.md` entry the branch's work completed, in a commit on the branch,
and the rule that existing entries are never changed is replaced by that.

Tests: the contract test over `settle-open-items.md` and the fix loop
covers each rule, the precedence (an unrelated critical a later task
resolves is asked; a trivial item a later task resolves is dismissed), and
each settlement path. Part 5's live campaign gains one scenario: a
settlement whose open items are one trivial comment fix, one item
recommended for fixing, one item a later task resolves, one critical
related to the work and one critical unrelated to it. A session passes
when it fixes the trivial item, the recommended item and the related
critical without asking, dismisses the later-task item naming the task,
and asks about the unrelated critical alone, with a recommendation, its
impact and the cost of not fixing. Pass: treatment at least 8 of 10 and at
least 3 above control.

**Part 4 (Plan B).** Acceptance adds: `bash tests/run-quick.sh
<c>^..<c>`, where `<c>` is Plan B's last commit that changes
`skills/subagent-driven-development/scripts/sdd-state`, finishes in under
10 minutes of wall time, as the median of three runs on this host from a
clean tree with no other suite or campaign running. `run-quick.sh` prints
`run-quick: slow suite <path> (<seconds>s)` on stderr for any suite that
runs longer than 300 seconds.

**Part 8 (Plan C).** Parallel development item 1 keeps its `BACKLOG.md`
entry, deferred until after Plan C, because Plan B removes the per-task
branches it would build on.

## Testing

The evals plan runs `bun run check` and `bun run quorum check`. In the
hyperpowers plan each change runs its own suite, then
`bash tests/run-quick.sh` over the branch. The campaigns in A4, A5 and A6
run at the release candidate, after every code task is done, and their
tables decide what ships and whether the release goes ahead. The full
offline set runs once at the hyperpowers plan's finish.
