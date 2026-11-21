# Tracked-Job Post-Barrier Stop and Bounded-Wait Oracle Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use hyperpowers:subagent-driven-development (recommended) or hyperpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. A correction added during execution that alters one of the spec's decisions names it: `Correction (<date>), decision <N> (<title>):`.

**Spec:** none

Correction (2026-11-20): Task 1's reclassification keys on a `cancelled` acknowledgement that the command's pre-exec test writes, not on the standing `stop-request` described below. The Codex task-gate round 1 found that the stop-request key misclassifies a natural 97 that has a concurrent stop; the fix is 12f95a2e. Task 2 Step 4 runs each spelling mutant up to 3 times rather than once, which is the human partner's decision, because a one-second wait requests no sleep in about 20% of runs.

**Goal:** A stop that the launching command catches in its own pre-exec test is recorded as a stop, whenever it lands (Task 1). The bounded-wait check fails on every way of spelling a sleep that its sum cannot read (Task 2).

**Architecture:** `tracked-job run` releases the command through a FIFO barrier. The command's last act before `exec` is `if [ -e "$0/stop-request" ]; then exit 97; fi` (`tracked-job:339`). `tracked-job stop` writes `stop-request` and sends no signal (`tracked-job:595`).

The defect:
- Suppose the request lands after the barrier loop's last stop test (`tracked-job:381`), or between the supervision loop's stop test (`:403`) and its next `alive` check.
- The command can then find the request and exit 97 before the supervisor looks again.
- Bash reaps the child as soon as it exits, so `alive` (`kill -0`) reports it gone. The supervision loop at `:401` never runs `stop_group`, and `RUN_STOPPED` stays 0.
- `finish_run` records `state=exited code=97`, and the ledger gets `exited code=97`. Meanwhile `tracked-job stop` prints `status=stopped`.

The fix is one line in `cmd_run`. After the supervisor reaps the command, an exit of 97 with `stop-request` present and no stop of its own sets `RUN_STOPPED=1` before `finish_run`. A test-only hold seam, `HYPERPOWERS_TEST_HOLD_AFTER_BARRIER`, lets a new check place the stop in that gap deterministically. It sits between the barrier and the supervision loop and mirrors `HYPERPOWERS_TEST_HOLD_BEFORE_BARRIER`. A new env-shim mode stands in for the command's pre-exec test.

The fix deliberately covers exit 97 only. A command that finishes on its own with any other code while a file-only stop lands keeps its own exit in the record. That case is already recorded correctly, and this plan leaves it alone.

Task 2 answers the review sweep of 2026-11-20. Event 20261120T055133Z-30957-15138 covers the previous plan's Task 2, 8d53bcee..99fccb99. Its review is in `/Users/johnss51/.cache/hyperpowers/codex-review/193a951fd4f675975a919be372c5015a95aa0491/run-CwqXOcTz`, and it closed blocking with three high findings against the bounded-wait check, now at `tests/sdd/test-tracked-job.sh:383-389`:
- That check proves `tracked-job wait --max-ms 1000` honours its bound by summing the sleeps the wait requests. It reads them through a `sleep` shim on PATH, which logs `$*`, and `awk` sums the first field.
- `sleep -- 10` is logged as `-- 10` and sums to 0.
- `sleep 0.1m` sums to 0.1 although it sleeps 6 s.
- `/bin/sleep 10` never reaches the shim.

Each of those passes the check while sleeping 10 s, under the 30 s wall-clock bound. Task 2 makes the shim fail closed:
- It logs `bad <argv>` for anything but exactly one plain decimal number of seconds, and the check requires no `bad` line.
- A precondition requires `tracked-job` and `sdd-common.sh` to request every sleep by bare name, so that it resolves through PATH to the shim.

Each spelling then fails, shown by a mutant per spelling.

**Tech Stack:** bash, `skills/subagent-driven-development/scripts/tracked-job`, `tests/sdd/test-tracked-job.sh`, node (already required by the suite), `tests/docs/docs-check.sh`.

## Global Constraints

- Work lands on the integration branch `state-suite-trim-split`, on top of 49e96818 plus this plan's commit. The branch merges into `main` after this plan finishes.
- Never rename an existing check or weaken its assertion. A new check's name must match no existing check name: grep `tests/` for it before you commit.
- Precondition guards have the form `<condition> || fail "precondition: <what>"`, on one line, never inside `( ... )`, and print no pass.
- A wait in a test polls for a state, with a `$SECONDS`-based ceiling of `$WAIT_CEILING_S` (120 s), and fails only when the state never arrives. Do not add a wall-clock bound under 30 s, or a fixed `sleep` that stands in for a state.
- Test shims use `#!/usr/bin/env bash`, never `#!/bin/sh`. On this host a `/bin/sh` start intermittently takes seconds under load.
- `tests/sdd/test-tracked-job.sh` must run outside the sandbox (`dangerouslyDisableSandbox: true`). In the sandbox `ps` is denied and it skips cases or fails. It takes about 4 min unloaded and about 8 min under the CPU burst below. Run it in the foreground with a 600000 ms timeout.
- The CPU burst script is `/Users/johnss51/.cache/hyperpowers/state-suite-followup/timing/cpuburst.sh`, sha256 `4451187e2f5266a6632d8655228f73ecfd897681efbdadecce8f72a6594c6138`. Check it with `shasum -a 256` before use, and stop with BLOCKED if the hash differs.
- The commit stages only this task's files, has no attribution or `Co-Authored-By` line, and passes `git diff --cached | python3 ~/.claude/scripts/realval-scan.py` with `hits: 0`.
- A change under a path that a `docs/site/` page lists in its `sources:` front matter makes that page's `source-digest:` stale. The task re-reads those pages and refreshes their digests in its own commit.
- Do not run `bash tests/run-offline.sh` inside the task (about 25 min). It runs once, at the final acceptance.
- `<scratch>` means `/Users/johnss51/.cache/hyperpowers/fix-race-2026-11-20/run/task-<N>/`, created by the task's implementer. Logs go there, never under `/tmp` or in the repository.
- **Merge-expected files:** none

## Grounding

- Existing launch hold seam: `skills/subagent-driven-development/scripts/tracked-job:346-350` (`HYPERPOWERS_TEST_HOLD_BEFORE_BARRIER`, a `$SECONDS`-bounded poll for a file).
- Supervisor run flags and the terminal state choice: `tracked-job:208` (`RUN_STOPPED=0`), `:219` (`stop_group` sets `RUN_STOPPED=1`), `:229-235` (`finish_run` records `stopped` when `RUN_STOPPED` is 1).
- The conclusion this plan changes: `tracked-job:398-411` (barrier removal, supervision trap and loop, `wait`, the finish trap, `finish_run`).
- An env shim standing in for the child: `tests/sdd/test-tracked-job.sh:198-207`. The child is `exec env TRACKED_JOB_DIR=... bash -c ...`, so `env` on the supervisor's PATH replaces it.
- A launch run in the background with its rc renamed into place: `tests/sdd/test-tracked-job.sh:213-214` (`jd`).
- A stop-path check that asserts the job ended stopped and the command never ran: `tests/sdd/test-tracked-job.sh:245-253` (`jxb`).
- Wait helpers: `tests/sdd/test-tracked-job.sh:42-47` (`wait_meta`, `wait_file`, `wait_gone`).
- A ledger-line assertion: `tests/sdd/test-tracked-job.sh:539` (`grep -c "^job s1 .*: survivors stopped jobdir=$j15\$"`).
- Naming and error handling: none needed. The change adds no function and no error path.

## Residuals closed without code

- The final re-review's open Minor (j15's stranger `sleep 300` "is never killed and can outlive the suite by up to 300 s") is incorrect.
  - The stranger is a member of j15's process group: it is started in the background by the job's non-interactive `bash -c`, which has job control off.
  - `tests/sdd/test-tracked-job.sh:660`, `kill -KILL -- "-$(meta "$j15" pgid)"`, runs after the ps-only block whatever `HAVE_PS` is, and has done so since bd484d83 (2026-10-25). So the stranger lives only until line 660 of the same suite.
  - Evidence: `/Users/johnss51/.cache/hyperpowers/fix-race-2026-11-20/grp-check.sh` (sha256 `2806bac2c68a2e8abc507aa92971e84e7abd776e94ec8cf7fc141c251f51c10e`) mimics the launch and the command. Its output: the stranger was alive before the group kill and gone after it.

## Assumption checked before planning

- Assumption: a supervisor held in a `sleep 0.1` poll reaps its exited background child, so an outside `kill -0` sees the child gone while the supervisor is still held, and the supervisor's later `wait` returns the child's 97.
  - `/Users/johnss51/.cache/hyperpowers/fix-race-2026-11-20/reap-check.sh` checks this. Its output: "observer: child vanished (reaped) while parent held", "parent: child gone at release", "parent: wait returned 97".
  - Task 1's check relies on this: `wait_gone` on the command's pid before releasing the hold.

---

### Task 1: Record a stop the command catches after the barrier as a stop

**Risk tier:** high — changes the terminal state that tracked-job's supervisor writes (a durable record the stop guard and `tracked-job wait` trust), in the code that races `tracked-job stop`.

**Depends on:** none

**Files:**
- Modify: `skills/subagent-driven-development/scripts/tracked-job:398-411` (`cmd_run`: the new hold seam after `rm -f "$dir/go"`, the reclassification after `trap '' TERM INT HUP`)
- Test: `tests/sdd/test-tracked-job.sh:198-207` (env shim: new `cancel` mode), and two new checks inserted after the `jy` block (which ends at line 268, before the `# the finish window` comment)
- Modify: each `docs/site/` page that `bash tests/docs/docs-check.sh` reports stale after the script change. Expected: `docs/site/advanced/sdd-internals.md` and `docs/site/skills/subagent-driven-development.md`, whose `sources:` include `skills/subagent-driven-development`. Change the `source-digest:` line only, unless the page's prose about `tracked-job` is wrong. No page describes the 97 exit today.

**Interfaces:**
- Consumes: nothing from other tasks.
- Produces:
  - Environment variable `HYPERPOWERS_TEST_HOLD_AFTER_BARRIER=<path>`, test-only. After it removes the barrier FIFO and before it installs the supervision trap, the supervisor polls every 0.1 s until `<path>` exists, for at most 120 s.
  - Env-shim mode `TJ_TEST_ENV_MODE=cancel` with `TJ_TEST_CHILD_READ=<path>`, in the test file only.

**Mirror:** `tracked-job:346-350` for the seam. `tests/sdd/test-tracked-job.sh:245-253` for the check's assertion shape.

- [ ] **Step 1: Add the hold seam to `cmd_run`**

In `skills/subagent-driven-development/scripts/tracked-job`, insert these lines directly after the line `  rm -f "$dir/go"` (currently line 398) and before `  trap 'stop_group' TERM INT HUP`. `end` is already declared local in `cmd_run`.

```bash
  # Test seam: hold the supervisor past the barrier and before the supervision
  # loop's first look, so a test can make the command conclude in that gap.
  if [ -n "${HYPERPOWERS_TEST_HOLD_AFTER_BARRIER:-}" ]; then
    end=$((SECONDS + 120)); while [ "$SECONDS" -lt "$end" ] && [ ! -e "$HYPERPOWERS_TEST_HOLD_AFTER_BARRIER" ]; do sleep 0.1; done
  fi
```

The seam is inert unless the variable is set. It is in place before the test, so the test's first run (Step 3) fails on the defect itself and not on a missing hold.

- [ ] **Step 2: Add the env-shim mode and the two failing checks**

In `tests/sdd/test-tracked-job.sh`, replace the env shim's comment and heredoc (currently lines 198-207, from `# The launch barrier: the supervisor releases the command through a FIFO the` through `chmod +x "$envshim/env"`) with the block below. The `late`, `die` and `hang` modes keep their exact behavior. Only the layout changes, so the new mode fits.

```bash
# The launch barrier: the supervisor releases the command through a FIFO the
# child must open first. An env shim on the supervisor's PATH stands in for a
# slow process start (the child is `exec env TRACKED_JOB_DIR=... bash -c ...`).
# Its cancel mode stands in for the command's own test before exec: it takes
# the barrier, then exits 97 once the job's stop-request exists, as that test
# does on finding one.
envshim="$TEST_ROOT/envshim"; mkdir -p "$envshim"
cat > "$envshim/env" <<'SHIM'
#!/usr/bin/env bash
case "$1" in
  TRACKED_JOB_DIR=*)
    case "${TJ_TEST_ENV_MODE:-}" in
      late) /bin/sleep 7 ;;
      die) [ -z "${TJ_TEST_CHILD_DIED:-}" ] || : > "$TJ_TEST_CHILD_DIED"; exit 1 ;;
      hang) /bin/sleep 120 ;;
      cancel)
        d=${1#TRACKED_JOB_DIR=}
        exec 3< "$d/go"; read -r _ <&3; : > "$TJ_TEST_CHILD_READ"
        end=$((SECONDS + 120)); while [ "$SECONDS" -lt "$end" ] && [ ! -e "$d/stop-request" ]; do /bin/sleep 0.1; done
        exit 97 ;;
    esac ;;
esac
exec /usr/bin/env "$@"
SHIM
chmod +x "$envshim/env"
```

Then insert this block after the `jy` block's closing `fi` (currently line 268) and before the comment line `# the finish window: the command is already gone, so a signal must not cost the`:

```bash
# A stop that lands after the barrier loop's last test reaches the command
# first: its own test before exec finds the stop-request and exits 97, and the
# command never runs. When that exit comes before the supervision loop's first
# look, the supervisor has swept nothing, so it has to read the 97 and the
# standing request as the stop they are. The cancel shim takes the barrier and
# waits for the request; the post-barrier hold keeps the supervisor out of the
# supervision loop until the command has gone and been reaped.
jz=$(newjob stop-after-barrier)
( PATH="$envshim:$PATH" TJ_TEST_ENV_MODE=cancel TJ_TEST_CHILD_READ="$TEST_ROOT/read-z" HYPERPOWERS_TEST_HOLD_AFTER_BARRIER="$TEST_ROOT/release-z" tj run "$jz" -- bash -c 'echo ran > stopz-ran.txt' >/dev/null 2>&1 ) &
if ! wait_meta "$jz" run_pid || ! wait_file "$TEST_ROOT/read-z"; then fail "a stop the command catches after the barrier ends the job stopped and the command never runs (the shim never took the barrier: $(launch_why "$jz"))"
else
  # The supervisor removes the barrier FIFO just before the post-barrier hold,
  # so the FIFO's absence means it has left the barrier loop.
  end=$((SECONDS + WAIT_CEILING_S)); while [ -e "$jz/go" ] && [ "$SECONDS" -lt "$end" ]; do sleep 0.1; done
  [ ! -e "$jz/go" ] || fail "precondition: the supervisor left the barrier loop before the stop"
  ( TRACKED_JOB_STOP_WAIT_S=$WAIT_CEILING_S tj stop "$jz" > "$TEST_ROOT/jz.out" 2>&1; echo $? > "$TEST_ROOT/jz.rc.tmp"; mv "$TEST_ROOT/jz.rc.tmp" "$TEST_ROOT/jz.rc" ) &
  wait_gone "$(meta "$jz" pid)" || fail "precondition: the command exited on the stop-request while the supervisor was held"
  [ ! -e "$jz/exit" ] || fail "precondition: the supervisor was still held when the command had gone"
  touch "$TEST_ROOT/release-z"; wait_file "$TEST_ROOT/jz.rc"
  out=$(cat "$TEST_ROOT/jz.out" 2>/dev/null); rc=$(cat "$TEST_ROOT/jz.rc" 2>/dev/null)
  if [ "$rc" = 0 ] && [ "$out" = "status=stopped" ] && [ "$(meta "$jz" state)" = stopped ] && [ "$(cat "$jz/exit" 2>/dev/null)" = 97 ] && [ "$(grep -c "^job s1 .*: stop-after-barrier stopped jobdir=$jz\$" "$ws/progress.md")" = 1 ] && [ ! -e "$repo/stopz-ran.txt" ]; then pass "a stop the command catches after the barrier ends the job stopped and the command never runs"; else fail "a stop the command catches after the barrier ends the job stopped and the command never runs (rc=$rc: $out, $(launch_why "$jz"), exit=$(cat "$jz/exit" 2>/dev/null), ledger=$(grep -c "jobdir=$jz\$" "$ws/progress.md"), ran=$([ -e "$repo/stopz-ran.txt" ] && echo yes || echo no))"; fi
fi
# Exit 97 alone is not a stop: with no stop-request, a command's own 97 is
# recorded as the exit it is.
j97=$(newjob own-97)
tj run "$j97" -- bash -c 'exit 97' >/dev/null 2>&1
out=$(tj wait "$j97" --max-ms 120000); rc=$?
if [ "$rc" -eq 1 ] && [ "$out" = "status=exited code=97" ] && [ "$(meta "$j97" state)" = exited ] && [ "$(grep -c "^job s1 .*: own-97 exited code=97 jobdir=$j97\$" "$ws/progress.md")" = 1 ]; then pass "a command that exits 97 with no stop requested is recorded as an exit, not a stop"; else fail "a command that exits 97 with no stop requested is recorded as an exit, not a stop (rc=$rc: $out, state=$(meta "$j97" state))"; fi
```

Before you go on, check that neither new name exists elsewhere. Each of these must print nothing but the new lines in `tests/sdd/test-tracked-job.sh`:

```bash
grep -rn "a stop the command catches after the barrier" tests/
grep -rn "a command that exits 97 with no stop requested" tests/
```

- [ ] **Step 3: Run the suite and verify the first new check fails**

Run, unsandboxed, in the foreground with a 600000 ms timeout:

```bash
mkdir -p /Users/johnss51/.cache/hyperpowers/fix-race-2026-11-20/run/task-1
bash tests/sdd/test-tracked-job.sh > /Users/johnss51/.cache/hyperpowers/fix-race-2026-11-20/run/task-1/red.log 2>&1; echo "exit $?"
grep -E '^\s+\[(FAIL|SKIP)\]|precondition|STATUS' /Users/johnss51/.cache/hyperpowers/fix-race-2026-11-20/run/task-1/red.log
```

Expected:
- a non-zero exit;
- exactly one `[FAIL]` line, `a stop the command catches after the barrier ends the job stopped and the command never runs`, with `rc=0: status=stopped, state=exited` and `exit=97` in its parenthesis;
- no `precondition:` line;
- `a command that exits 97 with no stop requested is recorded as an exit, not a stop` passes.

Any other result means the test does not reproduce the defect. Stop and report it with the log.

- [ ] **Step 4: Record the 97 as the stop it is**

In `skills/subagent-driven-development/scripts/tracked-job`, insert these lines directly after `  trap '' TERM INT HUP` and before `  finish_run "$code"` at the end of `cmd_run` (currently lines 410-411):

```bash
  # The command's last test before exec exits 97 on a standing stop-request,
  # without running. The stop subcommand writes that file with no signal, and
  # one that lands after the barrier loop's last test, or between the
  # supervision loop's test and its next look, can reach the command first:
  # the command is gone before the supervisor sweeps, and nothing above marked
  # the job stopped. A 97 with the request standing is that stop.
  if [ "$code" -eq 97 ] && [ "$RUN_STOPPED" -eq 0 ] && [ -e "$dir/stop-request" ]; then RUN_STOPPED=1; fi
```

- [ ] **Step 5: Run the suite and verify it passes**

Run, unsandboxed, in the foreground with a 600000 ms timeout:

```bash
bash tests/sdd/test-tracked-job.sh > /Users/johnss51/.cache/hyperpowers/fix-race-2026-11-20/run/task-1/green.log 2>&1; echo "exit $?"
grep -E '^\s+\[(FAIL|SKIP)\]|precondition|STATUS' /Users/johnss51/.cache/hyperpowers/fix-race-2026-11-20/run/task-1/green.log
```

Expected: `exit 0`, `STATUS: PASSED (0 skipped)`, and no `[FAIL]`, `[SKIP]` or `precondition:` line. Both new checks print `[PASS]`.

- [ ] **Step 6: Run the suite once under load**

Check the burst script's hash first (see Global Constraints). Then run, unsandboxed, in the foreground with a 600000 ms timeout:

```bash
bash /Users/johnss51/.cache/hyperpowers/state-suite-followup/timing/cpuburst.sh 14 240 bash tests/sdd/test-tracked-job.sh > /Users/johnss51/.cache/hyperpowers/fix-race-2026-11-20/run/task-1/loaded.log 2>&1; echo "exit $?"
grep -E '^\s+\[(FAIL|SKIP)\]|precondition|STATUS|cpuburst' /Users/johnss51/.cache/hyperpowers/fix-race-2026-11-20/run/task-1/loaded.log
```

Expected: `exit 0` and `STATUS: PASSED (0 skipped)`. A failure here is a finding to report, with the log. Do not retry it away.

- [ ] **Step 7: Refresh the docs pages the script change made stale**

```bash
bash tests/docs/docs-check.sh 2>&1 | grep -E 'FAIL|PASS|ok' | head -20
```

For each page reported with a stale digest, re-read what it says about `tracked-job`, launch, stop and cancellation. Fix any sentence the change makes wrong; none is expected. Then print the new digest and write it into the page's `source-digest:` line:

```bash
bash tests/docs/docs-check.sh --digest docs/site/advanced/sdd-internals.md
bash tests/docs/docs-check.sh --digest docs/site/skills/subagent-driven-development.md
```

Re-run `bash tests/docs/docs-check.sh` and expect exit 0.

- [ ] **Step 8: Commit**

```bash
git add skills/subagent-driven-development/scripts/tracked-job tests/sdd/test-tracked-job.sh docs/site/advanced/sdd-internals.md docs/site/skills/subagent-driven-development.md
git diff --cached --stat
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
git commit -m "fix(tracked-job): record a stop the command catches after the barrier as a stop"
```

Stage exactly the pages Step 7 changed. The scan must print `hits: 0`. The message has no attribution or `Co-Authored-By` line.

### Task 2: Make the bounded-wait check fail closed on sleeps its sum cannot read

**Risk tier:** standard — a test-only change in one file. It repairs an oracle that a Codex review found it could get past, and its proof needs three product mutants.

**Depends on:** Task 1

**Files:**
- Test: `tests/sdd/test-tracked-job.sh`, the `j10` block. At 49e96818 the lines that change are 380-389: from the comment line `  # runs on this path. The check detects a longer-sleep regression only when the` through the line that starts `  if [ "$rc" -eq 3 ] && [ "$out" = "status=running" ]`. Task 1 inserts lines above them, so locate them by that text and not by number.

**Interfaces:**
- Consumes: nothing from Task 1. It depends on Task 1 only because both tasks edit this file.
- Produces: nothing.

**Mirror:** the barrier sleep shim at `tests/sdd/test-tracked-job.sh:232-243`, which is a quoted heredoc whose shim reads its paths from `TJ_TEST_*` variables set on the command line. The guard at `tests/sdd/test-tracked-job.sh:162` gives the precondition form.

Each mutant in this task edits exactly one line of `skills/subagent-driven-development/scripts/tracked-job`: the `    sleep 1` that directly follows the `    fi` closing `if [ "$now" -ge "$deadline" ]; then` in `cmd_wait` (line 487 at 49e96818). That is the wait loop's per-pass sleep. Make the mutant with the Edit tool. Save it with `git diff -- skills/subagent-driven-development/scripts/tracked-job > <scratch>/<name>.diff`, and after the run take it back out with `git apply -R <scratch>/<name>.diff`. Then confirm `git diff --quiet -- skills/` exits 0. Never use `git checkout --` or `git restore`.

- [ ] **Step 1: Show the gap in the current check**

Make the mutant `mut-dashdash`: change that line to `    sleep -- 1`. macOS `/bin/sleep` accepts `--`, so the wait behaves as before. Run, unsandboxed, in the foreground with a 600000 ms timeout:

```bash
mkdir -p /Users/johnss51/.cache/hyperpowers/fix-race-2026-11-20/run/task-2
git diff -- skills/subagent-driven-development/scripts/tracked-job > /Users/johnss51/.cache/hyperpowers/fix-race-2026-11-20/run/task-2/mut-dashdash.diff
bash tests/sdd/test-tracked-job.sh > /Users/johnss51/.cache/hyperpowers/fix-race-2026-11-20/run/task-2/gap-dashdash.log 2>&1; echo "exit $?"
grep -E 'wait returns running within its bound|^\s+\[FAIL\]|STATUS' /Users/johnss51/.cache/hyperpowers/fix-race-2026-11-20/run/task-2/gap-dashdash.log
git apply -R /Users/johnss51/.cache/hyperpowers/fix-race-2026-11-20/run/task-2/mut-dashdash.diff
git diff --quiet -- skills/; echo "clean $?"
```

Expected: `[PASS] wait returns running within its bound while the command runs`, which is the gap, and `clean 0`. If that check fails here, stop and report it: the mutant would not prove anything.

- [ ] **Step 2: Make the shim fail closed and add the precondition**

In the `j10` block, replace these lines (exact text at 49e96818):

```bash
  # runs on this path. The check detects a longer-sleep regression only when the
  # first wait pass beats the 1 s deadline, and it cannot false-fail; `ended=0`
  # and the 30 s bound still enforce the limit.
  mkdir -p "$TEST_ROOT/sleepshim"; : > "$TEST_ROOT/sleep.log"
  printf '#!/usr/bin/env bash\necho "$*" >> "%s/sleep.log"\nexec /bin/sleep "$@"\n' "$TEST_ROOT" > "$TEST_ROOT/sleepshim/sleep"
  chmod +x "$TEST_ROOT/sleepshim/sleep"
  t0=$SECONDS; out=$(PATH="$TEST_ROOT/sleepshim:$PATH" tj wait "$j10" --max-ms 1000); rc=$?; t1=$SECONDS
  sleepsum=$(awk '{ s += $1 } END { print s + 0 }' "$TEST_ROOT/sleep.log")
  if [ -e "$j10/exit" ]; then ended=1; else ended=0; fi
  if [ "$rc" -eq 3 ] && [ "$out" = "status=running" ] && [ "$ended" = 0 ] && [ $((t1 - t0)) -le 30 ] && [ "$(awk -v s="$sleepsum" 'BEGIN { print (s <= 2) }')" = 1 ]; then pass "wait returns running within its bound while the command runs"; else fail "wait returns running within its bound while the command runs (rc=$rc: $out, ended before the release=$ended, $((t1 - t0))s, requested sleep=${sleepsum}s, at most 2s allowed)"; fi
```

with:

```bash
  # runs on this path. The check detects a longer-sleep regression only when the
  # first wait pass beats the 1 s deadline, and it cannot false-fail; `ended=0`
  # and the 30 s bound still enforce the limit.
  # The sum can read only one plain number of seconds per call, so the shim logs
  # any other argument list (`-- 10`, `0.1m`, two operands) as bad, and a bad
  # line fails the check. The shim sees only the sleeps that resolve through
  # PATH, so the precondition requires both scripts to name sleep without a path.
  ! grep -nE '[^[:space:]"]*/sleep([[:space:]"]|$)' "$TJ" "$LIB" || fail "precondition: tracked-job and sdd-common.sh request every sleep by bare name, so the shim sees it"
  mkdir -p "$TEST_ROOT/sleepshim"; : > "$TEST_ROOT/sleep.log"
  cat > "$TEST_ROOT/sleepshim/sleep" <<'SHIM'
#!/usr/bin/env bash
re='^[0-9]+([.][0-9]+)?$'
if [ "$#" -eq 1 ] && [[ "$1" =~ $re ]]; then echo "$1"; else echo "bad $*"; fi >> "$TJ_TEST_SLEEP_LOG"
exec /bin/sleep "$@"
SHIM
  chmod +x "$TEST_ROOT/sleepshim/sleep"
  t0=$SECONDS; out=$(PATH="$TEST_ROOT/sleepshim:$PATH" TJ_TEST_SLEEP_LOG="$TEST_ROOT/sleep.log" tj wait "$j10" --max-ms 1000); rc=$?; t1=$SECONDS
  sleepsum=$(awk '{ s += $1 } END { print s + 0 }' "$TEST_ROOT/sleep.log")
  badsleeps=$(grep '^bad' "$TEST_ROOT/sleep.log" | tr '\n' ';')
  if [ -e "$j10/exit" ]; then ended=1; else ended=0; fi
  if [ "$rc" -eq 3 ] && [ "$out" = "status=running" ] && [ "$ended" = 0 ] && [ $((t1 - t0)) -le 30 ] && [ -z "$badsleeps" ] && [ "$(awk -v s="$sleepsum" 'BEGIN { print (s <= 2) }')" = 1 ]; then pass "wait returns running within its bound while the command runs"; else fail "wait returns running within its bound while the command runs (rc=$rc: $out, ended before the release=$ended, $((t1 - t0))s, requested sleep=${sleepsum}s, at most 2s allowed, unreadable sleeps: ${badsleeps:-none})"; fi
```

The check's name is unchanged, and its assertion only gains a condition.

- [ ] **Step 3: Run the suite and verify it passes**

Run, unsandboxed, in the foreground with a 600000 ms timeout:

```bash
bash tests/sdd/test-tracked-job.sh > /Users/johnss51/.cache/hyperpowers/fix-race-2026-11-20/run/task-2/green.log 2>&1; echo "exit $?"
grep -E '^\s+\[(FAIL|SKIP)\]|precondition|STATUS' /Users/johnss51/.cache/hyperpowers/fix-race-2026-11-20/run/task-2/green.log
```

Expected: `exit 0`, `STATUS: PASSED (0 skipped)`, and no `[FAIL]`, `[SKIP]` or `precondition:` line.

- [ ] **Step 4: Prove each spelling now fails**

Run the suite once per mutant, unsandboxed, in the foreground with a 600000 ms timeout each. For each one: make the edit, save the diff, run, grep, take the diff back out, and confirm clean. This is the same command sequence as Step 1, with the mutant's name in the file names.

| Mutant | The line becomes | Expected in the log |
|---|---|---|
| `mut-dashdash` | `    sleep -- 1` | `[FAIL] wait returns running within its bound while the command runs (...unreadable sleeps: bad -- 1;...)` |
| `mut-unit` | `    sleep 0.0167m` | `[FAIL] wait returns running within its bound while the command runs (...unreadable sleeps: bad 0.0167m;...)` |
| `mut-abspath` | `    /bin/sleep 1` | `[FAIL] precondition: tracked-job and sdd-common.sh request every sleep by bare name, so the shim sees it`, with the matching `tracked-job` line printed by grep above it |

Each mutant sleeps about one second per pass, as the original does, so no other check should change. Expected: exactly the one failure in the table per run, and `clean 0` after each revert. Any other failure is a finding to report with its log.

- [ ] **Step 5: Commit**

```bash
git add tests/sdd/test-tracked-job.sh
git diff --cached --stat
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
git commit -m "test(tracked-job): make the bounded-wait sleep sum fail closed on sleeps it cannot read"
```

The staged diff touches `tests/sdd/test-tracked-job.sh` only. The scan must print `hits: 0`. The message has no attribution or `Co-Authored-By` line.

## Final acceptance

After the final review's fix wave, if any, run the whole offline set once on the final head. It is a tracked job, about 25 min:

```bash
bash tests/run-offline.sh
```

Expected: `offline set: 0 failed`.
