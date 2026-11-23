# Claim Links and Renames Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use hyperpowers:subagent-driven-development (recommended) or hyperpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. A correction added during execution that alters one of the spec's decisions names it: `Correction (<date>), decision <N> (<title>):`.

**Spec:** none

**Goal:** Make every sdd-state command that decides something from a claim refuse a symbolic link at the claim path, and route the four remaining standalone node renames in the SDD scripts through `hp_rename`.

**Architecture:** The sweep-remaining-minors plan (finished 2026-11-23, receipt `/Users/johnss51/.cache/hyperpowers/receipts/2026-11-22-sweep-remaining-minors-a13548d3-20261123T082234Z`) left two items out of scope: a link to a directory at a claim path is followed, and three renames do not go through `hp_rename`. This plan settles both.

A claim is a directory sdd-state publishes itself (`claims/task-N`, `claims/final`, each holding `owner`), and a fetched state branch never carries a link: `hp_tree_refusal` (`skills/subagent-driven-development/scripts/sdd-common.sh:800-820`) refuses any tree with a mode 120000 entry. A link at a claim path can only be made on this host, by a person or another tool, and the scripts' rule for such a path is to refuse it (`hp_contained`, `sdd-common.sh:688-702`: "is a symbolic link; refusing to write through it"). Four commands break that rule today. Measured on 2026-11-23 at a5e9507a with `/Users/johnss51/.cache/hyperpowers/probe-links/probe-takeover.sh` and `probe-readers.sh`, each with a link at the claim path to a directory outside the state tree holding an `owner` record:

| Command | Today | Defect |
|---|---|---|
| `claim PLAN 1 --session s1 --takeover`, link at `claims/task-1` (owner s0) | `status=claimed task=1 takeover=1 branch=main.<ws8>.task-1.2 ...`, rc 0 | writes `owner` and `owner.history` into the outside directory, creates a task branch, and reports a claim the state tree does not hold |
| `claim PLAN 1 --session s1`, same link | `status=held task=1 owner=s0 ...`, rc 4 | reports a holder read from outside the state tree |
| `next PLAN --session s1`, link at `claims/task-1` (owner s1) | `status=next tasks=1,2,3 ...`, rc 0 | offers task 1 to s1 as its own claim |
| `finish PLAN --session s1`, link at `claims/final` (owner s1) | `status=finished ...`, rc 0 | removes the workspace on a holder read through the link |
| `merge-back PLAN 1 --session s1 --commit SHA`, link at `claims/task-1` (owner s1) | passes the holder check (`sdd-state:3038-3043`) | treats the caller as the holder on a record read through the link |

The final claim's own takeover already refuses (it checks `claims/final/owner.new` with `hp_contained`, `sdd-state:812`), and its plain claim answers `held own=1` through the link. Task 1 adds one helper, `claim_path_ok <leaf>`, which runs `hp_contained` over `plans/$WS/claims/<leaf>`, the leaf included, and prints one message of its own; claim, next, finish and merge-back call it before they look at the claim path, and answer `status=error` (rc 2) when it refuses. Nothing behind a link that stands at the claim path when the command looks is read or written. A link swapped in after the check, by a process that ignores the plan lock, is out of scope, as the previous plan's final gate settled for `publish_dir` (declined in round 1, the decline confirmed in round 2, run `run-sL5x0z1H`): every sdd-state writer of a claim holds the plan lock (`cmd_claim`, `cmd_finish` and `cmd_merge_back` take it before they read the claim), and a process that can put a link into the user's own state tree in that window can as well write an owner record into the real claim directory, so the window grants it nothing it lacks. The defect fixed here is sdd-state acting on a link already in place, which the check removes every time. `board` computes its frontier by calling next's classifier (`next_classify "" board`, `sdd-state:3406`), so it inherits next's refusal: its documented answer to a classifier failure is to print its rows with `frontier=none` and repeat the classifier's status line and stderr line on stderr, exit 0 (`sdd-state:3398-3402`, checked by `tests/sdd/state/test-board.sh:79-82`), so broken state never reads as no claimable work. A link at a claim path is broken state, and today the board computes `frontier=2,3` through it; Task 1 adds a board check for the new answer. The board's own rows and `board_sessions` only display and stay as they are, and `open_claims` (`sdd-state:1685-1693`) counts a link at `claims/task-N` as an open claim, so `claim final` answers `blocked` until the link is removed, which is the conservative answer.

The renames: `hp_rename` (`sdd-common.sh:667-678`) is the one helper that moves a path with one rename(2), answering 4 for a destination in the way (EISDIR, ENOTEMPTY, EEXIST, ENOTDIR) and 2 for anything else. Four standalone node renames remain outside it, and each treats every failure alike, so routing them through `hp_rename` changes no outcome:

| Site | What it renames | On failure | Existing check that reaches its failure path |
|---|---|---|---|
| `sdd-common.sh:1119`, `hp_materialize_plain` | staging copy onto the plain workspace | removes the staging, returns 1 | `tests/sdd/state/test-hostile-tree.sh:159` (`materialize-before-publish`) |
| `sdd-state:1936`, `publish_receipt` | receipt staging onto its final name | tries the next numeric suffix | none: `HYPERPOWERS_TEST_OCCUPY_RECEIPT=1` (`tests/sdd/test-sdd-state-finish-receipt.sh:116`) occupies the name before the `[ ! -e "$target" ]` test, so the rename is never tried on it; Task 2 adds a hook that occupies it after the test and a check |
| `sdd-state:2909`, the amend refresh | plan onto its aside name | reports, naming the error code when nothing is left at the aside | `tests/sdd/state/test-amend.sh:372-377` (`uchg`, EPERM) and the `dir`, `dirfull`, `dirlink`, `linkext` seams |
| `tracked-job:226`, `publish_exit` | `exit.tmp` onto `exit` | returns 1 | `tests/sdd/test-tracked-job.sh:128-132` (a directory at `exit`) |

The amend refresh needs the error code for its message, whatever the code: when the rename fails and nothing is left at the aside name afterwards (the thing that refused it was removed in between, or the plan itself refused), the message names the code. `hp_rename` prints `<prefix>: <code>` only for its rc 2 and stays silent on a 4, so Task 2 gives it an opt-in fourth argument, `codes`, that makes a 4 print the same line. Existing callers pass at most three arguments and keep their output; a new unit check covers the opt-in. The amend refresh passes the prefix `rename` and `codes`, captures stderr, and strips `rename: `, so its message carries the same code as today in every case. The `renameSync` calls inside larger node programs (`tracked-job:55`, `skills/requesting-code-review/scripts/codex-broker-sweep:265`) are not standalone renames and stay.

**Tech Stack:** bash, node (already required), git, `skills/subagent-driven-development/scripts/{sdd-state,sdd-common.sh,tracked-job}`, `tests/sdd/state/*.sh`, `tests/sdd/test-sdd-state-finish-receipt.sh`, `tests/sdd/test-tracked-job.sh`, `tests/sdd/test-sdd-common.sh`, `tests/docs/docs-check.sh`.

## Global Constraints

- Work lands on the integration branch `claim-links-and-renames`, which starts at a5e9507a (main) plus this plan's commit. The branch merges into `main` after this plan finishes.
- No commit message, comment or file says or implies that an AI wrote it; no `Co-Authored-By` line; no dollar figures; no emojis.
- Never rename an existing check or weaken its assertion. A new check's name must match no existing check name: the uniqueness grep in each task runs before anything is added and must print nothing.
- Precondition guards have the form `<condition> || fail "precondition: <what>"`, on one line, never inside `( ... )`, and print no pass.
- Run every test command below outside the sandbox (`dangerouslyDisableSandbox: true`), in the foreground, with a 600000 ms timeout, one at a time. A state suite runs alone as `bash tests/sdd/state/test-<name>.sh`; an implementer never runs `tests/sdd/test-sdd-state.sh` (it runs all 17 state suites at once and takes over an hour). A suite that runs past the 600000 ms tool limit is not a failure: wait for it to finish and report its result.
- Line numbers below are as of a5e9507a. An earlier task moves them; find the place by the quoted text, not the number.
- Every commit that changes `sdd-state`, `sdd-common.sh` or `tracked-job` refreshes the `source-digest:` line of each page under `docs/site/` whose `sources:` list names the changed script (`docs/site/advanced/sdd-internals.md` and `docs/site/skills/subagent-driven-development.md` for all three; `docs/site/skills/using-hyperpowers.md` too when `sdd-common.sh` changes). `bash tests/docs/docs-check.sh --digest <page>` prints the new value, and `bash tests/docs/docs-check.sh` must then print `docs-check: OK`. Before refreshing, read the sections of those pages that describe the behaviour the commit changes, and fix any sentence the change makes false.
- After each change: `bash -n` on every changed script, and `bash tests/shell-lint/test-lint-shell.sh` ends `All shell lint script tests passed`.
- Every comment line a task adds or rewrites in a script under `skills/` is at most 79 columns: `git diff -U0 -- skills | grep '^+[^+]' | awk 'length > 80'` prints no comment line (the `+` takes one column). The suites under `tests/sdd/state/` keep their own style, one comment line above each check whatever its length (for example `tests/sdd/state/test-claim-branches.sh:186`).
- A behaviour test is run red first and the report quotes the failing line. A task that adds no behaviour says so and why.
- **Merge-expected files:** `docs/site/advanced/sdd-internals.md`, `docs/site/skills/subagent-driven-development.md`, `skills/subagent-driven-development/scripts/sdd-state`

## Grounding

- Containment check over every component, leaf included: `skills/subagent-driven-development/scripts/sdd-common.sh:688-702` (`hp_contained`).
- A caller-specific wrapper beside the publish helpers, block comment above it: `skills/subagent-driven-development/scripts/sdd-state:277-287` (`publish_dir`).
- An error answer under the claim lock: `skills/subagent-driven-development/scripts/sdd-state:954` (`hp_contained ... || { hp_unlock; echo "status=error"; return 2; }`).
- An error answer in next's unlocked loop: `skills/subagent-driven-development/scripts/sdd-state:1107`.
- The rename helper and its contract: `skills/subagent-driven-development/scripts/sdd-common.sh:667-678` (`hp_rename`).
- A caller that passes a prefix to hp_rename: `skills/subagent-driven-development/scripts/sdd-state:271` (`record_publish`).
- A registered three-task plan for a check: `tests/sdd/state/lib.sh:73-79` (`mkreg`).
- A check that leaves something foreign at a claim path and asserts it is untouched: `tests/sdd/state/test-claim-branches.sh:186-190`.
- A final claim published and then tampered with: `tests/sdd/state/test-final.sh:35-40` (`relf`).
- A merge-back answer check: `tests/sdd/state/test-merge-back.sh:21-23`.
- An error-file capture asserted with `grep -qF`: `tests/sdd/state/test-amend.sh:376` (`aw.err`).
- Digest refresh in a fix commit: commit 99ce1ff8 (two `source-digest:` lines).

---

### Task 1: Claim, next, finish and merge-back refuse a symbolic link at a claim path

**Risk tier:** high — changes the answers of claim, finish and merge-back, the commands that decide who holds a task and who may remove the workspace.

**Depends on:** none

**Files:**
- Modify: `skills/subagent-driven-development/scripts/sdd-state` (new helper after `publish_dir`, about line 287; `cmd_claim` after the `progress.md` check, about line 906; `cmd_next` before `if [ -e "$WSDIR/claims/task-$t" ]`, about line 1103; `cmd_finish` before `if [ ! -d "$WSDIR/claims/final" ]`, about line 2045; `cmd_merge_back` before `owner_f="$WSDIR/claims/task-$n/owner"`, about line 3038)
- Test: `tests/sdd/state/test-claim-branches.sh`
- Test: `tests/sdd/state/test-next.sh`
- Test: `tests/sdd/state/test-board.sh`
- Test: `tests/sdd/state/test-final.sh`
- Test: `tests/sdd/state/test-merge-back.sh`
- Modify: `docs/site/advanced/sdd-internals.md` (`source-digest:` line)
- Modify: `docs/site/skills/subagent-driven-development.md` (`source-digest:` line)

**Interfaces:**
- Consumes: `hp_contained <root> <relative path>` (sdd-common.sh), the globals `ROOT`, `WS`, `WSDIR` set by `resolve_plan`.
- Produces: `claim_path_ok <leaf>` in sdd-state, where `<leaf>` is `task-N` or `final`. Returns 0 when no component of `plans/$WS/claims/<leaf>` under `$ROOT` is a symbolic link; otherwise prints `sdd-state: $WSDIR/claims/<leaf> is or lies under a symbolic link; refusing to use it as a claim` on stderr and returns 1. Prints nothing else and touches nothing.

**Mirror:** `skills/subagent-driven-development/scripts/sdd-state:277-287` for the helper's comment and shape; `tests/sdd/state/test-claim-branches.sh:186-190` for the checks.

- [ ] **Step 1: Confirm the new check names are unused**

Run, before adding anything:

```bash
grep -rnF -e 'a symbolic link where a task'"'"'s claim directory goes is refused by claim' -e 'a takeover through a symbolic link at a task'"'"'s claim path' -e 'next refuses a symbolic link at a task'"'"'s claim path' -e 'the board reads a symbolic link at a task'"'"'s claim path as a classifier failure' -e 'claim final refuses a symbolic link at the final claim path' -e 'finish refuses a symbolic link at the final claim path' -e 'merge-back refuses a symbolic link at a task'"'"'s claim path' tests/
```

Expected: no output.

- [ ] **Step 2: Add the task-claim checks**

In `tests/sdd/state/test-claim-branches.sh`, insert immediately before its last line, `state_suite_status`:

```bash
# A symbolic link where a task's claim directory goes is refused by claim and by a takeover, and nothing is read or written through it: the state branch never carries a link, so one at a claim path is foreign, and a takeover through it wrote the new owner record into the directory the link named and made a task branch.
mkreg clink; clink=$MR_REPO; wsclink=$MR_WS
mkdir -p "$TEST_ROOT/clink.outside" "$wsclink/claims"
printf 'session=s0\ntime=2026-01-01T00:00:00Z\nworktree=/x\n' > "$TEST_ROOT/clink.outside/owner"
ln -s "$TEST_ROOT/clink.outside" "$wsclink/claims/task-1"
out=$(run_state "$clink" claim docs/plan.md 1 --session s1 2> "$TEST_ROOT/clink.err"); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && grep -qF "claims/task-1 is or lies under a symbolic link; refusing to use it as a claim" "$TEST_ROOT/clink.err"; then pass "a symbolic link where a task's claim directory goes is refused by claim"; else fail "a symbolic link where a task's claim directory goes is refused by claim (rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/clink.err"))"; fi
out=$(run_state "$clink" claim docs/plan.md 1 --session s1 --takeover 2>/dev/null); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [ "$(ls -A "$TEST_ROOT/clink.outside")" = owner ] && [ "$(sed -n 's/^session=//p' "$TEST_ROOT/clink.outside/owner")" = s0 ] && [ "$(readlink "$wsclink/claims/task-1")" = "$TEST_ROOT/clink.outside" ] && [ -z "$(git -C "$clink" branch --list '*task-1*')" ]; then pass "a takeover through a symbolic link at a task's claim path is refused and writes nothing"; else fail "a takeover through a symbolic link at a task's claim path is refused and writes nothing (rc=$rc: $out: outside=$(ls -A "$TEST_ROOT/clink.outside" | tr '\n' ' ') branches=$(git -C "$clink" branch --list '*task-1*' | tr '\n' ' '))"; fi
```

- [ ] **Step 3: Add the next and board checks**

In `tests/sdd/state/test-next.sh`, insert immediately before its last line, `state_suite_status`:

```bash
# A symbolic link where a task's claim directory goes is an error for next, never a claim read through it: one whose owner record names the caller offered the task to it as its own claim.
mkreg nxl; nxl=$MR_REPO; wsnxl=$MR_WS
mkdir -p "$TEST_ROOT/nxl.outside" "$wsnxl/claims"
printf 'session=s1\ntime=2026-01-01T00:00:00Z\nworktree=/x\n' > "$TEST_ROOT/nxl.outside/owner"
ln -s "$TEST_ROOT/nxl.outside" "$wsnxl/claims/task-1"
out=$(run_state "$nxl" next docs/plan.md --session s1 2> "$TEST_ROOT/nxl.err"); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && grep -qF "claims/task-1 is or lies under a symbolic link; refusing to use it as a claim" "$TEST_ROOT/nxl.err"; then pass "next refuses a symbolic link at a task's claim path"; else fail "next refuses a symbolic link at a task's claim path (rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/nxl.err"))"; fi
```

In `tests/sdd/state/test-board.sh`, insert immediately before its last line, `state_suite_status`:

```bash
# A symbolic link where a task's claim directory goes is a classifier failure for the board, never a frontier computed through it: the board still prints and exits 0, with frontier=none, and repeats next's refusal on stderr (today it printed frontier=2,3, reading task 1 as held through the link).
mkreg bdl; bdl=$MR_REPO; wsbdl=$MR_WS
mkdir -p "$TEST_ROOT/bdl.outside" "$wsbdl/claims"
printf 'session=s1\ntime=2026-01-01T00:00:00Z\nworktree=/x\n' > "$TEST_ROOT/bdl.outside/owner"
ln -s "$TEST_ROOT/bdl.outside" "$wsbdl/claims/task-1"
out=$(run_state "$bdl" board docs/plan.md 2> "$TEST_ROOT/bdl.err"); rc=$?
if [ "$rc" -eq 0 ] && printf '%s\n' "$out" | sed -n 1p | grep -q ' frontier=none$' && [ "$(grep -cx 'status=error' "$TEST_ROOT/bdl.err")" = 1 ] && [ "$(grep -c 'claims/task-1 is or lies under a symbolic link; refusing to use it as a claim' "$TEST_ROOT/bdl.err")" = 1 ]; then pass "the board reads a symbolic link at a task's claim path as a classifier failure"; else fail "the board reads a symbolic link at a task's claim path as a classifier failure (rc=$rc: $(printf '%s\n' "$out" | sed -n 1p) :: $(tr '\n' '|' < "$TEST_ROOT/bdl.err"))"; fi
```

- [ ] **Step 4: Add the final-claim and finish checks**

In `tests/sdd/state/test-final.sh`, insert immediately before its last line, `state_suite_status`:

```bash
# A symbolic link where the final claim's directory goes is refused by claim final and by finish, and finish leaves the workspace: a finish that read the holder through the link removed the workspace on an owner record kept outside the state tree.
mkreg flink; flink=$MR_REPO; wsflink=$MR_WS
printf 'Task %s: complete (commits 1111111..2222222, review clean)\n' 1 2 3 >> "$wsflink/progress.md"
run_state "$flink" claim docs/plan.md final --session s1 >/dev/null 2>&1
[ -f "$wsflink/claims/final/owner" ] || fail "precondition: s1 published the final claim"
mv "$wsflink/claims/final" "$TEST_ROOT/flink.outside"; ln -s "$TEST_ROOT/flink.outside" "$wsflink/claims/final"
out=$(run_state "$flink" claim docs/plan.md final --session s1 2> "$TEST_ROOT/flink.err"); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && grep -qF "claims/final is or lies under a symbolic link; refusing to use it as a claim" "$TEST_ROOT/flink.err"; then pass "claim final refuses a symbolic link at the final claim path"; else fail "claim final refuses a symbolic link at the final claim path (rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/flink.err"))"; fi
out=$(run_state "$flink" finish docs/plan.md --session s1 2> "$TEST_ROOT/flink2.err"); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && grep -qF "claims/final is or lies under a symbolic link; refusing to use it as a claim" "$TEST_ROOT/flink2.err" && [ -f "$wsflink/progress.md" ] && [ "$(readlink "$wsflink/claims/final")" = "$TEST_ROOT/flink.outside" ] && [ "$(ls -A "$TEST_ROOT/flink.outside")" = owner ]; then pass "finish refuses a symbolic link at the final claim path and keeps the workspace"; else fail "finish refuses a symbolic link at the final claim path and keeps the workspace (rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/flink2.err") workspace=$([ -f "$wsflink/progress.md" ] && echo present || echo gone))"; fi
```

- [ ] **Step 5: Add the merge-back check**

In `tests/sdd/state/test-merge-back.sh`, insert immediately before its last line, `state_suite_status`:

```bash
# A symbolic link where a task's claim directory goes is an error for merge-back, never a holder read through it, and the integration branch does not move.
mkreg mbl; mbl=$MR_REPO; wsmbl=$MR_WS
mkdir -p "$TEST_ROOT/mbl.outside" "$wsmbl/claims"
printf 'session=s1\ntime=2026-01-01T00:00:00Z\nworktree=/x\n' > "$TEST_ROOT/mbl.outside/owner"
ln -s "$TEST_ROOT/mbl.outside" "$wsmbl/claims/task-1"
hmbl=$(git -C "$mbl" rev-parse main); printf 'Task 1: approved %s\n' "$hmbl" >> "$wsmbl/progress.md"
out=$(run_state "$mbl" merge-back docs/plan.md 1 --session s1 --commit "$hmbl" 2> "$TEST_ROOT/mbl.err"); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && grep -qF "claims/task-1 is or lies under a symbolic link; refusing to use it as a claim" "$TEST_ROOT/mbl.err" && [ "$(git -C "$mbl" rev-parse main)" = "$hmbl" ]; then pass "merge-back refuses a symbolic link at a task's claim path"; else fail "merge-back refuses a symbolic link at a task's claim path (rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/mbl.err"))"; fi
```

- [ ] **Step 6: Run the five suites red**

Run, one at a time:

```bash
bash tests/sdd/state/test-claim-branches.sh
bash tests/sdd/state/test-next.sh
bash tests/sdd/state/test-board.sh
bash tests/sdd/state/test-final.sh
bash tests/sdd/state/test-merge-back.sh
```

Expected: exactly the seven new checks FAIL, every other check PASSES. The failing lines carry today's answers: claim `rc=4: status=held task=1 owner=s0 ...`; takeover `rc=0: status=claimed task=1 takeover=1 ...` with `outside=owner owner.history` and a `task-1.2` branch; next `rc=0: status=next tasks=1,2,3 ...`; board `rc=0: status=board ... frontier=2,3 ::` (nothing on stderr); claim final `rc=0: status=held task=final owner=s1 own=1 ...`; finish `rc=0: status=finished ...`; merge-back `rc=13: status=checked-out worktree=...` (its holder check accepted the linked owner and it went on to the integration branch's checkout test). Quote each failing line in the report. These seven results were measured before the plan was written, with the checks extracted verbatim into `/Users/johnss51/.cache/hyperpowers/probe-links/checks.sh` and `check-board.sh` and run against a5e9507a and against a copy with Steps 7 and 8 applied (`/Users/johnss51/.cache/hyperpowers/probe-links/fixed/`): all seven fail on the first and pass on the second.

- [ ] **Step 7: Add the helper**

In `skills/subagent-driven-development/scripts/sdd-state`, insert after the closing `}` of `publish_dir` (the line after `  return "$rc"`), before the blank line that precedes `write_activity()`:

```bash
# <leaf>: a claim path, task-N or final, before anything reads or writes
# it. A claim is a directory sdd-state publishes itself, and a state branch
# carrying a link is refused when fetched (hp_tree_refusal), so a link at
# or above a claim path was made on this host; an owner record read through
# it would decide who holds a task or may remove the workspace, and a
# takeover would write through it.
claim_path_ok() {
  hp_contained "$ROOT" "plans/$WS/claims/$1" 2>/dev/null && return 0
  echo "sdd-state: $WSDIR/claims/$1 is or lies under a symbolic link; refusing to use it as a claim" >&2
  return 1
}
```

- [ ] **Step 8: Call it from the four commands**

`cmd_claim`: find

```bash
  if [ ! -f "$WSDIR/progress.md" ]; then
    if [ "$n" = final ] && [ "$takeover" -eq 1 ]; then claim_final_orphan; return $?; fi
    hp_unlock; echo "status=no-workspace task=$n"; return 2
  fi
```

and insert directly after it, before `# final is no numbered task: none of the checks below apply to it.`:

```bash
  claim_path_ok "${target##*/}" || { hp_unlock; echo "status=error"; return 2; }
```

`cmd_next`: find `    if [ -e "$WSDIR/claims/task-$t" ]; then` and insert directly before it:

```bash
    claim_path_ok "task-$t" || { echo "status=error"; return 2; }
```

`cmd_finish`: find `  if [ ! -d "$WSDIR/claims/final" ]; then hp_unlock; echo "status=no-final-claim"; return 11; fi` and insert directly before it:

```bash
  claim_path_ok final || { hp_unlock; echo "status=error"; return 2; }
```

`cmd_merge_back`: find `  owner_f="$WSDIR/claims/task-$n/owner"; owner=""` and insert directly before it:

```bash
  claim_path_ok "task-$n" || { hp_unlock; echo "status=error"; return 2; }
```

- [ ] **Step 9: Run the five suites green**

Run the five commands of Step 6 again, one at a time. Expected: every check PASSES, each suite exits 0.

- [ ] **Step 10: Lint, width and docs**

```bash
bash -n skills/subagent-driven-development/scripts/sdd-state
bash tests/shell-lint/test-lint-shell.sh
git diff -U0 -- skills | grep '^+[^+]' | awk 'length > 80'
bash tests/docs/docs-check.sh --digest docs/site/advanced/sdd-internals.md
bash tests/docs/docs-check.sh --digest docs/site/skills/subagent-driven-development.md
```

Expected: lint ends `All shell lint script tests passed`; the width command prints no comment line. Read the claim, next, merge-back and finish paragraphs of both pages (`docs/site/advanced/sdd-internals.md` lines 58-62 and 142 at a5e9507a); neither describes links, so no prose changes unless a sentence is now false. Put each printed digest on its page's `source-digest:` line, then `bash tests/docs/docs-check.sh` prints `docs-check: OK`.

- [ ] **Step 11: Commit**

```bash
git add skills/subagent-driven-development/scripts/sdd-state tests/sdd/state/test-claim-branches.sh tests/sdd/state/test-next.sh tests/sdd/state/test-board.sh tests/sdd/state/test-final.sh tests/sdd/state/test-merge-back.sh docs/site/advanced/sdd-internals.md docs/site/skills/subagent-driven-development.md
git commit -m "fix(sdd-state): refuse a symbolic link at a claim path in claim, next, finish and merge-back"
```

### Task 2: Route the remaining standalone renames through hp_rename

**Risk tier:** high — the receipt and the tracked job's exit file are durable records other machinery reads, and `hp_rename` is shared by every publish in sdd-state and sdd-dir.

**Depends on:** Task 1

Task 1 edits `sdd-state` and refreshes two of the same docs digests; running after it keeps the digests in one order.

**Files:**
- Modify: `skills/subagent-driven-development/scripts/sdd-common.sh:667-678` (`hp_rename`: header comment, opt-in fourth argument)
- Modify: `skills/subagent-driven-development/scripts/sdd-common.sh:1114-1119` (`hp_materialize_plain`'s publish and its comment)
- Modify: `skills/subagent-driven-development/scripts/sdd-state:1926-1941` (`publish_receipt`, its header comment, its test hooks)
- Modify: `skills/subagent-driven-development/scripts/sdd-state:2906-2909` (the amend refresh's rename aside and its comment)
- Modify: `skills/subagent-driven-development/scripts/tracked-job:220-226` (`publish_exit` and its header comment)
- Test: `tests/sdd/test-sdd-common.sh` (after the check at line 466)
- Test: `tests/sdd/test-sdd-state-finish-receipt.sh` (after the check at line 118)
- Modify: `docs/site/advanced/sdd-internals.md` (`source-digest:` line)
- Modify: `docs/site/skills/subagent-driven-development.md` (`source-digest:` line)
- Modify: `docs/site/skills/using-hyperpowers.md` (`source-digest:` line; its `sources:` names `sdd-common.sh`)

**Interfaces:**
- Consumes: `hp_rename <src> <dest> [<prefix>]` (sdd-common.sh): 0 on success; 4 for EISDIR, ENOTEMPTY, EEXIST, ENOTDIR, silently; 2 otherwise, printing `<prefix>: <code>` on stderr when a prefix is given.
- Produces: `hp_rename <src> <dest> [<prefix> [codes]]`. With a fourth argument exactly `codes` and a prefix, a 4 also prints `<prefix>: <code>` on stderr; every call with three arguments or fewer behaves as before. The test hook `HYPERPOWERS_TEST_OCCUPY_RECEIPT=after-check` (with `HYPERPOWERS_TEST_SEAM_MARK=<file>` receiving the occupied path); the existing hook now fires only for the value `1`, which is the only value any test passes.

**Mirror:** `skills/subagent-driven-development/scripts/sdd-state:271` (a caller passing a prefix); `skills/subagent-driven-development/scripts/sdd-dir:334` (`hp_rename "$t" "$dir" 2>/dev/null && continue`, a caller that treats every failure alike); `skills/subagent-driven-development/scripts/sdd-state:263-265` (a test hook that writes `HYPERPOWERS_TEST_SEAM_MARK` and clears itself); `tests/sdd/test-sdd-common.sh:465-466` and `tests/sdd/test-sdd-state-finish-receipt.sh:111-118` for the checks.

Two pieces of this task are new behaviour, each with a check run red first: `hp_rename`'s opt-in (Steps 2-4) and the receipt hook that reaches `publish_receipt`'s refused rename (Steps 5-7). The four swaps themselves keep every outcome; Step 11 shows the amend check fails when the one new line of amend logic, the code extraction, is wrong.

- [ ] **Step 1: Confirm the new check names are unused**

Run, before adding anything:

```bash
grep -rnF -e 'hp_rename names the code of a destination that refuses it when asked with codes' -e 'a receipt name taken after the check is refused by the rename and the receipt takes the next free name' tests/
```

Expected: no output.

- [ ] **Step 2: Add the hp_rename opt-in check**

In `tests/sdd/test-sdd-common.sh`, insert directly after the line that ends `pass "hp_rename refuses a directory onto a non-empty directory with 4, nesting nothing and printing nothing"; else fail ...; fi` (line 466 at a5e9507a):

```bash
# With codes after the prefix, a refusing destination is named too: one line.
hp_rename "$rn/dir" "$rn/full" "sdd-test: could not move" codes 2>"$TEST_ROOT/rn.err"; rc=$?
if [ "$rc" -eq 4 ] && [ -d "$rn/dir" ] && [ ! -e "$rn/full/dir" ] && grep -Eqx 'sdd-test: could not move: (ENOTEMPTY|EEXIST)' "$TEST_ROOT/rn.err" && [ "$(wc -l < "$TEST_ROOT/rn.err" | tr -d ' ')" = 1 ]; then pass "hp_rename names the code of a destination that refuses it when asked with codes"; else fail "hp_rename names the code of a destination that refuses it when asked with codes (rc=$rc: $(tr '\n' '|' < "$TEST_ROOT/rn.err"))"; fi
```

- [ ] **Step 3: Run it red**

```bash
bash tests/sdd/test-sdd-common.sh
```

Expected: exactly the new check FAILS, with `rc=4: ` and nothing after it (today a 4 prints nothing); every other check PASSES. Quote the failing line in the report.

- [ ] **Step 4: Give hp_rename the opt-in**

In `skills/subagent-driven-development/scripts/sdd-common.sh`, replace

```bash
# <src> <dest> [<prefix>]: move src to dest with one rename(2), through
# node's renameSync. Where mv moves src inside a directory at dest, rename(2)
# refuses a non-empty directory, a file onto a directory and a directory
# onto a file or a link, so nothing nests; it replaces a file or a link with
# a file, and an empty directory with a directory. 0 when renamed; 4 when
# dest refused it that way (EISDIR, ENOTEMPTY, EEXIST, ENOTDIR), printing
# nothing; 2 on any other error, printing "<prefix>: <code>" on stderr when
# a prefix is given (the error's message when it carries no code).
hp_rename() { # <src> <dest> [<prefix>]
  node -e 'const fs=require("fs");try{fs.renameSync(process.argv[1],process.argv[2]);}catch(e){if(["EISDIR","ENOTEMPTY","EEXIST","ENOTDIR"].includes(e.code))process.exit(4);if(process.argv[3])process.stderr.write(process.argv[3]+": "+(e.code||e.message)+"\n");process.exit(2);}' "$1" "$2" "${3:-}"
}
```

with

```bash
# <src> <dest> [<prefix> [codes]]: move src to dest with one rename(2),
# through node's renameSync. Where mv moves src inside a directory at dest,
# rename(2) refuses a non-empty directory, a file onto a directory and a
# directory onto a file or a link, so nothing nests; it replaces a file or a
# link with a file, and an empty directory with a directory. 0 when renamed;
# 4 when dest refused it that way (EISDIR, ENOTEMPTY, EEXIST, ENOTDIR); 2 on
# any other error. A 2 prints "<prefix>: <code>" on stderr when a prefix is
# given (the error's message when it carries no code); a 4 prints nothing,
# unless the fourth argument is codes, when it prints the same line.
hp_rename() { # <src> <dest> [<prefix> [codes]]
  node -e 'const fs=require("fs");try{fs.renameSync(process.argv[1],process.argv[2]);}catch(e){const p=process.argv[3];if(["EISDIR","ENOTEMPTY","EEXIST","ENOTDIR"].includes(e.code)){if(p&&process.argv[4]==="codes")process.stderr.write(p+": "+e.code+"\n");process.exit(4);}if(p)process.stderr.write(p+": "+(e.code||e.message)+"\n");process.exit(2);}' "$1" "$2" "${3:-}" "${4:-}"
}
```

Run `bash tests/sdd/test-sdd-common.sh` again. Expected: every check PASSES.

- [ ] **Step 5: Add the receipt check**

In `tests/sdd/test-sdd-state-finish-receipt.sh`, insert directly after the line that ends `pass "a receipt whose name is taken is published beside it under a numeric suffix"; else fail ...; fi` (line 118 at a5e9507a):

```bash
# another repository's finish takes the final name after this one checked it
# and before the rename: the rename refuses the occupied name, which keeps
# only its owner's ledger, nothing nested, and the receipt takes the next
# free name.
ws=$(run_sdd_dir "$repo" docs/plan.md 2>/dev/null)
printf '# SDD ledger — plan: docs/plan.md\nsession s6b: mode worktree on main at %s started 2026-10-23T00:00:00Z\n' "$repo" > "$ws/progress.md"
hold_final "$ws" s6b
rm -f "$TEST_ROOT/occupied.mark"
out=$(cd "$repo" && HYPERPOWERS_TEST_OCCUPY_RECEIPT=after-check HYPERPOWERS_TEST_SEAM_MARK="$TEST_ROOT/occupied.mark" bash "$SDD_STATE" finish docs/plan.md --session s6b); rc=$?
r=$(printf '%s' "$out" | sed -n 's/.*receipt=\([^ ]*\).*/\1/p'); occ=$(cat "$TEST_ROOT/occupied.mark" 2>/dev/null)
if [ "$rc" -eq 0 ] && [ -n "$occ" ] && [ -n "$r" ] && [ "$r" != "$occ" ] && [ -f "$r/FINISHED" ] && grep -q '^session s6b' "$r/progress.md" && [ "$(ls -A "$occ")" = progress.md ] && [ "$(cat "$occ/progress.md")" = "theirs" ]; then pass "a receipt name taken after the check is refused by the rename and the receipt takes the next free name"; else fail "a receipt name taken after the check is refused by the rename and the receipt takes the next free name (rc=$rc: $out: occupied=${occ:-none}: $(ls -A "$occ" 2>/dev/null | tr '\n' ' '))"; fi
```

- [ ] **Step 6: Run it red**

```bash
bash tests/sdd/test-sdd-state-finish-receipt.sh
```

Expected: exactly the new check FAILS with `occupied=none` (today any non-empty value fires the early hook, which occupies the name before the check and writes no mark); every other check PASSES. Quote the failing line in the report. This was measured before the plan was written, with the block run against a5e9507a (`/Users/johnss51/.cache/hyperpowers/probe-links/receipt-block.sh`).

- [ ] **Step 7: Receipt publish through hp_rename, with the late hook**

In `skills/subagent-driven-development/scripts/sdd-state`, replace

```bash
  if [ -n "${HYPERPOWERS_TEST_OCCUPY_RECEIPT:-}" ]; then mkdir -p "$RECEIPT_FINAL" 2>/dev/null; printf 'theirs\n' > "$RECEIPT_FINAL/progress.md" 2>/dev/null; fi
  while [ "$n" -le 10 ]; do
    if [ ! -e "$target" ] && node -e 'require("fs").renameSync(process.argv[1], process.argv[2])' "$RECEIPT_STAGING" "$target" 2>/dev/null; then
      RECEIPT_PATH=$target; return 0
    fi
```

with

```bash
  if [ "${HYPERPOWERS_TEST_OCCUPY_RECEIPT:-}" = 1 ]; then mkdir -p "$RECEIPT_FINAL" 2>/dev/null; printf 'theirs\n' > "$RECEIPT_FINAL/progress.md" 2>/dev/null; fi
  while [ "$n" -le 10 ]; do
    if [ ! -e "$target" ]; then
      # Test hook: HYPERPOWERS_TEST_OCCUPY_RECEIPT=after-check makes another
      # finish take this name after the check above, once.
      if [ "${HYPERPOWERS_TEST_OCCUPY_RECEIPT:-}" = after-check ]; then
        mkdir -p "$target" && printf 'theirs\n' > "$target/progress.md"
        [ -z "${HYPERPOWERS_TEST_SEAM_MARK:-}" ] || printf '%s\n' "$target" > "$HYPERPOWERS_TEST_SEAM_MARK"
        HYPERPOWERS_TEST_OCCUPY_RECEIPT=""
      fi
      if hp_rename "$RECEIPT_STAGING" "$target"; then RECEIPT_PATH=$target; return 0; fi
    fi
```

The lines after it (`    target="$RECEIPT_FINAL-$n"; n=$((n + 1))`, `  done`, `  return 1`) stay. Replace the header comment above `publish_receipt()`,

```bash
# publish_receipt: the rename that turns the staging into a receipt. It goes
# through node because rename(2) refuses to replace a non-empty directory,
# where a shell mv on macOS moves the staging inside it; the name another
# repository's finish took in this same second is left alone and this
# receipt takes the next numeric suffix, which is the name reported.
```

with

```bash
# publish_receipt: the rename that turns the staging into a receipt. It goes
# through hp_rename because rename(2) refuses to replace a non-empty
# directory, where a shell mv on macOS moves the staging inside it; the name
# another repository's finish took in this same second is left alone and
# this receipt takes the next numeric suffix, which is the name reported.
```

Run `bash tests/sdd/test-sdd-state-finish-receipt.sh` again. Expected: every check PASSES. (Measured on a copy with this step applied, `/Users/johnss51/.cache/hyperpowers/probe-links/fixed/`.)

- [ ] **Step 8: Materialize**

In `skills/subagent-driven-development/scripts/sdd-common.sh`, replace

```bash
  if ! node -e 'require("fs").renameSync(process.argv[1], process.argv[2])' "$staging/plans/$ws" "$dest" 2>/dev/null; then rm -rf "$staging"; return 1; fi
```

with

```bash
  if ! hp_rename "$staging/plans/$ws" "$dest"; then rm -rf "$staging"; return 1; fi
```

and replace the comment paragraph above it,

```bash
  # Nothing at the destination is ever cleared by the helper. rename(2)
  # replaces an empty directory atomically and refuses one that holds
  # anything (ENOTEMPTY) or that is not a directory; BSD mv would nest the
  # staged copy inside it. What a human or another tool left there stays
  # for them to remove.
```

with

```bash
  # Nothing at the destination is ever cleared by the helper. rename(2),
  # through hp_rename, replaces an empty directory atomically and refuses
  # one that holds anything (ENOTEMPTY) or that is not a directory; BSD mv
  # would nest the staged copy inside it. What a human or another tool left
  # there stays for them to remove.
```

- [ ] **Step 9: Amend refresh**

In `skills/subagent-driven-development/scripts/sdd-state`, replace

```bash
  if ! rerr=$(node -e 'const fs=require("fs");try{fs.renameSync(process.argv[1],process.argv[2]);}catch(e){process.stdout.write(String(e.code));process.exit(2);}' "$p" "$aside" 2>/dev/null); then
```

with

```bash
  if ! rerr=$(hp_rename "$p" "$aside" rename codes 2>&1); then
    rerr=${rerr#rename: }
```

(`hp_rename` writes nothing to stdout, and with `codes` it writes exactly one stderr line for every failure, so `rerr` holds the same code the inline rename wrote.) The following line, the comment `# Only the empty file this call created is removed, ...`, stays where it is, now after the new `rerr=` line. Replace the comment above the `if`,

```bash
  # One exact rename(2): it replaces a file or a link at the aside name (the
  # link itself, never what it points to) and fails on a directory, where mv
  # would move the plan inside it and could overwrite a file of that name.
```

with

```bash
  # One exact rename(2), through hp_rename: it replaces a file or a link at
  # the aside name (the link itself, never what it points to) and fails on a
  # directory, where mv would move the plan inside it and could overwrite a
  # file of that name. With codes it names the error code of every failure.
```

- [ ] **Step 10: Exit file**

In `skills/subagent-driven-development/scripts/tracked-job`, replace

```bash
  node -e 'require("fs").renameSync(process.argv[1],process.argv[2])' "$RUN_DIR/exit.tmp" "$RUN_DIR/exit" 2>/dev/null || return 1
```

with

```bash
  hp_rename "$RUN_DIR/exit.tmp" "$RUN_DIR/exit" || return 1
```

and replace the header comment above `publish_exit()`,

```bash
# publish_exit <code>: the exit file, written to an exact destination. A shell
# mv would move the file *into* an "exit" directory the command could have
# made through TRACKED_JOB_DIR and report success; rename(2) refuses that, and
# the result is read back before it counts as published.
```

with

```bash
# publish_exit <code>: the exit file, written to an exact destination. A shell
# mv would move the file *into* an "exit" directory the command could have
# made through TRACKED_JOB_DIR and report success; rename(2), through
# hp_rename, refuses that, and the result is read back before it counts as
# published.
```

- [ ] **Step 11: Show the amend check guards the code extraction**

Temporarily change the new line `    rerr=${rerr#rename: }` to `    rerr=${rerr#rename-: }` (the prefix is then not stripped), and run:

```bash
bash tests/sdd/state/test-amend.sh
```

Expected: exactly one check FAILS, `a plan the refresh cannot rename is named with the rename's error, not an aside to remove`, its message showing `failed (rename: EPERM)`. Quote that line in the report. Restore the line to `    rerr=${rerr#rename: }` and confirm with `git diff -- skills/subagent-driven-development/scripts/sdd-state | grep -c 'rename-: '` printing `0`.

- [ ] **Step 12: Run the covering suites green**

Run, one at a time:

```bash
bash tests/sdd/state/test-amend.sh
bash tests/sdd/state/test-hostile-tree.sh
bash tests/sdd/test-sdd-state-finish-receipt.sh
bash tests/sdd/test-tracked-job.sh
bash tests/sdd/test-sdd-common.sh
bash tests/sdd/state/test-claim-branches.sh
bash tests/sdd/state/test-import.sh
```

Expected: every check PASSES, each exits 0 (test-tracked-job.sh may print SKIP lines for checks that need `ps`; a SKIP is not a failure). The last two run `hp_rename`'s other callers (`record_publish`, `publish_dir`), which pass three arguments or fewer.

- [ ] **Step 13: No standalone rename is left**

```bash
grep -n "node -e 'require(\"fs\").renameSync\|renameSync(process.argv\[1\],process.argv\[2\]);}catch(e){process.stdout" skills/subagent-driven-development/scripts/sdd-state skills/subagent-driven-development/scripts/sdd-common.sh skills/subagent-driven-development/scripts/tracked-job skills/subagent-driven-development/scripts/sdd-dir
```

Expected: no output. `grep -n renameSync skills/subagent-driven-development/scripts/*` then lists only `sdd-common.sh` (hp_rename itself), `tracked-job:55` (inside a larger node program) and comment lines.

- [ ] **Step 14: Lint, width and docs**

```bash
bash -n skills/subagent-driven-development/scripts/sdd-state
bash -n skills/subagent-driven-development/scripts/sdd-common.sh
bash -n skills/subagent-driven-development/scripts/tracked-job
bash tests/shell-lint/test-lint-shell.sh
git diff -U0 -- skills tests/sdd/test-sdd-common.sh | grep '^+[^+]' | awk 'length > 80'
bash tests/docs/docs-check.sh --digest docs/site/advanced/sdd-internals.md
bash tests/docs/docs-check.sh --digest docs/site/skills/subagent-driven-development.md
bash tests/docs/docs-check.sh --digest docs/site/skills/using-hyperpowers.md
```

Expected: lint ends `All shell lint script tests passed`; the width command prints no comment line. Put each printed digest on its page's `source-digest:` line, then `bash tests/docs/docs-check.sh` prints `docs-check: OK`. The pages describe none of the four renames' mechanics or hp_rename's arguments; change prose only if a sentence is now false.

- [ ] **Step 15: Commit**

```bash
git add skills/subagent-driven-development/scripts/sdd-state skills/subagent-driven-development/scripts/sdd-common.sh skills/subagent-driven-development/scripts/tracked-job tests/sdd/test-sdd-common.sh tests/sdd/test-sdd-state-finish-receipt.sh docs/site/advanced/sdd-internals.md docs/site/skills/subagent-driven-development.md docs/site/skills/using-hyperpowers.md
git commit -m "refactor(sdd): publish the receipt, the plain workspace, the amend aside and the exit file through hp_rename"
```
