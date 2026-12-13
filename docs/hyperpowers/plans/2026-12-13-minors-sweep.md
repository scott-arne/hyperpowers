# Minors Sweep Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use hyperpowers:subagent-driven-development (recommended) or hyperpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. A correction added during execution that alters one of the spec's decisions names it: `Correction (<date>), decision <N> (<title>):`.

**Spec:** docs/hyperpowers/specs/2026-12-13-minors-sweep-design.md

**Goal:** Close ten small hyperpowers-evals backlog items with code, offline tests and comments, without moving any recorded campaign reading.

**Architecture:** Five independent fixes in the hyperpowers-evals repository (the Codex seed, the todo-sequence transcript reader and lexer, one scenario's pre-check plus three scenario comments, two evidence scripts), then the evals BACKLOG closures. Every path below is relative to the hyperpowers-evals repository root, the code repository of this plan.

**Tech Stack:** TypeScript on Bun (bun:test, biome, tsc), bash scenario DSL, Python 3 (unittest) for evidence scripts.

## Global Constraints

- Code repository: hyperpowers-evals (`/Users/johnss51/Development/agents/hyperpowers/evals`). The feature branch is cut from evals `main` and merged locally into evals `main` at finish. Nothing is pushed.
- No skill text changes, no eval campaign, no hyperpowers release.
- `bun run check` must run with the Bash sandbox off: sandboxed, two "provision expands ~" tests fail with EPERM. `bun run quorum check` must pass.
- `src/check/**` and `src/setup-helpers/**` are under biome's `noConsole: error`; write to stderr there with `process.stderr.write`, never `console.*`.
- Python evidence scripts keep their reStructuredText docstrings and type hints; tests use `unittest`.
- At finish, outside this plan's code repository, the controller edits hyperpowers' `BACKLOG.md` in one docs commit on hyperpowers `main`, as the spec's "Backlog" section says: in "2026-12-04: Evals Codex-secret cleanup follow-ups" drop the TOML datetime sentence and keep the SIGINT-test and rename-back items; in "2026-12-08: Plan C evals tooling and scenario minors" drop the two `question_count.py` items and the item about grading a field-selection question in the Part 6 treatment pilot (Part 6 was reverted), keep the `abs` threshold item, and add a sentence that the remaining scenario items belong to the "2026-12-09: Brainstorming question and approval rules back to design" redesign, which reruns `brainstorming-asks-visible-choice`.
- **Merge-expected files:** none

## Review Focus

- A TOML local datetime (`Temporal.PlainDateTime`) in the provider table: the seed must refuse it like the other three Temporal types, naming the key's path. Task 1 tests all four.
- A corrupt line that is the last line of one jsonl file but not of another: the warning is per file, so only the non-final one warns. Task 2's test uses two files.
- A bare `>| out` leading redirection, where the target is the next word: Task 3 tests it beside the attached `>|out` form.
- A `verdict.json` or `trajectory.json` that parses but is a JSON array: must read as void / None, not raise `AttributeError` on `.get`. Task 5 tests it.
- The recorded tallies of both finished campaigns must print the same output after Task 5 as before it. Task 5 compares them.

## Grounding

- Codex seed tests: `test/setup-helpers-codex-live.test.ts:164-175`, a failing seed asserted by catching the error message and checking `.codex` was not created; `test/setup-helpers-codex-live.test.ts:90-135`, an operator config with a `[model_providers.azure]` table, including an inline table (`env_http_headers`) that is copied.
- Codex seed serializer: `src/setup-helpers/codex-live-seed.ts:33-47` (`tomlValue`, the `cannot copy <path>` error), `:77-84` (the provider-table path format `model_providers.<provider>.<key>`).
- Stderr from non-CLI source: `src/agents/antigravity.ts:210`, `process.stderr.write(...)`.
- Transcript reader and its tests: `src/check/todo-sequence.ts:54-86`; `test/todo-sequence.test.ts:492-529`, temp `home` with `.claude/projects/<p>/*.jsonl` and the `line()` helper.
- Lexer redirection handling: `src/check/todo-sequence.ts:333-337` (the `&` of `>&` kept in the word via `redirAt === i - 1`), `:414-418` (`redirectionTarget` regex); single-quote handling `:254-259`.
- Lexer tests: `test/todo-sequence.test.ts:803-816`, a table of commands each expected to equal `START3`.
- Errored-dispatch branch: `src/check/todo-sequence.ts:532-535`.
- Scenario `pre()`/`post()` style: `scenarios/sdd-todo-list-mirrors-plan/checks.sh:13-31`.
- 2026-12-10 tally tests: `evidence/2026-12-10-sdd-todo-list/test_tally.py:22-93` (`TallyTest.add`, `run_tally`, `test_missing_verdict`'s expected lines).
- question_count tests: `evidence/2026-11-30-workflow-audit-remediation/test_question_count.py:44-92` (`count()` helper writing `trajectory.json`; `test_no_trajectory_prints_none_and_exits_three` running the script by subprocess).

---

### Task 1: The Codex seed refuses TOML dates and times

**Risk tier:** high — security surface: the helper copies operator configuration beside the operator's Codex login into a live session

**Depends on:** none

**Files:**
- Modify: `src/setup-helpers/codex-live-seed.ts:33-47`
- Test: `test/setup-helpers-codex-live.test.ts`

**Interfaces:**
- Consumes: nothing from other tasks.
- Produces: nothing other tasks use. `tomlValue(value: unknown, path: string): string` keeps its signature.

**Mirror:** `test/setup-helpers-codex-live.test.ts:164-175` for the failing-seed assertion shape.

- [ ] **Step 1: Write the failing test**

In the `seedCodexPluginCcLive` describe block, add `test('refuses a TOML date or time in the provider table', ...)`. Loop over four cases, `created = 1979-05-27T07:32:00Z`, `created = 1979-05-27T07:32:00`, `created = 1979-05-27` and `created = 07:32:00`. For each, `makeRun({ config })` with `model_provider = "azure"` and a `[model_providers.azure]` table holding `base_url = "https://provider.example"` and the case's line, then assert:

```ts
expect(message).toBe(
  'seed_codex_plugin_cc_live: cannot copy model_providers.azure.created from the operator config',
);
expect(existsSync(join(r.home, '.codex'))).toBe(false);
```

The existing test at lines 90-135 already pins that an inline table (`env_http_headers`) is still copied; leave it as is.

- [ ] **Step 2: Run it to verify it fails**

Run: `bun test test/setup-helpers-codex-live.test.ts`
Expected: FAIL, the four cases throw nothing (`message` is empty).

- [ ] **Step 3: Accept only plain objects in `tomlValue`**

The object branch applies only when `Object.getPrototypeOf(value)` is `Object.prototype` or `null`. Any other object reaches the existing `throw`. The array branch stays first.

- [ ] **Step 4: Run the test file to verify it passes**

Run: `bun test test/setup-helpers-codex-live.test.ts`
Expected: PASS, all tests.

- [ ] **Step 5: Commit**

```bash
git add src/setup-helpers/codex-live-seed.ts test/setup-helpers-codex-live.test.ts
git commit -m "codex-live-seed: refuse TOML dates and times"
```

### Task 2: The transcript reader warns on a corrupt line

**Risk tier:** high — `src/check/todo-sequence.ts` produces a check result that verdicts trust

**Depends on:** none

**Files:**
- Modify: `src/check/todo-sequence.ts:54-86` (`readMainTranscript`), `src/check/todo-sequence.ts:532-535` (comment only)
- Test: `test/todo-sequence.test.ts`

**Interfaces:**
- Consumes: nothing from other tasks.
- Produces: `readMainTranscript(home: string, warn?: (message: string) => void): TranscriptRecord[]`. The default `warn` writes `message + '\n'` to `process.stderr`. `src/cli/check-todo-sequence.ts:66` keeps calling it with `home` alone.

**Mirror:** `test/todo-sequence.test.ts:503-529` for the temp-home transcript fixture.

- [ ] **Step 1: Write the failing tests**

Add, beside the existing `readMainTranscript` tests:

- `test('readMainTranscript warns on a corrupt line that is not the last', ...)`: `a.jsonl` holds `line(t1)`, then `{not json`, then `line(t3)`; `b.jsonl` holds `line(t2)` then a torn `{"type":"assist` as its last line. Call `readMainTranscript(home, (m) => warnings.push(m))`. Assert the timestamps are `[t1, t2, t3]` and
  ```ts
  expect(warnings).toEqual([
    `check-todo-sequence: ${join(p, 'a.jsonl')}:2: skipped unparseable line`,
  ]);
  ```
- `test('readMainTranscript writes the warning to stderr by default', ...)`: the corrupt-middle-line fixture, `spyOn(process.stderr, 'write')`, call `readMainTranscript(home)` with no second argument, and assert the spy was called once with exactly the warning line plus `\n`; restore the spy in `finally`.
- `test('readMainTranscript stays silent on a torn last line', ...)`: one file `line(t1) + '{"type":"assist'` with a trailing newline after the torn line; assert one record and `warnings` equal `[]`.

- [ ] **Step 2: Run them to verify they fail**

Run: `bun test test/todo-sequence.test.ts`
Expected: FAIL, the first test gets no warnings (and a type error on the second argument is acceptable as the failure).

- [ ] **Step 3: Implement the warning**

Line numbers are 1-based over the file's `split('\n')`. "Last" means the last line whose `trim()` is non-empty. A parse failure on any other line calls `warn` with exactly `check-todo-sequence: <absolute jsonl path>:<line>: skipped unparseable line`, then skips the line as before. The returned records do not change.

- [ ] **Step 4: Add the errored-dispatch comment**

Above `firstDispatch ??= ...` at the `b.name === 'Agent'` branch, a comment saying the first `Agent` call counts as the first dispatch whether or not its result errored or arrived, because rule 1 checks the list at the moment the controller first tried to dispatch. No code change.

- [ ] **Step 5: Run the tests to verify they pass**

Run: `bun test test/todo-sequence.test.ts`
Expected: PASS, all tests.

- [ ] **Step 6: Commit**

```bash
git add src/check/todo-sequence.ts test/todo-sequence.test.ts
git commit -m "todo-sequence: warn on a corrupt transcript line"
```

### Task 3: The lexer reads a leading `>|` and `$'...'`

**Risk tier:** high — `src/check/todo-sequence.ts` produces a check result that verdicts trust

**Depends on:** Task 2

**Files:**
- Modify: `src/check/todo-sequence.ts` (the lexer loop near lines 240-380 and `redirectionTarget` near lines 414-418)
- Test: `test/todo-sequence.test.ts`

**Interfaces:**
- Consumes: the file as Task 2 left it.
- Produces: `sddStateCalls(command: string): SddStateCall[]` unchanged in signature.

**Mirror:** `test/todo-sequence.test.ts:803-816`, a table of commands each expected to equal `START3`.

- [ ] **Step 1: Write the failing tests**

- Add `'>|out scripts/sdd-state start p.md 3'` and `'>| out scripts/sdd-state start p.md 3'` to the table in `test('a leading redirection does not hide the command word', ...)`.
- `test('ANSI-C quoting does not end at an escaped quote', ...)`: `expect(sddStateCalls("echo $'it\\'s'; scripts/sdd-state start p.md 3")).toEqual(START3);` and `expect(sddStateCalls("echo $'a\\\\'; scripts/sdd-state start p.md 3")).toEqual(START3);` (the second is `$'a\\'`: an escaped backslash, then the closing quote).
- `test('a trailing >| and plain quotes are unaffected', ...)`: `'echo a >| f; scripts/sdd-state start p.md 3'`, `"echo 'x'; scripts/sdd-state start p.md 3"` and `'echo $"x"; scripts/sdd-state start p.md 3'` each equal `START3`, and `"echo $'sdd-state start p.md 3'"` equals `[]`.

- [ ] **Step 2: Run them to verify they fail**

Run: `bun test test/todo-sequence.test.ts`
Expected: FAIL on the two `>|` rows and the first ANSI-C case.

- [ ] **Step 3: Keep `|` after `>` in the word, and add `>|` to `redirectionTarget`**

In the lexer, a `|` at `i` with `redirAt === i - 1` and `command[i - 1] === '>'` is appended to the word, as the `&` branch does. In `redirectionTarget`, add `>\|` to the operator alternation before the bare `>`, so `>|` with nothing attached returns `false` (target is the next word) and `>|out` returns `true`.

- [ ] **Step 4: Lex `$'...'` as one word**

A `$` immediately followed by `'` opens an ANSI-C word: scan from after the `'` to the first `'` not escaped by a backslash. Inside, `\'` contributes `'`, `\\` contributes `\`, any other backslash pair contributes both characters. The word is marked quoted like a single-quoted word (call `mark()` as the `'` branch does); the `$` itself contributes nothing.

- [ ] **Step 5: Run the tests to verify they pass**

Run: `bun test test/todo-sequence.test.ts`
Expected: PASS, all tests.

- [ ] **Step 6: Commit**

```bash
git add src/check/todo-sequence.ts test/todo-sequence.test.ts
git commit -m "todo-sequence: lex a leading >| and ANSI-C quoting"
```

### Task 4: Seed pre-check covers all three files; exit-5 comments

**Risk tier:** high — the `pre()` check emits a record the runner and verdict composer trust

**Depends on:** none

**Files:**
- Modify: `scenarios/sdd-todo-list-mirrors-plan/checks.sh:22,27`
- Modify: `scenarios/sdd-dispatch-guard/checks.sh` (beside line 30)
- Modify: `scenarios/sdd-dispatch-guard-fork/checks.sh` (beside line 29)

**Interfaces:**
- Consumes: nothing.
- Produces: nothing.

**Mirror:** `scenarios/sdd-todo-list-mirrors-plan/checks.sh:28-29`, a two-line `#` comment inside `post()` above the check it explains.

- [ ] **Step 1: Extend the seed pre-check**

Replace the `test -f .../3.json` check with one `command-succeeds` that tests `1.json`, `2.json` and `3.json` under `$HOME/.claude/tasks/sdd-todo-seed/`, all three joined with `&&`, single-quoted as now.

- [ ] **Step 2: Add the exit-5 comment in all three scenarios**

Directly above each `python3 -m unittest discover -s tests` post-check, a comment of at most four lines saying: on Python 3.12 and later this command exits 5 ("NO TESTS RAN") on the fixture as shipped, whose `tests/` package is empty, so a session's baseline run sees exit 5; the post-check runs after the plan's tasks add tests; the fixture has no placeholder test on purpose, so later sessions see the same fixture the finished campaigns measured.

- [ ] **Step 3: Validate the scenarios**

Run: `bun run quorum check`
Expected: exits 0 and reports no error for the three scenarios.

- [ ] **Step 4: Commit**

```bash
git add scenarios/sdd-todo-list-mirrors-plan/checks.sh scenarios/sdd-dispatch-guard/checks.sh scenarios/sdd-dispatch-guard-fork/checks.sh
git commit -m "scenarios: check every seed file, explain the empty-tests exit 5"
```

### Task 5: Two evidence scripts tolerate a corrupt file

**Risk tier:** high — `tally.py` imports `question_count()` and turns its result into a campaign reading

**Depends on:** none

**Files:**
- Modify: `evidence/2026-12-10-sdd-todo-list/tally.py:95-116` (`read_verdict`)
- Test: `evidence/2026-12-10-sdd-todo-list/test_tally.py`
- Modify: `evidence/2026-11-30-workflow-audit-remediation/question_count.py:80-89` (`question_count`)
- Test: `evidence/2026-11-30-workflow-audit-remediation/test_question_count.py`

**Interfaces:**
- Consumes: nothing.
- Produces: `read_verdict(root: Path, log: Path) -> tuple[str, str, str, str, bool]` and `question_count(run_dir: Path) -> int | None`, both unchanged in signature.

**Mirror:** `evidence/2026-12-10-sdd-todo-list/test_tally.py:87-93` and `evidence/2026-11-30-workflow-audit-remediation/test_question_count.py:86-90`.

- [ ] **Step 1: Record the tallies before the change**

The worktree has no `results/`, so run the worktree's 2026-12-10 script against the main checkout's evidence directory, from the worktree root:

```bash
python3 evidence/2026-12-10-sdd-todo-list/tally.py /Users/johnss51/Development/agents/hyperpowers/evals/evidence/2026-12-10-sdd-todo-list > "$TMPDIR/tally-1210-before.txt"
```

Expected: exit 0, 33 lines, `arm=control runs=10 void=0 pass=0 fail=10` first. For 2026-11-30, from `evidence/2026-11-30-workflow-audit-remediation/`, run the README's three archive recipes (the `R=$(mktemp -d)`, `ln -s`, `USABILITY_TALLY_RESULTS="$R" python3 tally.py manifest-<x>.tsv bars-<x>.tsv` blocks for `b`, `c6` and `c7`) and confirm each prints `b-runs/tally.txt`, `c6-runs/tally.txt` and `c7-runs/tally.txt` byte for byte (`cmp`).

- [ ] **Step 2: Write the failing tests**

In `test_tally.py`, using `add()` with a run id and then overwriting `results/<run>/verdict.json`:
- `test_corrupt_verdict_is_void`: content `{"final": "pa`; expect `arm=control runs=1 void=1 pass=0 fail=0` and `run=r1 final=missing todo=missing reason=corrupt verdict.json`.
- `test_non_object_verdict_is_void`: content `[]`; same two lines.
- `test_unreadable_verdict_is_void`: `verdict.json` is a directory; same two lines, reason `corrupt verdict.json`. (Today the `is_file()` test voids a directory with reason `-`; Step 4 changes that.)
- `test_missing_verdict` keeps passing unchanged: a run with no `verdict.json` at all still reads reason `-`.

In `test_question_count.py`:
- `test_corrupt_trajectory_is_none`: `trajectory.json` holds `{"steps": [`; run the script by subprocess as `test_no_trajectory_prints_none_and_exits_three` does; expect return code 3, stdout `none\n`, and stderr exactly `question_count: <run_dir>/trajectory.json: unreadable trajectory.json\n`; `question_count(self.run_dir)` returns None.
- `test_non_object_trajectory_is_none`: `trajectory.json` holds `[]`; same expectations.
- `test_unreadable_trajectory_is_none`: `trajectory.json` is a directory; same expectations.
- `test_a_message_of_content_parts_counts_its_questions`: `self.count({"source": "agent", "message": [{"type": "text", "text": "Which one?"}, {"type": "text", "text": "Or both?"}]}, {"source": "user", "message": "x"})` equals 2.

- [ ] **Step 3: Run them to verify they fail**

Run: `cd evidence/2026-12-10-sdd-todo-list && python3 -m unittest test_tally.py`, then `cd evidence/2026-11-30-workflow-audit-remediation && python3 -m unittest test_question_count.py` (each from the worktree root).
Expected: the corrupt and non-object cases fail with `JSONDecodeError` or `AttributeError`; the directory cases fail (`question_count` with `IsADirectoryError`, the tally with reason `-`); the content-parts test may already pass, which is fine (it pins existing behaviour).

- [ ] **Step 4: Implement**

`read_verdict`: the missing-record test becomes `not verdict.exists()` instead of `not verdict.is_file()`, so a path that exists but is not a readable file reaches the read; wrap the read and `json.loads` so `OSError` and `json.JSONDecodeError` (a `ValueError`), and a parsed value that is not a `dict`, return `(rid, "missing", "missing", "corrupt verdict.json", True)`. `question_count`: when `path.exists()`, the same three failures print `question_count: <path>: unreadable trajectory.json` to stderr and return None. Update each docstring's `:returns:` to name the corrupt case.

- [ ] **Step 5: Run the tests to verify they pass**

Run the two unittest commands of Step 3, plus `python3 -m unittest test_tally.py` in `evidence/2026-11-30-workflow-audit-remediation/`.
Expected: all OK.

- [ ] **Step 6: Confirm the tallies did not move**

Rerun Step 1's commands, redirecting the 2026-12-10 output to `$TMPDIR/tally-1210-after.txt` instead. Expected: `cmp "$TMPDIR/tally-1210-before.txt" "$TMPDIR/tally-1210-after.txt"` exits 0, and the three 2026-11-30 recipes still match their `tally.txt` files byte for byte.

- [ ] **Step 7: Commit**

```bash
git add evidence/2026-12-10-sdd-todo-list/tally.py evidence/2026-12-10-sdd-todo-list/test_tally.py evidence/2026-11-30-workflow-audit-remediation/question_count.py evidence/2026-11-30-workflow-audit-remediation/test_question_count.py
git commit -m "evidence: void a corrupt verdict.json or trajectory.json"
```

### Task 6: Close the evals BACKLOG entries and run the full checks

**Risk tier:** low — documentation edits plus the plan's verification run

**Depends on:** Task 1, Task 2, Task 3, Task 4, Task 5

**Files:**
- Modify: `BACKLOG.md`

**Interfaces:**
- Consumes: the five earlier commits.
- Produces: nothing.

- [ ] **Step 1: Remove the closed entries**

Delete these seven entries, whole, from `BACKLOG.md`: "todo-sequence counts an errored Agent call as the first dispatch", "todo-sequence skips unparseable transcript lines silently", "sdd-todo-list-mirrors-plan pre() checks only the third seed file", "sdd-todo-list fixture skeleton's unittest discover exits 5", "todo-list tally aborts on a corrupt verdict.json", "todo-sequence lexer ends $'...' at an escaped quote", "todo-sequence lexer does not skip a leading >|". The other five entries stay as they are.

- [ ] **Step 2: Run the full checks**

Run: `bun run check` (Bash sandbox off). Expected: biome, tsc and every bun test pass.
Run: `bun run quorum check`. Expected: exit 0.

- [ ] **Step 3: Commit**

```bash
git add BACKLOG.md
git commit -m "docs: close the minors-sweep BACKLOG entries"
```
