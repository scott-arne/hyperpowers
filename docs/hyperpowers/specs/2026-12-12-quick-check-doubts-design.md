# Quick Check Doubts: Design

Date: 2026-12-12. Source: BACKLOG.md "2026-12-08: What the quick check runs
when it falls back".

## Problem

`tests/run-quick.sh` is this repository's per-task check. It runs an
always-run set plus the suites `tests/quick-map.tsv` selects for the changed
paths. Part 2 of
[2026-11-30-workflow-audit-remediation-design.md](2026-11-30-workflow-audit-remediation-design.md)
made every doubt select the full offline set: a changed path no rule matches,
a map line that does not parse, a suite name that is not a file, or a range
git cannot resolve. The full set takes about 25 minutes, and SDD runs it once,
at Final Review.

SDD's templates therefore tell the implementer to run `run-quick.sh --list`
first and, when it prints `tests/run-offline.sh`, to run "the suites the quick
map names for its changed files" instead and say the check fell back. That
instruction has no answer for the commonest doubt, a new file no rule matches,
nor for a broken map: the implementer reads the map by hand, and the path that
caused the doubt can stay untested until Final Review. Before the templates
said this, an implementer following them ran the full set per task (the
2026-12-01 backlog input in the audit spec).

Every doubt comes from the change itself or from the command. A new file
needs a rule (`tests/run-quick/test-quick-map.sh` already fails the full suite
when a tracked file matches none); a broken line or a renamed or deleted suite
is an edit the task made; a bad range is a wrong command.

## Goals

- A doubt never starts the full offline set, and no map rule may name it, so
  a per-task check never runs it.
- A doubt cannot pass unnoticed: the per-task check fails until its cause is
  fixed.
- The files the map does cover still get their suites while a doubt is open.
- The SDD templates say what to do on a failing check in one rule, without a
  `--list` pre-step.

## Out of scope

- The full suite at Final Review, `tests/run-offline.sh`, and the always-run
  set are unchanged.
- Projects other than this repository: the templates name `run-quick.sh` only
  "where the repository has that script", and a project that names another
  quick check or none keeps its current rule.
- Choosing suites for an unmatched path automatically (by directory or by
  name): the implementer writes the rule.

## Decisions

- **A doubt fails the check instead of widening it.** A map doubt runs what
  the readable rules select and exits 1; a command doubt exits 2 and runs
  nothing. Rejected: running a partial selection and passing with a warning
  (an unmatched path stays untested until finish, which is the gap this spec
  closes); keeping the full-set fallback and running it per task as a tracked
  job (about 25 minutes for each falling-back task, and the suite runs again
  at finish). Every doubt has a cause the task can fix, so failing the check
  sends the implementer to that cause.
- **A map doubt still runs the readable part of the map.** Rejected: exiting
  1 before running anything. The implementer gets test results for the paths
  the map covers while deciding which rule a new path needs, and the run costs
  no more than an ordinary quick check.
- **`--list` exits 1 on a map doubt.** Rejected: keeping `--list` at exit 0
  with the doubts only on stderr, which a caller that reads the status would
  miss. `--list` and a run report a doubt the same way.
- **Offline tests only, no campaign.** The change moves the behavior from
  template prose into the script's exit status, and SDD's existing rules
  already treat a failing per-task check as a task that is not done. The
  template text gets shorter than what it replaces and applies only in this
  repository. Rejected: a scenario where a task adds a file in an unmapped
  directory, ten sessions per arm, which would cost a campaign session for a
  rule the exit status already enforces. Assumption: implementers read exit 1
  with `map doubt` lines as a failure to fix in the task, validate via the
  first SDD run in this repository that adds a new path.
- **A removed path needs no rule.** When the changed paths come from a git
  diff, a path no rule matches that is gone from the head (the range's head,
  or the working tree with no range) is not a map doubt; a path a rule
  matches still selects that rule's suites. A path given with `--paths-from`
  keeps the doubt whether or not it exists, because callers use that option
  to probe paths that are not in the tree. Rejected: a doubt for every
  unmatched path, which leaves a task that deletes or renames a file able to
  clear the doubt only with a rule for a file that no longer exists, and that
  rule would merge to main.

No decision record: each decision is cheap to reverse.

## Design

### `tests/run-quick.sh`

Doubts fall into two kinds.

Map doubts:

- a changed path no rule matches, unless git reported it and it is gone from
  the head (the range's head, or the working tree with no range), as a
  deleted file or a rename's old name is; a `--paths-from` path no rule
  matches is a doubt whether or not it exists;
- a map line that does not parse (no tab, more than one tab, no glob, no
  suite);
- a suite name in a rule that is not a file;
- a rule that names `tests/run-offline.sh`, which a per-task check never runs.

The script collects every map doubt instead of stopping at the first. A line
that does not parse is skipped. A suite that is not a file, or
`tests/run-offline.sh`, is dropped from its rule, and the rule keeps its other
suites; a rule left with no suite still counts as matching, so its paths are
not reported twice. The selection is the
always-run set plus the suites the remaining rules select for the matched
paths, sorted and without repeats, as today.

Each map doubt is printed on stderr as `run-quick: map doubt: <reason>`
before anything runs, one line per distinct doubt: an unmatched path, a line
that does not parse (named by its line number), or a dropped suite (named
with its line number). A path listed twice, or the same suite dropped twice on
one line, prints once, and `<D>` below counts the printed lines. A run executes
the selection and prints its result lines as today. With a map doubt, its last
line is `run-quick: <N> suites, <F> failed, <D> map doubt(s)`, followed by
` (logs: <dir>)` when a suite failed, and it exits 1 even when every suite
passed; the log directory is kept or removed on the same rule as today (kept
only when a suite failed). Without a doubt the last line is unchanged.
`--list` prints the selection on stdout, the doubts on stderr, and exits 1.

A missing always-run suite is a defect in the script, not the map: it stays a
fatal error, exit 2.

Command doubts:

- a range that is not `<base>..<head>`;
- a base or head git cannot resolve, or a `git diff` that fails;
- no merge base with `main`;
- a `--paths-from` file that does not exist;
- no map file at the map path, or one that cannot be read.

Each prints `run-quick: <reason>` on stderr and exits 2 without running
anything, for a run and for `--list` alike. Exit 2 means no suite ran; the
cause is the one its message names, which may be the command (a wrong range)
or the task (a map file it moved or deleted).

The `exec bash tests/run-offline.sh` fallback and the `FULL` variable are
removed. Exit statuses: 0 every suite passed and no doubt (or `--list` with no
doubt); 1 a suite failed or a map doubt; 2 usage or a command doubt. An empty
diff still selects the always-run set.

The header comment and `tests/quick-map.tsv`'s comment say what a doubt does
now.

### SDD templates

`skills/subagent-driven-development/implementer-prompt.md`: the paragraph
that runs `--list` first and falls back to "the suites the quick map names"
is replaced by one rule. When `bash tests/run-quick.sh` exits 1 with
`run-quick: map doubt:` lines, fix the map in this task (a rule for each new
path, naming the suites that test it, or the corrected line or suite name) and
run the check again. When it exits 2, no suite ran: fix the cause its message
names (a wrong range, or a map the task moved or deleted) and run it again.
The sentences around it (stage new files first, put the last line in the
report, the full suite is the controller's at finish) stay.

`skills/subagent-driven-development/task-reviewer-prompt.md`: the sentence
that accepts a report saying the quick check fell back is replaced. A report
whose quick check ended on a map doubt or on exit 2 is incomplete, and a
change to
`tests/quick-map.tsv` is reviewed like code: a new rule names suites that test
the path.

`skills/subagent-driven-development/task-loop.md`: the fallback sentences are
replaced by one saying the per-task check never runs the full offline set, and
that a map doubt or an exit 2 is fixed in the task.

### Docs

`docs/testing.md` (the quick-check section and the `tests/run-quick/` row),
`docs/site/advanced/testing-skills.md` and
`docs/site/skills/subagent-driven-development.md` describe the new rule. Their
`source-digest:` lines are left for the release step.

## Testing

- `tests/run-quick/test-run-quick-list.sh`, against its fixture repository:
  each map doubt prints the partial selection, a `map doubt` line naming the
  cause, and exits 1; several doubts at once are all reported; a rule with one
  missing suite keeps its other suites; each command doubt exits 2 with empty
  stdout; a rule naming `tests/run-offline.sh` is a map doubt and the suite is
  not selected; no case prints `tests/run-offline.sh`.
- `tests/run-quick/test-run-quick-run.sh`, against stub suites: a map doubt
  runs the readable selection, never the stub offline set, and exits 1 when
  every selected suite passed; the summary line counts the doubts; a command
  doubt runs nothing and exits 2.
- `tests/run-quick/test-quick-map.sh` checks this repository's map by exit
  status and doubt lines instead of comparing output to
  `tests/run-offline.sh`, and fails when a rule names `tests/run-offline.sh`.
- `tests/sdd/test-sdd-contract.sh` pins the new template sentences and that
  the `--list` pre-step and "fell back" wording are gone.
- `bash tests/docs/docs-check.sh` passes; the full offline set passes at
  finish.
