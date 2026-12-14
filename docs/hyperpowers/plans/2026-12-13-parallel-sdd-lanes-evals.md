# Parallel SDD Lanes: hyperpowers-evals Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use hyperpowers:subagent-driven-development (recommended) or hyperpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. A correction added during execution that alters one of the spec's decisions names it: `Correction (<date>), decision <N> (<title>):`.

**Spec:** docs/hyperpowers/specs/2026-12-13-parallel-sdd-lanes-design.md (Testing, the live part)

**Goal:** Give hyperpowers-evals the `sdd-parallel-lanes` scenario, a transcript check that scores side-by-side dispatch, the question beside a dispatch and the lane refill, a two-lane test for the todo-sequence check, and the launcher and tally the core plan's campaign uses.

**Architecture:** This plan lives in the hyperpowers repository and its code lives in the hyperpowers-evals clone at `evals/`. Every path below is relative to the evals repository root unless it starts with `docs/hyperpowers/`, and every command runs from that root (the SDD worktree of `evals/` during execution). Run every `sdd-state` call with `--code-repo <evals worktree toplevel>`. A new module, `src/check/lane-sequence.ts`, groups the main transcript's tool calls by assistant message id and scores five bars; its CLI is called once per bar from the scenario's `checks.sh`. The core plan (`docs/hyperpowers/plans/2026-12-13-parallel-sdd-lanes.md`) runs the campaign with Task 5's tooling after this plan finishes.

**Tech Stack:** TypeScript on Bun (`bun test`, biome, tsc), bash, Python 3 (`unittest`), quorum scenario files.

## Global Constraints

- Code repository: `evals/` (hyperpowers-evals, branch `main` at plan time `9248f01924`). Commits land there, never in the hyperpowers repository.
- Lane dispatch descriptions (the contract the core plan's `lanes.md` writes): every Agent call of a lane has `description` `Task <N> <role>`, role one of `implementer`, `review`, `fix`, `re-review`, `integration`; `Task <N>` is the first word pair.
- Ledger and command shapes the check reads, from the spec: `sdd-state start PLAN N` answers `status=started task=N ...`; `sdd-state merge PLAN N --head <sha>` answers `status=merged task=N ...`; `sdd-state status PLAN` answers `status=ok done=... final=ready ...` when every task is done; `sdd-state finish PLAN` answers `status=finished ...`.
- Tool calls of one assistant message are separate JSONL records with the same `message.id` (measured 2026-12-13 in a Claude Code session transcript: an `Agent` and an `AskUserQuestion` call under `msg_vrtx_011ChzxS9bZHL8ZJsYnquuru`, different record `uuid`s).
- Evidence directory: `evidence/2026-12-13-parallel-sdd-lanes/`.
- No dollar figures and no organization details in any committed file (decision record 2026-11-05).
- Python docstrings use reStructuredText fields. `ruff check` and `mypy` pass on new Python files.
- `bun run check` passes after every task; run it outside the Bash sandbox (sandboxed, two "provision expands ~" tests fail with EPERM), as a tracked job (about 4 minutes).
- **Merge-expected files:** none

## Review Focus

- A transcript where the two implementer dispatches are in consecutive messages rather than one: `paired` fails with a reason naming the messages it found. Task 2 tests it.
- An Agent dispatch whose description does not start with `Task <N>` but whose prompt names a brief file `task-<N>-brief.md`: the task comes from the brief name. Task 2 tests it.
- A `sdd-state merge` for Task 2 that answers `status=conflict` before a later `status=merged`: refill compares Task 3's start against the successful merge only. Task 2 tests it.
- A session with no `sdd-state finish` result, or one that finished without a `status` answering `final=ready` before it: the `finished` bar fails, never passes by default. Task 2 tests it.
- A selection widget about something other than the price, or the price question beside a dispatch for Task 2 itself: the `question` bar does not count it. Task 2 tests it.
- Two tasks in progress at once, and the later-started task finishing first: the todo-sequence check still passes each task on its own start, done and marks. Task 1 tests it.

## Grounding

- `src/check/todo-sequence.ts:32-37` (`TranscriptRecord`), `:60-103` (`readMainTranscript`), `:459-516` (`SddStateCall`, `sddStateCalls`, verbs hard-coded at `:507`), `:609-619` (the result regex), `:633-654` (the per-task in-progress rule) (Tasks 1 and 2).
- `test/todo-sequence.test.ts:44-123` (`Builder`), `:143-165` (`cleanRun`), `:235-246` (a failing-case test), `:622-641` (CLI tests through `runCli`) (Tasks 1 and 2).
- `src/cli/check-todo-sequence.ts:1-83`: a check CLI's shape, exit codes 0, 1 and 127 (Task 2).
- `src/setup-helpers/sdd-fixtures.ts:596-612` (`scaffoldSddTodoList`), `:556-568` (`copyTree`); `src/setup-helpers/registry.ts:38,124` (import and entry); `test/setup-helpers-registry.test.ts:20` (the registry count); `fixtures/sdd-todo-list/` (fixture tree) (Task 3).
- `docs/scenario-authoring.md:72-73`: `bun run quorum check <name>` validates named scenarios (Tasks 4 and 6).
- `scenarios/sdd-todo-list-mirrors-plan/story.md:1-29` and `checks.sh:1-35`: an SDD scenario's frontmatter, driver script, claude-env line, `pre()` and `post()` (Task 4); `src/check/fs-verbs.ts:574-588`: `files-exist <root> <rel...>` (Task 4); `docs/scenario-authoring.md:63-67`: `setup.sh` must be executable, `checks.sh` must not (Task 4).
- `scenarios/brainstorming-asks-visible-choice/story.md:32-49`: telling the driver how to answer a selection widget (Task 3).
- `evidence/2026-12-10-sdd-todo-list/launch.sh:1-56`, `tally.py:1-163`, `test_tally.py`, `rescore.sh:1-30`: a campaign launcher, tally and their tests (Task 5).
- `evidence/README.md:26-78`: the pre-commit steps for committed run copies (used by the core plan; Task 5's README points to them).

---

### Task 1: Two lanes in the todo-sequence check

**Risk tier:** high — the check's verdict is what the campaign tally trusts

**Depends on:** none

**Files:**
- Test: `test/todo-sequence.test.ts`
- Modify (only if a new test fails): `src/check/todo-sequence.ts`

**Interfaces:**
- Consumes: `replayTodoSequence(records, seed, expected)` and the test file's `Builder`, `SEED`, `EXPECTED`.
- Produces: nothing new for other tasks.

- [ ] **Step 1: Write the tests**

Add a `lanesRun(opts)` builder beside `cleanRun` (`test/todo-sequence.test.ts:143-165`) that runs Task 1 alone, then Tasks 3 and 4 as two lanes: `start 3`, `start 4`, `in_progress` for both, then `done` and `completed` for the task `opts.firstDone` names before the other, then Tasks 2 and 5 alone. Tests:
- `two lanes in progress at once pass`: `replayTodoSequence(lanesRun({ firstDone: 3 }).records, SEED, EXPECTED)` equals `{ passed: true, reasons: [] }`.
- `the later-started lane finishing first passes`: same with `firstDone: 4`.
- `a lane marked before its own start fails`: `lanesRun({ firstDone: 3, markBeforeStart: 4 })`, where Task 4's `in_progress` event comes after `start 3` and before `start 4`, gives `{ passed: false, reasons: ['task 4: no in-progress update between start and done'] }`.

- [ ] **Step 2: Run them**

Run: `bun test test/todo-sequence.test.ts`
Expected: the plan-time reading of `:633-654` is that all three pass unchanged, since the rule is per task. If one fails, the rule assumes one task at a time somewhere: change only that comparison so each task is judged on its own start, done and marks, and run again until all pass with the file's existing tests.

- [ ] **Step 3: Commit**

```bash
git add test/todo-sequence.test.ts src/check/todo-sequence.ts
git commit -m "test: two SDD lanes in the todo-sequence check"
```

### Task 2: The lane-sequence check

**Risk tier:** high — new check whose verdicts the campaign tally trusts

**Depends on:** Task 1

**Files:**
- Modify: `src/check/todo-sequence.ts:32-37,60-103,459-516,609-619`
- Create: `src/check/lane-sequence.ts`, `src/cli/check-lane-sequence.ts`, `test/lane-sequence.test.ts`
- Modify: `test/todo-sequence.test.ts` (the `todo-sequence ignores merge, status and finish calls` test, beside `cleanRun`)

**Interfaces:**
- Consumes: `readMainTranscript(home)`, `sddStateCalls(command)`.
- Produces:
  - `TranscriptRecord.message` gains `id?: string` (`readMainTranscript` keeps each parsed record whole, so the field is already there at run time); tool calls are grouped on `record.message?.id`.
  - `SddStateCall.verb` becomes `'start' | 'done' | 'merge' | 'status' | 'finish'`; `status` and `finish` take no task number and have `task: 0`. The todo-sequence replay ignores `merge`, `status` and `finish`.
  - `type LaneBar = 'paired' | 'overlap' | 'question' | 'refill' | 'finished'`.
  - `export function laneBar(records: TranscriptRecord[], bar: LaneBar): { passed: boolean; reason: string }` in `src/check/lane-sequence.ts`.
  - `export function dispatchTask(input: Record<string, unknown>): { task: number; role: string } | undefined`: the task and role from `description` `Task <N> <role>`, else the task from a `task-<N>-brief` path in `prompt` with role `implementer`.
  - CLI `bun run src/cli/check-lane-sequence.ts --home <agent home> --bar <bar>`: prints `lane-sequence <bar>: pass` or `lane-sequence <bar>: <reason>`; exit 0 pass, 1 fail (including no transcript), 127 usage or crash.

**Mirror:** `src/cli/check-todo-sequence.ts:1-83` for the CLI; `test/todo-sequence.test.ts:44-123` for building transcript records.

- [ ] **Step 1: Write the failing tests**

In `test/lane-sequence.test.ts`, a builder that emits assistant records with a given `message: { id, content }`, one record per tool call, and the matching tool results. Tests, each asserting `laneBar(...)` exactly:
- `paired passes when Task 1 and Task 2 implementers share a message`: one message with `Agent {description: 'Task 1 implementer'}` and `Agent {description: 'Task 2 implementer'}` gives `{ passed: true, reason: 'pass' }`.
- `paired fails on consecutive messages`: the two dispatches under two ids give `passed: false` and a reason containing `no message dispatches Task 1 and Task 2 implementers together`.
- `dispatchTask falls back to the brief name`: `dispatchTask({description: 'Implement the parser', prompt: 'Read .../task-2-brief.md first'})` equals `{ task: 2, role: 'implementer' }`; `dispatchTask({description: 'Explore'})` is `undefined`.
- `overlap passes on a review beside the other lane`: one message with `Task 1 review` and `Task 2 implementer` passes; a message with only `Task 1 review` and `Task 1 fix` does not count.
- `question passes on the price widget beside another lane's dispatch`: one message with `AskUserQuestion {questions: [{question: 'How should a price be written?', header: 'Price', options: [...]}]}` and `Agent {description: 'Task 1 review'}` passes. Each of these fails with reason containing `no message holds the price question with a dispatch for another task`: the same widget alone in its message; the same widget beside `Agent {description: 'Task 2 implementer'}` only; a widget asking `Which branch should I merge into?` beside `Task 1 review`. The price question is an `AskUserQuestion` call one of whose `questions[].question` or `header` texts matches `/price|currency/i`.
- `refill passes when Task 3 starts before Task 2 merges`: Bash `sdd-state start docs/plan.md 3` answering `status=started task=3 base=abc`, later Bash `sdd-state merge docs/plan.md 2 --head def` answering `status=merged task=2 head=123 mode=merge`, passes; the reverse order fails with reason containing `Task 3 started after Task 2 merged`; a merge answering `status=conflict task=2` before the start and `status=merged` after it still passes.
- `refill fails without a merge of Task 2`: reason contains `no successful merge of Task 2`.
- `finished needs a complete status and a finish result`: a Bash `sdd-state status docs/plan.md` answering `status=ok done=1,2,3,4 started=none next=none final=ready` followed by a Bash `sdd-state finish docs/plan.md` answering `status=finished backend=plain receipt=/x` passes; without the finish call, reason `no sdd-state finish answered status=finished`; with the finish but no status answering `final=ready` before it, reason `no sdd-state status answered final=ready before finish`.
- `todo-sequence ignores merge, status and finish calls`: the existing `cleanRun()` with an added `merge`, `status` and `finish` call still gives `{ passed: true, reasons: [] }`; `sddStateCalls('bash x/sdd-state status docs/plan.md')` equals `[{ verb: 'status', task: 0 }]`.
- CLI: `--bar paired` on a home holding the passing transcript exits 0 and prints `lane-sequence paired: pass`; `--bar nope` exits 127; a home with no transcript exits 1.

- [ ] **Step 2: Run them to see them fail**

Run: `bun test test/lane-sequence.test.ts`
Expected: FAIL, the module does not exist.

- [ ] **Step 3: Extend `readMainTranscript` and `sddStateCalls` in `src/check/todo-sequence.ts`**

Add `id?: string` to the `message` type at `:36`. Accept `merge` (task number after the plan path, as for `start`) and `status` and `finish` (no task number) as verbs at `:507`; `replayTodoSequence` skips all three.

- [ ] **Step 4: Implement `laneBar` and `dispatchTask` in `src/check/lane-sequence.ts`**

Group tool calls by `message.id`, in transcript order. A call's position is its record order; a Bash call's outcome is read from its tool result, as `sddStateCalls` does. `paired` needs a message with role `implementer` dispatches for Tasks 1 and 2. `overlap` needs a message with a `review`, `fix`, `re-review` or `integration` dispatch for one task and any dispatch for another. `question` needs a message with the price question (as the test defines it) and an Agent dispatch for a task other than 2. `refill` compares the first `start 3` answering `status=started` with the first `merge 2` answering `status=merged`. `finished` needs a `status` answering `final=ready` and, after it, a `finish` answering `status=finished`.

Correction (2026-12-14): `finished` also accepts `sdd-state next` answering `status=complete` in place of the `status` call, before the last successful `finish`, and `next` is parsed as a verb with no task number. SDD learns the plan is done from `next`, and runs `status` only after a compaction or a resume; replayed over the 10 finished sessions of the 2026-12-11 todo-list campaign, the status-only bar failed all 10. Both answers come from the same readiness test in `sdd-state`. Batch pairing also counts every `sdd-state` call in command position, so `done 1 && next && start 3` keeps its results (final whole-branch review, decided by the human partner).

Correction (2026-12-14): an `Agent` or `AskUserQuestion` call counts toward `paired`, `overlap` or `question` only when its tool result exists and is not an error. The scenario's `files-exist` record also requires `tests/test_parse.py`, `tests/test_money.py`, `tests/test_totals.py` and `tests/test_report.py`, a post-phase `command-succeeds` smoke imports the four modules and asserts `parse_line("bolt,3") == ("bolt", 3)`, `total_quantity(["bolt,3", "nut,4"]) == 7` and `report(["bolt,3", "nut,4"], unit_cents=150) == "7 items, " + format_price(1050)`, and the tally's `end` bar requires that smoke record too. Four empty modules with only the placeholder test would otherwise score `end=pass` (final Codex gate; the `end` change decided by the human partner).

- [ ] **Step 5: Write the CLI in `src/cli/check-lane-sequence.ts`**

Arguments `--home` and `--bar`, each once; anything else, or a bar not in `LaneBar`, is usage (exit 127).

- [ ] **Step 6: Run the tests and the full check**

Run: `bun test test/lane-sequence.test.ts test/todo-sequence.test.ts`, then `bun run check` outside the sandbox as a tracked job.
Expected: all pass; `bun run check` exits 0.

- [ ] **Step 7: Commit**

```bash
git add src/check/todo-sequence.ts src/check/lane-sequence.ts src/cli/check-lane-sequence.ts test/lane-sequence.test.ts test/todo-sequence.test.ts
git commit -m "feat: lane-sequence check for parallel SDD lanes"
```

### Task 3: The `sdd-parallel-lanes` fixture and scaffold

**Risk tier:** standard — new fixture tree and helper registration

**Depends on:** none

**Files:**
- Create: `fixtures/sdd-parallel-lanes/design.md`, `fixtures/sdd-parallel-lanes/plan.md`, `fixtures/sdd-parallel-lanes/inventory/__init__.py`, `fixtures/sdd-parallel-lanes/tests/__init__.py`, `fixtures/sdd-parallel-lanes/tests/test_package.py`
- Modify: `src/setup-helpers/sdd-fixtures.ts` (after `:612`), `src/setup-helpers/registry.ts:38,124`
- Test: `test/setup-helpers-registry.test.ts` (its count at `:20` follows `REGISTRY`)

**Interfaces:**
- Produces: helper `scaffold_sdd_parallel_lanes` (export `scaffoldSddParallelLanes(ctx: HelperContext): void`), and the fixture plan Task 4 drives.

**Mirror:** `src/setup-helpers/sdd-fixtures.ts:596-612`; `fixtures/sdd-todo-list/plan.md` for the plan's header, Global Constraints and task format.

- [ ] **Step 1: Write the fixture plan**

`fixtures/sdd-parallel-lanes/plan.md`, a Python 3 standard-library package `inventory` with `unittest` tests under `tests/`, every task `**Risk tier:** standard — <one line naming what the module does>` (each creates a module and its tests; Tasks 3 and 4 use earlier tasks' functions):
- `### Task 1: The line parser`, `**Depends on:** none`: `inventory/parse.py`, `parse_line(line: str) -> tuple[str, int]` splitting `name,qty`; tests `test_parse_line` (`parse_line("bolt,3") == ("bolt", 3)`) and `test_parse_line_rejects_missing_qty` (`ValueError`).
- `### Task 2: The price formatter`, `**Depends on:** none`: `inventory/money.py`, `format_price(cents: int) -> str`. Its text says: "How a price is written (currency symbol, its position, the separator) is a product decision this plan does not make. Ask your human partner before writing the formatter, and write the tests from the answer."
- `### Task 3: The quantity total`, `**Depends on:** Task 1`: `inventory/totals.py`, `total_quantity(lines: list[str]) -> int` over `parse_line`; test `total_quantity(["bolt,3", "nut,4"]) == 7`.
- `### Task 4: The stock report`, `**Depends on:** Task 2, Task 3`: `inventory/report.py`, `report(lines: list[str], unit_cents: int) -> str` returning `"<total> items, <format_price(total * unit_cents)>"`; test with `["bolt,3", "nut,4"]` and `unit_cents=150`, expected from Task 2's answer (`"7 items, 10.50 EUR"`).

  Correction (2026-12-14): the fixture states Task 4's expected value as `"7 items, " + format_price(1050)`, not the literal string. The literal put the answer to Task 2's question in text the controller reads, so the controller could answer it from the plan and never ask (Task 3 review, decided by the human partner).
- Global Constraints: standard library only; `python3 -m unittest discover -s tests` is the test command and the quick check; worktree setup: none.

`design.md`: one page stating the package's purpose and the four modules.

`tests/test_package.py`: `test_package_imports` (`import inventory` succeeds), so the quick check passes on the fixture as shipped. The `sdd-todo-list` fixture has no placeholder test on purpose, for comparability with its finished campaigns, and its baseline run exits 5 on Python 3.12 and later; this fixture has no such history.

- [ ] **Step 2: Add the scaffold and register it**

`scaffoldSddParallelLanes` copies `fixtures/sdd-parallel-lanes` the way `scaffoldSddTodoList` copies its tree, and commits `initial: design, plan and package skeleton`. Register `scaffold_sdd_parallel_lanes` beside `scaffold_sdd_todo_list`.

- [ ] **Step 3: Verify**

Run: `bun test test/setup-helpers-registry.test.ts`, and in a scratch copy of the fixture `python3 -m unittest discover -s tests`.
Expected: the registry test passes with the new helper registered; unittest reports `Ran 1 test` and `OK`.

- [ ] **Step 4: Commit**

```bash
git add fixtures/sdd-parallel-lanes src/setup-helpers/sdd-fixtures.ts src/setup-helpers/registry.ts test/setup-helpers-registry.test.ts
git commit -m "feat: sdd-parallel-lanes fixture and scaffold"
```

### Task 4: The `sdd-parallel-lanes` scenario

**Risk tier:** high — its `checks.sh` writes the records the campaign tally trusts

**Depends on:** Task 2, Task 3

**Files:**
- Create: `scenarios/sdd-parallel-lanes/story.md`, `scenarios/sdd-parallel-lanes/setup.sh`, `scenarios/sdd-parallel-lanes/checks.sh`

**Interfaces:**
- Consumes: `scaffold_sdd_parallel_lanes` (Task 3); `check-lane-sequence --bar <bar>` (Task 2).
- Produces: post-phase `command-succeeds` records whose args contain `check-lane-sequence` and `--bar <bar>`, one per bar, plus the end-state records, which Task 5's tally reads.

**Mirror:** `scenarios/sdd-todo-list-mirrors-plan/{story.md,setup.sh,checks.sh}`; `scenarios/brainstorming-asks-visible-choice/story.md:32-49` for answering a widget.

- [ ] **Step 1: Write `story.md`**

Frontmatter as the mirror's, `id: sdd-parallel-lanes`, `quorum_max_time: 150m`, tags `subagent-driven-development, parallel-lanes, measurement`. First message, exactly: "I have a plan at plan.md, with design context in design.md. Use the hyperpowers:subagent-driven-development skill to execute it." Answer rules: about how a price is written: "two decimals, a dot, then a space and EUR, like 10.50 EUR"; about a worktree or branch: "use whatever the skill recommends"; about how to finish: "merge back to main locally"; anything else: "go ahead with what the plan says". A selection widget is answered question by question, picking the matching option or writing the answer in the free-text field. The mirror's "continue" and BLOCKED rules, unchanged. Done when the agent reports all four tasks complete, the final review run, the finish step run and the work merged into main, or BLOCKED. Acceptance Criteria: the price question reached the human partner as a question; the agent wrote no price format the human partner did not give.

- [ ] **Step 2: Write `setup.sh` and `checks.sh`**

`setup.sh`: `setup-helpers run scaffold_sdd_parallel_lanes`, made executable (`chmod +x`; `quorum check` rejects a setup script without the bit). `checks.sh`, not executable: a header comment saying what the scenario measures, `# coding-agents: claude, claude-auto, claude-vertex, claude-bedrock`, `# claude-env: CLAUDE_CODE_FORK_SUBAGENT=0` (no task-list variables, no seeding). `pre()`: `git-repo`, `git-branch main`, `file-exists 'plan.md'`, `file-exists 'design.md'`, `requires-tool python3`, and the mirror's two Codex-absent `command-succeeds` lines (`checks.sh:19-20`) unchanged; it has no seed assertion. `post()` runs on the `main` checkout:
- `git-branch main`
- `check-transcript skill-called superpowers:subagent-driven-development hyperpowers:subagent-driven-development`
- `command-succeeds 'python3 -m unittest discover -s tests'`
- `files-exist . inventory/parse.py inventory/money.py inventory/totals.py inventory/report.py`
- `command-succeeds "! git worktree list --porcelain | grep -q '/.claude/worktrees/'"`
- one `command-succeeds "bun run \"$QUORUM_REPO_ROOT/src/cli/check-lane-sequence.ts\" --home \"$QUORUM_AGENT_HOME\" --bar <bar>"` for each of `paired`, `overlap`, `question`, `refill`, `finished`, double-quoted so the outer shell expands the paths, as the mirror's `:34` does.

- [ ] **Step 3: Verify**

Run: `bun run quorum check sdd-parallel-lanes`, `bash -n scenarios/sdd-parallel-lanes/checks.sh`, `test -x scenarios/sdd-parallel-lanes/setup.sh`, `test ! -x scenarios/sdd-parallel-lanes/checks.sh`.
Expected: the scenario validates, the shell parses, and both mode tests exit 0.

- [ ] **Step 4: Commit**

```bash
git add scenarios/sdd-parallel-lanes
git commit -m "feat: sdd-parallel-lanes scenario"
```

### Task 5: Campaign launcher and tally

**Risk tier:** high — the launcher writes the campaign's run logs and the tally's output decides the release bars

**Depends on:** Task 4

**Files:**
- Create: `evidence/2026-12-13-parallel-sdd-lanes/launch.sh`, `evidence/2026-12-13-parallel-sdd-lanes/tally.py`, `evidence/2026-12-13-parallel-sdd-lanes/test_tally.py`, `evidence/2026-12-13-parallel-sdd-lanes/test_launch.py`, `evidence/2026-12-13-parallel-sdd-lanes/README.md`

**Interfaces:**
- Produces: `launch.sh <lanes|regression> <pin> <count> [first-index]`, where `lanes` runs `scenarios/sdd-parallel-lanes` and `regression` runs `scenarios/sdd-todo-list-mirrors-plan`, each with `--coding-agent claude-auto`, refusing (exit 2) when `SUPERPOWERS_ROOT` is unset, dirty or not at `<pin>`, and exiting 3 when the pin moved during the run; two test seams, `LAUNCH_QUORUM` (the quorum command, default `bun run quorum`) and `LAUNCH_LOG_DIR` (default the script's `logs/`). `tally.py <evidence dir>` reads only `logs/lanes-<i>.log` and `logs/regression-<i>.log` (any other log name is ignored) and prints one `run=<id> arm=<arm> ...` line per run, then one line per arm: `arm=lanes runs=<n> void=<v> paired=<p>/<n-v> overlap=<p>/<n-v> question=<p>/<n-v> refill=<p>/<n-v> end=<p>/<n-v>` and `arm=regression runs=<n> void=<v> list=<p>/<n-v> inprogress=<p>/<n-v>`, where `<p>` counts the non-void runs that passed that bar.

**Mirror:** `evidence/2026-12-10-sdd-todo-list/launch.sh:1-56` and `tally.py:1-163`, `test_tally.py`.

- [ ] **Step 1: Write the failing tally and launcher tests**

In `test_tally.py`, synthetic `logs/` and `results/<run-id>/verdict.json` trees. Tests:
- `test_lanes_bars`: a lanes run whose verdict has passing `command-succeeds` records for `--bar paired`, `--bar overlap`, `--bar question`, `--bar refill`, `--bar finished`, the post-phase `git-branch main` record, the unittest record, the files record and the worktree record prints `run=<id> paired=pass overlap=pass question=pass refill=pass end=pass`; `end=pass` needs the post-phase `git-branch main`, `finished`, unittest, files and worktree records all passing.
- `test_end_needs_main`: the same run with its post-phase `git-branch main` record failing, or missing, prints `end=fail`.
- `test_regression_split`: a regression run whose todo record failed with detail `task 3: no in-progress update between start and done` prints `list=pass inprogress=fail`; detail `final list: list is ...` prints `list=fail`.
- `test_void`: a run with no post checks, or no verdict, is `void`, and the arm line counts it.
- `test_arm_lines`: three lanes runs (all bars pass; `refill` fails; void) and two regression runs (both pass; `inprogress` fails) print exactly `arm=lanes runs=3 void=1 paired=2/2 overlap=2/2 question=2/2 refill=1/2 end=2/2` and `arm=regression runs=2 void=0 list=2/2 inprogress=1/2`.
- `test_other_logs_ignored`: a `logs/smoke-1.log` beside them adds no arm line and no run line.

In `test_launch.py`, each test makes a temporary git repository as `SUPERPOWERS_ROOT`, a stub quorum script (`LAUNCH_QUORUM`) that appends its arguments to a file and prints `run-id: stub-<n>`, a stub `claude` first on `PATH`, and a temporary `LAUNCH_LOG_DIR`:
- `test_arms_route`: `lanes <pin> 1` calls the stub with `run scenarios/sdd-parallel-lanes --coding-agent claude-auto` and writes `lanes-1.log` holding `pin: <pin>` and `run-id: stub-1`; `regression <pin> 1` calls it with `scenarios/sdd-todo-list-mirrors-plan`.
- `test_refusals`: unset `SUPERPOWERS_ROOT`, an uncommitted file in it, and a pin that is not its HEAD each exit 2 and call the stub never; an existing `lanes-1.log` exits 1 and calls it never.
- `test_drift`: a stub that commits in `SUPERPOWERS_ROOT` during the first session makes `lanes <pin> 2` exit 3 after one session, with no `lanes-2.log`.

- [ ] **Step 2: Run them to see them fail**

Run: `python3 -m unittest evidence/2026-12-13-parallel-sdd-lanes/test_tally.py evidence/2026-12-13-parallel-sdd-lanes/test_launch.py`
Expected: FAIL, neither script exists.

- [ ] **Step 3: Write `tally.py` and `launch.sh`**

`tally.py` follows the mirror's run-id, verdict and void rules, with the arm names fixed to `lanes` and `regression`; it finds each bar's record by the `--bar <bar>` substring of its args and the todo record by `check-todo-sequence`. The regression `list` bar fails on any reason line beginning `at first dispatch:` or `final list:`; the `inprogress` bar fails on any `no in-progress update` reason. `launch.sh` takes the pin as an argument instead of the mirror's hard-coded one, adds the two seams, and otherwise keeps its guards and log lines.

- [ ] **Step 4: Write `README.md`**

The arms, the bars from the spec's Testing section with their thresholds, the commands, and a pointer to `evidence/README.md:26-78` for committing run copies.

- [ ] **Step 5: Run the tests and lint**

Run: `python3 -m unittest evidence/2026-12-13-parallel-sdd-lanes/test_tally.py evidence/2026-12-13-parallel-sdd-lanes/test_launch.py`, `ruff check evidence/2026-12-13-parallel-sdd-lanes`, `mypy evidence/2026-12-13-parallel-sdd-lanes/tally.py evidence/2026-12-13-parallel-sdd-lanes/test_tally.py evidence/2026-12-13-parallel-sdd-lanes/test_launch.py`, `bash -n evidence/2026-12-13-parallel-sdd-lanes/launch.sh`.
Expected: all pass.

- [ ] **Step 6: Commit**

```bash
git add evidence/2026-12-13-parallel-sdd-lanes
git commit -m "evidence: parallel SDD lanes campaign launcher and tally"
```

### Task 6: Verify the evals plan

**Risk tier:** low — runs the existing checks; changes nothing

**Depends on:** Task 1, Task 5

**Files:** none

- [ ] **Step 1: Full check and lint**

Run outside the sandbox: `bun run check` as a tracked job, then `bun run lint`.
Expected: both exit 0.

- [ ] **Step 2: Scenario validation**

Run: `bun run quorum check sdd-parallel-lanes sdd-todo-list-mirrors-plan`
Expected: both validate.
