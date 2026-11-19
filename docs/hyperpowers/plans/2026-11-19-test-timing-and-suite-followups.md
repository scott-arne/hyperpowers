# Test Timing and State-Suite Follow-ups Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use hyperpowers:subagent-driven-development (recommended) or hyperpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. A correction added during execution that alters one of the spec's decisions names it: `Correction (<date>), decision <N> (<title>):`.

**Spec:** none

**Goal:** Make the offline set pass on this host without load-dependent failures. Close every residual and deferred item the state-suite trim left open.

**Architecture:** Most of the work is test-only. Wall-clock bounds and fixed sleeps are replaced with polls for state that use a generous ceiling, the approach dd961d14 took.

Three changes touch product scripts:
- tracked-job's launch barrier waits for the writer as long as the child lives, instead of a fixed 5 s.
- The `HYPERPOWERS_TEST_HOLD_BEFORE_BARRIER` seam waits by time instead of by poll count.
- A one-line, env-gated test seam in `hp_lock_at` records a wait step, so that two lock checks can prove a caller blocked.

Missing precondition guards and three untested paths get tests.

**Tech Stack:** bash test suites under `tests/`, `skills/subagent-driven-development/scripts/{tracked-job,sdd-common.sh,sdd-state}`, `skills/requesting-code-review/scripts/codex-broker-sweep`, node (already required by the suites).

## Global Constraints

- Work lands on the integration branch `state-suite-trim-split`, on top of 950d3d8e. The branch merges into `main` after this plan finishes. `main` gained one commit (43d564fe, `BACKLOG.md` only) after this branch started; it does not conflict.
- Never rename an existing check or weaken its assertion, unless a task says so. A new check's name must match no existing check name: grep `tests/` for it before you commit.
- Precondition guards have the form `<condition> || fail "precondition: <what>"`, on one line at top level (never inside `( ... )`), and print no pass.
- A wait in a test polls for a state, with a `$SECONDS`-based ceiling of 120 s, and fails only when the state never arrives. Do not add a wall-clock bound under 30 s, or a fixed `sleep` that stands in for a state.
- Test shims and stubs that this plan adds use `#!/usr/bin/env bash`, never `#!/bin/sh`. On this host a `/bin/sh` start intermittently takes seconds (median 4.8 s at load 20; see the broker findings), and that alone broke the broker-sweep test.
- `tests/sdd/test-tracked-job.sh`, `tests/sdd/test-sdd-common.sh` and `tests/codex-review-gate/test-codex-broker-sweep.sh` must run outside the sandbox (`dangerouslyDisableSandbox: true`). In the sandbox, `ps` is denied and they skip cases or fail.
- Several investigation artifacts outside the repository are part of this plan's content:
  - they live under `/Users/johnss51/.cache/hyperpowers/state-suite-followup/`;
  - each is pinned by its sha256 below;
  - before using one, run `shasum -a 256 <file>` and stop with BLOCKED if the hash differs;
  - apply diffs with `git apply`, and stop with BLOCKED if `git apply --check` fails.

  | File | sha256 |
  |---|---|
  | `timing/stages/item1.diff` | `f47a245e5c33f7934b699554dd15b2e037003469ee82183ed810b07e8d1abf9d` |
  | `timing/stages/item2-4.diff` | `63e383b362be3b2e7deeb8cb182fce6d24d4ee4de552c16e0b81014b85fe8412` |
  | `timing/stages/item3.diff` | `0810fd4f02c1afff8324559c2a3b4c2e40285caecbbf29a8d31ee22cd3fca037` |
  | `broker/young-etime-stub.diff` | `49f82748b43205a76159d8fb743b17f85e6a5c8aa26d0d9d3c462ca83d795a39` |
  | `c1/apply.py` | `cac66c30f633e1b8a1e1db40a1ec9a34bcb618cddaf3cfa2318cf2cd65d039f7` |
  | `c2/blocks/final.block` | `a88379bb6f3ed0da41353e2079757a191b5af48d9c5190325ad3410f818f0415` |
  | `c2/blocks/hostile.block` | `75b2ce5a1a07d2a21ef2dbef97cbcc9dfd1f59e3ad9c4edeb466bb24dcd71fdc` |

- These findings files explain those artifacts, and their evidence is the reason for each change:
  - `broker-findings.md`
  - `timing-findings.md`
  - `c1-findings.md`
  - `c2-findings.md`
- Each task's commit stages only that task's files, has no attribution or `Co-Authored-By` line, and passes `git diff --cached | python3 ~/.claude/scripts/realval-scan.py` with `hits: 0`.
- A change to a file under a path that a `docs/site/` page lists in its `sources:` front matter makes that page's `source-digest:` stale. Task 7 re-reads those pages and refreshes the digests once, after the product-script tasks.
- Do not run `bash tests/run-offline.sh` inside a task (it takes about 52 min). It runs once, at the final acceptance.
- `<scratch>` in a step means `/Users/johnss51/.cache/hyperpowers/state-suite-followup/run/task-<N>/`, created by the task's implementer. Logs and scratch copies go there, never under `/tmp` or in the repository.
- A state suite runs as `bash tests/sdd/test-sdd-state.sh <suite...>`. One suite takes 2-15 min on this host. Start a command that may exceed 10 min as a tracked job.
- **Merge-expected files:** none

## Grounding

- Guard form: `tests/sdd/state/test-final.sh:30` and `:143`, two final-wave guards.
- Test output helpers: `tests/sdd/state/lib.sh:31-32` (`pass`, `fail`), and `:95` (`state_suite_status`).
- A wait that polls for a state: `tests/sdd/test-sdd-common.sh:131-134`, the holder-ready loop. This plan moves its ceiling to `$SECONDS`.
- Env knob pattern: `skills/subagent-driven-development/scripts/tracked-job:24-25` (`GRACE`, `STOP_WAIT`).
- Test-seam pattern and naming (`HYPERPOWERS_TEST_*`): `skills/subagent-driven-development/scripts/tracked-job:332-336`.
- The launch barrier and its abort: `tracked-job:275-288` (`abort_launch`) and `:352-356` (the writer and its 50-poll window).
- Lock wait loop: `skills/subagent-driven-development/scripts/sdd-common.sh:571-598` (`hp_lock_at`; `sleep 0.2` is the wait step).
- A ps stub in a test: `tests/codex-review-gate/test-codex-broker-sweep.sh:409-418` (bin6).
- An env shim that delays the barrier-held child: `/Users/johnss51/.cache/hyperpowers/state-suite-followup/timing/abort-demo.sh:10-11`. It is scratch, not repository code; Task 3 copies its idea with a bash shebang.

---

### Task 1: Pin the young broker's age in the broker-sweep race block

**Risk tier:** low. One file in one test. The plan carries the complete diff, which is a test stub line and a comment.

**Depends on:** none

**Files:**
- Modify: `tests/codex-review-gate/test-codex-broker-sweep.sh` (the `Unreferenced retirement re-checks the inventory` block, ~:390-430)

**Interfaces:**
- Consumes: nothing.
- Produces: nothing other tasks read.

**Why:**
- The test pins `CODEX_BROKER_SWEEP_WINDOW_S=10` (:70).
- `young` is the last pid that the race sweep inspects. Each `ps` call before it goes through the bin6 `#!/bin/sh` stub, so on this host young's real age at the decision was 22-129 s, past the window. The script then correctly calls young unreferenced.
- The fix makes the stub report young as one second old, as the stub already does for `unref`.
- The padded-window block (~:473-479) still reads a real young broker's real age.
- Evidence: `broker-findings.md` §1-2.

- [ ] **Step 1: Confirm the failure (RED)**

Run outside the sandbox: `bash tests/codex-review-gate/test-codex-broker-sweep.sh > <scratch>/broker-before.log 2>&1; echo $?`
Expected: exit 1. The log contains `[FAIL] young broker fence reported` and `[FAIL] --kill retired a broker still inside its registration window`. If it passes on this run, record that: the failure depends on how slowly `/bin/sh` starts, and Step 3's slow-stub check still proves the fix.

- [ ] **Step 2: Apply the diff**

Verify the hash of `broker/young-etime-stub.diff`, then `git apply` it. Its full content:

```diff
--- a/tests/codex-review-gate/test-codex-broker-sweep.sh
+++ b/tests/codex-review-gate/test-codex-broker-sweep.sh
@@ -397,6 +397,12 @@
 # decision, exactly where a re-read has to look. `unref` stands in for a pid
 # whose age cannot be read at all, and `starting` is the control that a genuine
 # leak is still retired.
+# The stub also reports `young` as one second old. It is the last pid on the
+# list, so its real age at the decision is however long the sweep took to get
+# there: two retirements and a stub launch for every ps call before it, which
+# on a slow host is well past the ten-second window. That measures the host,
+# not the fence. The padded-window block below is the one that reads a real
+# young broker's real age.
 state_race="$T/state-race"
 cp -R "$state_clean" "$state_race"
 # This is the one block whose inventory is complete AND whose retirement is
@@ -415,6 +421,7 @@
     printf '{"endpoint":"unix:%s/late.sock","pid":%s,"sessionDir":"%s"}\n' "$T" "$late_pid" "$T" \
       > "$state_race/late-aaaaaaaaaaaaaaaa/broker.json" ;;
   *" etime= "*" $unref_pid "*) exit 1 ;;
+  *" etime= "*" $young_pid "*) echo "00:01"; exit 0 ;;
 esac
 exec /bin/ps "\$@"
 PSEOF
```

- [ ] **Step 3: Verify GREEN, and prove the fix holds on a fast host too**

1. Run outside the sandbox: `bash tests/codex-review-gate/test-codex-broker-sweep.sh > <scratch>/broker-after.log 2>&1; echo $?`. Expected: exit 0 and `STATUS: PASSED`.
2. Run the slow-stub proof from `broker-findings.md` §4 in two scratch copies (`git archive HEAD~0 skills tests`, one with the diff and one without). It adds `sleep 1` after the bin6 stub's shebang, so that no host can reach young within 10 s. Expected: the copy without the diff fails both young checks, and the copy with it passes.

Quote both results in the report.

- [ ] **Step 4: Commit**

```bash
git add tests/codex-review-gate/test-codex-broker-sweep.sh
git commit -m "test(broker-sweep): the race block's stub reports the young broker's age, so a slow host cannot age it past the window"
```

---

### Task 2: Replace tracked-job's fixed test waits with waits for state

**Risk tier:** standard. A large test-only diff across one suite, applied from pinned, pre-tested diffs, plus one hand edit.

**Depends on:** none

**Files:**
- Modify: `tests/sdd/test-tracked-job.sh`

**Interfaces:**
- Consumes: nothing.
- Produces: test helpers that Task 3 uses, from `item1.diff`:
  - `WAIT_CEILING_S=120`
  - `wait_meta JOBDIR KEY`
  - `wait_launched JOBDIR`: returns 0 when the state is not `allocated` and `go` is absent; returns 1 at once when the state is `allocated` and `launch_error` is set
  - `launch_why JOBDIR`: prints `state=<s> launch_error=<e>`
  - `wait_file PATH`
  - `wait_gone PID`
  - `kill_supervisor JOBDIR`: KILLs `run_pid`, then waits for the reap

**Why:** The evidence for each item is in `timing-findings.md`:
- Item 1: the launch waits are a fixed 100 polls, and fixed sleeps stand in for reaps and states. An aborted launch read as launched (j22, reproduced).
- Item 2: the `-le 15` bound at :316 failed at 15.4 s under load.
- Item 3: the 3 s bound at :265 passed at 3.21 s only because the bound truncates to whole seconds.
- Item 4: `TRACKED_JOB_GRACE_S=1` was given to `stop`, which ignores it on this path, so the supervisor kept its default 5 s grace (j13, j19).

- [ ] **Step 1: Apply the three pinned diffs in order**

Verify each hash, then:

```bash
F=/Users/johnss51/.cache/hyperpowers/state-suite-followup/timing/stages
git apply --check "$F/item1.diff" && git apply "$F/item1.diff"
git apply --check "$F/item2-4.diff" && git apply "$F/item2-4.diff"
git apply --check "$F/item3.diff" && git apply "$F/item3.diff"
```

Expected: every command succeeds, and only `tests/sdd/test-tracked-job.sh` changes. Read the resulting diff in full before going on. Each fixed sleep that `timing-findings.md` item 1 lists must now be a poll for a state.

- [ ] **Step 1b: Correct two places the pinned diff leaves against this plan's rules**

The plan's review found both. Apply them by hand after the three diffs.

1. In "a stop during the launch cancels the command before it runs" (the `jh` case), the TERM is followed by a fixed `sleep 1` before the barrier is released. That assumes the trap has written `stop-request` within a second. Replace the line `kill -TERM "$(meta "$jh" run_pid)"; sleep 1; touch "$TEST_ROOT/go-1"; wait_file "$jh/exit"` with:

   ```bash
     kill -TERM "$(meta "$jh" run_pid)"
     wait_file "$jh/stop-request" || fail "precondition: the held supervisor's TERM trap wrote its stop-request before the barrier was released"
     touch "$TEST_ROOT/go-1"; wait_file "$jh/exit"
   ```

   The release and the wait still run after a failed precondition, so the held launch is cleaned up.
2. The finish-window case's `find` shim is written with a `#!/bin/sh` shebang (`printf '#!/bin/sh\n[ "$1" != "%s" ] ...`). Change `#!/bin/sh` in that `printf` format to `#!/usr/bin/env bash`, and change nothing else on the line.

Then `grep -n '#!/bin/sh' tests/sdd/test-tracked-job.sh`. Expected: no line this task added. Pre-existing lines are reported, not changed.

- [ ] **Step 2: Give j30's TERM handler time to fork**

j30, "a fenced child forked during the grace does not outlive the sweep", stops its job with `TRACKED_JOB_GRACE_S=2`. The command's TERM handler must fork its regrown child within that grace, or the KILL lands first and `regrown.pid` is never written.
- Change that stop to `TRACKED_JOB_GRACE_S=10 TRACKED_JOB_STOP_WAIT_S=$WAIT_CEILING_S tj stop "$j30"`.
- Add a comment above it: "The grace is the window in which the command's TERM handler must fork its regrown child; at 2 s a slow process start on a loaded host let the KILL land first. stop waits for the sweep, so the larger grace costs time only in this case."
- Leave the check's name and its assertions unchanged.

- [ ] **Step 3: Run the suite outside the sandbox**

`bash tests/sdd/test-tracked-job.sh > <scratch>/tj-1.log 2>&1; echo $?`. Expected: exit 0, `STATUS: PASSED`, and no `[SKIP]` lines, since this runs outside the sandbox. Then run it a second time while the host is loaded. Use the bounded burner `/Users/johnss51/.cache/hyperpowers/state-suite-followup/timing/cpuburst.sh`; read it first, since it ends on its own. Expected: PASSED again. Quote both runs' last lines and wall times.

- [ ] **Step 4: Commit**

```bash
git add tests/sdd/test-tracked-job.sh
git commit -m "test(tracked-job): wait for states, not fixed polls and sleeps; give the TERM grace to the supervisor that uses it"
```

---

### Task 3: Let a slow-starting child open the launch barrier

**Risk tier:** high. It changes how tracked-job's supervisor releases a command, which is concurrency in a script whose job records other machinery trusts.

**Depends on:** Task 2

**Files:**
- Modify: `skills/subagent-driven-development/scripts/tracked-job` (`:24-25` knobs; `:332-336` hold seam; `:352-356` barrier writer)
- Test: `tests/sdd/test-tracked-job.sh` (new checks in the `=== tracked-job run ===` area, after the existing launch checks)

**Interfaces:**
- Consumes: from Task 2, `wait_launched`, `launch_why`, `wait_file`, `meta`, `newjob`, `tj`, `WAIT_CEILING_S`.
- Produces: the env knob `TRACKED_JOB_BARRIER_S` (default 120): the longest the supervisor waits for a live child to open the barrier.

**Why:**
- `cmd_run` releases the command by writing to a FIFO the child reads. The writer's `open` returns only once the child has the FIFO open.
- The supervisor waits 50 polls of 0.1 s for the writer and otherwise aborts with `barrier not taken`. On a loaded host the child (`env`, then `bash`) can take longer than that to open its end, so the supervisor aborts a healthy launch. This happened in a real run (`timing-findings.md` item 1).
- The fix waits as long as the child lives. Plain "wait while the child lives" would be wrong in one interleaving: the writer gets through its open and write, is descheduled, and a fast command reads, runs and exits. A writer past its open finishes at once, though. So after the child exits, the writer gets 5 more seconds, and only a writer still blocked after that is "not taken".
- `abort_launch` already KILLs the child's process group, so a wedged child that hits the ceiling cannot run the command later.
- The old 5 s window also happened to bound how long a stop during the launch waited. The new loop therefore checks for a stop on every poll, and takes the same cancellation path as a stop before the barrier. Otherwise a stop during a slow start would time out while the supervisor kept waiting (found by the plan's review, round 2).

- [ ] **Step 1: Write the failing tests**

Add after the existing launch checks in `tests/sdd/test-tracked-job.sh`:

```bash
# The launch barrier: the supervisor releases the command through a FIFO the
# child must open first. An env shim on the supervisor's PATH stands in for a
# slow process start (the child is `exec env TRACKED_JOB_DIR=... bash -c ...`).
envshim="$TEST_ROOT/envshim"; mkdir -p "$envshim"
cat > "$envshim/env" <<'SHIM'
#!/usr/bin/env bash
case "$1" in TRACKED_JOB_DIR=*) case "${TJ_TEST_ENV_MODE:-}" in late) /bin/sleep 7 ;; die) [ -z "${TJ_TEST_CHILD_DIED:-}" ] || : > "$TJ_TEST_CHILD_DIED"; exit 1 ;; hang) /bin/sleep 60 ;; esac ;; esac
exec /usr/bin/env "$@"
SHIM
chmod +x "$envshim/env"
jl=$(newjob late-barrier)
( PATH="$envshim:$PATH" TJ_TEST_ENV_MODE=late tj run "$jl" -- bash -c 'echo ran > late-ran.txt' >/dev/null 2>&1 ) &
if wait_launched "$jl" && wait_file "$repo/late-ran.txt" && out=$(tj wait "$jl" --max-ms 120000) && [ "$out" = "status=exited code=0" ]; then pass "a child that opens the barrier late is still launched and its command runs"; else fail "a child that opens the barrier late is still launched and its command runs ($(launch_why "$jl"), wait: ${out:-none})"; fi
jd=$(newjob dead-barrier)
( PATH="$envshim:$PATH" TJ_TEST_ENV_MODE=die tj run "$jd" -- bash -c 'echo ran > dead-ran.txt' > "$TEST_ROOT/jd.out" 2>&1; echo $? > "$TEST_ROOT/jd.rc" ) &
wait_file "$TEST_ROOT/jd.rc"
if [ "$(cat "$TEST_ROOT/jd.rc")" = 2 ] && [ "$(meta "$jd" state)" = allocated ] && case "$(meta "$jd" launch_error)" in "barrier not taken"*) true ;; *) false ;; esac && [ ! -e "$repo/dead-ran.txt" ]; then pass "a child that dies before the barrier aborts the launch and the command never runs"; else fail "a child that dies before the barrier aborts the launch and the command never runs (rc=$(cat "$TEST_ROOT/jd.rc"), $(launch_why "$jd"))"; fi
jw=$(newjob hung-barrier)
( PATH="$envshim:$PATH" TJ_TEST_ENV_MODE=hang TRACKED_JOB_BARRIER_S=2 tj run "$jw" -- bash -c 'echo ran > hung-ran.txt' > "$TEST_ROOT/jw.out" 2>&1; echo $? > "$TEST_ROOT/jw.rc" ) &
wait_file "$TEST_ROOT/jw.rc"
if [ "$(cat "$TEST_ROOT/jw.rc")" = 2 ] && [ "$(meta "$jw" state)" = allocated ] && case "$(meta "$jw" launch_error)" in "barrier not taken"*) true ;; *) false ;; esac && [ ! -e "$repo/hung-ran.txt" ]; then pass "a live child that never opens the barrier is aborted at the barrier bound and its command never runs"; else fail "a live child that never opens the barrier is aborted at the barrier bound and its command never runs (rc=$(cat "$TEST_ROOT/jw.rc"), $(launch_why "$jw"))"; fi
```

Then add the stop-during-the-barrier check. The stop must land while the supervisor is inside the barrier wait, past the pre-barrier cancellation check. Otherwise it exercises the existing pre-barrier path, which already passes.
- The hold seam keeps the launch before that check until the suite releases it.
- A `sleep` shim on the supervisor's PATH marks the first `sleep` the supervisor takes after the release, which is the barrier loop's first poll.
- The stop is issued only once that mark exists.

```bash
sleepshim="$TEST_ROOT/sleepshim"; mkdir -p "$sleepshim"
cat > "$sleepshim/sleep" <<'SHIM'
#!/usr/bin/env bash
[ ! -e "$TJ_TEST_HOLD_GO" ] || : > "$TJ_TEST_AT_BARRIER"
exec /bin/sleep "$@"
SHIM
chmod +x "$sleepshim/sleep"
jx=$(newjob stop-at-barrier)
( PATH="$sleepshim:$envshim:$PATH" TJ_TEST_ENV_MODE=hang TRACKED_JOB_BARRIER_S=30 TJ_TEST_HOLD_GO="$TEST_ROOT/go-x" TJ_TEST_AT_BARRIER="$TEST_ROOT/at-barrier-x" HYPERPOWERS_TEST_HOLD_BEFORE_BARRIER="$TEST_ROOT/go-x" tj run "$jx" -- bash -c 'echo ran > stopx-ran.txt' >/dev/null 2>&1 ) &
if ! wait_meta "$jx" run_pid; then fail "a stop while the child is still starting cancels the launch, and the job ends stopped (no run_pid: $(launch_why "$jx"))"
else
  touch "$TEST_ROOT/go-x"
  if ! wait_file "$TEST_ROOT/at-barrier-x"; then fail "a stop while the child is still starting cancels the launch, and the job ends stopped (the supervisor never reached the barrier wait: $(launch_why "$jx"))"
  else
    out=$(TRACKED_JOB_STOP_WAIT_S=$WAIT_CEILING_S tj stop "$jx"); rc=$?
    if [ "$rc" -eq 0 ] && [ "$out" = "status=stopped" ] && [ "$(meta "$jx" state)" = stopped ] && [ ! -e "$repo/stopx-ran.txt" ]; then pass "a stop while the child is still starting cancels the launch, and the job ends stopped"; else fail "a stop while the child is still starting cancels the launch, and the job ends stopped (rc=$rc: $out, $(launch_why "$jx"), ran=$([ -e "$repo/stopx-ran.txt" ] && echo yes || echo no))"; fi
  fi
fi
```

The same shims cover a stop that arrives after the child has died with the writer still out. The child dies before the hold is released, so the barrier wait finds it dead and is in its grace (or, if the child is not yet reaped, its first pass).

```bash
jy=$(newjob stop-after-death)
( PATH="$sleepshim:$envshim:$PATH" TJ_TEST_ENV_MODE=die TJ_TEST_CHILD_DIED="$TEST_ROOT/died-y" TJ_TEST_HOLD_GO="$TEST_ROOT/go-y" TJ_TEST_AT_BARRIER="$TEST_ROOT/at-barrier-y" HYPERPOWERS_TEST_HOLD_BEFORE_BARRIER="$TEST_ROOT/go-y" tj run "$jy" -- bash -c 'echo ran > stopy-ran.txt' >/dev/null 2>&1 ) &
if ! wait_meta "$jy" run_pid || ! wait_file "$TEST_ROOT/died-y"; then fail "a stop after the child died at the barrier ends the job stopped and the command never runs (the launch did not reach the hold with a dead child: $(launch_why "$jy"))"
else
  touch "$TEST_ROOT/go-y"
  if ! wait_file "$TEST_ROOT/at-barrier-y"; then fail "a stop after the child died at the barrier ends the job stopped and the command never runs (the supervisor never reached the barrier wait: $(launch_why "$jy"))"
  else
    out=$(TRACKED_JOB_STOP_WAIT_S=$WAIT_CEILING_S tj stop "$jy"); rc=$?
    if [ "$rc" -eq 0 ] && [ "$out" = "status=stopped" ] && [ "$(meta "$jy" state)" = stopped ] && [ ! -e "$repo/stopy-ran.txt" ]; then pass "a stop after the child died at the barrier ends the job stopped and the command never runs"; else fail "a stop after the child died at the barrier ends the job stopped and the command never runs (rc=$rc: $out, $(launch_why "$jy"), ran=$([ -e "$repo/stopy-ran.txt" ] && echo yes || echo no))"; fi
  fi
fi
```

There is no wall-clock assertion in either check. Without a stop-aware loop, the launch is aborted at its barrier bound (30 s here, 5 s before this task) and the job reads `allocated`, not `stopped`, so the check fails. With the loop, the stop is honoured at once.

Adjust only to match the suite's actual variable names. For example, if the job's working directory is not `$repo`, use the directory the existing checks write their marker files into: find it from the existing `held-ran.txt` check near :136. Keep the five check names exactly as written.

- [ ] **Step 2: Run the suite and confirm RED**

`bash tests/sdd/test-tracked-job.sh > <scratch>/t3-red.log 2>&1` outside the sandbox. Expected:
- `[FAIL] a child that opens the barrier late is still launched and its command runs`, with `launch_error=barrier not taken` in its detail;
- `[FAIL] a stop while the child is still starting cancels the launch, and the job ends stopped`, with the state `allocated` after the 5 s abort;
- `[FAIL] a stop after the child died at the barrier ends the job stopped and the command never runs`, also `allocated`. The "dies before the barrier" and "never opens" checks pass, because the current fixed 5 s window aborts both cases (`TRACKED_JOB_BARRIER_S` is ignored until Step 3). After the fix they guard the two abort paths the new loop keeps.

- [ ] **Step 3: Implement**

In `tracked-job`, add under `STOP_WAIT=` (:25):

```bash
# The longest the supervisor waits for a live child to open the launch barrier.
BARRIER_WAIT=${TRACKED_JOB_BARRIER_S:-120}
```

Replace the hold seam's poll count (:335) with a time bound, since the test that releases it can be slow to get there:

```bash
    end=$((SECONDS + 120)); while [ "$SECONDS" -lt "$end" ] && [ ! -e "$HYPERPOWERS_TEST_HOLD_BEFORE_BARRIER" ]; do sleep 0.1; done
```

Replace the barrier block (:352-356, from `# Open the barrier:` through the `abort_launch "barrier not taken"` line) with:

```bash
  # Open the barrier. The writer's open returns once the child has the FIFO
  # open for reading, and on a loaded host the child can take longer than any
  # fixed window to get there, so the writer is waited for as long as the
  # child lives. A child that exits with the writer still out never read the
  # barrier, unless the writer had already got through its open and was only
  # descheduled before exiting; such a writer finishes at once, so it gets
  # at least five more seconds before the launch is called not taken.
  # BARRIER_WAIT only ends a launch whose child neither reads nor exits.
  ( printf 'go\n' > "$dir/go" ) & t=$!
  end=$((SECONDS + BARRIER_WAIT)); gone_by=""
  while kill -0 "$t" 2>/dev/null; do
    # A stop while the writer is still out cancels the launch here, as one
    # before the barrier does above: waiting out a slow start, or the grace
    # after the child's death, would leave the stop to time out. Whether or
    # not the child read the barrier, sweeping its group now ends the job as
    # a stop. This test runs on every pass, so the last one before an abort
    # is only the few lines below it away; abort_launch ignores signals first.
    if [ "$RUN_PENDING_STOP" -ne 0 ] || [ -e "$dir/stop-request" ]; then
      kill -KILL "$t" 2>/dev/null; wait "$t" 2>/dev/null
      trap '' TERM INT HUP
      stop_group
      rm -f "$dir/go"
      wait "$RUN_PID"; code=$?
      finish_run "$code"
      return 0
    fi
    if alive "$RUN_PID"; then
      [ "$SECONDS" -lt "$end" ] || break
    else
      [ -n "$gone_by" ] || gone_by=$((SECONDS + 6))
      [ "$SECONDS" -lt "$gone_by" ] || break
    fi
    sleep 0.1
  done
  if kill -0 "$t" 2>/dev/null; then kill -KILL "$t" 2>/dev/null; abort_launch "barrier not taken"; fi
```

A stop that lands between the loop's last test and `abort_launch`'s first line is the one interleaving left: the launch then aborts to `allocated`. This is accepted as `abort_launch` already documents it ("The launch has failed, so a late signal has nothing left to stop"). The window is a few shell builtins wide, the command has not run, and the job is left for a retry.

Validate `TRACKED_JOB_BARRIER_S` exactly as the script validates `TRACKED_JOB_STOP_WAIT_S`, wherever it does so. If the script does not validate it, do not add validation.

- [ ] **Step 4: Run the suite and confirm GREEN**

`bash tests/sdd/test-tracked-job.sh > <scratch>/t3-green.log 2>&1; echo $?` outside the sandbox. Expected: exit 0 and all five new checks PASS. Then run it once more under `cpuburst.sh` load. Expected: PASSED.

- [ ] **Step 5: Commit**

```bash
git add skills/subagent-driven-development/scripts/tracked-job tests/sdd/test-tracked-job.sh
git commit -m "fix(tracked-job): wait for the launch barrier while the child lives, not a fixed five seconds"
```

---

### Task 4: Prove that a lock waiter really blocked

**Risk tier:** high. It touches the lock wait loop in `sdd-common.sh`, the library behind every state write. The change is one env-gated line.

**Depends on:** none

**Files:**
- Modify: `skills/subagent-driven-development/scripts/sdd-common.sh` (`hp_lock_at`, just before `sleep 0.2`, ~:596)
- Modify: `tests/sdd/test-sdd-common.sh` (~:127-151: "a second caller waits for a fresh lock and then takes it" and "with zero wait steps an old lock whose owner lives is refused at once and kept")
- Modify: `tests/sdd/state/test-snapshot-claim.sh` (~:88-100, "claim waits for the repository lock, so it serializes with finish")

**Interfaces:**
- Consumes: nothing.
- Produces: the env seam `HYPERPOWERS_TEST_LOCK_WAITED=<file>`. When it is set, each lock wait step creates or truncates that file. When it is unset, nothing happens.

**Why:**
- Both "waits" checks hold the lock for a fixed 1 s and then release it. A waiter that is descheduled for that second takes the lock without ever waiting and still passes (`timing-findings.md` item 5: a no-wait mutant passes).
- The zero-step check proves "no wait" only by rc 2, which also comes from a lock path that cannot be derived (item 6).
- A seam is chosen over the investigation's `sleep` shim for two reasons. The snapshot-claim waiter is a whole `sdd-state` process, so a PATH shim would record every `sleep` it makes. And a shim is one more process start per step on a host where those are slow.

- [ ] **Step 1: Write the failing tests**

In `tests/sdd/test-sdd-common.sh`, replace the holder line, the holder-ready loop, and the waiter's check of "a second caller waits for a fresh lock and then takes it" (from the `bash -c '. "$1"; hp_lock "$2" && : > "$3.ready"; sleep 1; ...` line through that check's `fi`) with:

```bash
# The holder releases only once the caller has taken a wait step, so the
# caller blocks however the two are scheduled; the holder writes the release
# marker before it unlocks, so the caller finds it only if it took the lock
# after the release. HYPERPOWERS_TEST_LOCK_WAITED is hp_lock_at's test seam:
# each wait step touches the file. The holder's own bound only ends a run in
# which the caller never waits, and that run fails.
rm -f "$TEST_ROOT/lock.waited"
bash -c '. "$1"; hp_lock "$2" && : > "$3.ready"; end=$((SECONDS + 120)); while [ ! -e "$4" ] && [ "$SECONDS" -lt "$end" ]; do sleep 0.05; done; : > "$3"; hp_unlock' _ "$LIB" "$lock_repo" "$TEST_ROOT/lock.released" "$TEST_ROOT/lock.waited" &
holder=$!
# Start only once the holder owns the lock, however slowly it started, so
# this caller cannot take the lock first.
end=$((SECONDS + 120)); while [ ! -e "$TEST_ROOT/lock.released.ready" ] && [ "$SECONDS" -lt "$end" ]; do sleep 0.05; done
if [ ! -e "$TEST_ROOT/lock.released.ready" ]; then
    wait "$holder"
    fail "a second caller waits for a fresh lock and then takes it (the holder did not take the lock within 120s)"
else
    HYPERPOWERS_TEST_LOCK_WAITED="$TEST_ROOT/lock.waited" hp_lock "$lock_repo"; rc=$?
    if [ -e "$TEST_ROOT/lock.released" ]; then after_release=1; else after_release=0; fi
    if [ -e "$TEST_ROOT/lock.waited" ]; then waited=1; else waited=0; fi
    wait "$holder"
    if [ "$rc" -eq 0 ] && [ "$after_release" = 1 ] && [ "$waited" = 1 ]; then pass "a second caller waits for a fresh lock and then takes it"; else fail "a second caller waits for a fresh lock and then takes it (rc=$rc, after release=$after_release, waited=$waited)"; fi
fi
```

Replace the zero-step check's `hp_lock` call and its `if` line with:

```bash
# "At once" is shown by state, not time: the refusal is the give-up message
# naming the live owner (hp_lock's other exit 2 is a path it could not
# derive), and the wait seam was never touched, so no wait step was taken.
rm -f "$TEST_ROOT/zero.waited"
HYPERPOWERS_TEST_LOCK_WAITED="$TEST_ROOT/zero.waited" HYPERPOWERS_LOCK_WAIT_STEPS=0 hp_lock "$lock_repo" 2>"$TEST_ROOT/zero.err"; rc=$?
if [ "$rc" -eq 2 ] && grep -q '^session=live$' "$lock_dir/owner" && grep -q 'lock held: session=live ' "$TEST_ROOT/zero.err" && [ ! -e "$TEST_ROOT/zero.waited" ]; then pass "with zero wait steps an old lock whose owner lives is refused at once and kept"; else fail "with zero wait steps an old lock whose owner lives is refused at once and kept (rc=$rc, waited=$([ -e "$TEST_ROOT/zero.waited" ] && echo 1 || echo 0), stderr: $(cat "$TEST_ROOT/zero.err"))"; fi
```

In `tests/sdd/state/test-snapshot-claim.sh`, change the "claim waits for the repository lock" block (~:88-100) the same way:
- the holder waits for `$TEST_ROOT/c1.waited` (with a 120 s `$SECONDS` bound) instead of `sleep 1`;
- the ready loop uses a `$SECONDS` 120 s ceiling, and its failure text says 120s;
- the claim runs with `HYPERPOWERS_TEST_LOCK_WAITED="$TEST_ROOT/c1.waited"` in its environment, through whatever helper the block uses now (`run_state` or a direct `bash "$SDD_STATE"`; pass the variable the way neighbouring checks pass `HYPERPOWERS_*` variables);
- the check also requires `[ -e "$TEST_ROOT/c1.waited" ]`, and its failure detail prints `waited=`;
- `rm -f "$TEST_ROOT/c1.waited"` runs before the holder starts;
- the check name stays exactly as it is.

- [ ] **Step 2: Run and confirm RED**

`bash tests/sdd/test-sdd-common.sh > <scratch>/t4-red-common.log 2>&1` outside the sandbox. Expected: `[FAIL] a second caller waits for a fresh lock and then takes it (... waited=0)`. The holder waits out its 120 s bound because the seam does not exist yet, so this run takes about 2 minutes. The zero-step check passes. Then `bash tests/sdd/test-sdd-state.sh snapshot-claim > <scratch>/t4-red-snap.log 2>&1`. Expected: the "claim waits" check FAILs with `waited=0`.

- [ ] **Step 3: Add the seam**

In `hp_lock_at`, insert immediately before `    sleep 0.2`:

```bash
    # Test seam: record that this call took a wait step, so a test can tell a
    # caller that blocked from one that merely ran late. Unset, it does nothing.
    [ -z "${HYPERPOWERS_TEST_LOCK_WAITED:-}" ] || : > "$HYPERPOWERS_TEST_LOCK_WAITED"
```

- [ ] **Step 4: Run and confirm GREEN, and show that the zero-step check now catches a one-step regression**

1. `bash tests/sdd/test-sdd-common.sh > <scratch>/t4-green.log 2>&1; echo $?` outside the sandbox. Expected: exit 0 and `STATUS: PASSED`.
2. `bash tests/sdd/test-sdd-state.sh snapshot-claim > <scratch>/t4-green-snap.log 2>&1; echo $?`. Expected: exit 0.
3. In a scratch copy (`git archive HEAD skills tests | tar -x -C <scratch>/mut`, after this task's edits are committed or applied there), change the give-up test in `hp_lock_at` from `-ge` to `-gt`. Then run the copy's `tests/sdd/test-sdd-common.sh`. Expected: the zero-step check FAILs with `waited=1`.

Quote all three results.

- [ ] **Step 5: Commit**

```bash
git add skills/subagent-driven-development/scripts/sdd-common.sh tests/sdd/test-sdd-common.sh tests/sdd/state/test-snapshot-claim.sh
git commit -m "test(sdd-common): prove a lock waiter blocked through a wait-step seam, not a one-second hold"
```

---

### Task 5: Add the remaining precondition guards and fix the cosmetic leftovers

**Risk tier:** standard. Mechanical edits across six state-suite files, applied by a pinned script whose edits `c1-findings.md` gives verbatim, plus one hand-written guard.

**Depends on:** none

**Files:**
- Modify: `tests/sdd/state/test-creation.sh`, `test-next.sh`, `test-hostile-tree.sh`, `test-merge-back.sh`, `test-finish-prune.sh`, `test-apply-recovery.sh`

**Interfaces:**
- Consumes: nothing.
- Produces: nothing other tasks read. Task 6 inserts into `test-hostile-tree.sh` after these edits.

**Why:** `c1-findings.md` gives the evidence for each edit:
- Item 1: the two guards the final review marked optional, creation (#42→#44) and next (#626→#627).
- Item 2: two Task 5 guard losses that are still open, hostile-tree #411 and #415.
- Item 3: merge-back #868's SHA-256 length.
- Item 4: wsf7's unasserted finish, the hostile-tree section letters that skip `b`, and the apply-recovery p20 comment header.

The findings file also lists each candidate it decided needs no guard, with the evidence.

- [ ] **Step 1: Apply the pinned edits**

Verify the hash of `c1/apply.py`, then run `python3 /Users/johnss51/.cache/hyperpowers/state-suite-followup/c1/apply.py /Users/johnss51/Development/agents/hyperpowers`. The script asserts that each old text occurs exactly once. Expected: exit 0. Check the resulting `git diff` against `c1-findings.md` items 1a, 1b, 2a, 2b, 3a, 4a, 4b and 4c. There should be 12 changed places.

- [ ] **Step 2: Add the wsf6 twin guard**

In `tests/sdd/state/test-finish-prune.sh`, wsf6's retry finish (just before the wsf7 lines, ~:50) is also a bare `out=$(run_state "$f1" finish docs/plan.md --session ...); rc=$?` whose result nothing asserts. Directly after that line, add:

```bash
[ "$rc" -eq 0 ] && [ "${out%% *}" = "status=finished" ] && [ ! -d "$wsf6" ] || fail "precondition: the retried finish cleared the workspace before the next run reused its name (rc=$rc: $out)"
```

If that line does not capture `out` and `rc`, append `; rc=$?` and turn the call into `out=$(...)`. Change nothing else on the line. If wsf6's finish is not bare, or wsf6 is not cleared by it as `c1-findings.md` item 4a says, report that and add nothing.

- [ ] **Step 3: Check syntax**

`bash -n tests/sdd/state/test-creation.sh tests/sdd/state/test-next.sh tests/sdd/state/test-hostile-tree.sh tests/sdd/state/test-merge-back.sh tests/sdd/state/test-finish-prune.sh tests/sdd/state/test-apply-recovery.sh && echo SYNTAX-OK`. Expected: `SYNTAX-OK`.

- [ ] **Step 4: Run the six suites**

Start as a tracked job: `bash tests/sdd/test-sdd-state.sh creation next hostile-tree merge-back finish-prune apply-recovery > <scratch>/t5.log 2>&1; echo $? > <scratch>/t5.exit`. Expected:
- exit 0, `STATUS: PASSED`, and six `suite ...: PASSED` lines;
- no line containing `[FAIL]`, so no `precondition:` fired;
- the same `[PASS]` names as before the edits: compare against the same suites' PASS lines in `/Users/johnss51/.cache/hyperpowers/state-suite-plan/runs/final.log`.

Quote the suite lines.

- [ ] **Step 5: Commit**

```bash
git add tests/sdd/state/test-creation.sh tests/sdd/state/test-next.sh tests/sdd/state/test-hostile-tree.sh tests/sdd/state/test-merge-back.sh tests/sdd/state/test-finish-prune.sh tests/sdd/state/test-apply-recovery.sh
git commit -m "test(sdd-state): guard the remaining unasserted preconditions and fix stale section labels and comments"
```

---

### Task 6: Test the three untested sdd-state paths

**Risk tier:** standard. New checks in two suites, from pinned, pre-tested blocks, with RED proofs by mutation.

**Depends on:** Task 5

**Files:**
- Modify: `tests/sdd/state/test-final.sh` (insert after the check "the holder's repeated final claim removes ... waiting record", ~:33)
- Modify: `tests/sdd/state/test-hostile-tree.sh` (insert immediately before the final `state_suite_status` line)

**Interfaces:**
- Consumes: from lib.sh, `mkreg`, `make_pair`, `run_state`, `run_sdd_dir`, `state_key`, `STATE_ROOT`, `TEST_ROOT`, `SDD_STATE`.
- Produces: nothing other tasks read.

**Why:** The previous plan's residuals named three paths that no check runs (`c2-findings.md` Part 1):
- `claim PLAN final --release` (sdd-state ~:709-719);
- apply_target's own `.sync-applying` link guard (~:4272);
- ledger_apply's `.rewrite` link guard (~:3850).

The last two are reachable only through the existing `HYPERPOWERS_TEST_PAUSE_AT=sync-before-apply` pause, because `recover_apply` refuses a link already on disk before the apply starts. sdd-state needs no change.

- [ ] **Step 1: Insert the blocks**

Verify both hashes. Insert `c2/blocks/final.block` verbatim into `test-final.sh` after the line that holds `pass "the holder's repeated final claim re`, the end of that check's `if ... fi` line. Insert `c2/blocks/hostile.block` verbatim into `test-hostile-tree.sh` immediately before its last line, `state_suite_status`. Grep `tests/` for each of the eight new check names listed in `c2-findings.md`. Expected: each name appears once.

Then correct the hostile block's two pause waits, which are counter-based (200 polls). The plan's review found them. In the inserted text:
- Replace `n=0; while [ ! -e "$co_b29/.sync-paused" ] && [ "$n" -lt 200 ]; do sleep 0.1; n=$((n + 1)); done` with `end=$((SECONDS + 120)); while [ ! -e "$co_b29/.sync-paused" ] && [ "$SECONDS" -lt "$end" ]; do sleep 0.1; done`.
- Directly after the following `p29a_paused=...` line, add `[ "$p29a_paused" -eq 1 ] || fail "precondition: the sync paused before its apply, so the link went in inside the window"`.
- Make the same two changes for the `co_a29` loop and `p29b_paused`.

The existing `rm -f ...sync-pause; wait` lines still run after a failed precondition, so the paused sync is released and reaped. Do these corrections before Step 2, so that the RED and GREEN runs exercise the corrected block.

- [ ] **Step 2: Prove RED by mutation, in scratch copies**

For each of the five mutations in `c2-findings.md` (m1a, m1b, m1c on sdd-state ~:713-718; m2 on ~:4272; m3 on ~:3850):
1. Make a copy: `git archive HEAD skills tests hooks | tar -x -C <scratch>/red-<m>`, with this task's insertions applied in the copy.
2. Apply the mutation to the copy's `skills/subagent-driven-development/scripts/sdd-state` only.
3. Run `bash <scratch>/red-<m>/tests/sdd/test-sdd-state.sh final` (m1*) or `... hostile-tree` (m2, m3).

Expected: the checks that `c2-findings.md` names FAIL for each mutation. Run at most two copies at once. Each run may take up to 15 min, so start long runs as tracked jobs.

- [ ] **Step 3: Run GREEN on the real tree**

As a tracked job: `bash tests/sdd/test-sdd-state.sh final hostile-tree > <scratch>/t6.log 2>&1; echo $? > <scratch>/t6.exit`. Expected: exit 0, both suites PASSED, all eight new checks PASS, and no `[FAIL]`.

- [ ] **Step 4: Commit**

```bash
git add tests/sdd/state/test-final.sh tests/sdd/state/test-hostile-tree.sh
git commit -m "test(sdd-state): cover final --release and the apply's own link guards for the sync marker and the rewrite journal"
```

---

### Task 7: Refresh the docs pages whose sources changed

**Risk tier:** low. The digest lines take values a command prints, and prose changes only if a re-read finds a statement the code changes made false.

**Depends on:** Task 3, Task 4

**Files:**
- Modify: whichever pages `bash tests/docs/test-docs-skills.sh` reports as stale. Expect `docs/site/advanced/sdd-internals.md`, `docs/site/skills/subagent-driven-development.md`, and any other page whose `sources:` names `skills/subagent-driven-development` or a file under it.

**Interfaces:**
- Consumes: Tasks 3 and 4 committed.
- Produces: nothing.

- [ ] **Step 1: Find the stale pages**

Run `bash tests/docs/test-docs-skills.sh > <scratch>/t7-before.log 2>&1; echo $?`. List every page it reports with a digest mismatch.

- [ ] **Step 2: Re-read each page, fix what is false, refresh the digest**

For each page, read what it says about how tracked-job launches a command, about tracked-job's environment knobs, and about the lock wait. Correct a statement only if Tasks 3-4 made it false. A test seam (`HYPERPOWERS_TEST_*`) is not user-facing, so do not document it. Then set `source-digest:` to the value from `bash tests/docs/docs-check.sh --digest <page>`.

- [ ] **Step 3: Verify**

`bash tests/docs/test-docs-skills.sh > <scratch>/t7-after.log 2>&1; echo $?`. Expected: exit 0, ending with `docs-check: OK`.

- [ ] **Step 4: Commit**

Stage only the pages you changed, by explicit path, then:

```bash
git commit -m "docs(site): refresh source digests after the tracked-job barrier and lock-seam changes"
```

---

## Whole-branch acceptance (final review, before Finish)

1. Run `bash tests/run-offline.sh` as a tracked job, outside the sandbox (it takes about 52 min). It passes, apart from the load flakes still known on main: the stop-guard bench limit and brainstorm's `npm test` inside the sandbox. Anything else that fails is a finding.
2. Run the state suites as a tracked job: `bash tests/sdd/test-sdd-state.sh`. Expected:
   - 17 `suite ...: PASSED` lines;
   - no `[FAIL]`;
   - the `[PASS]` set is the previous branch's 601 names plus the eight new names from Task 6;
   - wall time at most 45 min.

## Residuals closed without code (decisions this plan records)

- Fixture sharing (12 containment and hostile-tree pairs, six takeover builds) is not done. Only 8 pairs remain after the trim. Measured: it would shorten wall time by at most 24 s of 840 s, because apply-recovery would only drop to sync's 762 s, and it would save about 60-100 CPU-seconds. The cost is rewriting checks onto shared variables and restoring state-root sidecars exactly. Details: `c2-findings.md` Part 2.
- Check #37 ("no private fetch ref outlives a sync") has no defect left to fix. The trim cut it as DETAIL, and the kept #34 covers the sweep (`c1-findings.md` item 5).
- Merge-back #868's other half, a 40-digit-only approval refused in a SHA-256 repository, is not restored. It would need a new merge-back run, and its SHA-1 equivalent (#850) is kept.
- Task 5's candidate guard losses #455, #473, #474, #489, and those `c1-findings.md` item 3 lists, need no guard; the evidence for each is in that file.

## Not in scope

- The stop-guard bench limit (`tests/hooks/test-sdd-stop-guard.sh`, "no-plan process") fails at host load 10-25 on main too. It is a hook benchmark, not one of the state suite's residuals.
- Brainstorm's `npm test` fails inside the sandbox and passes outside it.
