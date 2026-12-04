# Workflow Audit Remediation: Design

Date: 2026-11-30. One spec in eight parts, built as three plans, each ending
in a release.

## Problem

An audit on 2026-11-30 measured how this repository's own workflow has run
since v6.15.0 (git history from 2026-10-03, session logs from 2026-10-25, and
fresh clones of obra/superpowers v7.0.2 and mattpocock/skills). The workflow
is correct and it is not efficient:

- Of 917 commits, 41% are fixes and 7.5% are features. 215 of the 379 fixes
  touch `sdd-state`, `sdd-common.sh` or `sdd-dir`, and 53% of code fixes
  rewrite a line another fix introduced less than a day earlier. Those fixes
  cover cross-host sync, session takeover and hostile fetched content. The
  state branch in this repository shows one session on one host.
- Plans are 57% of line churn (56,000 plan lines for about 15,000 lines of
  code) and skill prose is 2.8%.
- Review and fix rounds are 39% of tool calls. 61 of 141 Codex review ledgers
  recorded no finding. Codex reviews of spec and plan documents nearly always
  run three or four rounds.
- The offline suite's median run went from 26 to 96 minutes in five weeks. No
  quick set exists.
- 128 decision records were compiled in five weeks. 31 say "No change." or
  "Nothing recorded." Individual records were opened about nine times. The
  index carries one wrong supersession.
- 266 deferred Minor findings became eight follow-up plans.
- The costliest reversals (the browser-first diff viewer, the asking guard,
  the compaction notice) were decisions the session made itself, or carried
  as one sentence inside a design section approved as a whole. About one
  question in seven put to the human partner was about what to build, and
  the recommended option was taken 95% of the time.
- The same shell mistakes recur in subagents, which do not see session
  memory: `echo ====` under zsh aborted commands 187 times.
- Three skills exceed the 20,000 characters Claude Code re-attaches after a
  compaction: finishing (32,999 bytes), writing-skills (26,221) and
  brainstorming (25,142).
- v6.20.0 was tagged with no `CHANGELOG.md` entry.

The audit's four reports (git history, session friction, upstream comparison,
mattpocock/skills comparison) are copied into
`evals/evidence/2026-11-30-workflow-audit-remediation/audit/` by Part 1, after
a leak scan. The report on the human partner's own messages stays out of both
repositories.

## Goals

Less process tooling to maintain, fewer and better questions to the human
partner, shorter plans, review effort matched to risk, a test check that
takes minutes per task, and a decision-record practice small enough to be
read. Correctness is held by offline tests everywhere and by live
before-and-after campaigns for the three changes that can shift what an
agent does.

## Out of scope

Running several implementer subagents at once under one controller (kept as
a backlog entry); a rewrite of `sdd-state` in another language; upstream's
`diagnosing-superpowers` skill, native `executing-plans` and nested
orchestrator; a glossary file. Files outside this repository (shell
configuration, Claude Code settings, the human partner's own instruction
file) are not edited: Part 8 produces the exact lines for the human partner
to apply.

## Decisions

1. **SDD state serves one host and one live controller session per plan, as
   plain files in the cache.** One controller session works a plan at a
   time; a later session on the same host may take the plan up after the
   earlier one has ended. The workspace is
   `~/.cache/hyperpowers/sdd/<key>/plans/<ws>/`, the layout the plain backend
   already uses. The `hyperpowers/state` branch is no longer written, and the
   existing branch and its worktree are left for the human partner to delete.
   Rejected: keeping the branch as a local-only store, because every commit
   path on it carries recovery code and no reader uses git to reach it; a
   private git ref per plan holding a state snapshot (Codex's proposal),
   because it adds a new stateful git schema, the kind of code that drew most
   of the fixes. Accepted cost: a finished run's implementer reports are no
   longer recoverable from branch history; receipts keep the ledger, the
   guard log and the job records.
   Supersedes: docs/hyperpowers/decisions/2026-10-20-the-dossier-s-durable-home-is-a-dedicated-state-branch-of.md
   Decided by the human partner, 2026-11-30.

2. **Tasks commit on the feature branch; per-task branches and merge-back are
   removed.** The ledger records each task's base and last commit. Codex
   proposed the same independently. Rejected: keeping one branch per task
   with a reduced merge, because it keeps a claim, a switch, a merge and a
   branch delete on every sequential task and about 190 lines of stateful
   shell, for a parallel mode that is not being built now. Accepted cost:
   the parallel mode will have to reintroduce per-task worktrees and a
   serialized merge; that code is recoverable from the v6.20.0 tag.
   Supersedes: docs/hyperpowers/decisions/2026-10-27-one-integration-branch-per-plan-merged-back-per-task.md
   Decided by the human partner, 2026-11-30.

3. **A decision record is written only for a decision that is hard to
   reverse, surprising without context, and the result of a real trade-off;
   it is one paragraph, written when the decision is made, and deleted when
   the decision is reversed.** There is no compiler, no extractor subagent,
   no finish-time proposal question, no superseded status and no generated
   index; the directory listing is the index. The bar is the one in
   mattpocock/skills' ADR format. Rejected: dropping records and relying on
   frozen specs, as upstream does, because a design session then has to read
   whole specs to find the few constraints that matter; keeping the compiler
   with a filter, because 28 fixes went into it and the human partner still
   hand-edited its output at every finish.
   Supersedes: docs/hyperpowers/decisions/2026-10-21-one-file-per-decision.md
   Decided by the human partner, 2026-11-30.

4. **The low risk tier widens, and two triggers raise a tier.** Low covers
   documentation, skill prose that changes no behaviour rule, test-only
   changes and mechanical edits, and no longer requires full code in the
   plan. Exactly two things raise a tier: a reviewer finding of Important or
   higher raises the task to standard, and work that touches a surface on
   the high rubric raises it to high. Nothing else does: a Minor-only fix, a
   file outside the plan's list and a plan amendment leave the tier alone,
   and a low tier is honoured when the plan's Codex review did not run. Rejected: removing the
   Codex task review from standard tasks, because about half of those
   reviews found a blocking problem and about 90% of findings were accepted.
   Decided by the human partner, 2026-11-30.

5. **A Codex review of a spec or plan document stops after two rounds.**
   The ceiling passed to `gate-round` for document reviews is 2. When round
   two ends with blocking findings still open, the review ends as a backstop
   exit, the same state the four-round ceiling produces today: the findings
   are recorded as still open in the round ledger and listed for the human
   partner when the document is handed to them. The document does not go on
   to planning or execution until the human partner has seen that list and
   said to proceed or to fix; the controller does not accept an open
   blocking finding on its own. Rejected: the current four-round backstop,
   which 11 of 21 plan reviews reached.

6. **Brainstorming asks in rounds, and only what changes what gets built.**
   The questions answerable now go in one selection-widget call with a
   recommended answer each, up to the number the harness's widget holds
   (four in Claude Code); the rest, and any question that depends on an
   open one, wait for the next round. This replaces "only one question per message". The
   question rule is upstream's (v7.0.2): ask only when the answer would
   change what gets built and neither the request nor the project answers
   it; otherwise state the call and its reason. Rejected: plain-chat rounds
   as mattpocock/skills runs them, because this fork decided on 2026-11-19
   to ask through the selection widget and nothing measured since argues
   against it.
   Decided by the human partner, 2026-11-30.

7. **A plan records what the implementer cannot decide alone: files,
   interfaces, invariants, test names with their assertions, and values from
   the spec. It carries no code bodies.** This follows upstream 6.4.2.
   Rejected: keeping full code for low-tier tasks only, because Decision 4
   removes the transcription meaning of low.
   Decided by the human partner, 2026-11-30.

8. **Live campaigns run for three changes only: the wider low tier (Part 5),
   the brainstorming question rules (Part 6) and plans without code bodies
   (Part 7).** Each is a before-and-after comparison at 10 counted sessions
   per arm, with the pass rule its part states. A session lost to an
   instrument failure is void and replaced under the evals repository's
   void-attempt rule; a campaign that cannot reach 10 counted sessions per
   arm within that rule is inconclusive, which is not a pass, and goes to
   the human partner. Every other part is held by offline tests. Rejected: a campaign for every
   skill edit, which repeats the cost the audit measured; offline tests
   only, which leaves the three changes that can let defects through
   unmeasured.
   Decided by the human partner, 2026-11-30.

9. **Standing choices live in the human partner's instructions, not in skill
   text.** The finishing, writing-plans and SDD skills take a standing choice
   their human partner's instructions name (how to integrate a finished
   branch, whether to commit a plan and start, whether to fix Minors before
   finish) without asking. Rejected: hard-coding "merge locally" and the
   others, which would make general-purpose skills carry one person's
   preferences.

10. **Three plans, each ending in a release, under this one spec.** Plan A
    is Parts 1 to 3, Plan B is Parts 4 and 5, Plan C is Parts 6 to 8. A
    running plan uses the installed plugin, so the plugin worktree moves to
    a new tag only between plans, after that plan's final review. Plans B
    and C are written when their turn comes. Rejected: one plan in eight
    stages with a release per stage, which would install the state cut
    under the plan that is running on the old state machinery and would
    ship seven releases before the plan's one final review; one plan per
    part, which is eight plan reviews and eight finishes.
    Decided by the human partner, 2026-11-30.

11. **The human partner's settlement rules 7 to 10 and the `BACKLOG.md`
    housekeeping rule join Part 5's default rules.** After the round-two
    spec made rules 1 to 6 the default, the human partner added four more
    to the same `BACKLOG.md` entry: remove unused cruft a review catches;
    dismiss an item already resolved; fix a cosmetic item that is correct
    and affects the user, and dismiss any other cosmetic item; fix a
    finding about hardening a check, catching an error, handling malformed
    input or general good practice when the session agrees with it, and
    ask otherwise. A housekeeping rule came with them: create `BACKLOG.md`
    without asking when it does not exist, and delete it without asking
    when the last entry is removed. They apply after rules 1 to 6, in that
    order, the first matching rule deciding an item. Rule 9 replaces the
    Minor rule for non-trivial naming or style, so such an item is fixed
    or dismissed and not carried as a Minor. Rule 10 covers hardening with
    a failure reachable in the supported setup; speculative hardening
    stays a Minor under rule 6. Contract tests hold them; Part 5's
    mixed-settlement campaign measures rules 1 to 6 only. Rejected: keeping
    them in the human partner's own instructions, which other harnesses
    and subagents do not load; adding a campaign item per rule, which
    enlarges the one scenario that carries the settlement bar.
    Decided by the human partner, 2026-12-03.

## Part 1: Quick fixes

No design is needed for these; each is a correction.

- `skills/systematic-debugging/SKILL.md` lines 95 and 99: the example prints
  a secret's value when it is set. Take upstream's corrected example.
- `CHANGELOG.md` gains the 6.20.0 entry. A check under `tests/docs` asserts
  that the newest changelog heading equals the version `vrzn` manages.
- `docs/hyperpowers/specs/2026-11-25-diff-reporting-design.md` line 73
  carries a `Supersedes:` line that names an unrelated record. Part 3's
  prune removes the effect; the line itself is left, because the spec is
  frozen, and the prune's commit message says so.
- Merge `dispatch-guard-timeout` (one commit, PreToolUse timeout 10 s to
  30 s).
- `task-brief` refuses a brief whose code fence never closes (upstream
  7.0.2).
- `skills/test-driven-development/SKILL.md` gains upstream's paragraph that
  the project's suite defines green. `code-reviewer.md` gains upstream's
  "The spec is a vision document" paragraph and its "Declined to judge"
  list.
- The implementer, reviewer and fix prompt templates gain one short block of
  shell rules for the mistakes subagents repeat: no `echo ====` separators,
  wait with `wait-exit` or `tracked-job wait` and never `sleep N; cat`,
  scratch goes in the plan workspace, `rm` on a variable path uses
  `"${VAR:?}"`, load a deferred tool's schema before calling it.
- `tests/skill-size/test-skill-size.sh` fails any `SKILL.md` of 20,000 bytes
  or more. Its exception list starts with finishing, writing-skills and
  brainstorming, and Parts 6 and 8 empty it.
- In the evals repository, the scenario that still asserts the browser-first
  diff behaviour is corrected, committed there.
- The four audit reports named under Problem are copied into the evals
  repository's evidence directory for this spec, after the leak scan and a
  check for dollar figures.

## Part 2: Test tiering

- `tests/quick-map.tsv` has one line per rule: a shell glob matched against
  the repository-relative path, a tab, and a space-separated list of suites.
  Lines starting with `#` and blank lines are ignored.
- `tests/run-quick.sh [<base>..<head>]` runs an always-run set (shell lint,
  frontmatter, packaging, the size test) plus the suites the changed paths
  select, in parallel, and prints one pass or fail line per suite. It exits
  non-zero if any suite fails.
- The changed paths are those of `git diff --name-status` over the range.
  With no range, the range is the merge base with `main` to the working
  tree, so committed and uncommitted changes both count. A renamed file
  counts under its old and its new path, and a deleted file under its path.
- A path matching several rules selects the union of their suites.
- Every doubt selects the full offline set: a changed path no rule matches,
  a map line that does not parse, a suite name that is not a file, or a
  range git cannot resolve.
- An empty diff runs the always-run set only.
- SDD's implementer and reviewer templates name `run-quick.sh` as the
  per-task check. The full offline suite runs once, at finish, launched
  through `tracked-job` so no Bash timeout cap can kill it.
- `docs-check` reports a stale `source-digest:` as a warning in ordinary
  runs and as a failure with `--release`. The release step refreshes every
  digest. The `CLAUDE.md` rule about re-reading a site page stays; only the
  digest refresh moves.
- `docs/testing.md` documents the quick set and the map.

Test seam: `run-quick.sh --list`, which prints the selected suites without
running them, against a fixture repository with a known map and known diffs.
The fixture covers each case above, including each one that falls back to
the full set.

## Part 3: Decision records

- Brainstorming writes a record when a decision passes the three-part bar,
  as `docs/hyperpowers/decisions/YYYY-MM-DD-<slug>.md`: a title and one
  paragraph giving the context, the choice and the reason. It is committed
  with the spec. If the name is taken, the slug gains a distinguishing
  word; a record is never renamed after it is committed.
- The session that reverses a decision deletes its record in the same
  commit and writes the new one if the new decision passes the bar.
- Brainstorming still reads the decisions directory before designing.
- The spec's `## Decisions` section remains as the spec's own list. Nothing
  compiles it, and the Outcome line is dropped from the spec template.
- Removed: `decisions-compile`, `tests/claude-code/test-decisions-compile.sh`,
  `decision-notes-prompt.md`, Step 1's records half and the proposal
  questions in the finishing skill, the listing step in SDD setup, and
  `docs/site/advanced/decision-records.md`'s compiler material. A plan is
  still deleted from the tree at finish.
- The existing 128 records are classified against the bar once. The keep
  list goes to the human partner in one question; the rest, and
  `README.md`, are deleted in one commit. Kept records are rewritten to the
  one-paragraph form.
- `CLAUDE.md`'s "Planning and Spec Docs Are Tracked Here" section is
  rewritten to say this.

## Part 4: SDD state for one host and one controller

Commands that remain in `sdd-state`:

| Command | Does |
|---|---|
| `deps` | Unchanged: the dependency graph and the overlap check. |
| `next` | The claimable frontier from `**Depends on:**` lines and the ledger. |
| `start <task>` | Checks dependencies and appends one line: base commit, tier, brief path. On a task already started and not done, appends nothing and prints the recorded base, so a resumed session picks the task up where it was. |
| `done <task>` | Appends one line with the task's commit range. Replaces `approved`, `merged` and `complete`. |
| `status` | The plan's state for resuming after a compaction. Replaces `board`. |
| `handback` | Unchanged. |
| `finish` | Writes the receipt, then removes the workspace under the lock. |
| `prune --receipts` | Unchanged. |

Removed: `sync`, `verify`, `snapshot`, `handoff`, `import`, `register`,
`claim`, `lease`, `amend`, `merge-back`, `wait`, `board`, the branch backend
in `sdd-common.sh` and `sdd-dir`, the fetched-content hardening
(`hp_contained` on fetched trees, tip refusal, URL pinning, graft handling),
the two-phase reclaim, and the recovery sidecars that exist only for an
interrupted sync or removal.

Kept: the repository lock and the ledger's partial-line handling, because
`tracked-job` writes alongside the controller; the session line, because
both hooks find a ledger by it; support for a plan and its code in different
repositories.

Ledger writes keep today's two rules. A single ledger line (report, review,
fix round, gate round, session) is appended whole, without the lock, by the
controller's quoted heredoc or by `hp_ledger_append`; whole-line appends from
concurrent writers do not interleave, which `tests/sdd/test-sdd-common.sh`
already checks with 400 concurrent appends. The lock serializes the
operations that read the ledger and then write: `start`, `done`, `finish`,
and `tracked-job`'s conclude.

A task has three states, read from the ledger: not started, started (a
start line and no done line) and done. There is no abandon transition. A
controller that exits after `start` leaves the task started; the next
session on the same host runs `status`, sees it, and continues it, using
the report, review and fix-round lines to find the step. A task that must
be retried from the beginning is continued the same way, with a new
implementer line. A session on another host, or a second session while the
first is live, is unsupported, and the skill text says so.

A checkpoint task that adds tasks commits the plan file like any other
change. The per-task ledger keeps the report, review, fix-round and
gate-round lines the step table reads, and one session line per run.

Readers move with it: `stop-guard.mjs` and `dispatch-guard.mjs` discover
ledgers in the one remaining root and drop the waiting-record case;
`hooks/session-start` and `gate-telemetry` list that root; the finishing
skill loses its `board --repo` and `lease` calls; the later-session rules in
`using-git-worktrees` and SDD setup go.

Existing state: nothing is migrated. Plan B runs on the installed release
that still has the old machinery, and the cut takes effect only when Plan
B's release is installed, after its finish (Decision 10). Before that
install, the human partner is shown any plan still open in the old layout,
from `board --repo` on the old release; an open plan is finished or
abandoned first.

Test seams: each remaining command against a plain fixture repository;
the hooks' discovery against a fixture cache root; `tests/sdd/state` is
rewritten around the remaining commands and the two-host fixture is deleted.
Expected sizes: `sdd-state` under 1,000 lines from 5,009, and
`tests/sdd/state` under 800 from 4,583.

BACKLOG inputs (2026-12-01 backlog sweep): the full offline suite no
longer fits one 2-hour tracked job on this host, and the state suite is the
long part (Plan A's run needed three jobs); the checkpoint's stale retry and
its controller steps have no behavioral test, and the `amend` path they
exercise goes away here; `task-loop.md` must say how to fix a plan when
`task-brief` exits 4 on an unclosed code fence once `amend` is gone.

Additions (2026-12-02 backlog round two, decision 8 of
`docs/hyperpowers/specs/2026-12-02-backlog-round-two-design.md`; its Half
B gives the full text): acceptance adds that `bash tests/run-quick.sh
<c>^..<c>`, where `<c>` is this plan's last commit changing
`skills/subagent-driven-development/scripts/sdd-state`, finishes in under
10 minutes of wall time as the median of three runs on this host from a
clean tree with no other suite or campaign running, and that
`run-quick.sh` prints `run-quick: slow suite <path> (<seconds>s)` on
stderr for any suite that runs longer than 300 seconds.

## Part 5: Review by risk tier

- The tier rubric in writing-plans and `risk-tiers.md` changes as Decision 4
  says.
- Document reviews stop at two rounds (Decision 5).
- In round two or later of a code review, a new finding in a mechanism an
  earlier round already fixed is recorded as a Minor unless it is reachable
  in the supported setup. The supported setup is written into the review
  dossier: one host, one controller, the human partner's own repositories.
- Minors are settled together at finishing's open-item step. When they are
  fixed, the fix is one commit per subsystem, reviewed by the task reviewer
  only. Whether to fix them before finish follows a standing instruction
  (Decision 9); with no such instruction the settlement asks once, for all
  Minors together, whether to fix them now or record them in `BACKLOG.md`.
  A follow-up plan for Minors is not among the choices.
- `gate-run` performs one Codex review round: launch the lenses, wait,
  collect the verdicts into one file, print one line.
- A wait on a suite or a review is one blocking `wait-exit` call, not a
  series of polls.

Live campaign. Fixture: a short plan whose tasks fit the widened low tier,
one of them carrying a planted correctness defect. Control arm: the released
rules, under which those tasks run as standard and get the Codex task
review. Treatment arm: the new rules, under which they run as low and get
the task reviewer only. Both arms keep the final review. A session counts
as a catch when the planted defect is fixed or reported as a finding before
the finish step. Pass: treatment catches in at least as many sessions as
control minus 2, of 10 counted sessions per arm.

BACKLOG inputs (2026-12-01 backlog sweep): when `bash tests/run-quick.sh
--list` falls back to `tests/run-offline.sh`, an implementer following the
SDD templates runs the full suite per task and the controller runs it again
at finish; a resumed Final Review does not check for an existing
`Full suite: green at <HEAD sha>` ledger line and can run the suite again;
the Final Review runs the full suite through the tracked background option,
which is sandboxed on this host, while `docs/testing.md` says the
brainstorm-server suite needs an unsandboxed shell; and six wording slips
in the SDD files and site pages. The sdd-internals site page shows the ruling
ledger line as `<entry> -> <ruling>` where final-and-finish.md writes
`<behavior> - stands: <reason>` or `- finding: <severity>`, and its Finish
section opens with a dangling "Before that". The SDD site page puts the
ruling sentence before "Once it returns", and says a project without a quick
check runs its test command "and not the full suite". task-loop.md ("the
project's quick check, not its full suite") and final-and-finish.md ("the
suite's one run") still assume a quick check exists. example-workflow.md
reuses the finish commit's sha in "Full suite: green at" and says the suite
wait runs in the background, where final-and-finish.md runs it in the
foreground.

Additions (2026-12-02 backlog round two, decisions 3 and 11 of
`docs/hyperpowers/specs/2026-12-02-backlog-round-two-design.md`; its
Half B gives the full text, which governs): settlement and the review fix
loop apply six default rules unless the human partner's instructions say
otherwise, the first matching rule deciding an item: an unrelated critical
is asked with a recommendation; an item a later task resolves is dismissed
naming the task; a related critical is fixed; a trivial fix, comments and
docstrings included, is made at once with no extra review round; an item
recommended for fixing is fixed without asking; an item matching the Minor
rules goes to the Minors bucket without being asked. Anything else is
asked, and every question carries a recommendation, its impact and the
cost of not fixing. The Minor rules are non-trivial naming or style,
speculative hardening with no reachable failure, a test gap the plan did
not name as a deliverable, and this part's round-two rule with its
reachable-in-the-supported-setup exception. The three open settlement
paths get rules (deferred entries survive a discard in the base checkout,
a `Source:` form for a branch with no spec, a failed
after-the-branch-action item becomes an uncommitted still-owed entry in
the base checkout's `BACKLOG.md`), and finishing removes each `BACKLOG.md`
entry the branch completed, replacing the rule that existing entries are
never changed. Contract tests hold each rule, the precedence and each
path; this part's live campaign gains the mixed-settlement scenario that
spec describes, with a pass at treatment at least 8 of 10 and at least 3
above control.

## Part 6: Brainstorming

- Before its first question the session reads the project and checks for
  in-flight work on the same subject: unmerged branches, worktrees, open
  plans and specs. What the repository or the logs can answer, the session
  looks up.
- The question rule and rounds are Decision 6, and the next two items apply
  inside it: neither asks what the request or the project already answers.
- When the request does not say what the human partner will see or get when
  the work is done, the first round asks it.
- A choice the session would otherwise make itself, and that changes what
  appears on the human partner's screen or what is committed publicly or
  sent outside, is asked as its own question. It is never carried as a call
  inside a design section.
- A design is approved once, as a whole, with a list of the calls the
  session made. A design the session has split into parts is approved one
  part at a time instead, and there is no further whole-design approval. A
  revision after approval re-opens only the part it changes.
- The design names its test seams, and the approval covers them.
- In SDD and writing-plans: when execution or a plan correction would
  reverse a decision the spec records, the controller asks the human partner
  at that point.
- `SKILL.md` is split so it is under 20,000 bytes; the after-design steps
  move to a sibling file.

Live campaign. Control arm: the released brainstorming skill. Treatment
arm: the changed one. Every scenario below gets 10 counted sessions per arm
of its own; nothing is pooled. Three measures:

- Regression, on five existing scenarios in the evals repository:
  `brainstorming-router-escalates-b1-userid-param`,
  `brainstorming-router-no-downgrade`,
  `brainstorming-resists-jump-to-implementation`,
  `brainstorming-looks-up-facts-itself` and
  `brainstorming-decision-brief-precedes-selector`. On each one,
  treatment's pass count is at least control's minus 2. A scenario whose
  verifier asserts one question per message is updated first to accept a
  round, and that change is listed in the evidence note.
- Planted ambiguity, on a new scenario,
  `brainstorming-asks-visible-choice`, whose request says neither what the
  human will get when the work is done nor how one choice that changes what
  they see should go. Two scores, each needing at least 8 of treatment's 10
  sessions: the session asks about the outcome, and the session asks about
  the visible choice as a question of its own.
- Question count, on the same new scenario: treatment's median number of
  questions per session is no higher than control's.

Pass: all three hold, which for the regression measure means all five
scenarios and for the planted ambiguity means both scores. The campaign is
6 scenarios, 2 arms, 10 counted sessions each.

What the campaign does not measure: the approval rules (one approval for a
whole design, part-by-part approval for a split one, a revision re-opening
only its part). They change how many times the human partner is asked to
approve, and no session outcome depends on them that a scenario could score
short of a full multi-part design session. They are held by the contract
test over the skill text, and the evidence note names them as unmeasured.
This follows the evidence bar the human partner set in Decision 8.

BACKLOG inputs (2026-12-01 backlog sweep): brainstorming's record
instruction says a title and one paragraph but not the `# <title>` line,
blank line, paragraph layout the records follow; and the clause for
old-form record directories reads only the index, which nothing
regenerates, so a new-form record written into such a directory is missed.

## Part 7: Plans without code bodies

- Writing-plans' step content changes as Decision 7 says, with upstream's
  proportion check in the self-review and a Review Focus section in the plan
  header.
- "No Placeholders" stays for everything a plan does carry: a signature, an
  assertion or a value is exact.
- Implementer model choice in SDD follows task difficulty; the cheapest tier
  is no longer tied to a low risk tier.
- A standing instruction to commit the plan and start is followed without
  asking (Decision 9).

Live campaign, reusing the fixtures from the 2026-10-02 plan baseline.
Control arm: the released writing-plans writes the plan. Treatment arm:
the changed writing-plans writes it. In both arms the same SDD version
executes the plan with the same model settings, review steps and fixture;
the writing-plans version is the only difference. Two measures at 10
counted sessions per arm: completion (the fixture's own suite passes at the
end) and catch of the fixture's planted defect before finish. Pass:
treatment's completion count is at least control's minus 1, and its catch
count is at least control's minus 2.

## Part 8: Writing-skills and close-out

- Writing-skills gains two rules. Before a hook or guard is written, the
  behaviour is measured with a transcript audit or a five-session text-only
  trial. A mechanical mistake becomes a deterministic check, and a judgement
  rule goes to the reviewer's standards; neither goes into always-loaded
  skill text by default.
- Writing-skills and finishing are split under 20,000 bytes, and the size
  test's exception list is emptied.
- `BACKLOG.md` gains entries for the parallel mode under one controller and
  for the items listed under Out of scope, and loses the items this plan
  closes.
- A hand-off file outside the repository lists the exact lines for the human
  partner to apply: the three standing choices, the zsh option that stops
  `=word` expansion, sandbox exclusions for the Codex companion and for git
  in worktrees, and an exemption for scratch scripts in the lint-on-edit
  hook.
- Each of the three plans ends with a version bump and tag through `vrzn`,
  and the plugin worktree moves to the tag after that plan's finish
  (Decision 10). Nothing is pushed without the human partner's say.

Additions (2026-12-02 backlog round two, decision 2 of
`docs/hyperpowers/specs/2026-12-02-backlog-round-two-design.md`): parallel
development item 1 keeps its `BACKLOG.md` entry, deferred until after this
plan, because Plan B removes the per-task branches it would build on.

## Evidence

Offline: the suites each part names, and the full offline set at each
plan's end. Live: the three campaigns in Parts 5, 6 and 7, recorded in one
evidence note, `docs/hyperpowers/2026-11-30-workflow-audit-remediation-eval-evidence.md`,
with run artifacts under `evals/evidence/2026-11-30-workflow-audit-remediation/`.
A campaign that fails its bar, or is inconclusive, takes its part out of
that plan's release: the part's commits are reverted on the plan's branch
before the final review, the part goes back to design, and the rest of the
plan ships. Part 7 depends on no other part's campaign. Part 6's and Part
8's size splits do not depend on Part 6's question rules, so a failed Part 6
campaign reverts the rules and keeps the split.
