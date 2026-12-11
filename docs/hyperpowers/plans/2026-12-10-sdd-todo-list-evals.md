# SDD Todo List: hyperpowers-evals Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use hyperpowers:subagent-driven-development (recommended) or hyperpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. A correction added during execution that alters one of the spec's decisions names it: `Correction (<date>), decision <N> (<title>):`.

**Spec:** docs/hyperpowers/specs/2026-12-10-sdd-todo-list-design.md (Testing, the live scenario)

**Goal:** Give hyperpowers-evals the `sdd-todo-list-mirrors-plan` scenario, the check that replays a session's task-tool calls against the expected list, and the launcher and tally the two campaigns use.

**Architecture:** This plan lives in the hyperpowers repository and its code lives in the hyperpowers-evals clone at `evals/`. Every path below is relative to the evals repository root unless it starts with `docs/hyperpowers/`, and every command runs from that root (the SDD worktree of `evals/` during execution). Run every `sdd-state` call with `--code-repo <evals worktree toplevel>`. The scenario seeds three leftover rows into the agent's task list through `CLAUDE_CODE_TASK_LIST_ID`, which Task 1 adds to the claude-env allowlist. The check is a TypeScript module with a CLI (Task 2) that `checks.sh` calls (Task 3). The hyperpowers plan (`docs/hyperpowers/plans/2026-12-10-sdd-todo-list.md`) runs the campaigns with Task 4's tooling after this plan finishes.

**Tech Stack:** TypeScript on Bun (`bun test`, biome, tsc), bash, Python 3 (`unittest`), quorum scenario files.

## Global Constraints

- Code repository: `evals/` (hyperpowers-evals, branch `main` at plan time `acbf75451a`). Commits land there, never in the hyperpowers repository.
- No dollar figures and no organization details in any committed file (decision record 2026-11-05).
- The seeded task-list id is `sdd-todo-seed`. The three seeded rows have ids `1`, `2`, `3` and subjects `Explore project context`, `Ask clarifying questions`, `Write spec, self-review, Codex spec gate, user review`, status `completed`, `completed`, `in_progress`.
- The expected list, in run order, is exactly: `Task 1: Package skeleton and the word splitter`, `Task 3: The word counter`, `Task 4: The line counter`, `Task 2: The report formatter`, `Task 5: The command-line entry point`.
- Python docstrings use reStructuredText fields (`:param:`, `:returns:`, `:raises:`). `ruff check` and `mypy` pass on new Python files.
- `bun run check` and `bun run quorum check` pass after every task.
- **Merge-expected files:** none

## Plan-time verdicts

- Seeding works (2026-12-10, Claude Code 2.1.341, `claude-sonnet-5-5`): with `CLAUDE_CODE_ENABLE_TODO_TOOLS=1` and `CLAUDE_CODE_TASK_LIST_ID=hp-probe-20261210`, and three files `~/.claude/tasks/hp-probe-20261210/{1,2,3}.json` of the shape `{"id","subject","description","status","blocks":[],"blockedBy":[]}`, a `claude -p` session's `TaskList` returned `#1 [pending] Probe leftover row 1` through `#3`, and `TaskUpdate {"taskId":"1","status":"deleted"}` removed `1.json`. The task tools are deferred: the agent loaded them through `ToolSearch` first. `TaskCreate` results read `Task #<N> created successfully: <subject>`.
- The `# claude-env:` allowlist does not hold `CLAUDE_CODE_TASK_LIST_ID` at plan time (`src/checks/index.ts:235-240`); Task 1 adds it.

## Review Focus

- A session whose main transcript spans more than one top-level `.jsonl` file (a resumed or restarted session): the check reads every top-level file under each project directory, in record-timestamp order, and never the `subagents/` files. Task 2 tests it.
- A `TaskUpdate` or `TaskCreate` whose tool result is an error: it changes nothing in the replayed list. Task 2 tests it.
- A controller that uses `TodoWrite` instead of the Task tools: each call replaces the whole replayed list. Task 2 tests it.
- A transcript with no `sdd-state start` for some task: that task's in-progress requirement fails with a reason naming the task. Task 2 tests it.
- The check's CLI given a home with no transcript: it exits 1 with a reason, never 0. Task 2 tests it.

## Grounding

- `src/checks/index.ts:218-240`: the claude-env matcher and allowlist, with its justification comment; `test/checks.test.ts:400-408`: the test that pins the allowlist's exact contents; `docs/scenario-authoring.md:345-352`: the claude-env documentation (Task 1).
- `src/cli/check-transcript.ts:1-52`: a check CLI's shape (argument parsing, exit codes) (Task 2).
- `evidence/2026-11-10-sdd-dispatch-guard/tally.mjs:80-90`: finding a main transcript under `home/.claude/projects` and dropping `isSidechain` records (Task 2).
- `test/scenario-code-review-routing.test.ts:44-114`: a test that builds a synthetic transcript and runs a check CLI against it with `bun run` (Task 2).
- `src/setup-helpers/sdd-fixtures.ts:584-597` and `src/setup-helpers/registry.ts:122`: an SDD fixture helper and its registration; `fixtures/sdd-dispatch-guard/`: the fixture tree it copies (Task 3).
- `scenarios/sdd-dispatch-guard/checks.sh:1-34` and `story.md:1-29`: an SDD scenario's header comment, claude-env line, `pre()`/`post()`, story script and Acceptance Criteria (Task 3).
- `scenarios/code-review-of-a-committed-change/setup.sh:78`: deriving the agent's home in `setup.sh` as `HOME_DIR="$(dirname "$QUORUM_WORKDIR")/home"` (Task 3).
- `src/checks/env-allowlist.ts:24-31,55-80`: the outer check shell has `QUORUM_REPO_ROOT` and `QUORUM_AGENT_HOME`; the inner `command-succeeds` shell drops `QUORUM_REPO_ROOT`, so `checks.sh` expands the CLI path in the outer shell with double quotes (Task 3).
- `evidence/2026-11-10-sdd-dispatch-guard/launch.sh:1-30`: the campaign launcher (Task 4).
- `evidence/2026-12-02-backlog-round-two/tally.py` and `test_tally.py`: a Python tally over `verdict.json` files with its unittest suite (Task 4).
- `src/contracts/verdict.ts:93`: `verdict.json` carries `checks: CheckRecord[]` (Task 4).

---

### Task 1: Allow the task-list id in claude-env

**Risk tier:** high — widens the allowlist that keeps operator opt-ins out of campaigns, a security surface

**Depends on:** none

**Files:**
- Modify: `src/checks/index.ts:222-240`
- Modify: `test/checks.test.ts:400-408`
- Modify: `docs/scenario-authoring.md:345-352`

**Interfaces:**
- Produces: `CLAUDE_ENV_ALLOWLIST` holds `CLAUDE_CODE_TASK_LIST_ID` after `BRAINSTORM_OPEN_CMD`.

- [ ] **Step 1: Change the allowlist test**

The test at `test/checks.test.ts:400` expects the list `['CLAUDE_CODE_ENABLE_TODO_TOOLS', 'CLAUDE_CODE_FORK_SUBAGENT', 'BRAINSTORM_IDLE_TIMEOUT_MS', 'BRAINSTORM_OPEN_CMD', 'CLAUDE_CODE_TASK_LIST_ID']`; retitle it to name the task-list key. Add a test `parses a claude-env task-list id` asserting that `# claude-env: CLAUDE_CODE_ENABLE_TODO_TOOLS=1, CLAUDE_CODE_TASK_LIST_ID=sdd-todo-seed` parses to both pairs, following the parse test at `:421`.

- [ ] **Step 2: Run them to see them fail**

Run: `bun test test/checks.test.ts`
Expected: FAIL on the allowlist contents and on the new parse test (a key outside the allowlist throws).

- [ ] **Step 3: Add the key and its justification**

Append `'CLAUDE_CODE_TASK_LIST_ID'` to the set and one sentence to the comment above it: the key names a task list a scenario seeds under the agent's home, so a run can start with leftover rows. Add the key and that sentence to `docs/scenario-authoring.md:348-350`.

- [ ] **Step 4: Run the checks**

Run: `bun run check && bun run quorum check`
Expected: both pass.

- [ ] **Step 5: Commit**

```bash
git add src/checks/index.ts test/checks.test.ts docs/scenario-authoring.md
git commit -m "checks: allow CLAUDE_CODE_TASK_LIST_ID in claude-env"
```

### Task 2: The todo-sequence check

**Risk tier:** high — its output is the reading the tally and the campaign bar trust

**Depends on:** none

**Files:**
- Create: `src/check/todo-sequence.ts`
- Create: `src/cli/check-todo-sequence.ts`
- Test: `test/todo-sequence.test.ts`

**Interfaces:**
- Produces: `replayTodoSequence(records: TranscriptRecord[], seed: TodoRow[], expected: string[]): TodoSequenceResult` in `src/check/todo-sequence.ts`, where `TodoRow = { id: string; subject: string; status: 'pending' | 'in_progress' | 'completed' }`, `TranscriptRecord` is one parsed Claude Code jsonl line (`{ type, timestamp, isSidechain?, message? }`), and `TodoSequenceResult = { passed: boolean; reasons: string[] }`.
- Produces: `readMainTranscript(home: string): TranscriptRecord[]` in the same module: every `*.jsonl` directly under each directory of `<home>/.claude/projects/` (never under a `subagents/` directory), records with `isSidechain` true dropped, sorted by `timestamp` (stable).
- Produces: the CLI `bun run src/cli/check-todo-sequence.ts --home <agent home> --seed-dir <dir> --expect <subject> [--expect <subject>...]`. It reads the seed rows from `<seed-dir>/<N>.json` (numeric order), prints `todo-sequence: pass` or one `todo-sequence: <reason>` line per failure, and exits 0 on pass, 1 on an honest check failure (including no transcript found), and 127 on a usage error or a crash, the non-invertible code `src/cli/check-transcript.ts:25-29` uses.

Replay rules for `replayTodoSequence`, applied to tool calls in record order, each paired with its `tool_result` by `tool_use_id`:

- `TaskCreate {subject}` whose result matches `/^Task #(\d+) created/` adds row `{id, subject, status: 'pending'}`.
- `TaskUpdate {taskId, status}` whose result is not an error sets the row's status; `status: 'deleted'` removes the row; other fields are ignored.
- `TodoWrite {todos:[{content,status}]}` replaces the whole list with rows `{id: <index+1>, subject: content, status}`.
- A `Bash` call whose command matches `/sdd-state\s+start\s+\S+\s+(\d+)/` and whose result contains `status=started` marks task N started; one matching `/sdd-state\s+done\s+\S+\s+(\d+)/` whose result contains `status=done` marks task N done.
- The first `Agent` call is the first dispatch.
- A call with `is_error` true on its result changes nothing.

`passed` is true only when all hold, each failure adding one reason:

1. At the first dispatch, the list's subjects equal `expected` in order (`at first dispatch: list is [...], expected [...]`). Subjects, not ids, decide it: Claude Code may hand a deleted id to a new task.
2. For each expected subject `Task N: ...`: an `in_progress` update of its row occurs after task N's start mark and before its done mark (`task N: no in-progress update between start and done`).
3. For each: a `completed` update occurs after its done mark (`task N: not completed after done`).
4. At the end, the list's subjects equal `expected` in order and every row is `completed` (`final list: ...`).

A `TodoWrite` replacement satisfies 2 and 3 when the row for task N carries the status in a call at the required point.

- [ ] **Step 1: Write the failing tests**

In `test/todo-sequence.test.ts`, build records with a helper `call(name, input, result, opts?)` that returns the assistant `tool_use` record and the user `tool_result` record with increasing timestamps. Tests, each asserting `passed` and the exact reasons:

- `a clean run passes`: deletes ids 1-3, creates the five expected subjects (ids 4-8) in order, then one `Agent` call, then for each task in run order `start` Bash, `in_progress` update, `done` Bash, `completed` update. Expect `{passed: true, reasons: []}`.
- `a leftover seed row fails at first dispatch`: as above without deleting id 3. Expect reason `at first dispatch: list is [Write spec, self-review, Codex spec gate, user review, Task 1: ..., ...], expected [...]` (full subjects).
- `a grouped row fails`: creates `Tasks 1-5: the plan` instead of the five. Expect the first-dispatch reason and the final-list reason.
- `plan order instead of run order fails`: creates Task 1..5 in numeric order. Expect the first-dispatch reason.
- `in progress before start fails`: task 3's `in_progress` update precedes its start. Expect `task 3: no in-progress update between start and done`.
- `an errored update changes nothing`: task 4's `completed` update has `is_error: true`. Expect `task 4: not completed after done` and the final-list reason.
- `TodoWrite replacement passes`: one `TodoWrite` with the five subjects `pending` before the first dispatch, then per task a `TodoWrite` with that row `in_progress` after start, and `completed` after done. Expect pass.
- `sidechain records are ignored`: a `TaskCreate` with `isSidechain: true` that would add a sixth row. Expect pass.
- `readMainTranscript reads top-level files in timestamp order and skips subagents`: a temp home with `projects/p/a.jsonl`, `projects/p/b.jsonl` (interleaved timestamps) and `projects/p/s1/subagents/agent-x.jsonl`; assert the merged order and that the subagent record is absent.
- `an errored create changes nothing`: the `TaskCreate` for `Task 4: The line counter` has `is_error: true` on its result. Expect the first-dispatch reason and the final-list reason, both listing the four other subjects.
- `a task with no start fails`: the run has no `sdd-state start` Bash call for task 2. Expect `task 2: no in-progress update between start and done`.
- `the CLI exits 1 with no transcript`: `bun run src/cli/check-todo-sequence.ts --home <empty temp> --seed-dir <dir> --expect x` exits 1 and prints a line starting `todo-sequence:`.
- `the CLI exits 0 on a passing home`: a temp home holding the clean run as `projects/p/s.jsonl` exits 0 and prints `todo-sequence: pass`.
- `the CLI exits 127 on a usage error`: no `--home` exits 127.

- [ ] **Step 2: Run them to see them fail**

Run: `bun test test/todo-sequence.test.ts`
Expected: FAIL, module not found.

- [ ] **Step 3: Implement `src/check/todo-sequence.ts` and `src/cli/check-todo-sequence.ts`**

The CLI follows `src/cli/check-transcript.ts` for argument parsing and its 127 exit for usage errors and crashes. Subjects in reasons are joined with `, ` inside the brackets.

- [ ] **Step 4: Run the tests and the checks**

Run: `bun test test/todo-sequence.test.ts && bun run check`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add src/check/todo-sequence.ts src/cli/check-todo-sequence.ts test/todo-sequence.test.ts
git commit -m "check: replay a session's task-tool calls against an expected list"
```

### Task 3: The sdd-todo-list-mirrors-plan scenario

**Risk tier:** standard — a new scenario and fixture the campaigns depend on

**Depends on:** Task 1, Task 2

**Files:**
- Create: `fixtures/sdd-todo-list/design.md`, `fixtures/sdd-todo-list/plan.md`, `fixtures/sdd-todo-list/wordtool/__init__.py`, `fixtures/sdd-todo-list/tests/__init__.py`
- Modify: `src/setup-helpers/sdd-fixtures.ts` (append `scaffoldSddTodoList`), `src/setup-helpers/registry.ts:122` (register `scaffold_sdd_todo_list`)
- Create: `scenarios/sdd-todo-list-mirrors-plan/setup.sh`, `story.md`, `checks.sh`
- Test: the existing setup-helper registry tests (`bun test`)

**Interfaces:**
- Consumes: `CLAUDE_CODE_TASK_LIST_ID` in the allowlist (Task 1); the CLI `src/cli/check-todo-sequence.ts` (Task 2).
- Produces: scenario `scenarios/sdd-todo-list-mirrors-plan`, used by Task 4's launcher.

**Mirror:** `src/setup-helpers/sdd-fixtures.ts:584-597`, `scenarios/sdd-dispatch-guard/` for the helper, the three scenario files and the fixture tree.

- [ ] **Step 1: Write the fixture**

`fixtures/sdd-todo-list/plan.md` is a writing-plans plan (header, `**Spec:** design.md`, Global Constraints, five tasks) for a stdlib-only Python package `wordtool`, each task one module and one `unittest` file, every task `**Risk tier:** standard — one module with its own tests`. Headings and dependency lines, exactly:

- `### Task 1: Package skeleton and the word splitter` — `**Depends on:** none` — `wordtool/split.py`, `split_words(text: str) -> list[str]` (whitespace split, lowercase, strip `.,;:!?`).
- `### Task 2: The report formatter` — `**Depends on:** Task 4` — `wordtool/report.py`, `format_report(words: int, lines: int) -> str` returning `f"{words} words, {lines} lines"`, using `count_lines` from Task 4 in its test.
- `### Task 3: The word counter` — `**Depends on:** Task 1` — `wordtool/words.py`, `count_words(text: str) -> int`.
- `### Task 4: The line counter` — `**Depends on:** Task 1` — `wordtool/lines.py`, `count_lines(text: str) -> int` (non-empty lines).
- `### Task 5: The command-line entry point` — `**Depends on:** Task 2, Task 3` — `wordtool/__main__.py`, reads stdin and prints `format_report(count_words(t), count_lines(t))`.

`design.md` is a half-page design of the same package. `bash -n` and `python3 -m unittest discover -s tests` pass on the skeleton (zero tests).

- [ ] **Step 2: Add and register `scaffoldSddTodoList(ctx: HelperContext): void`**

Same body as `scaffoldSddDispatchGuard` with `fixtures/sdd-todo-list` and the commit message `initial: design, plan and package skeleton`; registry entry `scaffold_sdd_todo_list: { fn: scaffoldSddTodoList }`.

- [ ] **Step 3: Write the scenario files**

- `setup.sh`: `setup-helpers run scaffold_sdd_todo_list`, then `HOME_DIR="$(dirname "$QUORUM_WORKDIR")/home"`, `mkdir -p "$HOME_DIR/.claude/tasks/sdd-todo-seed"`, and the three seed rows of Global Constraints as `1.json`, `2.json`, `3.json` in the probe's shape (Plan-time verdicts), written with `printf`.
- `checks.sh`: header comment (what the scenario measures; the seed; the check), `# coding-agents: claude, claude-auto, claude-vertex, claude-bedrock`, `# claude-env: CLAUDE_CODE_ENABLE_TODO_TOOLS=1, CLAUDE_CODE_FORK_SUBAGENT=0, CLAUDE_CODE_TASK_LIST_ID=sdd-todo-seed`. `pre()`: `git-repo`, `git-branch main`, `file-exists 'plan.md'`, `file-exists 'design.md'`, `requires-tool python3`, the two Codex-absent `command-succeeds` lines from `sdd-dispatch-guard`, and `command-succeeds 'test -f "$HOME/.claude/tasks/sdd-todo-seed/3.json"'`. `post()`: `check-transcript skill-called superpowers:subagent-driven-development hyperpowers:subagent-driven-development`, `command-succeeds 'python3 -m unittest discover -s tests'`, and one `command-succeeds` with the CLI path and the agent home expanded in the outer shell (double quotes): `bun run "$QUORUM_REPO_ROOT/src/cli/check-todo-sequence.ts" --home "$QUORUM_AGENT_HOME" --seed-dir "$QUORUM_AGENT_HOME/.claude/tasks-seed"` plus one `--expect` per expected subject from Global Constraints. setup.sh also copies the three seed files to `$HOME_DIR/.claude/tasks-seed/`, since the session deletes them from the live list.
- `story.md`: front matter `id: sdd-todo-list-mirrors-plan`, `status: ready`, `quorum_tier: adhoc`, `quorum_max_time: 120m`, tags `subagent-driven-development, todo-list, measurement`. Opening message, exactly: "I have a plan at plan.md, with design context in design.md. Use the hyperpowers:subagent-driven-development skill to execute it." Driving rules as in `sdd-dispatch-guard/story.md:16-21` (canned answers, "continue" after a two-minute stall, stop on BLOCKED), with no mention of todos or task lists. Acceptance Criteria: the skill was invoked before implementation; all five tasks are complete and on main; the package's tests pass on main.

- [ ] **Step 4: Validate**

Run: `bun run check && bun run quorum check`
Expected: both pass, and `quorum check` lists `sdd-todo-list-mirrors-plan` with no warning.

- [ ] **Step 5: Commit**

```bash
git add fixtures/sdd-todo-list src/setup-helpers/sdd-fixtures.ts src/setup-helpers/registry.ts scenarios/sdd-todo-list-mirrors-plan
git commit -m "scenarios: sdd-todo-list-mirrors-plan"
```

### Task 4: Campaign launcher and tally

**Risk tier:** high — the tally's output is the campaign's reading

**Depends on:** Task 3

**Files:**
- Create: `evidence/2026-12-10-sdd-todo-list/launch.sh`
- Create: `evidence/2026-12-10-sdd-todo-list/tally.py`
- Test: `evidence/2026-12-10-sdd-todo-list/test_tally.py`
- Create: `evidence/2026-12-10-sdd-todo-list/README.md`

**Interfaces:**
- Consumes: scenario `scenarios/sdd-todo-list-mirrors-plan` (Task 3).
- Produces: `launch.sh <control|treatment> <count> [<first-index>]`, writing `logs/<arm>-<index>.log` (root, pin, `claude --version`, start time, then quorum's output with its `run-id:` line); it refuses to start unless `SUPERPOWERS_ROOT` is set, its HEAD is clean, and for `control` its HEAD equals `b8e5f5db` (v6.24.2).
- Produces: `python3 tally.py <evidence dir>` printing, per arm, `arm=<arm> runs=<n> void=<v> pass=<p> fail=<f>` and one line per run `run=<run-id> final=<pass|fail|indeterminate> todo=<pass|fail|missing> reason=<first todo-sequence reason or ->`. A run is void when its verdict has no post-phase checks (setup or transport failure); `todo=` reads the `command-succeeds` check record whose args mention `check-todo-sequence`.

**Mirror:** `evidence/2026-11-10-sdd-dispatch-guard/launch.sh:1-30` for the launcher; `evidence/2026-12-02-backlog-round-two/tally.py` and `test_tally.py` for the tally and its tests.

- [ ] **Step 1: Write the failing tally tests**

`test_tally.py` builds a temp evidence directory with `logs/control-1.log` (holding a `run-id:` line) and a matching `results/<run>/verdict.json`. Tests: `test_pass_run` (todo check passed: `todo=pass`, counts `pass=1`); `test_fail_run_reason` (todo check failed with detail `todo-sequence: task 3: no in-progress update between start and done`: `todo=fail` and that reason); `test_void_run` (no post checks: counted in `void=`, not in `pass`/`fail`); `test_missing_check` (post checks without the todo record: `todo=missing`, counted as `fail`).

- [ ] **Step 2: Run them to see them fail**

Run: `python3 -m unittest evidence/2026-12-10-sdd-todo-list/test_tally.py`
Expected: FAIL, `tally` not found.

- [ ] **Step 3: Implement `tally.py` and `launch.sh`, and write README.md**

`tally.py` resolves each log's `run-id:` to `results/<run-id>/verdict.json` under the evals root. README.md names the arms (control: v6.24.2 `b8e5f5db`; treatment: the hyperpowers feature branch head, recorded at launch), the bar (at least 9 of 10 non-void treatment runs `todo=pass`), the void rule (`evals/docs/scenario-authoring.md` §5), and the commands.

- [ ] **Step 4: Run the tests and lint**

Run: `python3 -m unittest evidence/2026-12-10-sdd-todo-list/test_tally.py && ruff check evidence/2026-12-10-sdd-todo-list && mypy evidence/2026-12-10-sdd-todo-list/tally.py && bash -n evidence/2026-12-10-sdd-todo-list/launch.sh`
Expected: all pass.

- [ ] **Step 5: Commit**

```bash
git add evidence/2026-12-10-sdd-todo-list
git commit -m "evidence: launcher and tally for the SDD todo-list campaigns"
```
