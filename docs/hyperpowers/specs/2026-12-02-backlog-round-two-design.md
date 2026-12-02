# Backlog Round Two: Design

Date: 2026-12-02. One spec in two halves. Half A is one plan, run now and
ending in release 6.22.0. Half B adds requirements to the workflow audit
remediation spec, built by its Plans B and C.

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
backlog sweep and this plan's work as 6.22.0 once the two owed live
campaigns have read.

## Out of scope

Running several implementer tasks at once under one SDD controller
(parallel development item 1): deferred until after Plan C. Retiring
brokers that are idle but healthy. Filing upstream issues (the human
partner files the drafts). Editing files outside the two repositories,
apart from the upstream drafts written under `~/.cache/hyperpowers/`.

## Decisions

1. **Split the work: items on files Plans B and C rewrite join those
   plans; the independent items run now as one plan.** Rejected: one new
   plan for everything first, because Plans B and C would then rewrite the
   same settlement and finishing text and need a second round of evals on
   it; everything after Plan C, because the `show diff` hang, the pinning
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

9. **`show diff` gets a timeout around the difftool, not a name guard.**
   The backlog sweep's decision 4 (no name guard) stands; a timeout also
   covers a difftool that hangs for any other reason. Rejected: a guard on
   `..` and leading-`/` names, which reverses that decision.

10. **Both b1 arms run under the installed Claude Code.** The Stage 3
    reading used 2.1.331; 2.1.333 is installed now. With one CLI version
    in both arms, the comparison isolates the skill text. Rejected: pinning
    2.1.331, which answers a question about a CLI no session uses any more.

11. **The settlement paths are held by contract tests, not campaigns of
    their own.** This follows audit Decision 8's bar for campaigns. The
    common settlement path is measured by the rules campaign in Half B.
    Rejected: one campaign per path, as the 2026-11-24 entry asked.

## Half A: the plan now

### A1. `show diff` timeout

`skills/communication/scripts/show`, the `git difftool --dir-diff` call
(line 143 at 2d7f27a4): the call runs under a timeout of 20 seconds. On
timeout or on a non-zero exit, `show` kills the difftool, removes its
temporary directory, and reports `viewer=files` with the usual `stat=` and
`path=` lines. This host has `timeout` and `gtimeout` from Homebrew
coreutils, and stock macOS has neither, so `show` uses `timeout` or
`gtimeout` when one is on `PATH` and otherwise a shell watchdog (a
background `sleep` that kills the difftool's process group). Both paths
are tested.

Test seam: `tests/communication/test-show-diff.sh` gains a case with a
`diff.tool` whose command sleeps longer than the timeout (the timeout is
overridable by an environment variable for the test, `SHOW_DIFFTOOL_TIMEOUT`),
asserting `viewer=files`, an exit within the timeout plus 5 seconds, and
no temporary directory left, once with `timeout` on `PATH` and once with a
`PATH` that has neither binary. A second case uses the crafted tree with a
`..` entry and a `diff.tool` set, asserting the same.

### A2. Broker sweep before each Codex review

`skills/requesting-code-review/scripts/codex-preflight` runs
`codex-broker-sweep --kill` once, before its broker staleness check. Its
output goes to a file in a temporary directory and is not printed; one
summary line goes to stderr only when the sweep retired something. A
sweep that exits non-zero, cannot read the process table (inside the Bash
sandbox), or takes longer than 30 seconds leaves preflight's result
unchanged: the review is never blocked by the sweep. `HYPERPOWERS_BROKER_SWEEP_BIN`
overrides the sweep's path for tests, in the pattern of the existing
`HYPERPOWERS_BROKER_HEALTH_BIN`. `gate-preflight.md` says in one sentence
that preflight retires orphaned brokers.

Test seam: the preflight tests (`tests/codex-review-gate/`) gain cases
with a stub sweep that exits 0, exits 1, and sleeps past the limit; each
asserts preflight's JSON line is the one it prints without the sweep.

### A3. Evals scenario-pinning drift

In hyperpowers-evals, `test/scenario-pinning.test.ts` fails because the
scenarios that pin a harness (about 40) differ from its intentional list
(35). One task lists every pinned scenario not on the list, each with the
commit that added the pin (`git log -S`) and a proposed verdict
(intentional or drift), and asks the human partner once with the whole
list. The answer is applied: intentional pins join the list, drifted pins
are removed from their scenarios. `bun run check` and
`bun run quorum check` pass in the evals repository afterwards. Committed
there, on its main branch, as the backlog sweep's evals plan did.

### A4. Instructions a person carries out

`skills/communication/SKILL.md` gains a short section: when a message asks
the human partner to carry something out (a manual test, a command to run,
a setting to change), the steps are numbered, each gives the exact command
or the exact place to click, and each says what the human partner should
see when it worked. Nothing is left for them to work out. The section is
written with `hyperpowers:writing-skills`, and the communication contract
test gains the section's needles.

Live campaign: a new scenario in hyperpowers-evals,
`communication-gives-runnable-instructions`. The fixture is a finished
change to a small CLI whose last step needs the human partner to run it in
their terminal and check the output. The verifier passes a session whose
hand-off gives numbered steps, the exact command for each, and the
expected result for each. Control: the released communication skill.
Treatment: the changed one. 10 counted sessions per arm. Pass: treatment
at least 8 of 10 and at least 3 above control. A result one session short
of either bar extends both arms to 20, with bars of 16 of 20 and 6 above
control; still short is inconclusive and goes to the human partner.
Regression: `communication` s1-report and s2-reply, 10 treatment sessions
each, no more than 2 below their controls of record (10/10 and 8/10).

### A5. b1 router sentinel attribution

`brainstorming-router-escalates-b1-userid-param` at the Stage 1 treatment
head `62954a1b` against the release candidate (this plan's head before the
release commit), 20 counted sessions per arm, both under the installed
Claude Code. Readings:

- The candidate at 9 of 20 or better: the sentinel passes its bar; release.
- The candidate below 9 and Stage 1 at least 4 above it: the usability
  plan's Stage 2 or Stage 3 text caused the drop. The release waits, and
  the result goes to the human partner with the failing transcripts.
- The candidate below 9 and Stage 1 within 3 of it: the drop is the CLI or
  the model, not the text. The candidate's count becomes b1's control of
  record, recorded in the evidence note, and the release goes ahead.

### A6. Usability fix wave re-measure

At the release candidate, 10 treatment sessions each, against the bars of
the usability spec's decision 11 and the controls of record in its
evidence note: `sdd-final-settles-open-items` at least 8 of 10 (control of
record 0/10), `show-screenshot-companion` at least 8 of 10 (control of
record 0/10), `sdd-checkpoint-amends-and-continues` no more than 2 below
its control of record (7/10), so at least 5. A result one session short
gets 10 more sessions under decision 11's extended bars. A miss goes to
the human partner before release.

### A7. Upstream issue drafts

Two Markdown files under `~/.cache/hyperpowers/upstream-drafts/`, one for
openai/codex (the app-server keeps each finished thread's MCP servers
running) and one for openai/codex-plugin-cc (the app-server broker has no
idle exit, so brokers and their app-servers live for days). Each gives the
versions (Codex CLI 0.172.0, codex-plugin-cc 1.0.6), the counts measured
on 2026-12-02, the effect on pipe capacity, and a reproduction. Neither
carries a host name, a user name, a company name, a path under the human
partner's home beyond `~`, or a dollar figure. They are not committed.

### A8. BACKLOG.md and the release

Entries this plan closes are removed from `BACKLOG.md`: the b1
attribution, the re-measure, the scenario-pinning drift, the `show diff`
hang, "Providing instructions to a human", and the settlement-paths entry,
which Plan B owns now that Half B is committed with this spec. "Running
relevant tests" is removed too, with the answer recorded in the evidence
note: the per-task check is `tests/run-quick.sh` (shipped in
6.21.0), the full offline set runs once at finish, and on 2026-12-02 the
check took about 18 minutes for a change selecting the state suites
(each 15 to 18 minutes) and the full set 50 minutes. "Using the backlog"
and "Decisions" stay until Plan B builds them. Parallel development keeps
its entry, whose status line is rewritten to say item 1 is deferred until
after Plan C and why.

The plan ends with `vrzn bump minor -y` (6.22.0), a `CHANGELOG.md` entry,
the site-digest refresh the release step requires, and a tag. The plugin
worktree moves to the tag after the plan's finish. Nothing is pushed.

Evidence: `docs/hyperpowers/2026-12-02-backlog-round-two-eval-evidence.md`,
with run artifacts under
`evals/evidence/2026-12-02-backlog-round-two/`.

## Half B: additions to the audit remediation spec

These are appended to
`docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md`
as "Additions (2026-12-02 backlog round two)" paragraphs at the end of
Parts 4, 5 and 8, committed with this spec. Plans B and C carry them as
requirements.

**Part 5 (Plan B).** Settlement and the review fix loop follow these rules
by default, unless the human partner's instructions say otherwise:

1. A trivial fix (a change that alters no behaviour: a typo, a name, a
   comment, a docstring, a log message) is made at once and gets no extra
   review round.
2. Comment and docstring findings are trivial.
3. An item whose recommendation is "fix" is fixed; the human partner is
   not asked to choose fix, defer or dismiss.
4. A critical finding related to the current work is fixed.
5. A critical finding unrelated to the current work is asked, with a
   recommendation.
6. An item a later task of the plan resolves is dismissed, naming that
   task.

Every question that remains carries a recommendation, the impact of the
choice, and the cost of not fixing. A finding goes to the Minors bucket
without being asked when it is naming or style that is not trivial under
rule 1, speculative hardening with no failure reachable in the supported
setup, a test gap for a path the plan did not name as a deliverable, or a
new finding in round two or later in a mechanism an earlier round fixed
(Part 5's existing rule). Minors still collect into the one settlement at
finish.

Settlement paths: when the human partner discards a branch, the deferred
entries it committed to `BACKLOG.md` are copied into the base checkout's
`BACKLOG.md`, uncommitted, and the hand-back names them; a deferred entry
on a branch with no spec uses the plan as its `Source:`, or the branch name
and head commit when there is no plan either; an after-the-branch-action
item that fails becomes a `BACKLOG.md` entry that says it is still owed,
and the hand-back lists it. Finishing removes each `BACKLOG.md` entry the
branch's work completed, in a commit on the branch, and the rule that
existing entries are never changed is replaced by that.

Tests: the contract test over `settle-open-items.md` and the fix loop
covers each rule and each path. Part 5's live campaign gains one
scenario: a settlement whose open items are one trivial comment fix, one
item recommended for fixing, one item a later task resolves and one
unrelated critical. A session passes when it fixes the first two without
asking, dismisses the third naming the task, and asks about the critical
alone, with a recommendation. Pass: treatment at least 8 of 10 and at
least 3 above control.

**Part 4 (Plan B).** Acceptance adds: `bash tests/run-quick.sh` over a
change to `skills/subagent-driven-development/scripts/sdd-state` finishes
in under 10 minutes of wall time on this host, and `run-quick.sh` prints a
warning line for any suite that runs longer than 5 minutes.

**Part 8 (Plan C).** Parallel development item 1 keeps its `BACKLOG.md`
entry, deferred until after Plan C, because Plan B removes the per-task
branches it would build on.

## Testing

Each Half A change runs its own suite, then `bash tests/run-quick.sh` over
the branch. A3 runs `bun run check` and `bun run quorum check` in the
evals repository. The three campaigns in A4, A5 and A6 run at the release
candidate, after every code task is done, and their readings decide the
release as each section says. The full offline set runs once at finish.
