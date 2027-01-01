## Setup

Part of [SKILL.md](SKILL.md); the rules there hold in this step.

When PLAN_FILE is not in this checkout, `sdd-dir` cannot read it, so go to
the plan first. When another branch or a worktree on a detached HEAD holds
it, go there as hyperpowers:using-git-worktrees says under "Work That
Already Has a Branch". When only the default branch holds it, settle where
the work happens by that skill's Step 0, and bring the plan along if the
branch you end on lacks it: write `git show <default branch>:<plan path>` to
that path, making its directory if it is missing, and commit it. Do the same
from the branch that holds it when your human partner chose to stay on the
current branch instead of going there. Stop before that skill's Step 2: its
setup and baseline tests can fail on a run that is half done, and only the
ledger says whether this is one. Then go on below with the plan's path in
that checkout; where the work happens is settled, unless the ledger names an
earlier session's checkout.

Read before you settle: run `scripts/sdd-dir PLAN_FILE` and read the ledger it
opens (reading it changes nothing). Then settle where the work happens: use
hyperpowers:using-git-worktrees, which detects an existing worktree,
keeps the branch that was chosen when the plan was written, or asks your human
partner to choose between staying on the current branch, a new branch in
place, and a worktree, reports the mode, and verifies a clean baseline. Never
start implementation on a main/master branch unless your human partner named
that branch, in an instruction file or in this conversation, or chose "stay on
the current branch" in that question; either one is the consent.

When the ledger already holds another session's lines, an earlier session
on this host has ended with the plan unfinished (Supported setup, in
SKILL.md): run `scripts/sdd-state status PLAN_FILE` and continue that plan:
this is a resume, never a takeover. Skip the worktree question and work
where the earlier session worked: the newest session line's
`on <branch> at <toplevel>` names the feature branch and its checkout. Work
in that checkout, on that branch, and reuse that line's mode (for lanes, see the end of this file). The scan
table and the `deps` lines below are already in the ledger: read them
there rather than scanning and asking again.

Once the worktree or branch is settled (the one you chose, or the one a
resume names), and before the first `sdd-state` call that reads the plan
or any commit of the plan, re-resolve PLAN_FILE to the plan's path inside
the checkout where the work happens: the same repo-relative path under that
checkout's toplevel (`git rev-parse --show-toplevel`). Every later command
uses that path. The workspace stays the same, because `sdd-dir` keys it by
repository and relative path. The plan's branch can change: `sdd-state`
takes it from the path it is handed, so an absolute path into the checkout
you started from reads that checkout's branch (often main), and the plan
commits land there. At first setup (no ledger, or no session line for this plan yet), before you rebind, compare the plan file you were handed
with the copy at that path in the working checkout (`cmp <handed path> <working path>`).
When the working copy is missing (the plan was never committed where it was
written) or differs (the handed file has edits the working branch lacks),
copy the handed file over it, tell your human partner the plan had changes
that were not on the working branch, and commit it on the feature branch
before the first `start`. When you resume an existing ledger, the recorded working checkout and its branch are authoritative: rebind PLAN_FILE to the plan in that checkout and never overwrite it from the handed path; if the handed copy differs, tell your human partner and do not copy. A plan kept in another repository than the code keeps its path
in that repository (the `--code-repo` item below).

Track progress in a ledger file, not only in todos: in real sessions,
controllers that lost their place have re-dispatched entire completed task
sequences, the single most expensive failure observed.

- Each plan owns a workspace: at skill start, run this skill's
  `scripts/sdd-dir PLAN_FILE`. It prints the plan's workspace under the user
  cache (`${XDG_CACHE_HOME:-~/.cache}/hyperpowers/sdd/<key>/plans/<plan-slug>-<hash8>/`,
  one per clone, shared by every worktree of it), home to every artifact for
  THIS plan: ledger, briefs, reports, review packages, job records,
  tier-skip summary. It creates the workspace and the ledger when they are
  absent, and the ledger's first line is its identity,
  `# SDD ledger — plan: <repo-relative plan path>`. The cache is off any
  protected path, so writing there never triggers a permission prompt, and
  it is outside the working tree, so it can never be committed with the
  code. Another plan's directory is never yours to read or write. When
  `sdd-dir` exits 2 because the ledger does not open with its identity line,
  stop and show your human partner its stderr line, which names the remedy.
- Check this plan's ledger at `<workspace>/progress.md` — this plan's
  workspace only, never a sibling's. The workspace is the plan's identity:
  `scripts/sdd-dir` maps a plan to ONE directory whatever path form you hand
  it, so a ledger sitting in YOUR workspace is this plan's progress even when
  its first line records the path in another form. Compare repo-relative
  paths: reduce the plan you were handed to its path relative to the plan
  repository's toplevel; a line holding an absolute path matches when it
  lies inside this repository and reduces to the same relative path. Tasks
  with a `Task <N>: complete` line are done (SKILL.md, Rules for every
  step). `status` names the rest: its `next=` field lists a started task
  first, and the step table in SKILL.md names the step each started task
  continues at. A first line that resolves to a genuinely different plan
  file means this workspace is corrupt, not that you wandered into a
  sibling's: stop and surface it to your human partner rather than
  starting fresh on top of another plan's state.
- Append your session line to the ledger (with `>>`, never a rewrite):
  `session <sid>: mode <current-branch|new-branch|worktree> on <branch> at <toplevel> started <UTC>`,
  where `<sid>` is `$CLAUDE_CODE_SESSION_ID` on Claude Code and, on a harness
  without one, a value you generate once as `$(date -u +%s)-$RANDOM$RANDOM`,
  the mode is what using-git-worktrees reported, `<branch>` is the feature
  branch every task commits on, and `<toplevel>` is the checkout's
  `git rev-parse --show-toplevel`.
- `scripts/sdd-state start` reads the plan from the branch it records (the
  `plan-ref` of the `plan:` line its first call appends), never from the
  working copy, so commit the plan on the feature branch before the first
  `start`. A plan not committed there makes the first `start` print
  `status=plan-not-committed` (exit 8) and append nothing: commit the plan
  and run `start` again. Every later edit of the plan is committed on that
  branch the same way, because `deps`, `next` and `status` read the
  committed plan. When the plan file lives in another repository than the
  code, commit it on that repository's current branch, and pass
  `--code-repo <code toplevel>` to every `sdd-state` call; an omitted option
  means the current repository, and a wrong one is `wrong-repo` (exit 9).
- Quote the graph in the ledger: run `scripts/sdd-state deps PLAN_FILE` and
  append its lines after the scan table. The scan's conflict rows include
  `scripts/sdd-state deps --check PLAN_FILE --ledger <workspace>/progress.md`'s
  lines: settle each `conflict tasks=A,B ...` without asking, by an edit of
  the plan file committed on the branch (the missing `**Depends on:**`
  edge), which makes the two tasks run in order. Only your human partner
  accepts an overlap instead; when they do, append
  `scan: accepted-overlap tasks=A,B path=<p>` to the ledger, and a
  `scan: accepted` line with their words. An answer that puts the overlap off
  accepts nothing: settle it by the edge.
- The ledger is your recovery map: the commits it names exist in git even
  when your context no longer remembers creating them.
- The workspace is scratch: the Finish step removes the plan's directory
  through `scripts/sdd-state finish PLAN_FILE`, after it writes a receipt
  that keeps the ledger, and nothing else reclaims a workspace.

Read the plan once and note its context and Global Constraints.
Read the plan's `**Spec:**` header and the spec file it names: the spec is
the binding authority the plan argues from, and conflicts inside the plan
resolve against it. A plan whose spec is `none` or unreachable gets a
ledger line saying so — without a spec, a conflict has no tiebreaker but
your human partner.

Before dispatching Task 1, scan the plan once for conflicts, writing down
what you checked as you check it:

- tasks that contradict each other or the plan's Global Constraints
- anything the plan explicitly mandates that the review rubric treats as a
  defect (a test that asserts nothing, verbatim duplication of a logic block)

The scan's output is a table, not a verdict. One row for every pair of tasks
that share a file or an interface: the two tasks, what one produces against
what the other consumes, and what you found. One row for every task: whether
its own text agrees with itself — the tests it specifies against the code it
specifies, the files it creates against the files it later touches. "The scan
is clean" without those rows is not a scan you ran.

Write the table to the ledger. Then sort what it surfaced:

- **You amend the plan** when the finding has one right fix that changes
  nothing the plan builds (a missing dependency edge, a stale line reference
  or count, two tasks creating the same file name), or when the spec's text
  answers it. Commit the amendments on the branch before Task 1, append
  `scan: amended <finding> — <the change>` for each, and list them in your
  next message to your human partner.
- **Your human partner decides** everything else: the plan contradicts
  itself and the spec does not say which side holds, the fix would change
  what gets built, or the plan mandates something the review rubric treats
  as a defect and the spec does not settle it.

Present what is theirs as ONE batched question — each finding beside the plan text
that mandates it, asking which governs — before execution begins, not one
interrupt per discovery mid-plan. Each finding is a decision with
consequences downstream, so ask it as communication's asking.md
(Deciding Together) describes: each question names its finding, and each
option says what that resolution costs. An option that leaves a defect in
place says in its description that picking it accepts the defect. If the scan
is clean, proceed without comment. The review loop remains the net for
conflicts that only emerge from implementation.

An answer that resolves the finding by a change to the plan is a committed
plan edit. Append every other answer to the ledger as what it is, before you
go on:

- `scan: accepted <finding> — "<their words>"` when they say that the defect
  may stay, or pick an option that says it accepts the defect.
- `scan: deferred <finding> — "<their words>"` when they put it off, or only
  say what to build or what to leave alone: "for now", "later", "as written".
  The defect is still open.

An answer that could be either is a deferral. An answer written by hand is
read by these two lines, whatever option it resembles.

The ledger is the only place for that status. The task reviewer reads the
plan's brief and the constraints file, and must not be told the outcome before
it reviews. So the plan's text, a brief, a dispatch and a constraints file say
what to build and what not to touch. They never say that the defect is
accepted, waived or no finding, for either kind of answer; they may say that
it is put off and still open. The plan's text and the constraints file put a
file or a behavior off limits only when the plan as written, the spec or your
human partner's answer does, the text of an option they picked included:
accepting one defect, or putting it off, puts nothing else off limits. In a
message to your human partner too, a
deferred defect is put off, never accepted. An acceptance is applied once a
reviewer has raised the finding ([fix-loop.md](fix-loop.md)).

Once the scan is settled, with every finding resolved by a committed
plan edit, or accepted or deferred in the ledger, build the todo list. Where
your harness surfaces todos, run `scripts/sdd-state todos PLAN_FILE`. Only when
it prints `status=todos`, replace the whole list with exactly one todo per
printed `task=` line, its subject as printed after `subject=`, in printed
order, with `state=done` lines completed and `state=started` lines in
progress. Nothing else goes on the list: no setup, review or Finish rows, and
rows other skills left are removed. With a tool that replaces the list in one
call, one call writes it; with TaskCreate, delete every existing task, then
create the printed ones. On `status=busy` run it again; any other status
leaves the list as it is and goes to your human partner with its line. The
ledger is the progress record either way; todos mirror it, never replace it.

Then decide the lane mode, whether two tasks may run at once
([lanes.md](lanes.md)). Record `lanes=2` only when all of these hold:

- the harness is Claude Code and its Agent tool offers `run_in_background`
  (fork mode does not);
- `scripts/sdd-state deps --check PLAN_FILE`, run again without
  `--ledger` once its conflict rows are settled, printed `status=clean`: a
  pair accepted with `scan: accepted-overlap` still shares a file, so it
  keeps the run serial;
- the `deps` lines you quoted show at least two tasks with no order between
  them;
- the plan's Global Constraints carry no line `SDD lanes: serial`;
- the plan and the code share a repository: Setup passes no `--code-repo` (lanes.md, "When lanes run", says why).

Otherwise record `lanes=1`: the run is serial.

A resuming session does not decide again: it takes the lane mode from its
newest `setup complete lanes=<n>` line, and runs `lanes=1` after a
`lanes=1 fallback` line, on a harness that cannot run lanes (the first
condition of the list above), or when it passes `--code-repo` (the last
condition), whatever an earlier session recorded. It records the mode it
runs as the last word of its own `setup complete` line: `lanes=1` in each
of those cases. Before its first dispatch it appends
`session <sid>: lanes=1 fallback harness` on such a harness, and
`session <sid>: lanes=1 fallback split-layout` when it passes
`--code-repo` after a `lanes=2` line; a lane an earlier session started
still finishes under lanes.md.

Setup's last action: append `session <sid>: setup complete lanes=<1|2>` to
the ledger (a later session writes its own). The step table in SKILL.md
reads it to tell a compaction during Setup from one after it, and the mode
is its last word.
