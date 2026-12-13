# Minors Sweep: Design

Date: 2026-12-13. Source: six hyperpowers-evals BACKLOG.md entries
("todo-sequence counts an errored Agent call as the first dispatch",
"todo-sequence skips unparseable transcript lines silently",
"sdd-todo-list-mirrors-plan pre() checks only the third seed file",
"sdd-todo-list fixture skeleton's unittest discover exits 5", "todo-list
tally aborts on a corrupt verdict.json", "todo-sequence lexer does not skip a
leading >|"), one more evals entry ("todo-sequence lexer ends $'...' at an
escaped quote"), and parts of two hyperpowers BACKLOG.md entries
("2026-12-04: Evals Codex-secret cleanup follow-ups", the TOML datetime item;
"2026-12-08: Plan C evals tooling and scenario minors", the two
`question_count.py` items).

## Problem

Ten small items, all in hyperpowers-evals: seven defects, one missing test
case, and two open questions the spec settles (the errored Agent call and
the exit 5). Each is closed by code, an offline test, or a comment that
records the decision. None changes skill text, so none needs an eval
campaign. Nothing is pushed, and there is no hyperpowers release, because no
hyperpowers runtime file changes.

## Plan

SDD binds a plan to one code repository, so the work is one plan whose code
repository is `evals/`, with the plan file in hyperpowers'
`docs/hyperpowers/plans/` (as in the 2026-12-11 small-defects round). Its
feature branch is cut from evals `main` and merged locally into evals `main`
at its finish. Each part below is one task and one commit. Its checks are
`bun run check` (run with the sandbox off: sandboxed, two "provision expands
~" tests fail with EPERM), `bun run quorum check`, and the Python unittests
of the two evidence directories Part 5 touches.

The BACKLOG.md edits listed under "Backlog" are made at the plan's finish:
the evals edits on the evals feature branch before its merge, the hyperpowers
edits in a docs commit on hyperpowers `main`.

The open 6.26.0 item (whether an implementer fixes `tests/quick-map.tsv` on
the quick check's exit 1) is not exercised: `tests/run-quick.sh` runs only in
hyperpowers.

## Part 1: the Codex seed refuses TOML dates and times

`tomlValue` in `src/setup-helpers/codex-live-seed.ts` serializes the
operator's model keys and selected provider table into the session's Codex
config. Any value whose `typeof` is `object` is written as an inline table of
its own enumerable entries. `Bun.TOML.parse` returns TOML dates and times as
Temporal objects (checked on 2026-12-13 with Bun's parser: an offset
datetime is a `Temporal.Instant`, a local date a `Temporal.PlainDate`, a
local time a `Temporal.PlainTime`, a local datetime a
`Temporal.PlainDateTime`). None of them has enumerable entries, so each is
written as `{  }`, and the session's Codex gets an empty table where the
operator had a date.

Change: the object branch accepts only a plain object, one whose prototype
is `Object.prototype` or `null`. Any other object falls through to the
existing `throw new Error(`${NAME}: cannot copy ${path} from the operator
config`)`. Arrays keep their own branch, which runs first.

Tests, in `test/setup-helpers-codex-live.test.ts`: an operator config whose
selected provider table holds an offset datetime, a local datetime, a local
date, or a local time makes the seed throw the `cannot copy` error naming that key's path; an
inline table inside the provider table is still copied.

## Part 2: the transcript reader warns on a corrupt line

`readMainTranscript` in `src/check/todo-sequence.ts` skips any jsonl line
that fails `JSON.parse`. A torn last line from a killed session is expected
and skipping it is right. A corrupt line elsewhere may have held a task-list
mutation, and today it disappears without a trace.

Change: a line that fails to parse and is not the file's last non-empty line
prints one line to stderr,
`check-todo-sequence: <file>:<line>: skipped unparseable line`, where
`<file>` is the jsonl path and `<line>` its 1-based line number, and is then
skipped as before. A failing last non-empty line stays silent. The check's
result does not change in either case.

The same task closes the "errored Agent call" entry with a comment and no
behaviour change. `replayTodoSequence` takes the first `Agent` tool call as
the first dispatch before looking at its result. The comment at that branch
records why: rule 1 checks the task list at the moment the controller first
tried to dispatch, and an attempt whose result errored or never arrived is
still that moment.

Tests, in `test/todo-sequence.test.ts`: a transcript with a corrupt middle
line produces the stderr line with the right file and line number and still
reads the lines around it; a transcript whose only corrupt line is the last
one produces no stderr output.

## Part 3: two lexer cases

`sddStateCalls` in `src/check/todo-sequence.ts` finds `sdd-state` calls in
a shell command. Two shapes hide a call today:

- A leading `>|` redirection: the `|` after `>` is read as a pipe and ends
  the simple command, so `>|out scripts/sdd-state start p.md 3` counts
  nothing. Change: a `|` immediately after a `>` stays in the word, as the
  `&` of `>&` already does (the branch that tests `redirAt === i - 1`), and
  `redirectionTarget` recognises `>|` as a whole operator, tried before `>`.
  Without the second half, a bare `>| out` would read as `>` with the
  attached target `|`, and `out` would be taken for the command.
- ANSI-C quoting: `$'it\'s'` is read as `$` followed by an ordinary
  single-quoted word, so the escaped quote closes it and
  `echo $'it\'s'; scripts/sdd-state start p.md 3` counts nothing. Change:
  `$'` opens a word that ends at the first `'` not preceded by an unescaped
  backslash. Inside it, `\'` contributes `'`, `\\` contributes `\`, and any
  other backslash pair contributes both characters unchanged; the lexer
  needs the word boundary right, not the decoded value.

Tests, in `test/todo-sequence.test.ts`: each of the two commands above
counts its `sdd-state start` call, and so does the bare-operator form
`>| out scripts/sdd-state start p.md 3`; `echo a >| f; scripts/sdd-state start p.md
3` still counts it (a trailing `>|` was already right); a plain `'...'` word
and `$"..."` are unaffected.

The other four lexer limits in the evals BACKLOG (`<<` in top-level `(( ))`,
`case` in malformed `$((`, a case pattern inside a function body, extglob
parentheses) stay open: SDD controller commands do not produce those shapes.

## Part 4: scenario pre-check and comments

`scenarios/sdd-todo-list-mirrors-plan/checks.sh` confirms the seeded task
list by testing `3.json` only. Change: the `pre()` check tests `1.json`,
`2.json` and `3.json`.

On Python 3.12 and later, `python3 -m unittest discover -s tests` exits 5
("NO TESTS RAN") on the `fixtures/sdd-todo-list` and
`fixtures/sdd-dispatch-guard` skeletons, which ship an empty `tests/`
package. The post-checks run it only after the plan's tasks add tests, so
verdicts are unaffected, but a session's baseline run sees exit 5. The
fixtures stay unchanged (see Decisions), so a session still sees the exit 5:
this part does not remove that surprise, it records the decision to accept
it. Change: a comment beside the `unittest discover` post-check in
`scenarios/sdd-todo-list-mirrors-plan`, `scenarios/sdd-dispatch-guard` and
`scenarios/sdd-dispatch-guard-fork` explains the exit 5 and why the fixture
has no placeholder test, for whoever triages a session that reacted to it.
The BACKLOG entry closes as decided, not fixed.

Check: `bun run quorum check` passes.

## Part 5: two evidence scripts tolerate a corrupt file

`evidence/2026-12-10-sdd-todo-list/tally.py`: `read_verdict` lets
`json.loads` raise on a truncated or corrupt `verdict.json`, so one
interrupted run stops the whole tally with a traceback. Change: a
`verdict.json` that cannot be read or parsed, or whose top level is not a
JSON object, reads as a void run with final `missing`, todo `missing` and
reason `corrupt verdict.json`. Tests in `test_tally.py`: invalid JSON, a
JSON array at the top level, and a `verdict.json` that is a directory (the
unreadable case) each read as that void run.

`evidence/2026-11-30-workflow-audit-remediation/question_count.py`: a
corrupt `trajectory.json` raises from `json.loads`. Change: a
`trajectory.json` that cannot be read or parsed, or whose top level is not a
JSON object, returns None, as a missing one does, and prints
`question_count: <path>: unreadable trajectory.json` to stderr. That
campaign's `tally.py` already reads None as `indeterminate`. Tests in
`test_question_count.py`: invalid JSON, a JSON array at the top level, and a
`trajectory.json` that is a directory each return None and print exactly
that stderr line; an agent step
whose `message` is a list of content parts, handed back to the user, counts
its question sentences.

Neither campaign's recorded reading may move. For 2026-11-30, the README's
re-run recipes (from the committed archives, through
`USABILITY_TALLY_RESULTS`) for `manifest-b.tsv bars-b.tsv`,
`manifest-c6.tsv bars-c6.tsv` and `manifest-c7.tsv bars-c7.tsv` print
`b-runs/tally.txt`, `c6-runs/tally.txt` and `c7-runs/tally.txt` byte for
byte after the change, as they do before it. For 2026-12-10,
`python3 tally.py .` prints the same output after the change as before it.
Assumption: the run records `python3 tally.py .` reads are still present
under `results/`, validate via comparing the before-change output with the
committed `tally-*.txt` files; where they differ because records are gone,
the before-and-after comparison alone is the check.

## Backlog

Closed in the evals BACKLOG.md: the six entries named first under Source,
and the `$'...'` entry.

In the hyperpowers BACKLOG.md:

- "2026-12-04: Evals Codex-secret cleanup follow-ups" drops the TOML
  datetime item and keeps the SIGINT test and the rename-back residue.
- "2026-12-08: Plan C evals tooling and scenario minors" drops the two
  `question_count.py` items. It keeps the `abs` threshold item. Its four
  scenario items stay, with a note that they belong to the brainstorming
  redesign (the "2026-12-09: Brainstorming question and approval rules back
  to design" entry), which reruns `brainstorming-asks-visible-choice`; the
  item about grading a field-selection question in the Part 6 treatment
  pilot is dropped, since Part 6 was reverted and that pilot will not run.

## Decisions

- **One evals plan, no hyperpowers release.** Every code change is in
  hyperpowers-evals, and SDD binds a plan to one code repository. A
  hyperpowers release would ship nothing new, so the hyperpowers side is the
  spec, the plan, and BACKLOG edits.
- **Comments, not placeholder tests, for the exit 5.** A placeholder test in
  `fixtures/sdd-todo-list` and `fixtures/sdd-dispatch-guard` would give
  every later session a different fixture than the 2026-12-10 campaign and
  the dispatch-guard campaigns measured, and a plan task could trip over the
  extra file. No evidence note records a session misled by the exit 5. The
  cost is that sessions still see it: the comments serve whoever triages a
  run, not the session. Your human partner chose comments on 2026-12-13.
- **An errored Agent call still counts as the first dispatch.** Counting
  only a successful dispatch was rejected: rule 1 measures the list when the
  controller tried to dispatch, and an attempt that errored is that moment.
- **Warn only on a non-final corrupt line.** Warning on every unparseable
  line was rejected: a killed session tears its last line in every
  interrupted run, and a warning there would be noise.
- **Four lexer limits stay open.** Fixing `<<` in `(( ))`, `case` in
  malformed `$((`, the function-body case pattern and extglob parentheses
  was rejected for this round: controller commands do not produce those
  shapes, and each needs its own lexer rule.
- **Refuse any non-plain object in the Codex seed.** Recognising the four
  Temporal types by name was rejected: a plain-object test also refuses any
  other non-table value a future Bun parser returns.
