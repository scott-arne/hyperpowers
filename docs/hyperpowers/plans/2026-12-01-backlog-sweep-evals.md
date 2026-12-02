# Backlog Sweep: hyperpowers-evals Cleanups Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use hyperpowers:subagent-driven-development (recommended) or hyperpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. A correction added during execution that alters one of the spec's decisions names it: `Correction (<date>), decision <N> (<title>):`.

**Spec:** docs/hyperpowers/specs/2026-12-01-backlog-sweep-design.md (Part 3; Decisions 7, 8, 9)

**Goal:** Close the eight hyperpowers-evals entries in BACKLOG.md: two tally.py ledger rules, three new archive-runs.sh run shapes, `skill-called` alternatives, and four edits with no behavior.

**Architecture:** This plan lives in the hyperpowers repository and its code lives in the hyperpowers-evals clone at `evals/` (Decision 7). Every path below is relative to the evals repository root unless it starts with `docs/hyperpowers/`, and every command runs from that root (the SDD worktree of `evals/` during execution); a command that needs another directory enters it in a subshell. The four tasks touch disjoint files and can run in any order.

**Tech Stack:** Python 3 (`unittest`), bash, node (inline in archive-runs.sh), TypeScript on Bun (`bun test`, biome, tsc).

## Global Constraints

- Code repository: `evals/` (hyperpowers-evals, branch `main` at plan time `449c835637`). Commits land there, never in the hyperpowers repository.
- No dollar figures and no organization details in any committed file (decision record 2026-11-05).
- Python docstrings use reStructuredText fields (`:param:`, `:returns:`, `:raises:`), as tally.py already does.
- Shell fixtures are written with `printf`, not heredocs (the host's small pipes can deadlock a heredoc under tests).
- The committed stage tallies must not change: Task 1 compares tally.py's output over the committed manifests before and after its change, and a difference stops the task and goes to the human partner.
- `bun run check` and `bun run quorum check` pass in the evals repository at the end of Task 3.
- **Merge-expected files:** none

## Grounding

- `evidence/2026-11-19-usability/tally.py:186-205`: the replacement-ledger loop, its `sys.exit` messages and the grader-void cap (error handling and naming for Task 1).
- `evidence/2026-11-19-usability/test_tally.py:306-345`: the `Reasons` test class, `Campaign.run`/`Campaign.tally` fixtures and the assertion style (test shape for Task 1).
- `evidence/2026-11-19-usability/archive-runs.sh:103-133`: `shape()` and `check()`, one `case` arm per run shape with an `echo ... >&2; return 1` message (Task 2).
- `evidence/2026-11-19-usability/archive-runs.sh:24-31`: the `EVALS_DIR` and `LOGS` overrides a fixture uses to point the script at a fake results tree (Task 2).
- `none`: no existing fixture test for archive-runs.sh; Task 2's script is new and follows the printf fixture convention of `tests/run-quick/test-run-quick-run.sh` in the hyperpowers repository (lines 38-91).
- `src/check/verbs.ts:137-152`: `verbSkillCalled` and its detail strings (Task 3).
- `test/check-transcript.test.ts:316-334`: the direct `verbSkillCalled` tests with the `call()` helper (test shape for Task 3).
- `docs/scenario-authoring.md:432`: the `skill-called` row of the verb table (Task 3).

---

### Task 1: tally.py ledger rules

**Risk tier:** high — two validation rules in the tally script whose output committed evidence notes rely on

**Depends on:** none

**Files:**
- Modify: `evidence/2026-11-19-usability/tally.py` (module docstring lines 15-17; `load_replacements` lines 180-205; `check_reasons` line 220)
- Test: `evidence/2026-11-19-usability/test_tally.py` (`Readings` line 215, `SpentCap` after line 295, `Reasons` lines 339-344)

**Interfaces:**
- Consumes: nothing from other tasks.
- Produces: no new names; `load_replacements(path)` and `check_reasons(repl, bar)` keep their signatures.

**Mirror:** `evidence/2026-11-19-usability/test_tally.py:285-295`, a SpentCap test that builds the capped chain and asserts on stderr.

- [ ] **Step 1: Record the committed tallies before any change**

The run records tally.py reads live in the main evals checkout's gitignored `results/`, which a worktree does not have, so the commands point `USABILITY_TALLY_RESULTS` at it. Save this as `$TMPDIR/tally-all.sh`:

```bash
#!/usr/bin/env bash
# tally-all.sh <out dir>: the three stage tallies over the committed manifests.
out=$1; mkdir -p "$out"
cd evidence/2026-11-19-usability || exit 2
export USABILITY_TALLY_RESULTS=/Users/johnss51/Development/agents/hyperpowers/evals/results
python3 tally.py manifest-stage1.tsv bars-stage1.tsv > "$out/1.out" 2>&1; echo "rc=$?" >> "$out/1.out"
python3 tally.py manifest-stage2.tsv bars-stage2.tsv > "$out/2.out" 2>&1; echo "rc=$?" >> "$out/2.out"
python3 tally.py manifest-stage3-combined.tsv bars-stage3.tsv > "$out/3.out" 2>&1; echo "rc=$?" >> "$out/3.out"
```

Run: `bash "$TMPDIR/tally-all.sh" "$TMPDIR/tally-before"`
Expected: three files, each ending `rc=0`.

- [ ] **Step 2: Write the failing tests**

In `SpentCap`, after `test_a_fourth_grader_void_row_is_refused_without_stopping_the_tally`, add:

```python
    def test_a_row_repeating_a_refused_rows_origin_is_refused(self) -> None:
        # The refused fourth row never enters the ledger, so without its own
        # record of origins a later row from r3 would pass the repeat check.
        self.last()
        self.c.run("treatment", "s", "r4", final="pass", manifest=False)
        self.c.run("treatment", "s", "r5", final="pass", manifest=False)
        rows = self.CHAIN + ["treatment\ts\tr3\tr4\tgrader-void", "treatment\ts\tr3\tr5\tindeterminate"]
        out = self.c.tally(self.BARS, rows)
        self.assertNotEqual(out.returncode, 0)
        self.assertIn("replacement row repeats or points at its own origin", out.stderr)
        self.assertIn("treatment\ts\tr3\tr5\tindeterminate", out.stderr)
```

In `Reasons`, replace `test_a_launch_with_no_record_takes_either_void_reason` with these two tests:

```python
    def test_a_launch_with_no_record_takes_the_grader_void_reason(self) -> None:
        self.c.run("treatment", "s", "p1", kind="no-log")
        self.c.run("treatment", "s", "r1", final="pass", manifest=False)
        out = self.c.tally(["s\tnew\tfinal\t-"], ["treatment\ts\tp1\tr1\tgrader-void"])
        self.assertEqual(out.returncode, 0, out.stderr)
        self.assertIn("treatment 1/1", out.stdout)

    def test_a_launch_with_no_record_entered_as_a_setup_void_is_refused(self) -> None:
        # Nothing shows that no agent started, so it cannot skip the cap.
        self.refused("no-log", None, "setup-void")
```

- [ ] **Step 3: Run the tests to verify the new ones fail**

Run: `(cd evidence/2026-11-19-usability && python3 -m unittest test_tally -k repeating_a_refused -k no_record)`
Expected: `test_a_row_repeating_a_refused_rows_origin_is_refused` FAILS (stderr says "does not match", not "repeats"); `test_a_launch_with_no_record_entered_as_a_setup_void_is_refused` FAILS (exit 0); the grader-void one passes.

- [ ] **Step 4: Implement the two rules**

In `load_replacements`, add an `origins` set beside `targets`, check it instead of `repl`, and record each origin before the cap check:

```python
    repl: Ledger = {}
    origins: set[tuple[str, str, str]] = set()
    targets: set[tuple[str, str, str]] = set()
```

```python
        arm, scen, orig, new, reason = row
        # Checked against every row read, refused ones included: a refused
        # row stays out of the ledger, and a later row from the same origin
        # must not take its place.
        if (arm, scen, orig) in origins or orig == new:
            sys.exit(f"replacement row repeats or points at its own origin: {chr(9).join(row)}")
        origins.add((arm, scen, orig))
```

In `check_reasons`, change the accepting condition:

```python
        if got == reason or (got == "void" and reason == "grader-void"):
            continue
```

In the module docstring, replace "(a launch that left no record takes either void reason)" with "(a launch that left no record takes ``grader-void``: nothing shows that no agent started, so it cannot skip the cap)".

- [ ] **Step 5: Rename the test whose name no longer matches its assertion**

`Readings.test_a_fourth_grader_void_replacement_is_refused` asserts "does not match": its p1 is a passing run filed as a grader void, so `check_reasons` refuses it before any cap applies. Rename it to `test_a_passing_run_filed_as_a_grader_void_stops_the_tally`; its body stays as it is.

- [ ] **Step 6: Run the whole suite**

Run: `(cd evidence/2026-11-19-usability && python3 -m unittest test_tally)`
Expected: OK.

- [ ] **Step 7: Compare the committed tallies**

```bash
bash "$TMPDIR/tally-all.sh" "$TMPDIR/tally-after"
diff -r "$TMPDIR/tally-before" "$TMPDIR/tally-after"
```

Expected: no output. Any difference stops the task: report both outputs to the human partner and commit nothing.

- [ ] **Step 8: Commit**

```bash
git add evidence/2026-11-19-usability/tally.py evidence/2026-11-19-usability/test_tally.py
git commit -m "fix(usability-tally): refuse a repeat of a refused row's origin, and a setup void with no record"
```

### Task 2: archive-runs.sh shapes for stopped, pre-check and exception runs

**Risk tier:** high — the post-check that decides whether a run is committed as durable evidence, plus a new fixture script

**Depends on:** none

**Files:**
- Modify: `evidence/2026-11-19-usability/archive-runs.sh` (header comment lines 16-22; `shape()` lines 103-114; `check()` lines 116-133)
- Modify: `evidence/README.md` (step 4, lines 47-58)
- Create: `evidence/2026-11-19-usability/test-archive-runs.sh`

**Interfaces:**
- Consumes: nothing from other tasks.
- Produces: `shape()` prints one of `setup`, `stopped`, `pre-check`, `exception`, `transport`, `completed`.

**Mirror:** `evidence/2026-11-19-usability/archive-runs.sh:122-124`, the setup-void arm of `check()`.

- [ ] **Step 1: Write the failing fixture test**

Create `evidence/2026-11-19-usability/test-archive-runs.sh`:

```bash
#!/usr/bin/env bash
# test-archive-runs.sh: archive-runs.sh accepts each null-Gauntlet run shape
# tally.py names (stopped, pre-check, exception) and rejects each without a
# file its shape requires. Runs against a fake results tree through the
# script's EVALS_DIR and LOGS overrides, with strip-runs stubbed out.
set -u
E="$(cd "$(dirname "$0")" && pwd)"
T=$(mktemp -d) || exit 2
trap 'rm -rf "$T"' EXIT
FAILURES=0
pass() { echo "  [PASS] $1"; }
fail() { echo "  [FAIL] $1"; FAILURES=$((FAILURES + 1)); }

mkdir -p "$T/ev/scripts"
printf '%s\n' '#!/usr/bin/env bash' 'exit 0' > "$T/ev/scripts/strip-runs"
chmod +x "$T/ev/scripts/strip-runs"

# run_case <name> <verdict json> <setup command>: builds one run named <name>
# with that verdict, runs <setup command> in its record directory, archives
# it into a fresh task directory, and sets RC.
run_case() {
  local id=$1 verdict=$2 setup=$3
  rm -rf "$T/ev/results" "$T/logs" "$T/task"
  mkdir -p "$T/ev/results/$id" "$T/ev/results/workspaces/$id" "$T/logs"
  printf '%s\n' "$verdict" > "$T/ev/results/$id/verdict.json"
  ( cd "$T/ev/results/$id" && eval "$setup" )
  printf 'run-id: %s\n' "$id" > "$T/logs/control-s-$id.log"
  printf 'control\ts\t1\t%s\tdefault\n' "$id" > "$T/manifest.tsv"
  EVALS_DIR="$T/ev" LOGS="$T/logs" bash "$E/archive-runs.sh" control "$T/task" "$T/manifest.tsv" > "$T/out" 2>&1
  RC=$?
}
transcript() { mkdir -p "../workspaces/$1/home/.claude/projects/p" && printf '{}\n' > "../workspaces/$1/home/.claude/projects/p/s.jsonl"; }

STOPPED='{"gauntlet": null, "checks": [], "error": {"stage": "stopped", "message": "run interrupted by SIGINT"}}'
PRE_FAIL='{"gauntlet": null, "checks": [{"check": "file-exists", "args": ["x"], "negated": false, "passed": false, "detail": null, "phase": "pre"}], "error": null}'
PRE_CRASH='{"gauntlet": null, "checks": [], "error": {"stage": "checks", "message": "pre-checks crashed (exit 2)"}}'
EXC='{"gauntlet": null, "checks": [], "error": {"stage": "unknown", "message": "boom"}}'

run_case stopped-bare "$STOPPED" ':'
[ "$RC" -eq 0 ] && pass "a stopped run with only its verdict is accepted" || fail "stopped, verdict only (rc=$RC: $(cat "$T/out"))"
run_case stopped-full "$STOPPED" ': > phase.json; transcript stopped-full'
[ "$RC" -eq 0 ] && pass "a stopped run with a phase and a transcript is accepted" || fail "stopped, full (rc=$RC: $(cat "$T/out"))"

run_case pre-fail "$PRE_FAIL" ': > phase.json; : > provenance.json'
[ "$RC" -eq 0 ] && pass "a run that failed a pre-check is accepted" || fail "pre-check failed (rc=$RC: $(cat "$T/out"))"
run_case pre-crash "$PRE_CRASH" ': > phase.json; : > provenance.json'
[ "$RC" -eq 0 ] && pass "a run whose pre-checks crashed is accepted" || fail "pre-check crash (rc=$RC: $(cat "$T/out"))"
run_case pre-noprov "$PRE_FAIL" ': > phase.json'
[ "$RC" -eq 1 ] && pass "a pre-check run without provenance.json is rejected" || fail "pre-check without provenance (rc=$RC)"
run_case pre-transcript "$PRE_FAIL" ': > phase.json; : > provenance.json; transcript pre-transcript'
[ "$RC" -eq 1 ] && pass "a pre-check run with a transcript is rejected" || fail "pre-check with transcript (rc=$RC)"
run_case pre-gauntlet "$PRE_FAIL" ': > phase.json; : > provenance.json; mkdir gauntlet-agent'
[ "$RC" -eq 1 ] && pass "a pre-check run with a gauntlet-agent directory is rejected" || fail "pre-check with gauntlet-agent (rc=$RC)"

run_case exc-bare "$EXC" ':'
[ "$RC" -eq 0 ] && pass "an exception run with only its verdict is accepted" || fail "exception, verdict only (rc=$RC: $(cat "$T/out"))"
run_case exc-git "$EXC" 'mkdir -p ../workspaces/exc-git/x/.git'
[ "$RC" -eq 1 ] && pass "an exception run with a .git entry left is rejected" || fail "exception with .git (rc=$RC)"

# Each shape without what it requires. verdict.json is the one file all
# three need; the script refuses a run without it before archiving anything.
run_case stopped-noverdict "$STOPPED" 'rm verdict.json'
[ "$RC" -eq 1 ] && pass "a stopped run without verdict.json is rejected" || fail "stopped without verdict (rc=$RC)"
run_case exc-noverdict "$EXC" 'rm verdict.json'
[ "$RC" -eq 1 ] && pass "an exception run without verdict.json is rejected" || fail "exception without verdict (rc=$RC)"
run_case pre-noverdict "$PRE_FAIL" ': > phase.json; : > provenance.json; rm verdict.json'
[ "$RC" -eq 1 ] && pass "a pre-check run without verdict.json is rejected" || fail "pre-check without verdict (rc=$RC)"
run_case pre-nophase "$PRE_FAIL" ': > provenance.json'
[ "$RC" -eq 1 ] && pass "a pre-check run without phase.json is rejected" || fail "pre-check without phase (rc=$RC)"
run_case stopped-git "$STOPPED" 'mkdir -p ../workspaces/stopped-git/x/.git'
[ "$RC" -eq 1 ] && pass "a stopped run with a .git entry left is rejected" || fail "stopped with .git (rc=$RC)"
run_case pre-git "$PRE_FAIL" ': > phase.json; : > provenance.json; mkdir -p ../workspaces/pre-git/x/.git'
[ "$RC" -eq 1 ] && pass "a pre-check run with a .git entry left is rejected" || fail "pre-check with .git (rc=$RC)"

run_case unknown '{"gauntlet": "x"}' ':'
[ "$RC" -eq 1 ] && pass "a verdict of no known shape is still rejected" || fail "unknown shape (rc=$RC)"

echo
[ "$FAILURES" -eq 0 ] && { echo "STATUS: PASSED"; exit 0; } || { echo "STATUS: FAILED ($FAILURES)"; exit 1; }
```

The `exc-git` case puts the `.git` inside the workspace, which `archive()` copies whole; `check()` counts `.git` entries in the archived copy. If `archive()` renames it (it renames only `coding-agent-workdir/.git` and state checkouts), the case still sees `x/.git`.

- [ ] **Step 2: Run it to verify it fails**

Run: `bash evidence/2026-11-19-usability/test-archive-runs.sh`
Expected: FAIL on every accepted-shape case (stopped, pre-check, exception), with "verdict.json is unparseable or not a setup void, a transport void or a completed run" in the output; the rejection cases pass.

- [ ] **Step 3: Extend `shape()`**

Replace the node body in `shape()` with:

```bash
shape() {
  node -e '
    let v; try { v = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8")); } catch { process.exit(1); }
    const g = v && v.gauntlet;
    const stage = v && v.error && typeof v.error.stage === "string" ? v.error.stage : null;
    const failedPre = v && v.error === null && Array.isArray(v.checks)
      && v.checks.some((c) => c && c.phase === "pre" && c.passed === false);
    if (g === null && stage === "setup") console.log("setup");
    else if (g === null && stage === "stopped") console.log("stopped");
    else if (g === null && (stage === "checks" || failedPre)) console.log("pre-check");
    else if (g === null && stage !== null) console.log("exception");
    else if (g && typeof g === "object" && g.run_id === null && "status" in g) console.log("transport");
    else if (g && typeof g === "object" && typeof g.run_id === "string" && g.run_id) console.log("completed");
    else process.exit(1);
  ' "$1"
}
```

Update its comment to: `# shape <verdict.json>: prints setup, stopped, pre-check, exception, transport or completed by the verdict fields ../README.md step 4 names, and fails for anything else.`

- [ ] **Step 4: Extend `check()`**

Change the `shape` failure message to `"check $id: verdict.json is unparseable or of no known run shape"` and add these arms to the `case "$kind"` block, after `setup)`:

```bash
    pre-check)
      { [ -f "$out/$id/phase.json" ] && [ -f "$out/$id/provenance.json" ] && [ ! -e "$out/$id/gauntlet-agent" ] && [ "$t" = 0 ]; } || { echo "check $id: a pre-check run needs phase.json and provenance.json, no gauntlet-agent directory and no transcript" >&2; return 1; } ;;
    stopped | exception)
      # The SIGINT handler can write a stopped verdict before the first
      # phase, and the first writePhase() runs inside the call whose catch
      # writes an exception verdict, so neither is sure to have more than
      # its verdict; a transcript or Gauntlet files are kept when present.
      ;;
```

In the header comment (lines 16-22), after "a setup void (null gauntlet) has phase.json and provenance.json, no gauntlet-agent directory and no transcript", add: "; a pre-check run (null gauntlet, a failed pre-phase check or error.stage checks) has the same as a setup void; a stopped run (error.stage stopped) and a runner exception (any other error.stage) need only their verdict.json".

- [ ] **Step 5: Run the fixture test to verify it passes**

Run: `bash evidence/2026-11-19-usability/test-archive-runs.sh`
Expected: `STATUS: PASSED`.

- [ ] **Step 6: Describe the shapes in the evidence README**

In `evidence/README.md` step 4, after the sentence ending "(`…141804Z-e3ae`, `…141804Z-35b5`) are the shape.", add:

```markdown
   quorum writes three more null-Gauntlet records. A run that failed or
   crashed in its pre-checks (`gauntlet` null, and `error` null with a failed
   pre-phase check record or `error.stage` `checks`) has what a setup void
   has. A stopped run (`error.stage` `stopped`) and a runner exception (any
   other `error.stage`) need only their `verdict.json`: either can be
   written before the first `phase.json`, and a transcript or Gauntlet files
   are kept when the run left them.
```

- [ ] **Step 7: Commit**

```bash
git add evidence/2026-11-19-usability/archive-runs.sh evidence/2026-11-19-usability/test-archive-runs.sh evidence/README.md
git commit -m "fix(usability-archive): accept stopped, pre-check and exception runs"
```

### Task 3: `skill-called` treats several arguments as alternatives

**Risk tier:** high — a check verb whose result feeds 32 scenarios' composed verdicts

**Depends on:** none

**Files:**
- Modify: `src/check/verbs.ts:137-152`
- Modify: `docs/scenario-authoring.md:432`
- Test: `test/check-transcript.test.ts` (after line 334)

**Interfaces:**
- Consumes: nothing from other tasks.
- Produces: `verbSkillCalled(calls: ToolCallView[], _empty: boolean, args: string[]): VerbResult`, signature unchanged.

**Mirror:** `test/check-transcript.test.ts:316-334`, the direct `verbSkillCalled` tests.

- [ ] **Step 1: Write the failing tests**

After the test `'skill-called: fail when skill never fired'`, add:

```ts
test('skill-called: several arguments are alternatives; the second matching passes', () => {
  const result = verbSkillCalled(
    [call('Skill', { skill: 'hyperpowers:writing-plans' })],
    false,
    ['superpowers:brainstorming', 'hyperpowers:writing-plans'],
  );
  expect(result.passed).toBe(true);
  expect(result.detail).toBe('Skill(hyperpowers:writing-plans) called 1 time(s)');
});

test('skill-called: no alternative matching fails and names them all', () => {
  const result = verbSkillCalled([call('Bash', { command: 'ls' })], false, [
    'superpowers:brainstorming',
    'superpowers:writing-plans',
  ]);
  expect(result.passed).toBe(false);
  expect(result.detail).toBe(
    'Skill(superpowers:brainstorming, superpowers:writing-plans) never called',
  );
});
```

- [ ] **Step 2: Run them to verify they fail**

Run: `bun test test/check-transcript.test.ts -t "skill-called"`
Expected: the "second matching passes" test FAILS (passed false: only the first argument is read); the "names them all" test FAILS on the detail.

- [ ] **Step 3: Implement**

Replace `verbSkillCalled` in `src/check/verbs.ts`:

```ts
// ---------------------------------------------------------------------------
// skill-called <skill> [<alias>...]
// Several arguments are alternatives: scenarios pass a skill's superpowers:
// and hyperpowers: names together, and either one loading counts.
// ---------------------------------------------------------------------------
export function verbSkillCalled(
  calls: ToolCallView[],
  _empty: boolean,
  args: string[],
): VerbResult {
  const skills = args.length > 0 ? args : [''];
  for (const skill of skills) {
    const dir = skill.includes(':')
      ? skill.slice(skill.lastIndexOf(':') + 1)
      : skill;
    const count = calls.filter((c) => isSkillInvocation(c, dir)).length;
    if (count > 0) {
      return { passed: true, detail: `Skill(${skill}) called ${count} time(s)` };
    }
  }
  return { passed: false, detail: `Skill(${skills.join(', ')}) never called` };
}
```

The old `// skill-called <skill>` banner above the function is replaced by the one in this block.

- [ ] **Step 4: Update the verb table**

In `docs/scenario-authoring.md` line 432, change the row to:

```markdown
| `skill-called` | `<skill> [<alias>...]` | Skill loaded (native `Skill`, shell read of `SKILL.md`, or normalized `Read` — `isSkillInvocation`). Several arguments are alternatives: it passes when any one was loaded, as in `superpowers:X hyperpowers:X`. |
```

- [ ] **Step 5: Run the checks**

Run:

```bash
bun test test/check-transcript.test.ts
bun run check
bun run quorum check
```

Expected: all pass. If biome reformats the new code, run `bun run format` and re-run `bun run check`.

- [ ] **Step 6: Commit**

```bash
git add src/check/verbs.ts test/check-transcript.test.ts docs/scenario-authoring.md
git commit -m "fix(check): skill-called passes when any of its arguments was loaded"
```

### Task 4: Scratch removal and two evidence notes

**Risk tier:** standard — no behavior, but four files: two deletions and two prose additions whose text is in this plan

**Depends on:** none

**Files:**
- Delete: `evidence/2026-11-19-usability/comm/todo-1-10.txt`, `evidence/2026-11-19-usability/comm/todo-11-20.txt`
- Modify: `evidence/2026-11-19-usability/README.md` (after paragraph 5, the Stage 1 attempts)
- Modify: `evidence/2026-11-19-usability/task-5-runs/probe.md` (end of "Step 5: outcome")

**Interfaces:**
- Consumes: nothing.
- Produces: nothing.

- [ ] **Step 1: Check nothing reads the scratch files**

Run: `git grep -n 'todo-1-10\|todo-11-20'`
Expected: no match outside the two files themselves. A match in `comm/campaign.sh` or `comm/run-comm.sh` means the files are inputs, not scratch: stop and report it.

- [ ] **Step 2: Remove them**

```bash
git rm -q evidence/2026-11-19-usability/comm/todo-1-10.txt evidence/2026-11-19-usability/comm/todo-11-20.txt
```

- [ ] **Step 3: Name the transcript-less run in the README**

In `evidence/2026-11-19-usability/README.md`, add this paragraph directly after the paragraph that begins "Stage 1 took four attempts.":

```markdown
One Stage 1 run has no transcript: control `brainstorming-router-escalates-b1-userid-param` p8 (`…20261120T201145Z-1839`, in `task-4-runs/control/`). quorum read it indeterminate at the `capture` stage ("no Claude transcript captured"), so its archived workspace holds no `home/.claude/projects` session file, unlike every other run with a Gauntlet result. `replacements.tsv` replaces it with r1 as an indeterminate.
```

- [ ] **Step 4: Record the polling decision in probe.md**

At the end of `task-5-runs/probe.md`'s "Step 5: outcome" section, add:

```markdown
The `fs.watch` result above (`EMFILE` in every sandboxed call) was answered
in the same change as the `nohup` fallback: when `fs.watch` fails,
`server.cjs` reads the screen directory every 250 ms (`SCREEN_POLL_MS`,
hyperpowers `4e024399`), often enough that a reader waiting half a second
sees a new screen announced.
```

- [ ] **Step 5: Check the diff and commit**

Run: `git diff --cached --stat` and `git diff`
Expected: two deletions, two prose additions, nothing else.

```bash
git add evidence/2026-11-19-usability/README.md evidence/2026-11-19-usability/task-5-runs/probe.md
git commit -m "docs(usability-evidence): drop comm scratch, name the transcript-less p8, record the polling decision"
```
