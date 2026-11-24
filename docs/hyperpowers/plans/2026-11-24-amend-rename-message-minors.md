# Amend Rename Message Minors Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use hyperpowers:subagent-driven-development (recommended) or hyperpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. A correction added during execution that alters one of the spec's decisions names it: `Correction (<date>), decision <N> (<title>):`.

**Spec:** none

**Goal:** Close the two Minors the Task 2 review of plan 2026-11-24-deferred-claim-minors left open: the `uchgwarn` check does not prove its node shim fired, and the amend refresh drops node's stderr when its last line is not a `rename: <code>` line.

**Architecture:** Plan 2026-11-24-deferred-claim-minors (commits c116e67f, ac4486a7, 8a05f63e on `deferred-claim-minors`, receipt `/Users/johnss51/.cache/hyperpowers/receipts/2026-11-24-deferred-claim-minors-63a01217-20261124T063038Z`) changed the amend refresh to keep only the last line of `hp_rename`'s stderr and strip `rename: ` from it. Its Task 2 reviewer left two Minors open, and its final reviewer agreed they could stay. Your human partner has now asked for both to be fixed. This plan adds two commits to the same branch.

Minor (a). The `uchgwarn` check in `tests/sdd/state/test-amend.sh:381-397` puts a `node` shim on `PATH` that prints `(node:1) Warning: a test warning` before running the real node, then asserts the message reads `failed (EPERM)`. That message is also what a run without the shim prints, so the check passes whether or not the shim ran. Task 1 makes the shim fire only for the refresh's own rename (its arguments end with `<plan path> <aside> rename codes`), has it create a marker file when it does, and adds two assertions: the marker exists, and the warning text is absent from `aw.err`. The second assertion is valid only because the shim is narrowed: the refresh captures that call's stderr, so after the fix the warning never reaches `aw.err`. (The Task 2 reviewer's suggestion, asserting the warning is present in `aw.err`, would fail every time for the same reason; the final reviewer showed this.) The check's name stays the same; its assertions only get stronger.

Minor (b). After `if ! rerr=$(hp_rename "$p" "$aside" rename codes 2>&1); then` (`sdd-state:2941`), the two lines at `sdd-state:2942-2943` keep the last line and turn any last line that does not start with `rename: ` into an empty string, which the message at `sdd-state:2955` prints as `unknown error`. That case is reached when node never runs the rename helper's `catch`: node is missing from `PATH` (bash prints `node: command not found`), or node dies first (a crash, a signal, an out-of-memory abort). In those cases node's or bash's own stderr is the only clue, and the message throws it away. Task 2 keeps all of the captured stderr in that case, with its line breaks replaced by `; ` so the message stays on one line. A last line that starts with `rename: ` still yields the code alone, so the `uchg`, `uchgwarn` and `dir` checks are unchanged. Empty stderr still prints `unknown error`. Measured on 2026-11-24 with `/Users/johnss51/.cache/hyperpowers/probe-minors/r2/exp.sh` under `/bin/bash` 3.2.57 and the PATH bash: a warning plus `rename: EPERM` gives `EPERM`; `rename: EPERM` gives `EPERM`; two lines `node: first line` and `node: second line` give `node: first line; node: second line`; `line 678: node: command not found` is kept as it is; empty gives `unknown error`.

**Tech Stack:** bash, node (already required), `skills/subagent-driven-development/scripts/sdd-state`, `tests/sdd/state/test-amend.sh`, `tests/docs/docs-check.sh`, `tests/shell-lint/test-lint-shell.sh`.

## Global Constraints

- Work lands on the integration branch `deferred-claim-minors`, at 8a05f63e plus this plan's commit. The branch merges into `main` after this plan finishes.
- No commit message, comment or file says or implies that an AI wrote it; no `Co-Authored-By` line; no dollar figures; no emojis.
- Never rename an existing check or weaken its assertion. A new check's name must match no existing check name: the uniqueness grep in each task runs before anything is added and must print nothing.
- Run every test command below outside the sandbox (`dangerouslyDisableSandbox: true`), in the foreground, with a 600000 ms timeout, one at a time. A state suite runs alone as `bash tests/sdd/state/test-<name>.sh`; an implementer never runs `tests/sdd/test-sdd-state.sh` (it runs all 17 state suites at once and takes over an hour). A suite that runs past the 600000 ms tool limit is not a failure: wait for it to finish and report its result.
- Line numbers below are as of 8a05f63e. An earlier task moves them; find the place by the quoted text, not the number.
- Every commit that changes `sdd-state` refreshes the `source-digest:` line of `docs/site/advanced/sdd-internals.md` and `docs/site/skills/subagent-driven-development.md`, the two pages whose `sources:` list names it. `bash tests/docs/docs-check.sh --digest <page>` prints the new value, and `bash tests/docs/docs-check.sh` must then print `docs-check: OK`. Before refreshing, read the sections of those pages that describe the behaviour the commit changes, and fix any sentence the change makes false. A commit that changes only `tests/` refreshes nothing.
- After each change to a script: `bash -n` on it, and `bash tests/shell-lint/test-lint-shell.sh` ends `All shell lint script tests passed`.
- Every comment line a task adds or rewrites in a script under `skills/` is at most 79 columns: `git diff -U0 -- skills | grep '^+[^+]' | awk 'length > 80'` prints no comment line (the `+` takes one column). The suites under `tests/sdd/state/` keep their own style, one comment line above each check whatever its length (for example `tests/sdd/state/test-amend.sh:380`).
- A behaviour test is run red first and the report quotes the failing line.
- **Merge-expected files:** `tests/sdd/state/test-amend.sh`

## Grounding

- The capture being fixed and the message it feeds: `skills/subagent-driven-development/scripts/sdd-state:2935-2958`.
- The rename helper and where it writes the code line: `skills/subagent-driven-development/scripts/sdd-common.sh:677-679` (`hp_rename`: `<prefix>: <code>` in its `catch`, then `process.exit`).
- The check Task 1 strengthens, with its shim, guarded on `chflags`: `tests/sdd/state/test-amend.sh:380-397` (`uchgwarn`).
- The check Task 2 mirrors, an EPERM rename refused because of the plan's user-immutable flag: `tests/sdd/state/test-amend.sh:371-379` (`uchg`).
- The amend helpers that pass extra environment through `env`, and the aside counter: `tests/sdd/state/test-amend.sh:257-268` (`aw_amend`, `aw_retry`) and `tests/sdd/state/test-amend.sh:293` (`aw_asides`).
- A marker file a test creates to prove a code path ran: `tests/sdd/state/test-amend.sh:263` and `:271` (`HYPERPOWERS_TEST_SEAM_MARK="$seam_aw"`, then `[ -f "$seam_aw" ]` in the assertion).
- Digest refresh in a fix commit: commit 8a05f63e (two `source-digest:` lines).

---

### Task 1: the uchgwarn check proves its shim fired

**Risk tier:** low — one file under `tests/`, and this task carries the complete replacement text; no script under `skills/` changes.

**Depends on:** none

**Files:**
- Modify: `tests/sdd/state/test-amend.sh:380-397` (the `uchgwarn` block: its comment, its shim, its assertion line)

**Interfaces:**
- Consumes: the helpers `aw_amend <label> [VAR=value...]`, `aw_retry <label>`, `aw_asides`, and the variables `$aw`, `$awt`, `$aw_jn`, `$wsaw`, `$seam_aw`, `$TEST_ROOT` of `tests/sdd/state/test-amend.sh`; the seam `HYPERPOWERS_TEST_WRITER_AT=amend-refresh-before-rename:uchg`.
- Produces: nothing other tasks use. Task 2 adds its own check after this block and reuses none of its files.

**Mirror:** `tests/sdd/state/test-amend.sh:263` and `:271`, a marker file created on the code path under test and asserted with `[ -f ... ]`.

- [ ] **Step 1: Write the stronger assertion first**

In the `uchgwarn` block, replace the assertion line (it starts `  if [ -f "$seam_aw" ] && [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [ -f "$awt/docs/plan.md" ] && [ "$(aw_asides)" = 0 ] && [ ! -e "$aw_jn" ] && grep -qF "renaming $awt/docs/plan.md failed (EPERM); the plan was left in place" "$TEST_ROOT/aw.err" && [ -f "$wsaw/amends/$n_aw" ]; then pass "a node warning on stderr stays out`) with:

```bash
  if [ -f "$seam_aw" ] && [ -f "$TEST_ROOT/aw-shim.fired" ] && [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [ -f "$awt/docs/plan.md" ] && [ "$(aw_asides)" = 0 ] && [ ! -e "$aw_jn" ] && grep -qF "renaming $awt/docs/plan.md failed (EPERM); the plan was left in place" "$TEST_ROOT/aw.err" && ! grep -qF "a test warning" "$TEST_ROOT/aw.err" && [ -f "$wsaw/amends/$n_aw" ]; then pass "a node warning on stderr stays out of the refresh's rename error message"; else fail "a node warning on stderr stays out of the refresh's rename error message (seam=$([ -f "$seam_aw" ] && echo 1 || echo 0) shim=$([ -f "$TEST_ROOT/aw-shim.fired" ] && echo 1 || echo 0) rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/aw.err"))"; fi
```

Leave the shim as it is for now.

- [ ] **Step 2: Run it red**

Run: `bash tests/sdd/state/test-amend.sh`
Expected: `[FAIL] a node warning on stderr stays out of the refresh's rename error message (seam=1 shim=0 rc=2: status=error: ...)`. The shim writes no marker yet, which is enough for the failure. (The current shim prints its warning for every `hp_rename` call in the run, so `aw.err` may also carry the warning from a call whose stderr is not captured; the narrowed shim in Step 3 removes that too.) Every other check passes. Quote the failing line in the report.

- [ ] **Step 3: Narrow the shim and have it leave a marker**

Replace the comment line above the block (it starts `# A warning node prints on stderr before hp_rename's code line stays out of the refresh's message`) with:

```bash
# A warning node prints on stderr before hp_rename's code line stays out of the refresh's message: the rename's error is still named by its code alone. The node shim on PATH prints one warning line and creates a marker only for the refresh's own rename (its arguments end with the plan path, the aside, "rename codes"), then runs the real node; the marker proves the shim ran, and the warning's absence from aw.err proves the refresh captured it.
```

Replace the shim's heredoc and the `mkdir` above it:

```bash
  mkdir -p "$TEST_ROOT/aw-shim"
  cat > "$TEST_ROOT/aw-shim/node" <<SHIM
#!/usr/bin/env bash
case "\$*" in *renameSync*) echo "(node:1) Warning: a test warning" >&2 ;; esac
exec "$(command -v node)" "\$@"
SHIM
```

with:

```bash
  mkdir -p "$TEST_ROOT/aw-shim"; rm -f "$TEST_ROOT/aw-shim.fired"
  cat > "$TEST_ROOT/aw-shim/node" <<SHIM
#!/usr/bin/env bash
case "\$*" in *renameSync*" $awt/docs/plan.md "*" rename codes") : > "$TEST_ROOT/aw-shim.fired"; echo "(node:1) Warning: a test warning" >&2 ;; esac
exec "$(command -v node)" "\$@"
SHIM
```

The heredoc delimiter stays unquoted: `$awt`, `$TEST_ROOT` and `$(command -v node)` expand when the test writes the shim, and `\$*` and `\$@` stay for the shim to expand. In the shim, `$*` is node's arguments joined by spaces: `-e`, the helper's script, the plan path, the aside path, `rename`, `codes`. The pattern matches only the call whose source is the plan path and whose last two arguments are `rename codes`, which is the refresh's rename and no other `hp_rename` call in the run.

- [ ] **Step 4: Run it green**

Run: `bash tests/sdd/state/test-amend.sh`
Expected: `[PASS] a node warning on stderr stays out of the refresh's rename error message`, and the suite ends with 0 failures.

- [ ] **Step 5: Show the check catches the bug it guards**

Temporarily revert the fix in `sdd-state`: replace the two lines after `if ! rerr=$(hp_rename "$p" "$aside" rename codes 2>&1); then`

```bash
    rerr=${rerr##*$'\n'}
    case "$rerr" in "rename: "*) rerr=${rerr#rename: } ;; *) rerr="" ;; esac
```

with the pre-fix line

```bash
    rerr=${rerr#rename: }
```

Run `bash tests/sdd/state/test-amend.sh` and confirm the `uchgwarn` check prints `[FAIL]` with `shim=1` (the message now carries the warning). Quote that line in the report. Then restore the two lines exactly as they were and confirm `git diff --quiet -- skills` exits 0 before going on.

- [ ] **Step 6: Syntax and lint**

Run each, one at a time:

```bash
bash -n tests/sdd/state/test-amend.sh
bash -n skills/subagent-driven-development/scripts/sdd-state
bash tests/shell-lint/test-lint-shell.sh
```

Expected: both `bash -n` calls print nothing and exit 0 (the second confirms Step 5's restore left `sdd-state` intact); lint ends `All shell lint script tests passed`.

- [ ] **Step 7: Commit**

```bash
git add tests/sdd/state/test-amend.sh
git commit -m "test(sdd-state): prove the uchgwarn shim fired and its warning was captured"
```

### Task 2: a rename failure without a code line keeps node's stderr

**Risk tier:** high — edits `sdd-state`'s amend refresh, which moves the user's plan file; only how one error message is built changes, and no outcome, return code or file operation does.

**Depends on:** Task 1

Task 1 edits the same block of `tests/sdd/state/test-amend.sh`, and this task inserts its check right after it.

**Files:**
- Modify: `skills/subagent-driven-development/scripts/sdd-state:2935-2943` (the comment above the aside rename and the two lines after it)
- Test: `tests/sdd/state/test-amend.sh` (one new check, directly after the `uchgwarn` block)
- Modify: `docs/site/advanced/sdd-internals.md` (`source-digest:` line)
- Modify: `docs/site/skills/subagent-driven-development.md` (`source-digest:` line)

**Interfaces:**
- Consumes: `hp_rename <src> <dest> rename codes`, which on a failure inside node writes `rename: <code>` to stderr as its last line and returns 2 or 4; the helpers `aw_amend <label> [VAR=value...]`, `aw_retry <label>`, `aw_asides`, and the variables `$aw`, `$awt`, `$aw_jn`, `$wsaw`, `$TEST_ROOT` of `tests/sdd/state/test-amend.sh`.
- Produces: nothing other tasks use. The message at `sdd-state:2955` becomes `renaming <plan> failed (<code>)` when the last stderr line is `rename: <code>`, `renaming <plan> failed (<all stderr lines joined by "; ">)` when it is anything else, and `renaming <plan> failed (unknown error)` when stderr is empty.

**Mirror:** `tests/sdd/state/test-amend.sh:371-379`, the `uchg` check: its assertions, its `aw_retry`. This check needs no `chflags`: the shim fails the rename itself.

- [ ] **Step 1: Confirm the check name is new**

Run: `grep -rnF "a rename that fails before node names its code keeps node's stderr in the message" tests/`
Expected: no output.

- [ ] **Step 2: Write the failing check**

Insert directly after the `fi` that closes the `uchgwarn` block's `if command -v chflags` (the line after `echo "  [SKIP] a node warning on stderr stays out of the refresh's rename error message: chflags is not available"`):

```bash
# A rename that fails before node writes its code line (node missing from PATH, or dying first) is named with what was written on stderr instead, its lines joined by "; ", so the cause is not lost. The node shim on PATH stands in for that node: for the refresh's own rename it creates a marker, writes two lines and exits 3 without renaming; every other call runs the real node.
mkdir -p "$TEST_ROOT/aw-crash"; rm -f "$TEST_ROOT/aw-crash.fired"
cat > "$TEST_ROOT/aw-crash/node" <<SHIM
#!/usr/bin/env bash
case "\$*" in *renameSync*" $awt/docs/plan.md "*" rename codes") : > "$TEST_ROOT/aw-crash.fired"; printf 'node: first line\nnode: second line\n' >&2; exit 3 ;; esac
exec "$(command -v node)" "\$@"
SHIM
chmod +x "$TEST_ROOT/aw-crash/node"
aw_amend crash "PATH=$TEST_ROOT/aw-crash:$PATH"
n_aw=$(git -C "$aw" hash-object "$TEST_ROOT/aw.crash")
if [ -f "$TEST_ROOT/aw-crash.fired" ] && [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [ -f "$awt/docs/plan.md" ] && [ "$(aw_asides)" = 0 ] && [ ! -e "$aw_jn" ] && grep -qF "renaming $awt/docs/plan.md failed (node: first line; node: second line); the plan was left in place" "$TEST_ROOT/aw.err" && ! grep -qF "remove or rename" "$TEST_ROOT/aw.err" && [ -f "$wsaw/amends/$n_aw" ]; then pass "a rename that fails before node names its code keeps node's stderr in the message"; else fail "a rename that fails before node names its code keeps node's stderr in the message (shim=$([ -f "$TEST_ROOT/aw-crash.fired" ] && echo 1 || echo 0) rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/aw.err"))"; fi
aw_retry crash
[ "$rc" -eq 0 ] && [ "${out##* }" = "already=1" ] || fail "precondition: the retry without the shim finished the amendment (rc=$rc: $out)"
```

The heredoc delimiter is unquoted for the same reason as in the `uchgwarn` shim. `aw_retry` runs without the shim, so the retry renames normally and finishes the amendment; the precondition line mirrors `tests/sdd/state/test-amend.sh:290`.

- [ ] **Step 3: Run it red**

Run: `bash tests/sdd/state/test-amend.sh`
Expected: `[FAIL] a rename that fails before node names its code keeps node's stderr in the message (shim=1 rc=2: status=error: ...renaming .../docs/plan.md failed (unknown error); the plan was left in place...)`. Every other check passes, including the new precondition. Quote the failing line in the report.

- [ ] **Step 4: Keep all of stderr when there is no code line**

In `sdd-state`, replace the end of the comment above the rename:

```bash
  # file of that name. With codes it names the error code of every failure,
  # on the last line it writes; node may print a warning before it, so only
  # that line is kept.
```

with:

```bash
  # file of that name. With codes it names the error code of every failure,
  # on the last line it writes; node may print a warning before it, so only
  # that line is kept. A last line without the prefix means node failed
  # before its catch ran (missing, or killed), so all of stderr is kept, on
  # one line.
```

and replace the two lines after `if ! rerr=$(hp_rename "$p" "$aside" rename codes 2>&1); then`:

```bash
    rerr=${rerr##*$'\n'}
    case "$rerr" in "rename: "*) rerr=${rerr#rename: } ;; *) rerr="" ;; esac
```

with:

```bash
    case "${rerr##*$'\n'}" in
      "rename: "*) rerr=${rerr##*$'\n'}; rerr=${rerr#rename: } ;;
      *) rerr=${rerr//$'\n'/; } ;;
    esac
```

Leave the `if` line and the message line as they are.

- [ ] **Step 5: Run it green and check the rest**

Run each, one at a time:

```bash
bash -n skills/subagent-driven-development/scripts/sdd-state
bash -n tests/sdd/state/test-amend.sh
bash tests/sdd/state/test-amend.sh
bash tests/shell-lint/test-lint-shell.sh
git diff -U0 -- skills | grep '^+[^+]' | awk 'length > 80'
```

Expected: both `bash -n` calls print nothing and exit 0; the new check prints `[PASS]`; `test-amend.sh` ends with 0 failures, including the `uchg` check (code line alone), the `uchgwarn` check (warning, then code line) and the `dir` check (an rc 4 refusal, whose message names the aside); lint ends `All shell lint script tests passed`; the width command prints no comment line.

- [ ] **Step 6: Refresh the digests**

```bash
bash tests/docs/docs-check.sh --digest docs/site/advanced/sdd-internals.md
bash tests/docs/docs-check.sh --digest docs/site/skills/subagent-driven-development.md
```

Read the amend paragraphs of both pages (`grep -n "amend" docs/site/advanced/sdd-internals.md docs/site/skills/subagent-driven-development.md`). Neither quotes the rename error message, so no prose changes unless a sentence is now false. Put each printed digest on its page's `source-digest:` line. Then `bash tests/docs/docs-check.sh` prints `docs-check: OK`.

- [ ] **Step 7: Commit**

```bash
git add skills/subagent-driven-development/scripts/sdd-state tests/sdd/state/test-amend.sh docs/site/advanced/sdd-internals.md docs/site/skills/subagent-driven-development.md
git commit -m "fix(sdd-state): keep node's stderr when an amend rename fails without a code line"
```
