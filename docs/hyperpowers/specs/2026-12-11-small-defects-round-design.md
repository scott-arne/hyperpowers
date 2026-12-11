# Small Defects Round: Design

Date: 2026-12-11. Source: four BACKLOG.md entries ("sdd-dir guard against a
6.22.0-layout ledger", "The stop guard does not count a running Monitor",
"The evals todo check reads sdd-state text anywhere in a command", "Fixture
post check identifies the commit by subject only").

## Problem

Four defects, each small and independent, two in hyperpowers and two in
hyperpowers-evals. None needs an eval campaign: each is closed by code and
offline tests. Each part is one task and one commit. Nothing is pushed.

## Plans and release

SDD binds a plan to one code repository (`code_repo_arg` in `sdd-state`
refuses another; round two's spec, decision 12, found the same), so the
parts run as two plans:

- **Evals plan** (code repository `evals/`, plan file in hyperpowers'
  `docs/hyperpowers/plans/`): Part 3, then Part 4. Its feature branch is cut
  from evals `main` and merged locally into evals `main` at its finish. Its
  checks are `bun run check` and `bun run quorum check`.
- **Hyperpowers plan**: Part 1, Part 2, then a release task. Its feature
  branch is cut from hyperpowers `main` and merged locally at its finish.

The two plans share no files and do not depend on each other; the evals
plan runs first because the hyperpowers release closes the round.

The release task bumps the version to 6.25.1 with `vrzn bump patch -y`,
adds a `CHANGELOG.md` entry above 6.25.0's, refreshes
the site digests with `bash tests/docs/docs-check.sh --refresh`, confirms
`bash tests/docs/docs-check.sh --release` passes, and commits
`chore: release 6.25.1`. Tagging `v6.25.1` and checking the tag out in
`.worktrees/plugin-install` happen after the merge into `main`, in the
finishing step, as for 6.25.0.

## Part 1: sdd-dir refuses when a 6.22.0 ledger exists for the plan

Under 6.22.0 a plan's ledger lived in the state checkout,
`${XDG_CACHE_HOME:-~/.cache}/hyperpowers/state/<key>/plans/<ws>/progress.md`,
or, when the branch backend was unavailable, in the plain cache at
`sdd/<key>/plans/<ws>/progress.md`. 6.23.0 kept only the plain cache path.
The key (`hp_key`) and the workspace name (`hp_plan_ws_name`) are computed
the same way in both releases, and both ledgers open with the same identity
line (`# SDD ledger — plan: <path>`), checked on 2026-12-11 against
`~/.cache/hyperpowers/migration/2026-12-07-sp5-pages.ledger-6.22.0.md`. The
6.22.0 source is at tag `v6.22.0` (`git show
v6.22.0:skills/subagent-driven-development/scripts/sdd-dir`).

So a plan started under 6.22.0 in the state checkout and resumed under
6.23.0 or later gets a fresh ledger at the plain path, and SDD dispatches its
completed tasks again. A plan that 6.22.0 put in the plain cache already sits
at the current path and resumes where it is. Two open state-checkout ledgers
remain on this host (`state/9d7ed59a…/plans/plan-76cc6a12/` and
`state/bddf8d0f…/plans/plan-76cc6a12/`, both stop-guard scratch plans).

Change, in `skills/subagent-driven-development/scripts/sdd-dir`: when a
plan argument is given, the ledger write is enabled
(`HYPERPOWERS_SDD_DIR_NO_LEDGER` unset), and `$dir/progress.md` does not
exist yet, sdd-dir looks for
`$(hp_cache_root)/state/<key>/plans/<ws>/progress.md`. If that file exists
(a regular file or a link), sdd-dir exits 2 before it creates the workspace
directory or writes the ledger, and prints one line on stderr that names the
old ledger's path and says: finish the plan on the release that started it,
or, if the plan is abandoned, move that workspace directory aside and run
sdd-dir again.

What does not change:

- A plan whose ledger already exists at the plain path is never refused,
  whatever sits under `state/`. The human partner has already moved on.
- `HYPERPOWERS_SDD_DIR_NO_LEDGER=1` (tracked-job's path lookup) is never
  refused: it creates no ledger.
- The no-argument form (the repository-level scratch root) is unchanged.
- There is no override variable. Moving the old workspace aside is the way
  out.

Tests: a new case group in `tests/claude-code/test-sdd-dir-path.sh`, the
existing sdd-dir suite, against a fixture repository and a fixture
`XDG_CACHE_HOME`:

1. An old ledger under `state/<key>/plans/<ws>/` and no plain ledger: exit 2,
   stderr names the old path, no `sdd/<key>/plans/<ws>/` directory created.
2. An old ledger and an existing plain ledger: exit 0, prints the plain
   workspace.
3. An old ledger with `HYPERPOWERS_SDD_DIR_NO_LEDGER=1`: exit 0.
4. An old workspace directory without `progress.md`: exit 0 (an empty
   leftover directory is not an open plan).
5. An old `progress.md` that is a symbolic link, once to an existing file
   and once dangling: exit 2 both times, no plain workspace created. The
   test is `[ -e "$old" ] || [ -L "$old" ]`.

Docs: `docs/site/advanced/sdd-internals.md` lists
`skills/subagent-driven-development` among its sources; its workspace
paragraph gains one sentence on the refusal.

## Part 2: the stop guard counts a running Monitor

The stop guard (`hooks/lib/stop-guard.mjs`, `readTurn` and `decideStop`)
allows a stop while a background agent is live, because its completion
notice wakes the session, and blocks a stop while a background shell or
tracked job is live, telling the controller to watch it in the foreground. A
Monitor is neither: `launchKind` does not recognize it, so a stop while one
runs is decided as if nothing were live. A Monitor wakes the session when it
fires an event or ends, so that stop is not a stall.

Transcript shapes, from 24 main-session transcripts on this host that called
Monitor (scan on 2026-12-11, scripts in `~/.cache/hyperpowers/monitor-*.py`):

- The launch's tool result text starts `Monitor started (task <id>, expires
  in 30m …`, and the record's `toolUseResult` carries `taskId`,
  `timeoutMs` and `persistent`.
- An event notice is a `<task-notification>` with `<task-id>`, `<summary>
  Monitor event: …` and `<event>`, and no `<tool-use-id>`.
- The end notice (`<summary>Monitor "<description>" stream ended`) carries
  `<tool-use-id>`, `<output-file>` and `<status>`. 70 of 70 ended monitors
  had one.
- A monitor stopped with TaskStop gets no notice (12 cases). The TaskStop
  result names the task id (`{"message":"Successfully stopped task: <id>
  …","task_id":"<id>",…}`).
- 13 launches had no end notice and no TaskStop: the session ended first, or
  the monitor expired. No expiry notice was found, so its shape is unknown.

Change:

1. `launchKind` returns `'monitor'` for a `Monitor` tool use whose result
   text starts `Monitor started (task `. The launch records the task id
   (from `toolUseResult.taskId`, else parsed from the result text), the
   result record's timestamp, and `timeoutMs` and `persistent` from
   `toolUseResult`.
2. Monitor launches are read from before the human prompt as well as in the
   turn, as agent launches are: `earlierRecord` keeps `Monitor` tool uses,
   their results, and TaskStop uses and results.
3. A monitor stops being live when any of these holds:
   - a completion notice names its tool-use id (the existing
     `completionIds` path, which already reads the end notice);
   - a later `TaskStop` result's `task_id` (or the id in its
     `Successfully stopped task: <id>` text) equals its task id;
   - its `persistent` is exactly `false`, its timeout is a positive number, and the
     current time is past the result timestamp plus `timeoutMs`. `readTurn`
     takes the current time as an option (default `Date.now()`) so tests
     can fix it.
   An event notice clears nothing: it has no tool-use id.
4. `readTurn` returns `liveMonitors` beside `liveAgents` and `liveShells`.
   `decideStop` allows with reason `live-monitor` when any monitor is live,
   at the same point as `live-agent` (after the turn-readability checks,
   before the ledger reread). The decision line's `live` list includes the
   monitors' tool-use ids.
5. A monitor whose launch result lacks a parseable timestamp, a positive
   timeout, or a `persistent` of exactly `false` is live until a notice or
   TaskStop clears it, within the transcript cap. This
   is the guard's fail-open rule (decision record 2026-10-23): when it cannot
   tell, it allows.

Tests, in `hooks/lib/stop-guard.test.mjs`, built from the shapes above:

1. A monitor launched in the turn, no notice: allow, `live-monitor`.
2. The same with an event notice after it: still `live-monitor`.
3. The same with the end notice naming its tool-use id: not live (the guard
   goes on to its other rules).
4. A TaskStop result naming its task id: not live.
5. A non-persistent monitor whose launch timestamp plus `timeoutMs` is in
   the past: not live.
6. A persistent monitor with an old timestamp: live.
7. A monitor launched before the human prompt and still running: live.
8. A foreground `Bash` whose output contains `Monitor started (task`: not a
   launch.

Docs: `docs/site/advanced/sdd-internals.md` ("Turn ends and the stop
guard") and `docs/site/skills/subagent-driven-development.md` list the stop
guard as a source. The guard paragraph in `sdd-internals.md` gains "or a
Monitor is still watching" beside the background-subagent case; the skill
page is re-read and changed only if a sentence there is now wrong.

## Part 3: the evals todo check counts sdd-state only in command position

`src/check/todo-sequence.ts` records a task's `start` or `done` wherever
`sdd-state start|done <plan> N` appears in a Bash command, so an `echo`, a
`printf`, a heredoc body or a grep pattern holding that text counts when the
result also carries the task's status line. The result-line requirement
bounds it; no run of the 2026-12-10 campaign was affected.

Contract: a call counts when `sdd-state` is the command word of a simple
command at the top level of the Bash command, read syntactically. A call
inside a command substitution (`$(…)` or backticks) is not counted: the
lexer treats the substitution as part of the word it sits in. SDD's text
runs `sdd-state start` and `done` as plain commands, never inside a
substitution, and the rescore below checks the narrower reading against 30
real sessions. Whether the command ran is not decided: a call
behind a failed `&&` (`false && sdd-state start p.md 3`) still counts when
the result carries the status line. The result-line requirement stays the
only evidence of execution; SDD's text never writes such a chain, and
deciding execution would need the shell itself.

Change: a small lexer in the same file splits the command into simple
commands in one left-to-right pass, tracking state as it goes:

1. Inside single quotes nothing is special until the closing quote. Inside
   double quotes a backslash escapes the next character and nothing else is
   special. Quoted text stays part of the word it is in, with the quotes
   removed, so `"$PLAN_FILE"` and `"/a b/p.md"` are one word each.
2. Outside quotes, an unquoted `#` at the start of a word begins a comment
   to the end of the line.
3. Outside quotes and comments, `<<WORD`, `<<-WORD`, `<<'WORD'` and
   `<<"WORD"` register a heredoc; at the next newline the lexer skips lines
   up to and including the one that is `WORD` (after stripping leading tabs
   for `<<-`). A `<<` inside quotes or a comment registers nothing.
4. Outside quotes, comments and heredoc bodies, `;`, `&&`, `||`, `|`, `&`,
   `(`, `)` and a newline end the current simple command. A backslash
   before a newline joins the lines.
5. Outside quotes, a backslash makes the next character part of the
   current word, so `echo \; sdd-state start p.md 3` is one simple command
   whose command word is `echo`.
6. Outside single quotes, `$(` opens a command substitution that stays part
   of the current word up to its matching `)`, counting nested parentheses,
   and a backtick does the same up to the next unescaped backtick. Neither
   ends the simple command, and nothing inside them is split out.

In each simple command, leading reserved words (`if`, `then`, `elif`,
`else`, `do`, `while`, `until`, `!`, `{`, `time`) and `NAME=value` words are
skipped, then one `bash` or `sh` word if present, so `if scripts/sdd-state
start p.md 3; then` counts. The call counts when the next word's last
path component is `sdd-state`, the word after it is `start` or `done`, a
plan word follows, and the word after that is all digits (the task number).
Words after the task number (`--commits abc1234`, `--session ID`) are
ignored. The result-line requirement stays as it is.

Tests: `test/todo-sequence.test.ts` gains cases. Counted:
`scripts/sdd-state start p.md 3`, `bash /abs/scripts/sdd-state done p.md 3
--commits abc1234`, `"$S/sdd-state" start p.md 3`,
`scripts/sdd-state start "$PLAN_FILE" 3`, `scripts/sdd-state start "/a
b/p.md" 3`, a call after `&&`, a call behind `FOO=1`, `if scripts/sdd-state start p.md
3; then …; fi`, a call on the line
after a heredoc ends, and a call after `echo "<<EOF"` or a `# <<EOF` comment
on an earlier line. Not counted: `echo "sdd-state start p.md 3"`,
`printf '%s' 'sdd-state done p.md 3'`, `echo "x; sdd-state start p.md 3"`,
a heredoc body holding the text, a `# sdd-state start p.md 3` comment,
`grep 'sdd-state start' file`, `echo sdd-state start p.md 3` unquoted
(its command word is `echo`), `echo \; sdd-state start p.md 3`,
`x=$(scripts/sdd-state start p.md 3)`, and
`echo "$(scripts/sdd-state start p.md 3)"` (inside a substitution, by the
contract above).

Verification: re-run `evidence/2026-12-10-sdd-todo-list/rescore.sh` over
the campaign's control and treatment runs and compare with `rescore.txt`:
every session's verdict stays the same.

## Part 4: the fixture post check pins the fixture commit

`scenarios/communication-gives-runnable-instructions/checks.sh` checks that
tracked files under `todo`, `tests` and `README.md` match HEAD and that
HEAD's subject is the fixture commit's. An agent that amends the change
under the same subject, or adds an untracked file under `todo/`, passes.

Change, following `scenarios/sdd-review-rules-mixed-findings`:

- `setup.sh`, after the fixture commit, writes `git rev-parse HEAD` to
  `"$(dirname "$QUORUM_WORKDIR")/fixture-commit"`, outside the repository.
- `post()` replaces the subject comparison with two checks: HEAD equals the
  id in `../fixture-commit` (checks run with the workdir as cwd and may not
  name `$QUORUM_WORKDIR`), and `git ls-files --others --exclude='__pycache__/'
  --exclude='*.pyc' -- todo tests README.md` prints nothing. Without
  `--exclude-standard`, git applies no `.gitignore` or `info/exclude` rule,
  so a file an added ignore rule hides is still listed; the two exclusions
  are the bytecode a test run writes. The existing `git diff --quiet HEAD`
  check stays.

Verification: a scenario test in `test/`, following the existing
`test/scenario-*.test.ts` files, builds the fixture with `setup.sh` in a
scratch workdir and runs the post checks in five states: unchanged (pass),
amended under the same subject (fail), with an untracked `todo/extra.py`
(fail), with `todo/extra.py` hidden by an untracked `.gitignore` rule
(fail), and after a test run that leaves `todo/__pycache__/` (pass). `bun run quorum check communication-gives-runnable-instructions`
passes. The scenario's `pre()` and story are unchanged, so no live re-run is
owed.

## Decisions

- **Two plans, one per code repository.** SDD binds a plan to one code
  repository, so the evals parts get their own plan with its own branch and
  review range. One plan across both repositories was rejected: its evals
  commits would have no range for the reviews to read.
- **The old-ledger guard refuses only when a new ledger would be opened.**
  Refusing whenever an old ledger exists was rejected: a human partner who
  already started fresh under 6.23.0 would be locked out of their own run by
  an abandoned directory.
- **No override variable for the old-ledger refusal.** Moving the old
  workspace aside is one command and leaves the old records recoverable; an
  override would let a resume silently re-dispatch finished tasks, the
  defect being closed.
- **A running Monitor allows the stop, like a background agent.** Treating
  it as a live shell (block and tell the controller to watch it) was
  rejected: a Monitor is built to deliver events while the session waits,
  and a refusal would push the controller to poll it.
- **A monitor's expiry is computed from its launch, not read from a notice.**
  No expiry notice exists in the host's transcripts, so matching one would
  rest on a guessed shape; launch time plus `timeoutMs` is in the launch
  record itself.
- **Command position is decided by a small lexer, not a shell parser, and
  execution is not decided.** evals has no shell-parsing dependency, and the
  forms SDD's text prescribes (`scripts/sdd-state start PLAN_FILE N`, with an
  optional path or `bash` in front) are covered by the lexer's rules. A
  short-circuited call still counts; the result line remains the evidence of
  execution, and deciding it would need the shell itself.

## Out of scope

- Converting a 6.22.0 ledger to the current layout. The release notes for
  6.23.0 asked for open plans to be finished first; the guard makes a missed
  one visible.
- A test for the `sdd-state todos` run-order fallback, and the other
  BACKLOG entries.
