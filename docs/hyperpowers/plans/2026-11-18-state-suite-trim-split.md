# State Suite Split, Trim and Timing Checks Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use hyperpowers:subagent-driven-development (recommended) or hyperpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. A correction added during execution that alters one of the spec's decisions names it: `Correction (<date>), decision <N> (<title>):`.

**Spec:** none

**Goal:** Make the SDD state-branch tests finish well inside Claude Code's 2-hour background limit by splitting the 5,381-line `tests/sdd/test-sdd-state.sh` into independent suites that run in parallel, cutting the 320 checks a per-check review classed as duplicate, detail or obsolete, and replacing the wall-clock assertions that fail on a loaded host.

**Architecture:** The monolith's sections already build their own fixtures. Only four things cross section boundaries: the helper block (lines 1-80), the plain-backend fixture `rp` (lines 364-366), `mkplan` (lines 3667-3671) and `$TEST_ROOT/fakegit/git`, which merge-back already recreates. Task 1 moves the helpers into `tests/sdd/state/lib.sh`, cuts the body into 17 suite files by line range with a one-time script, and turns `tests/sdd/test-sdd-state.sh` into a parallel runner. That keeps the documented command and the `run-offline.sh` glob unchanged. Task 2 replaces the timing assertions. Tasks 3-8 cut checks suite by suite against the committed cut list.

**Tech Stack:** bash (3.2-compatible), git, `xargs -P`, the existing `pass`/`fail` check style.

## Background

A check-by-check review on 2026-11-17/18 classified all 920 checks:

| Class | Checks | Awake minutes |
|---|---|---|
| KEEP-CORE | 336 | 59.1 |
| KEEP-SAFETY | 264 | 55.6 |
| DUP | 216 | 32.1 |
| DETAIL | 102 | 19.1 |
| OBSOLETE | 2 | 0.2 |

The suite runs about 166 minutes when the machine stays awake. A run measured 213.6 minutes, but about 47 of those were laptop sleep. The cost is git process starts, so the suites are CPU-bound and run well in parallel.

`docs/hyperpowers/2026-11-18-state-suite-cut-list.tsv` is that review, one row per check. It is committed with this plan. The columns:

| Column | Meaning |
|---|---|
| `id` | the check's position in the monolith's run order (1-920) |
| `suite` | the suite file the check lands in after Task 1 (`creation` means `tests/sdd/state/test-creation.sh`) |
| `section` | the monolith section header |
| `class` | one of the five classes in the table above |
| `class_detail` | for DUP, the check or suite that covers the same thing (`DUP(#418)`, or a `test-sdd-dir-path.sh` check) |
| `seconds` | the check's measured time, its setup included |
| `check` | the exact `[PASS]` text |
| `why` | the reason for the class |
| `state` | `feeds #N` when a later check depends on state this check's lines create |

## Global Constraints

- This plan changes only files under `tests/`, plus `docs/testing.md`. Nothing under `skills/` or `hooks/` changes.
- `tests/sdd/state/lib.sh` and the runner stay bash 3.2 compatible: no `wait -n`, no associative arrays, no `mapfile`.
- No here-string in any shell file under `tests/` (`tests/hooks/test-no-heredocs-in-hooks.sh` enforces this).
- New files are mode 100644, like `tests/sdd/test-sdd-state.sh`. Every suite is run as `bash <file>`.
- No dollar figures anywhere.
- The logs and scratch files the tasks write go in `/Users/johnss51/.cache/hyperpowers/state-suite-plan/runs/`, never in the repository and never in `/tmp`. Name a log after its task (`task-3.log`). This rule covers the evidence the tasks keep. The runner's and the suites' own temporaries are created with `mktemp -d` and removed on exit, as every suite's `TEST_ROOT` is today.
- A run of several suites can take longer than 10 minutes, so start it in the background and wait in the foreground. Start it with Claude Code's `run_in_background`, as `bash tests/sdd/test-sdd-state.sh <suites> > <log> 2>&1; echo $? > <log>.exit`. Then repeat `bash skills/finishing-a-development-branch/scripts/wait-exit <log>.exit --max-ms 540000` in the foreground, with a 600000 ms tool timeout. `running` means call it again; `exited code=N` is the result. Never start a run with a trailing `&` or `nohup`.
- If a sandboxed suite run fails with `Operation not permitted`, re-run that command with the sandbox disabled and say so in your report.
- **Lossless rule (Task 1).** Sort the `[PASS]` lines of a full runner run (prefix stripped, `LC_ALL=C`). They must equal the sorted `check` column of all 920 cut-list rows. No line holds `[FAIL]`, and the runner's last line is `STATUS: PASSED`.
- **Cut rule (Tasks 3-8).** After a cut task, the sorted `[PASS]` lines of its suites must equal the sorted `check` column of those suites' cut-list rows whose class starts with `KEEP-`. No `[FAIL]`, and the last line is `STATUS: PASSED`. The only names allowed beyond that set are the ones in the task's exceptions file (`runs/task-<N>.exceptions`, one name per line, empty by default). Each exception must be a cut-class name of the task's suites that a kept loop or a kept helper call still prints (cut procedure, item 5). The checker enforces four things:
  - the exceptions file equals exactly the names printed beyond the kept set;
  - every exception is a cut row of the task's suites;
  - no kept name is missing;
  - there are at most 10 exceptions per task.

  The report gives the `file:line` of the kept call or loop behind each exception, and the task reviewer checks each one there.
- **Cut procedure (Tasks 3-8).** A cut task removes its suites' DUP, DETAIL and OBSOLETE checks:
  1. List the rows to cut: `awk -F'\t' -v s="<suite>" 'NR>1 && $2==s && $4 ~ /^(DUP|DETAIL|OBSOLETE)$/ {print $1": "$7" | "$9}' docs/hyperpowers/2026-11-18-state-suite-cut-list.tsv`. Find each check in the suite file by a fixed fragment of its `check` text. Some names hold shell variables, so grep a fragment without them.
  2. Remove the check's assertion: the `if ...; then pass "..."; else fail "..."; fi` line, or its multi-line form.
  3. Decide what happens to the setup lines between the previous assertion and this one:
     - Remove a setup line when no kept check later in the file reads what it creates.
     - When the row's `state` column says `feeds #N` and #N is kept, keep the commands whose effect #N needs. Remove only what nothing reads.
     - When in doubt, keep the setup. A kept line costs seconds. A wrongly removed line can make a later check pass for the wrong reason, or fail.
  4. Remove a comment that described only the removed check. A comment that explains a kept check stays.
  5. A loop can print both kept and cut names. When it iterates over a literal list, drop the cut items from the list and keep the loop, even if one item is left. Three loops are known: `for bad in` in `test-complete-handback.sh` (keep only `111111..2222222`), `for dh in` in `test-deps-register.sh` (keep only `'### Tasks overview'`), and `for sid_bad in` in `test-board.sh` (drop `'x: mode y'`). For any other mixed loop, keep it unchanged, write the cut names it still prints to the task's exceptions file, and list them in your report.

     A helper function can print several checks from one call. Examples are `dep_bad` and `dep_head` in `test-deps-register.sh`, `nh_refused` in `test-next.sh`, `dc_case` in `test-final.sh` and `en_case` in `test-amend.sh`. Handle each call site on its own:
     - When every check a call prints is cut, remove the call and the setup only it uses.
     - When a call prints both kept and cut checks, keep the call and the helper unchanged, and write its cut names to the exceptions file. For example, `nh_refused "a registered plan with level-2 task headings" ...` prints the cut #634 (`next refuses ...`) and the kept #635 (`claim final refuses ...`).
     - Do not add parameters to a helper or split it.

     A helper whose checks are all cut at every call site goes, with its definition.
  6. Do not reword a kept check's name or change its assertion, except where the task says so.
  7. Do not change `tests/sdd/state/lib.sh`.
- **Merge-expected files:** none

## Grounding

- `tests/sdd/test-sdd-state.sh:1-80`: the header and helper block that moves into `lib.sh` (the `pass`/`fail` style, `make_repo`, `make_pair`, `ensure`, `run_state`, `mkreg`).
- `tests/sdd/test-sdd-state.sh:367`: check shape. One `if ...; then pass "<name>"; else fail "<name> (<diagnostics>)"; fi` line.
- `tests/claude-code/test-subagent-driven-development.sh:13` with `tests/claude-code/test-helpers.sh:10`: a suite that sources a shared helper, which finds its own directory through `${BASH_SOURCE[0]}`.
- `tests/run-offline.sh:15-19`: one log per suite plus a `FAILED:` line. The runner mirrors this.
- `tests/sdd/test-sdd-state.sh:593-598`: a condition-based wait, a bounded loop of `sleep 0.1` until a marker file exists.
- `skills/subagent-driven-development/scripts/sdd-common.sh:546-597`: `hp_lock_stale` (stale means older than 10 minutes, and a missing or dead pid) and `hp_lock_at`. `HYPERPOWERS_LOCK_WAIT_STEPS` (default 150) bounds the wait loop. A stale lock is taken over on the first pass, and with zero steps a lock that is not stale returns 2 at once.
- `skills/subagent-driven-development/scripts/tracked-job:24-25`: `GRACE=${TRACKED_JOB_GRACE_S:-5}`, `STOP_WAIT=${TRACKED_JOB_STOP_WAIT_S:-10}`.
- `skills/finishing-a-development-branch/scripts/wait-exit`: waiting on a background run's exit file.
- Parallel test runner: none. No existing script in `tests/` runs suites concurrently.

---

### Task 1: Split the state suite losslessly into parallel suites

**Risk tier:** high: the new runner's exit status is what `tests/run-offline.sh` trusts for the whole state suite, and it runs suites concurrently. The 5,300-line move itself is script-driven and checked line by line.

**Depends on:** none

**Files:**
- Create: `tests/sdd/state/lib.sh`
- Create: `tests/sdd/state/test-creation.sh`, `test-snapshot-claim.sh`, `test-import.sh`, `test-finish-prune.sh`, `test-sync.sh`, `test-sync-backstop.sh`, `test-verify-handoff.sh`, `test-apply-recovery.sh`, `test-hostile-tree.sh`, `test-complete-handback.sh`, `test-deps-register.sh`, `test-claim-branches.sh`, `test-next.sh`, `test-final.sh`, `test-amend.sh`, `test-merge-back.sh`, `test-board.sh` (all under `tests/sdd/state/`)
- Modify (replace): `tests/sdd/test-sdd-state.sh`, which becomes the runner
- Modify: `docs/testing.md:25`

**Interfaces:**
- Produces: `tests/sdd/state/lib.sh`, sourced first by every suite. It defines everything lines 13-80 of the monolith define (`LIB`, `SDD_DIR`, `SDD_STATE`, `failures`, `TEST_ROOT`, `XDG_CACHE_HOME`, `STATE_ROOT`, `pass`, `fail`, `make_repo`, `make_pair`, `ensure`, `materialize`, `state_key`, `fp`, `run_state`, `run_sdd_dir`, `registrations`, `ws_path`, `mkreg`). It also defines `REPO_ROOT`, `make_plain_repo <path>`, `mkplan <name> <plan text>` and `state_suite_status`, the closing STATUS lines.
- Produces: `bash tests/sdd/test-sdd-state.sh [suite ...]`. A suite is named without the `test-` prefix and `.sh` (`sync`, `final`). With no names it runs every `tests/sdd/state/test-*.sh`. `HYPERPOWERS_STATE_JOBS` sets the number of suites run at once, default the CPU count. It prints each suite's log under a `--- <suite>` line in file-name order, then one `suite <name>: PASSED|FAILED (...)` line per suite, then `STATUS: PASSED`, or `STATUS: FAILED (<n> of <m> suites)` with exit 1. An unknown suite name exits 2.
- Produces: the suite file names in the `suite` column of the cut list.

- [ ] **Step 1: Write the split script in scratch**

Save this as `/Users/johnss51/.cache/hyperpowers/state-suite-plan/runs/split.sh`. It is a one-time tool and is not committed. The hash guard refuses any other version of the source, because the line ranges below belong to blob `29079bdbd4d4035b94843a642474b4d7809b0b5a`.

```bash
#!/usr/bin/env bash
# One-time split of tests/sdd/test-sdd-state.sh into tests/sdd/state/.
# Run from the repository root.
set -eu
src=tests/sdd/test-sdd-state.sh
dst=tests/sdd/state
[ "$(git hash-object "$src")" = 29079bdbd4d4035b94843a642474b4d7809b0b5a ] || { echo "split: $src is not the version this map was made for" >&2; exit 2; }
mkdir -p "$dst"
emit() { # <name> <description> <first-last>...
  local name=$1 desc=$2 f r; shift 2
  f="$dst/test-$name.sh"
  {
    echo '#!/usr/bin/env bash'
    echo "# SDD state branch: $desc"
    echo '# Shared setup and helpers: lib.sh. Runs alone, or with the others through tests/sdd/test-sdd-state.sh.'
    echo '# shellcheck source=tests/sdd/state/lib.sh'
    echo '. "$(cd "$(dirname "$0")" && pwd)/lib.sh"'
    for r in "$@"; do sed -n "${r%-*},${r#*-}p" "$src"; done
    echo 'state_suite_status'
  } > "$f"
}
emit creation "checkout creation and recovery (orphan, local and remote modes, crash recovery, foreign and hostile tips, the plain fallback)." 81-556
emit snapshot-claim "snapshot, and claim on an unregistered plan (one winner, re-claim, takeover history, the repository lock)." 558-693
emit import "import of pre-6.17 plain-cache workspaces, the plain fallback over branch state, and import's recoveries." 695-1063 1065-1078 2224-2240 2517-2549 2569-2588
emit finish-prune "finish and prune (removal only after a verified snapshot, refusals, receipts, the tomb quarantine)." 1080-1337
emit sync "sync between hosts (every outcome, ledger merges, recover_apply's crash points)." 1339-1766
emit sync-backstop "sync's pinned fetch, rewrite and discard recovery, and --code-repo." 1767-1820
emit verify-handoff "verify's contract, and handoff's refusals and guarded push." 1823-2042
emit apply-recovery "the apply path (leftover entries, containment, sha256 markers, killed removals, new-ledger and rewrite recovery, the litter sweep)." 2044-2222 2242-2276 2278-2326 2328-2453 2455-2482 2484-2515 2551-2567
emit hostile-tree "a hostile tree is refused on every route to disk (checkout creation, apply, plain extraction)." 2590-2832
emit complete-handback "complete and handback (the stop guard's writers) and the job-scratch ignore rules." 2833-2996
emit deps-register "deps (the plan graph and the overlap check) and register (the plan line, siblings, the lock pair)." 2998-3508
emit claim-branches "claim on registered plans (dependencies, task branches, re-claim and takeover)." 3509-3756
emit next "next, the claimable frontier." 3757-3951
emit final "final (claim, lease, finish)." 3952-4356
emit amend "amend, the plan ref's only writer." 4357-4913
emit merge-back "merge-back, the integration ref's writer." 4914-5192
emit board "board (waiting records, activity and the board)." 5193-5379
```

The ranges leave out exactly lines 557, 694, 1064, 1079, 1338, 1821, 1822, 2043, 2223, 2241, 2277, 2327, 2454, 2483, 2516, 2550, 2568, 2589 and 2997. Each is `echo ""` or an empty line. Lines 1-80 go to `lib.sh` (Step 3), and lines 5380-5381 become `state_suite_status`.

- [ ] **Step 2: Run the split and prove it moved every body line once**

```bash
bash /Users/johnss51/.cache/hyperpowers/state-suite-plan/runs/split.sh
R=/Users/johnss51/.cache/hyperpowers/state-suite-plan/runs
for f in tests/sdd/state/test-*.sh; do sed '1,5d;$d' "$f"; done | LC_ALL=C sort > "$R/split-lines"
git show HEAD:tests/sdd/test-sdd-state.sh | awk 'BEGIN{split("557 694 1064 1079 1338 1821 1822 2043 2223 2241 2277 2327 2454 2483 2516 2550 2568 2589 2997",e," "); for(i in e) ex[e[i]]=1} NR>=81 && NR<=5379 && !(NR in ex)' | LC_ALL=C sort > "$R/orig-lines"
cmp "$R/split-lines" "$R/orig-lines" && echo LOSSLESS-LINES
ls tests/sdd/state/test-*.sh | wc -l
```

Expected: `LOSSLESS-LINES` and `17`.

- [ ] **Step 3: Write `tests/sdd/state/lib.sh`**

Build it from three parts, in this order:

1. The new header:

```bash
#!/usr/bin/env bash
# Shared setup for the SDD state-branch suites in this directory, sourced
# first by each test-*.sh. Two clones of one bare repository at different
# paths stand in for two hosts. Each suite runs under its own temporary root
# and cache and never touches the real ~/.cache, so the suites share nothing
# and can run at once (tests/sdd/test-sdd-state.sh runs them in parallel). No
# pipefail: several checks pipe a producer into grep -q, and under pipefail
# the producer's SIGPIPE would read as a failure.
set -u

STATE_LIB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$STATE_LIB_DIR/../../.." && pwd)"
```

2. Lines 13-80 of the original, verbatim: `git show HEAD:tests/sdd/test-sdd-state.sh | sed -n '13,80p'`. Line 13 is `LIB="$REPO_ROOT/skills/..."` and line 80 is `mkreg`'s closing `}`. The original's lines 11-12 computed `REPO_ROOT` from the script's own directory, which is why part 1 replaces them.

3. The new footer. The `mkplan` lines are the original's lines 3667-3671, verbatim: `git show HEAD:tests/sdd/test-sdd-state.sh | sed -n '3667,3671p'`.

```bash
# make_plain_repo <path>: a repository kept on the plain backend (one failed
# worktree add selects it, and the backend file keeps it), with an empty
# docs/plan.md committed, for the checks that a command reports plain.
make_plain_repo() {
    make_repo "$1"
    ensure "$1" HYPERPOWERS_TEST_FAIL_WORKTREE_ADD=1 >/dev/null 2>&1
    mkdir -p "$1/docs"; : > "$1/docs/plan.md"; git -C "$1" add docs; git -C "$1" commit -qm plan
}
mkplan() { # <name> <plan text>: a repository whose ledger has no plan line
  make_repo "$TEST_ROOT/$1"; mkdir -p "$TEST_ROOT/$1/docs"; printf '%s' "$2" > "$TEST_ROOT/$1/docs/plan.md"
  git -C "$TEST_ROOT/$1" add docs; git -C "$TEST_ROOT/$1" commit -qm plan
  MP_WS=$(ws_path "$TEST_ROOT/$1" "$TEST_ROOT/$1/docs/plan.md"); mkdir -p "$MP_WS"; printf '# SDD ledger — plan: docs/plan.md\n' > "$MP_WS/progress.md"
}
# The closing lines of every suite; the exit status is the suite's.
state_suite_status() {
    if [ "$failures" -gt 0 ]; then echo "STATUS: FAILED ($failures failures)"; exit 1; fi
    echo "STATUS: PASSED"
}
```

If the `mkplan` block printed by the `sed` command differs from the block above, the `sed` output wins. Report the difference.

- [ ] **Step 4: Make the hand edits the split needs**

All six edits are in `tests/sdd/state/`:

1. `test-creation.sh`: replace the three `rp` setup lines (original 364-366) and the two comment lines above them with:

```bash
# The plain-backend fixture, built as the plain-mode checks of the other suites build theirs.
rp="$TEST_ROOT/rp"; make_plain_repo "$rp"
```

Keep the `if [ "$(ensure "$rp" 2>/dev/null)" = "plain ...` check that follows.

2. `test-snapshot-claim.sh`, `test-finish-prune.sh`, `test-sync.sh` and `test-verify-handoff.sh`: after the `. "$(cd "$(dirname "$0")" && pwd)/lib.sh"` line, insert:

```bash
# The plain-backend fixture the plain-mode checks below use.
rp="$TEST_ROOT/rp"; make_plain_repo "$rp"
```

3. `test-claim-branches.sh`: delete the five-line `mkplan() { ... }` definition, which now lives in `lib.sh`. Keep the comment line above it (`# Without a plan line a parse error still refuses; ...`) and the `mkplan ev1 ...` call after it.

4. `test-complete-handback.sh`: after the `lib.sh` line, insert `echo "=== complete and handback ==="`.

5. `test-sync-backstop.sh`: after the `lib.sh` line, insert `echo "=== sync: the pinned fetch and recovery backstops ==="`.

6. `test-final.sh`: no edit. Its `rp="$TEST_ROOT/rp"; make_repo "$rp"` (original line 4288) used to re-initialise the plain fixture by accident. In a suite of its own it builds a fresh repository on the branch backend, the same as its sibling checks. That is the intended fix.

- [ ] **Step 5: Replace `tests/sdd/test-sdd-state.sh` with the runner**

Overwrite the file with exactly this:

```bash
#!/usr/bin/env bash
# Runs the SDD state-branch suites (tests/sdd/state/test-*.sh) in parallel.
# Each suite builds its fixtures under its own temporary root and cache, so
# they share no file, lock or port; their cost is git process starts, so the
# default job count is the CPU count. Prints each suite's log in file-name
# order, one result line per suite, then the overall STATUS.
#
# Usage: bash tests/sdd/test-sdd-state.sh [suite ...]
#   A suite is named without its test- prefix and .sh: sync, final.
#   HYPERPOWERS_STATE_JOBS=<n> runs n suites at once.
set -u
SUITE_DIR="$(cd "$(dirname "$0")" && pwd)/state"
jobs=${HYPERPOWERS_STATE_JOBS:-$(getconf _NPROCESSORS_ONLN 2>/dev/null || echo 4)}
case "$jobs" in ''|*[!0-9]*|0) echo "test-sdd-state: HYPERPOWERS_STATE_JOBS must be a positive integer" >&2; exit 2 ;; esac
OUT=$(mktemp -d) || exit 2
trap 'rm -rf "$OUT"' EXIT
if [ "$#" -gt 0 ]; then
  for n in "$@"; do
    f="$SUITE_DIR/test-${n#test-}"; f="${f%.sh}.sh"
    [ -f "$f" ] || { echo "test-sdd-state: no suite named $n in $SUITE_DIR" >&2; exit 2; }
    printf '%s\n' "$f"
  done > "$OUT/list"
else
  for f in "$SUITE_DIR"/test-*.sh; do [ -f "$f" ] && printf '%s\n' "$f"; done > "$OUT/list"
fi
[ -s "$OUT/list" ] || { echo "test-sdd-state: no suites in $SUITE_DIR" >&2; exit 2; }
# File-name order whatever order the names came in; a suite named twice runs once.
LC_ALL=C sort -u -o "$OUT/list" "$OUT/list"
# One record per suite: its exit status and seconds, read below; xargs's own
# status is not used, so a suite that dies without a record reads as failed.
xargs -P "$jobs" -I{} bash -c 'n=$(basename "$1" .sh); s=$(date +%s); bash "$1" > "$2/$n.log" 2>&1; rc=$?; echo "$rc $(( $(date +%s) - s ))" > "$2/$n.rc"' _ {} "$OUT" < "$OUT/list"
total=0; failed=0
while IFS= read -r f; do n=$(basename "$f" .sh); echo "--- ${n#test-}"; cat "$OUT/$n.log" 2>/dev/null; done < "$OUT/list"
while IFS= read -r f; do
  n=$(basename "$f" .sh); total=$((total + 1)); rc=missing; secs='?'
  [ -f "$OUT/$n.rc" ] && read -r rc secs < "$OUT/$n.rc"
  if [ "$rc" = 0 ] && [ "$(tail -n 1 "$OUT/$n.log" 2>/dev/null)" = "STATUS: PASSED" ]; then
    echo "suite ${n#test-}: PASSED (${secs}s)"
  else
    echo "suite ${n#test-}: FAILED (exit $rc, ${secs}s)"; failed=$((failed + 1))
  fi
done < "$OUT/list"
if [ "$failed" -gt 0 ]; then echo "STATUS: FAILED ($failed of $total suites)"; exit 1; fi
echo "STATUS: PASSED"
```

- [ ] **Step 6: Check the runner's own behavior on two small suites**

```bash
R=/Users/johnss51/.cache/hyperpowers/state-suite-plan/runs
bash tests/sdd/test-sdd-state.sh no-such-suite; echo "exit $?"
bash -n tests/sdd/test-sdd-state.sh tests/sdd/state/lib.sh tests/sdd/state/test-*.sh && echo SYNTAX-OK
HYPERPOWERS_STATE_JOBS=2 bash tests/sdd/test-sdd-state.sh snapshot-claim complete-handback > "$R/task-1.small.log" 2>&1; echo "exit $?"; tail -n 3 "$R/task-1.small.log"
```

Expected:
- The first command prints `test-sdd-state: no suite named no-such-suite in ...` and `exit 2`.
- The second prints `SYNTAX-OK`.
- The third (about 6 minutes, so give it a 600000 ms tool timeout) prints `exit 0` and ends with `suite complete-handback: PASSED (...)`, `suite snapshot-claim: PASSED (...)` and `STATUS: PASSED`.

Then check the runner's failure paths and its ordering against three stand-in suites in a temporary copy:

```bash
R=/Users/johnss51/.cache/hyperpowers/state-suite-plan/runs
T=$(mktemp -d); mkdir -p "$T/sdd/state"; cp tests/sdd/test-sdd-state.sh "$T/sdd/"
printf 'echo "  [PASS] a"\necho "STATUS: PASSED"\n' > "$T/sdd/state/test-alpha.sh"
printf 'echo "  [FAIL] b"\necho "STATUS: FAILED (1 failures)"\nexit 1\n' > "$T/sdd/state/test-beta.sh"
printf 'echo "  [PASS] c"\n' > "$T/sdd/state/test-gamma.sh"
bash "$T/sdd/test-sdd-state.sh" gamma beta alpha alpha > "$R/task-1.neg.log" 2>&1; echo "exit $?"
grep '^suite \|^STATUS: FAILED (2\|^---' "$R/task-1.neg.log"
rm -rf "$T"
```

`test-gamma.sh` exits 0 but prints no STATUS line, like a suite cut off partway through. Expected:
- `exit 1`.
- `--- alpha`, `--- beta`, `--- gamma`, in that order, though the names came in reverse and `alpha` twice.
- `suite alpha: PASSED (...)`, `suite beta: FAILED (exit 1, ...)`, `suite gamma: FAILED (exit 0, ...)`.
- `STATUS: FAILED (2 of 3 suites)`.

If `shellcheck` is on PATH, also run `shellcheck -x tests/sdd/test-sdd-state.sh tests/sdd/state/lib.sh` and fix anything it reports in those two files. Leave the moved suite bodies alone.

- [ ] **Step 7: Run every suite and apply the lossless rule**

Start in the background (see Global Constraints): `bash tests/sdd/test-sdd-state.sh > /Users/johnss51/.cache/hyperpowers/state-suite-plan/runs/task-1.log 2>&1; echo $? > /Users/johnss51/.cache/hyperpowers/state-suite-plan/runs/task-1.log.exit`. Wait with `wait-exit` until it prints `exited code=...`. Expect about 20-30 minutes on a loaded laptop. Then:

```bash
R=/Users/johnss51/.cache/hyperpowers/state-suite-plan/runs
awk -F'\t' 'NR>1 {print $7}' docs/hyperpowers/2026-11-18-state-suite-cut-list.tsv | LC_ALL=C sort > "$R/task-1.expected"
grep -o '\[PASS\].*' "$R/task-1.log" | sed 's/^\[PASS\] //' | LC_ALL=C sort > "$R/task-1.got"
diff "$R/task-1.expected" "$R/task-1.got" && ! grep -q '\[FAIL\]' "$R/task-1.log" && [ "$(tail -n 1 "$R/task-1.log")" = "STATUS: PASSED" ] && echo LOSSLESS
grep '^suite ' "$R/task-1.log"
```

Expected: `LOSSLESS`, and 17 `suite ...: PASSED (Ns)` lines. Quote the 17 lines in your report.

If one of the three `final` checks run by the formerly accidental plain fixture fails on the branch backend, report it as BLOCKED with the check's output. Do not work around it. The three checks start with `claim and next still refuse a plan path whose file is gone`, `closing resolves`, and `release resolves`.

- [ ] **Step 8: Update `docs/testing.md:25`**

In the command cell of the `tests/sdd/` row, replace `` `bash tests/sdd/test-sdd-state.sh` `` with:

```markdown
`bash tests/sdd/test-sdd-state.sh` (runs the state-branch suites in `tests/sdd/state/` in parallel; name suites to run a subset, as in `bash tests/sdd/test-sdd-state.sh sync final`, and set `HYPERPOWERS_STATE_JOBS` to change how many run at once)
```

Leave the rest of the row unchanged. No page under `docs/site/` lists this suite in its `sources:` front matter (`grep -rln 'test-sdd-state' docs/site` prints nothing), so no digest changes.

- [ ] **Step 9: Commit**

```bash
git add tests/sdd/state tests/sdd/test-sdd-state.sh docs/testing.md
git commit -m "test(sdd-state): split the state suite into parallel suites under tests/sdd/state"
```

---

### Task 2: Replace the wall-clock assertions that fail on a loaded host

**Risk tier:** high: the checks it rewrites are the tests of lock takeover, lock waiting and process supervision, and one part starts with an unconfirmed cause.

**Depends on:** Task 1

**Files:**
- Modify: `tests/sdd/test-sdd-common.sh:127-154`
- Modify: `tests/sdd/test-tracked-job.sh:315-316`
- Modify: `tests/sdd/state/test-snapshot-claim.sh`, the check `claim waits for the repository lock, so it serializes with finish` (original lines 652-654)

**Interfaces:**
- Consumes: `tests/sdd/state/test-snapshot-claim.sh` from Task 1, and `hp_lock`, `hp_checkout_path`, `HYPERPOWERS_LOCK_WAIT_STEPS` from `sdd-common.sh`.
- Produces: no new names. Check names stay the same, except for the one check Step 3 adds to `test-sdd-common.sh`.

**Mirror:** `tests/sdd/test-sdd-state.sh:593-598` (bounded condition wait on a marker file)

The root cause, measured on 2026-11-18: the stale-lock takeover at `test-sdd-common.sh:140` always succeeded (rc 0, history line written, guard gone, zero wait steps). But it starts about 27 processes, and at host load 10-25 a few starts stall 0.3-0.9 s, so the elapsed time ran 0.26-8.2 s against a 2 s bound. Inside the sandbox the check fails every time. The fix asserts what the bound stood for, that the takeover does not wait, by allowing zero wait steps instead of timing the call. Two lower-bound checks (`-ge 1` after a `sleep 0.3` head start) can fail the same way when the holder starts late. They get a release marker instead.

- [ ] **Step 1: Show the failure**

Run `bash tests/sdd/test-sdd-common.sh > /Users/johnss51/.cache/hyperpowers/state-suite-plan/runs/task-2.common-before.log 2>&1; grep FAIL /Users/johnss51/.cache/hyperpowers/state-suite-plan/runs/task-2.common-before.log` in the sandbox.

Expected: `[FAIL] a stale lock with a dead pid is taken over, recorded, and the guard released (rc=0)`. If it passes, run it twice more and record the outcomes. The edit is still owed, because the bound fails at load outside the sandbox too (2 of 2 runs on base 94d72f0f).

- [ ] **Step 2: Replace the fresh-lock wait check (lines 127-134)**

Replace the lines from `bash -c '. "$1"; hp_lock "$2"; sleep 1.5; hp_unlock' _ "$LIB" "$lock_repo" &` through the `pass "a second caller waits for a fresh lock and then takes it"` line with:

```bash
bash -c '. "$1"; hp_lock "$2" && : > "$3.ready"; sleep 1; : > "$3"; hp_unlock' _ "$LIB" "$lock_repo" "$TEST_ROOT/lock.released" &
holder=$!
# Start only once the holder owns the lock, however slowly it started, so
# this caller cannot take the lock first.
n=0; while [ ! -e "$TEST_ROOT/lock.released.ready" ] && [ "$n" -lt 200 ]; do sleep 0.05; n=$((n + 1)); done
if [ ! -e "$TEST_ROOT/lock.released.ready" ]; then
    wait "$holder"
    fail "a second caller waits for a fresh lock and then takes it (the holder did not take the lock within 10s)"
else
    hp_lock "$lock_repo"; rc=$?
    # The holder writes the marker before it unlocks, so the marker exists
    # here only if this call waited for the release.
    if [ -e "$TEST_ROOT/lock.released" ]; then after_release=1; else after_release=0; fi
    wait "$holder"
    if [ "$rc" -eq 0 ] && [ "$after_release" = 1 ]; then pass "a second caller waits for a fresh lock and then takes it"; else fail "a second caller waits for a fresh lock and then takes it (rc=$rc, after release=$after_release)"; fi
fi
```

- [ ] **Step 3: Replace the two takeover bounds (lines 138-141 and 151-154), and prove zero steps still refuses a live lock**

Just before line 138, the first `mkdir -p "$lock_dir"; printf 'session=old\npid=%s\nhost=x\ntime=t\n' "$DEAD_A" > "$lock_dir/owner"` line (it opens the dead-pid case, right after `hp_unlock removes the lock`), insert this new check:

```bash
# Zero wait steps cannot take a lock by waiting: an old lock whose owner is
# alive (this shell) is refused at once and left in place. This is what makes
# the zero-step takeover checks below mean "taken over without waiting".
mkdir -p "$lock_dir"; printf 'session=live\npid=%s\nhost=x\ntime=t\n' "$$" > "$lock_dir/owner"; touch -t 202601010000 "$lock_dir"
HYPERPOWERS_LOCK_WAIT_STEPS=0 hp_lock "$lock_repo" 2>/dev/null; rc=$?
if [ "$rc" -eq 2 ] && grep -q '^session=live$' "$lock_dir/owner"; then pass "with zero wait steps an old lock whose owner lives is refused at once and kept"; else fail "with zero wait steps an old lock whose owner lives is refused at once and kept (rc=$rc)"; fi
rm -rf "$lock_dir"
```

Then replace `start=$(date +%s); hp_lock "$lock_repo"; rc=$?; end=$(date +%s)` and the dead-pid assertion after it with:

```bash
# Zero wait steps: the takeover must succeed on its first pass, however slowly
# the host runs; a wall-clock bound here failed under load.
HYPERPOWERS_LOCK_WAIT_STEPS=0 hp_lock "$lock_repo"; rc=$?
if [ "$rc" -eq 0 ] && grep -q 'takeover' "$lock_dir-history" && [ ! -d "$lock_dir.takeover" ]; then pass "a stale lock with a dead pid is taken over, recorded, and the guard released"; else fail "a stale lock with a dead pid is taken over, recorded, and the guard released (rc=$rc)"; fi
```

In the stranded-guard case, replace `start=$(date +%s); hp_lock "$lock_repo"; rc=$?; end=$(date +%s)` and its assertion with:

```bash
HYPERPOWERS_LOCK_WAIT_STEPS=0 hp_lock "$lock_repo"; rc=$?
if [ "$rc" -eq 0 ] && [ ! -d "$lock_dir.takeover" ]; then pass "a stranded takeover guard is cleared and the lock taken"; else fail "a stranded takeover guard is cleared and the lock taken (rc=$rc)"; fi
```

`hp_lock_at` removes a guard older than two minutes and then takes the stale lock, both in the first pass of its loop (`sdd-common.sh:575-588`), so zero steps is enough.

- [ ] **Step 4: Run the common suite in the sandbox and outside it**

```bash
R=/Users/johnss51/.cache/hyperpowers/state-suite-plan/runs
for i in 1 2 3; do bash tests/sdd/test-sdd-common.sh > "$R/task-2.common-$i.log" 2>&1; echo "run $i exit $?"; done
grep -h 'FAIL\|zero wait steps' "$R"/task-2.common-[123].log
```

Expected: three `exit 0`, the new check passing in each run, and no `FAIL` line. Run the same loop once more with the sandbox disabled, and record both results.

- [ ] **Step 5: Make the state suite's lock-wait check deterministic**

In `tests/sdd/state/test-snapshot-claim.sh`, replace these three lines:

```bash
bash -c '. "$1"; hp_lock "$2"; sleep 1.5; hp_unlock' _ "$LIB" "$c1" &
sleep 0.3; start=$(date +%s); out=$(run_state "$c1" claim docs/plan.md 4 --session s-seven); end=$(date +%s); wait
if [ "$out" = "status=claimed task=4 branch=none" ] && [ $((end - start)) -ge 1 ]; then pass "claim waits for the repository lock, so it serializes with finish"; else fail "claim waits for the repository lock ($out, waited $((end - start))s)"; fi
```

with:

```bash
bash -c '. "$1"; hp_lock "$2" && : > "$3.ready"; sleep 1; : > "$3"; hp_unlock' _ "$LIB" "$c1" "$TEST_ROOT/c1.released" &
# The claim starts only once the holder owns the lock, however slowly it
# started; the holder writes the marker before it unlocks, so a claim that
# waited finds it.
n=0; while [ ! -e "$TEST_ROOT/c1.released.ready" ] && [ "$n" -lt 200 ]; do sleep 0.05; n=$((n + 1)); done
if [ ! -e "$TEST_ROOT/c1.released.ready" ]; then
  wait
  fail "claim waits for the repository lock (the holder did not take the lock within 10s)"
else
  out=$(run_state "$c1" claim docs/plan.md 4 --session s-seven)
  if [ -e "$TEST_ROOT/c1.released" ]; then after_release=1; else after_release=0; fi
  wait
  if [ "$out" = "status=claimed task=4 branch=none" ] && [ "$after_release" = 1 ]; then pass "claim waits for the repository lock, so it serializes with finish"; else fail "claim waits for the repository lock ($out, after release=$after_release)"; fi
fi
```

The holder takes the same lock the claim takes: an unregistered plan's claim uses `hp_lock` on the repository, not the lock pair.

Then run `HYPERPOWERS_STATE_JOBS=1 bash tests/sdd/test-sdd-state.sh snapshot-claim` (about 3 minutes; tool timeout 600000). Expected: `STATUS: PASSED`.

- [ ] **Step 6: Confirm the cause of the tracked-job stop failure before changing its assertion**

`test-tracked-job.sh:316` failed 3 times at load with `(rc=0: status=stopped, exit=137)`. So rc, output and exit code were right, and one of the other three terms failed: the recorded state, the `-le 15` elapsed bound, or the ledger line count. The current message does not say which.

`Unknown:` which term fails. Validate it through the diagnostic message below and the loaded runs in this step, before Step 7.

First change only the `else fail ...` message of line 316:

```bash
else fail "stop ends a TERM-resistant command through the supervisor (rc=$rc: $out, exit=$(cat "$j13/exit" 2>/dev/null), state=$(meta "$j13" state), elapsed=$((t1 - t0))s, ledger lines=$(grep -c "^job s1 .*: stubborn stopped jobdir=$j13\$" "$ws/progress.md"))"; fi
```

Then save this script as `/Users/johnss51/.cache/hyperpowers/state-suite-plan/runs/tj-load.sh` and run it with the sandbox disabled. The suite's process checks need `ps`, which the sandbox blocks.

```bash
#!/usr/bin/env bash
# Run test-tracked-job.sh three times with one busy loop per CPU, then stop the loops.
set -u
R=/Users/johnss51/.cache/hyperpowers/state-suite-plan/runs
n=$(getconf _NPROCESSORS_ONLN); pids=""
trap 'kill $pids 2>/dev/null' EXIT
for i in $(seq "$n"); do ( while :; do :; done ) & pids="$pids $!"; done
for run in 1 2 3; do bash tests/sdd/test-tracked-job.sh > "$R/task-2.tj-load-$run.log" 2>&1; echo "run $run exit $?"; done
grep -h 'TERM-resistant' "$R"/task-2.tj-load-[123].log
```

Use a 600000 ms tool timeout. Record which term failed in each failing run.

- [ ] **Step 7: Fix the tracked-job assertion by what Step 6 showed**

Take exactly one of these branches:

- **Only `elapsed` exceeded 15 s** (state `stopped`, one ledger line): the bound is the same kind of timing check as the lock bound. `stop` returns 0 only after it has seen the job end within its own `TRACKED_JOB_STOP_WAIT_S` window; otherwise it returns nonzero. So rc 0 already proves the stop did not hang. Pass that window explicitly and drop the wall-clock term. Change the stop call on line 315 to `t0=$(date +%s); out=$(TRACKED_JOB_GRACE_S=1 TRACKED_JOB_STOP_WAIT_S=10 tj stop "$j13"); rc=$?; t1=$(date +%s)`. Remove `&& [ $((t1 - t0)) -le 15 ]` from line 316. Keep `elapsed=` in the fail message. Add the comment `# rc 0 means stop saw the job end within TRACKED_JOB_STOP_WAIT_S; a wall-clock bound here failed under load.` above line 315. Re-run `tj-load.sh`. Expected: three `exit 0`.
- **The state or the ledger line count was wrong:** that is a defect in `tracked-job` or a race in the test, not a timing artifact, and fixing it is outside this plan. Keep the diagnostic message, stop, and report BLOCKED with the three logs' TERM-resistant lines.
- **No run failed:** run `tj-load.sh` once more with twice as many busy loops (change `seq "$n"` to `seq $((n * 2))`). If a run fails now, take the matching branch above. If none does, the cause stays unconfirmed. Your human partner decided on 2026-11-18 that this bound changes only after its cause is confirmed, so keep the diagnostic message and the bound, and report all six passing runs. A later failure will then name its term.

- [ ] **Step 8: Commit**

```bash
git add tests/sdd/test-sdd-common.sh tests/sdd/test-tracked-job.sh tests/sdd/state/test-snapshot-claim.sh
git commit -m "test(sdd): assert lock takeovers and waits by state, not by wall-clock time"
```

The commit body names the tracked-job branch Step 7 took.

---

### Task 3: Cut the creation, snapshot-claim, import and finish-prune suites

**Risk tier:** standard: judgment over which setup lines later checks need, across four files.

**Depends on:** Task 1, Task 2

**Files:**
- Modify: `tests/sdd/state/test-creation.sh` (23 checks to cut), `tests/sdd/state/test-snapshot-claim.sh` (7), `tests/sdd/state/test-import.sh` (29), `tests/sdd/state/test-finish-prune.sh` (17)

**Interfaces:**
- Consumes: the suite files from Task 1, the cut list, and the cut procedure and cut rule in Global Constraints.
- Produces: nothing other tasks read.

Notes from the review for these suites:
- In `test-creation.sh`, the plain fixture `rp` (the `make_plain_repo` line) feeds only the check `the plain fixture repository stays plain`, which is cut. Remove both. The other suites build their own `rp`.
- These cut checks feed kept ones. Keep the setup those need: #13 (feeds #14, #15, #18-#21), #17 (#18), #22 (#23), #38 (#39), #42 (#44; repository `r7` stays), #72 (#73), #108 (#109, #110), #129 (#130), #135 (#136), #153 (#154), #163 (#164), #166 (#167).
- These cut blocks free their setup with them: `p5` (#145 and #146), `i25` (#133 and #134), `p4` (#64 and #65), #101, the retries #105, #116, #123, #139 and #144, the `c3` block (#88), #80 and #47.
- Two `import` checks print the same text, `after that repair the import completes with the ledger in place` (#142 and #144). Both are cut. The cut rule compares sorted lists line by line, so a repeated name counts once per occurrence.

- [ ] **Step 1: List the cut rows for each suite**

Run the cut procedure's item 1 `awk` for `creation`, `snapshot-claim`, `import` and `finish-prune`. Expected counts: 23, 7, 29 and 17.

- [ ] **Step 2: Cut `test-creation.sh` and `test-snapshot-claim.sh`**

Follow the cut procedure items 2-7.

- [ ] **Step 3: Cut `test-import.sh` and `test-finish-prune.sh`**

Follow the cut procedure items 2-7.

- [ ] **Step 4: Check syntax**

Run `bash -n tests/sdd/state/test-creation.sh tests/sdd/state/test-snapshot-claim.sh tests/sdd/state/test-import.sh tests/sdd/state/test-finish-prune.sh && echo SYNTAX-OK`. Expected: `SYNTAX-OK`.

- [ ] **Step 5: Run the four suites and apply the cut rule**

Start in the background: `bash tests/sdd/test-sdd-state.sh creation snapshot-claim import finish-prune > /Users/johnss51/.cache/hyperpowers/state-suite-plan/runs/task-3.log 2>&1; echo $? > /Users/johnss51/.cache/hyperpowers/state-suite-plan/runs/task-3.log.exit`. Wait with `wait-exit`. Then:

```bash
R=/Users/johnss51/.cache/hyperpowers/state-suite-plan/runs
awk -F'\t' -v s=" creation snapshot-claim import finish-prune " 'NR>1 && index(s, " "$2" ") && $4 ~ /^KEEP-/ {print $7}' docs/hyperpowers/2026-11-18-state-suite-cut-list.tsv | LC_ALL=C sort > "$R/task-3.expected"
awk -F'\t' -v s=" creation snapshot-claim import finish-prune " 'NR>1 && index(s, " "$2" ") && $4 ~ /^(DUP|DETAIL|OBSOLETE)$/ {print $7}' docs/hyperpowers/2026-11-18-state-suite-cut-list.tsv | LC_ALL=C sort > "$R/task-3.cutnames"
touch "$R/task-3.exceptions"; LC_ALL=C sort -o "$R/task-3.exceptions" "$R/task-3.exceptions"
grep -o '\[PASS\].*' "$R/task-3.log" | sed 's/^\[PASS\] //' | LC_ALL=C sort > "$R/task-3.got"
LC_ALL=C comm -23 "$R/task-3.got" "$R/task-3.expected" > "$R/task-3.extra"      # printed beyond the kept set
LC_ALL=C comm -13 "$R/task-3.got" "$R/task-3.expected" > "$R/task-3.missing"    # kept but not printed
LC_ALL=C comm -23 "$R/task-3.exceptions" "$R/task-3.cutnames" > "$R/task-3.badexc" # exceptions that are not cut rows of these suites
cmp -s "$R/task-3.extra" "$R/task-3.exceptions"; x=$?
f=$(grep -c '\[FAIL\]' "$R/task-3.log"); last=$(tail -n 1 "$R/task-3.log"); e=$(wc -l < "$R/task-3.exceptions" | tr -d ' ')
echo "extra-equals-exceptions=$x missing=$(wc -l < "$R/task-3.missing" | tr -d ' ') bad-exceptions=$(wc -l < "$R/task-3.badexc" | tr -d ' ') exceptions=$e fail-lines=$f last=$last"
[ "$x" -eq 0 ] && [ ! -s "$R/task-3.missing" ] && [ ! -s "$R/task-3.badexc" ] && [ "$e" -le 10 ] && [ "$f" -eq 0 ] && [ "$last" = "STATUS: PASSED" ] && echo CUT-OK
grep '^suite ' "$R/task-3.log"
```

Expected: `CUT-OK`. Quote the `suite` lines with their seconds, and the exceptions file's lines if it is not empty.

- [ ] **Step 6: Commit**

```bash
git add tests/sdd/state/test-creation.sh tests/sdd/state/test-snapshot-claim.sh tests/sdd/state/test-import.sh tests/sdd/state/test-finish-prune.sh
git commit -m "test(sdd-state): cut duplicate and detail checks from creation, snapshot, import and finish"
```

---

### Task 4: Cut the sync, sync-backstop, verify-handoff and apply-recovery suites

**Risk tier:** standard: judgment over setup in the serial sync chain, across four files.

**Depends on:** Task 1

**Files:**
- Modify: `tests/sdd/state/test-sync.sh` (24 checks to cut), `tests/sdd/state/test-sync-backstop.sh` (3), `tests/sdd/state/test-verify-handoff.sh` (9), `tests/sdd/state/test-apply-recovery.sh` (24)

**Interfaces:**
- Consumes: the suite files from Task 1, the cut list, and the cut procedure and cut rule in Global Constraints.
- Produces: nothing other tasks read.

Notes from the review for these suites:
- The sync `p7` chain (#205-#287) is one serial chain. Most blocks need only "B level with the remote" from what came before. So a cut block can go whole, setup included, when the next kept block does not read its results. Examples are block 7e (#235, #236) and #223. In `test-sync-backstop.sh`, the `fin2` block (#294, #295) goes whole.
- These cut checks feed kept ones. Keep the setup those need: #216 (feeds #217), #241 (#243, #246-#248, #251, #252, and later), #242 (#243), #271 (#272), #300 (#301-#306, and later), #307 (#308-#310), #328 and #330 (#331, #332), #352 and #353 (#354), #362 and #363 (#364), #387 (#388, #389).
- In the kept check #244 (`deletion-only apply with a directory link`), remove only the `keep.restore.123` clause. It has been vestigial since d24b175e moved restore copies to the root `.restore` sidecar, and no sweep of `*.restore.*` inside workspaces remains. Its name stays.
- #262 is cut. It never runs `sdd-state` and cannot fail.

- [ ] **Step 1: List the cut rows for each suite**

Run the cut procedure's item 1 `awk` for `sync`, `sync-backstop`, `verify-handoff` and `apply-recovery`. Expected counts: 24, 3, 9 and 24.

- [ ] **Step 2: Cut `test-sync.sh` and `test-sync-backstop.sh`, and trim #244's clause**

Follow the cut procedure items 2-7.

- [ ] **Step 3: Cut `test-verify-handoff.sh` and `test-apply-recovery.sh`**

Follow the cut procedure items 2-7.

- [ ] **Step 4: Check syntax**

Run `bash -n tests/sdd/state/test-sync.sh tests/sdd/state/test-sync-backstop.sh tests/sdd/state/test-verify-handoff.sh tests/sdd/state/test-apply-recovery.sh && echo SYNTAX-OK`. Expected: `SYNTAX-OK`.

- [ ] **Step 5: Run the four suites and apply the cut rule**

Start in the background: `bash tests/sdd/test-sdd-state.sh sync sync-backstop verify-handoff apply-recovery > /Users/johnss51/.cache/hyperpowers/state-suite-plan/runs/task-4.log 2>&1; echo $? > /Users/johnss51/.cache/hyperpowers/state-suite-plan/runs/task-4.log.exit`. Wait with `wait-exit`. Then:

```bash
R=/Users/johnss51/.cache/hyperpowers/state-suite-plan/runs
awk -F'\t' -v s=" sync sync-backstop verify-handoff apply-recovery " 'NR>1 && index(s, " "$2" ") && $4 ~ /^KEEP-/ {print $7}' docs/hyperpowers/2026-11-18-state-suite-cut-list.tsv | LC_ALL=C sort > "$R/task-4.expected"
awk -F'\t' -v s=" sync sync-backstop verify-handoff apply-recovery " 'NR>1 && index(s, " "$2" ") && $4 ~ /^(DUP|DETAIL|OBSOLETE)$/ {print $7}' docs/hyperpowers/2026-11-18-state-suite-cut-list.tsv | LC_ALL=C sort > "$R/task-4.cutnames"
touch "$R/task-4.exceptions"; LC_ALL=C sort -o "$R/task-4.exceptions" "$R/task-4.exceptions"
grep -o '\[PASS\].*' "$R/task-4.log" | sed 's/^\[PASS\] //' | LC_ALL=C sort > "$R/task-4.got"
LC_ALL=C comm -23 "$R/task-4.got" "$R/task-4.expected" > "$R/task-4.extra"      # printed beyond the kept set
LC_ALL=C comm -13 "$R/task-4.got" "$R/task-4.expected" > "$R/task-4.missing"    # kept but not printed
LC_ALL=C comm -23 "$R/task-4.exceptions" "$R/task-4.cutnames" > "$R/task-4.badexc" # exceptions that are not cut rows of these suites
cmp -s "$R/task-4.extra" "$R/task-4.exceptions"; x=$?
f=$(grep -c '\[FAIL\]' "$R/task-4.log"); last=$(tail -n 1 "$R/task-4.log"); e=$(wc -l < "$R/task-4.exceptions" | tr -d ' ')
echo "extra-equals-exceptions=$x missing=$(wc -l < "$R/task-4.missing" | tr -d ' ') bad-exceptions=$(wc -l < "$R/task-4.badexc" | tr -d ' ') exceptions=$e fail-lines=$f last=$last"
[ "$x" -eq 0 ] && [ ! -s "$R/task-4.missing" ] && [ ! -s "$R/task-4.badexc" ] && [ "$e" -le 10 ] && [ "$f" -eq 0 ] && [ "$last" = "STATUS: PASSED" ] && echo CUT-OK
grep '^suite ' "$R/task-4.log"
```

Expected: `CUT-OK`. Quote the `suite` lines with their seconds, and the exceptions file's lines if it is not empty.

- [ ] **Step 6: Commit**

```bash
git add tests/sdd/state/test-sync.sh tests/sdd/state/test-sync-backstop.sh tests/sdd/state/test-verify-handoff.sh tests/sdd/state/test-apply-recovery.sh
git commit -m "test(sdd-state): cut duplicate and detail checks from sync, verify, handoff and the apply path"
```

---

### Task 5: Cut the hostile-tree, complete-handback and deps-register suites

**Risk tier:** standard: judgment over shared fixtures across three files.

**Depends on:** Task 1

**Files:**
- Modify: `tests/sdd/state/test-hostile-tree.sh` (11 checks to cut), `tests/sdd/state/test-complete-handback.sh` (23), `tests/sdd/state/test-deps-register.sh` (17)

**Interfaces:**
- Consumes: the suite files from Task 1, the cut list, and the cut procedure and cut rule in Global Constraints.
- Produces: nothing other tasks read.

Notes from the review for these suites:
- These cut checks feed kept ones. Keep the setup those need: #413 (feeds #415, #417 and #418; the plain host's call stays as setup), #414 (#415), #453 and #454 (#455), #472 (#473, #474), #487 (#489).
- #413 is a DUP of #42, which Task 3 cuts. Both are covered by `tests/claude-code/test-sdd-dir-path.sh` ("a failed worktree add prints the plain-cache workspace" and "the plain backend persists for later calls"), which stays.
- #423 is cut. It counts stderr lines, and it passes without testing anything when the suite runs as root.

- [ ] **Step 1: List the cut rows for each suite**

Run the cut procedure's item 1 `awk` for `hostile-tree`, `complete-handback` and `deps-register`. Expected counts: 11, 23 and 17.

- [ ] **Step 2: Cut `test-hostile-tree.sh` and `test-complete-handback.sh`**

Follow the cut procedure items 2-7.

- [ ] **Step 3: Cut `test-deps-register.sh`**

Follow the cut procedure items 2-7.

- [ ] **Step 4: Check syntax**

Run `bash -n tests/sdd/state/test-hostile-tree.sh tests/sdd/state/test-complete-handback.sh tests/sdd/state/test-deps-register.sh && echo SYNTAX-OK`. Expected: `SYNTAX-OK`.

- [ ] **Step 5: Run the three suites and apply the cut rule**

Start in the background: `bash tests/sdd/test-sdd-state.sh hostile-tree complete-handback deps-register > /Users/johnss51/.cache/hyperpowers/state-suite-plan/runs/task-5.log 2>&1; echo $? > /Users/johnss51/.cache/hyperpowers/state-suite-plan/runs/task-5.log.exit`. Wait with `wait-exit`. Then:

```bash
R=/Users/johnss51/.cache/hyperpowers/state-suite-plan/runs
awk -F'\t' -v s=" hostile-tree complete-handback deps-register " 'NR>1 && index(s, " "$2" ") && $4 ~ /^KEEP-/ {print $7}' docs/hyperpowers/2026-11-18-state-suite-cut-list.tsv | LC_ALL=C sort > "$R/task-5.expected"
awk -F'\t' -v s=" hostile-tree complete-handback deps-register " 'NR>1 && index(s, " "$2" ") && $4 ~ /^(DUP|DETAIL|OBSOLETE)$/ {print $7}' docs/hyperpowers/2026-11-18-state-suite-cut-list.tsv | LC_ALL=C sort > "$R/task-5.cutnames"
touch "$R/task-5.exceptions"; LC_ALL=C sort -o "$R/task-5.exceptions" "$R/task-5.exceptions"
grep -o '\[PASS\].*' "$R/task-5.log" | sed 's/^\[PASS\] //' | LC_ALL=C sort > "$R/task-5.got"
LC_ALL=C comm -23 "$R/task-5.got" "$R/task-5.expected" > "$R/task-5.extra"      # printed beyond the kept set
LC_ALL=C comm -13 "$R/task-5.got" "$R/task-5.expected" > "$R/task-5.missing"    # kept but not printed
LC_ALL=C comm -23 "$R/task-5.exceptions" "$R/task-5.cutnames" > "$R/task-5.badexc" # exceptions that are not cut rows of these suites
cmp -s "$R/task-5.extra" "$R/task-5.exceptions"; x=$?
f=$(grep -c '\[FAIL\]' "$R/task-5.log"); last=$(tail -n 1 "$R/task-5.log"); e=$(wc -l < "$R/task-5.exceptions" | tr -d ' ')
echo "extra-equals-exceptions=$x missing=$(wc -l < "$R/task-5.missing" | tr -d ' ') bad-exceptions=$(wc -l < "$R/task-5.badexc" | tr -d ' ') exceptions=$e fail-lines=$f last=$last"
[ "$x" -eq 0 ] && [ ! -s "$R/task-5.missing" ] && [ ! -s "$R/task-5.badexc" ] && [ "$e" -le 10 ] && [ "$f" -eq 0 ] && [ "$last" = "STATUS: PASSED" ] && echo CUT-OK
grep '^suite ' "$R/task-5.log"
```

Expected: `CUT-OK`. Quote the `suite` lines with their seconds, and the exceptions file's lines if it is not empty.

- [ ] **Step 6: Commit**

```bash
git add tests/sdd/state/test-hostile-tree.sh tests/sdd/state/test-complete-handback.sh tests/sdd/state/test-deps-register.sh
git commit -m "test(sdd-state): cut duplicate and detail checks from hostile trees, complete, deps and register"
```

---

### Task 6: Cut the claim-branches and next suites

**Risk tier:** standard: judgment over chained claim fixtures across two files.

**Depends on:** Task 1

**Files:**
- Modify: `tests/sdd/state/test-claim-branches.sh` (20 checks to cut), `tests/sdd/state/test-next.sh` (15)

**Interfaces:**
- Consumes: the suite files from Task 1, `mkplan` from `lib.sh`, the cut list, and the cut procedure and cut rule in Global Constraints.
- Produces: nothing other tasks read.

Notes from the review for these suites:
- These cut checks feed kept ones. Keep the setup those need: #556 (feeds #562), #583 (#584, #585), #599 (#600), #613 (#615), #614 (#615, #617, #618, #620), #616 (#617, #618, #620), #619 (#620), #626 (#627), #634 (#635).
- These cut blocks free their setup with them: #601 and #602, and #628, which has its own two-host fixture.
- #564 (DETAIL) runs only git, so it cannot fail from a script change. #574 (OBSOLETE) checks a `<sid>.new` file that `record_publish` no longer writes.

- [ ] **Step 1: List the cut rows for each suite**

Run the cut procedure's item 1 `awk` for `claim-branches` and `next`. Expected counts: 20 and 15.

- [ ] **Step 2: Cut `test-claim-branches.sh`**

Follow the cut procedure items 2-7.

- [ ] **Step 3: Cut `test-next.sh`**

Follow the cut procedure items 2-7.

- [ ] **Step 4: Check syntax**

Run `bash -n tests/sdd/state/test-claim-branches.sh tests/sdd/state/test-next.sh && echo SYNTAX-OK`. Expected: `SYNTAX-OK`.

- [ ] **Step 5: Run the two suites and apply the cut rule**

Start in the background: `bash tests/sdd/test-sdd-state.sh claim-branches next > /Users/johnss51/.cache/hyperpowers/state-suite-plan/runs/task-6.log 2>&1; echo $? > /Users/johnss51/.cache/hyperpowers/state-suite-plan/runs/task-6.log.exit`. Wait with `wait-exit`. Then:

```bash
R=/Users/johnss51/.cache/hyperpowers/state-suite-plan/runs
awk -F'\t' -v s=" claim-branches next " 'NR>1 && index(s, " "$2" ") && $4 ~ /^KEEP-/ {print $7}' docs/hyperpowers/2026-11-18-state-suite-cut-list.tsv | LC_ALL=C sort > "$R/task-6.expected"
awk -F'\t' -v s=" claim-branches next " 'NR>1 && index(s, " "$2" ") && $4 ~ /^(DUP|DETAIL|OBSOLETE)$/ {print $7}' docs/hyperpowers/2026-11-18-state-suite-cut-list.tsv | LC_ALL=C sort > "$R/task-6.cutnames"
touch "$R/task-6.exceptions"; LC_ALL=C sort -o "$R/task-6.exceptions" "$R/task-6.exceptions"
grep -o '\[PASS\].*' "$R/task-6.log" | sed 's/^\[PASS\] //' | LC_ALL=C sort > "$R/task-6.got"
LC_ALL=C comm -23 "$R/task-6.got" "$R/task-6.expected" > "$R/task-6.extra"      # printed beyond the kept set
LC_ALL=C comm -13 "$R/task-6.got" "$R/task-6.expected" > "$R/task-6.missing"    # kept but not printed
LC_ALL=C comm -23 "$R/task-6.exceptions" "$R/task-6.cutnames" > "$R/task-6.badexc" # exceptions that are not cut rows of these suites
cmp -s "$R/task-6.extra" "$R/task-6.exceptions"; x=$?
f=$(grep -c '\[FAIL\]' "$R/task-6.log"); last=$(tail -n 1 "$R/task-6.log"); e=$(wc -l < "$R/task-6.exceptions" | tr -d ' ')
echo "extra-equals-exceptions=$x missing=$(wc -l < "$R/task-6.missing" | tr -d ' ') bad-exceptions=$(wc -l < "$R/task-6.badexc" | tr -d ' ') exceptions=$e fail-lines=$f last=$last"
[ "$x" -eq 0 ] && [ ! -s "$R/task-6.missing" ] && [ ! -s "$R/task-6.badexc" ] && [ "$e" -le 10 ] && [ "$f" -eq 0 ] && [ "$last" = "STATUS: PASSED" ] && echo CUT-OK
grep '^suite ' "$R/task-6.log"
```

Expected: `CUT-OK`. Quote the `suite` lines with their seconds, and the exceptions file's lines if it is not empty.

- [ ] **Step 6: Commit**

```bash
git add tests/sdd/state/test-claim-branches.sh tests/sdd/state/test-next.sh
git commit -m "test(sdd-state): cut duplicate, detail and obsolete checks from claim and next"
```

---

### Task 7: Cut the final and amend suites

**Risk tier:** standard: amend's one-shot crash seams make the order of checks matter, across two files.

**Depends on:** Task 1

**Files:**
- Modify: `tests/sdd/state/test-final.sh` (23 checks to cut), `tests/sdd/state/test-amend.sh` (36)

**Interfaces:**
- Consumes: the suite files from Task 1, the cut list, and the cut procedure and cut rule in Global Constraints.
- Produces: nothing other tasks read.

Notes from the review for these suites:
- **Amend retries go in pairs.** Each retry clears a record, and the next check's one-shot crash seam depends on that record being gone (`sdd-state:2371-2374`). Cutting a retry alone would break the next check. So cut each fault check together with its retry, fault-injection setup included. The next kept check then starts from the state it had before the pair ran. The pairs are #761 and #762 (next kept: #764), #796 and #797 (next kept: #798), and #807 and #808. Here the pair rule overrides the cut list's `feeds` notes on #762 and #797.
- These cut checks feed kept ones. Keep the setup those need: #643 (feeds #644), #673 (#674), #682 (#683), #688 (#690), #745 (#746), #749 (#750), #757 (#758), #773 (#774, #776, #780-#783, and later), #775 (#776), #779 (#780), #785 (#786), #789 (#790).
- These cut blocks free their setup with them: #684 (its own two-host fixture), #704 and #705, and #810 and #811.
- #689 runs after #688 has already deleted the lease, so it cannot tell session matching apart. #793 (OBSOLETE) checks an `amends/.asides` journal layout that never shipped in a release. #708 is a DUP of #707.
- `test-amend.sh` needs `node` on PATH.

- [ ] **Step 1: List the cut rows for each suite**

Run the cut procedure's item 1 `awk` for `final` and `amend`. Expected counts: 23 and 36.

- [ ] **Step 2: Cut `test-final.sh`**

Follow the cut procedure items 2-7.

- [ ] **Step 3: Cut `test-amend.sh`, with the pairs**

Follow the cut procedure items 2-7.

- [ ] **Step 4: Check syntax**

Run `bash -n tests/sdd/state/test-final.sh tests/sdd/state/test-amend.sh && echo SYNTAX-OK`. Expected: `SYNTAX-OK`.

- [ ] **Step 5: Run the two suites and apply the cut rule**

Start in the background: `bash tests/sdd/test-sdd-state.sh final amend > /Users/johnss51/.cache/hyperpowers/state-suite-plan/runs/task-7.log 2>&1; echo $? > /Users/johnss51/.cache/hyperpowers/state-suite-plan/runs/task-7.log.exit`. Wait with `wait-exit`. Then:

```bash
R=/Users/johnss51/.cache/hyperpowers/state-suite-plan/runs
awk -F'\t' -v s=" final amend " 'NR>1 && index(s, " "$2" ") && $4 ~ /^KEEP-/ {print $7}' docs/hyperpowers/2026-11-18-state-suite-cut-list.tsv | LC_ALL=C sort > "$R/task-7.expected"
awk -F'\t' -v s=" final amend " 'NR>1 && index(s, " "$2" ") && $4 ~ /^(DUP|DETAIL|OBSOLETE)$/ {print $7}' docs/hyperpowers/2026-11-18-state-suite-cut-list.tsv | LC_ALL=C sort > "$R/task-7.cutnames"
touch "$R/task-7.exceptions"; LC_ALL=C sort -o "$R/task-7.exceptions" "$R/task-7.exceptions"
grep -o '\[PASS\].*' "$R/task-7.log" | sed 's/^\[PASS\] //' | LC_ALL=C sort > "$R/task-7.got"
LC_ALL=C comm -23 "$R/task-7.got" "$R/task-7.expected" > "$R/task-7.extra"      # printed beyond the kept set
LC_ALL=C comm -13 "$R/task-7.got" "$R/task-7.expected" > "$R/task-7.missing"    # kept but not printed
LC_ALL=C comm -23 "$R/task-7.exceptions" "$R/task-7.cutnames" > "$R/task-7.badexc" # exceptions that are not cut rows of these suites
cmp -s "$R/task-7.extra" "$R/task-7.exceptions"; x=$?
f=$(grep -c '\[FAIL\]' "$R/task-7.log"); last=$(tail -n 1 "$R/task-7.log"); e=$(wc -l < "$R/task-7.exceptions" | tr -d ' ')
echo "extra-equals-exceptions=$x missing=$(wc -l < "$R/task-7.missing" | tr -d ' ') bad-exceptions=$(wc -l < "$R/task-7.badexc" | tr -d ' ') exceptions=$e fail-lines=$f last=$last"
[ "$x" -eq 0 ] && [ ! -s "$R/task-7.missing" ] && [ ! -s "$R/task-7.badexc" ] && [ "$e" -le 10 ] && [ "$f" -eq 0 ] && [ "$last" = "STATUS: PASSED" ] && echo CUT-OK
grep '^suite ' "$R/task-7.log"
```

Expected: `CUT-OK`. Quote the `suite` lines with their seconds, and the exceptions file's lines if it is not empty.

- [ ] **Step 6: Commit**

```bash
git add tests/sdd/state/test-final.sh tests/sdd/state/test-amend.sh
git commit -m "test(sdd-state): cut duplicate, detail and obsolete checks from final and amend"
```

---

### Task 8: Cut the merge-back and board suites

**Risk tier:** standard: judgment over board fixtures that several checks share, across two files.

**Depends on:** Task 1

**Files:**
- Modify: `tests/sdd/state/test-merge-back.sh` (14 checks to cut), `tests/sdd/state/test-board.sh` (25)

**Interfaces:**
- Consumes: the suite files from Task 1, the cut list, and the cut procedure and cut rule in Global Constraints.
- Produces: nothing other tasks read.

Notes from the review for these suites:
- These cut checks feed kept ones. Keep the setup those need: #841 (feeds #842), #868 (#869), #881 (#882, #883, #885, #886, #904; its `snapshot --session` call stays as setup).
- These cut blocks free their setup with them: #887 (the `bd0` fixture serves only it), #907, and #912 (two boards built only to compare counts).
- Board checks are slow because each per-plan board runs a full sync subprocess. Cutting a board call that only a cut check reads saves the most.
- `test-merge-back.sh` needs `node` on PATH.

- [ ] **Step 1: List the cut rows for each suite**

Run the cut procedure's item 1 `awk` for `merge-back` and `board`. Expected counts: 14 and 25.

- [ ] **Step 2: Cut `test-merge-back.sh`**

Follow the cut procedure items 2-7.

- [ ] **Step 3: Cut `test-board.sh`**

Follow the cut procedure items 2-7.

- [ ] **Step 4: Check syntax**

Run `bash -n tests/sdd/state/test-merge-back.sh tests/sdd/state/test-board.sh && echo SYNTAX-OK`. Expected: `SYNTAX-OK`.

- [ ] **Step 5: Run the two suites and apply the cut rule**

Start in the background: `bash tests/sdd/test-sdd-state.sh merge-back board > /Users/johnss51/.cache/hyperpowers/state-suite-plan/runs/task-8.log 2>&1; echo $? > /Users/johnss51/.cache/hyperpowers/state-suite-plan/runs/task-8.log.exit`. Wait with `wait-exit`. Then:

```bash
R=/Users/johnss51/.cache/hyperpowers/state-suite-plan/runs
awk -F'\t' -v s=" merge-back board " 'NR>1 && index(s, " "$2" ") && $4 ~ /^KEEP-/ {print $7}' docs/hyperpowers/2026-11-18-state-suite-cut-list.tsv | LC_ALL=C sort > "$R/task-8.expected"
awk -F'\t' -v s=" merge-back board " 'NR>1 && index(s, " "$2" ") && $4 ~ /^(DUP|DETAIL|OBSOLETE)$/ {print $7}' docs/hyperpowers/2026-11-18-state-suite-cut-list.tsv | LC_ALL=C sort > "$R/task-8.cutnames"
touch "$R/task-8.exceptions"; LC_ALL=C sort -o "$R/task-8.exceptions" "$R/task-8.exceptions"
grep -o '\[PASS\].*' "$R/task-8.log" | sed 's/^\[PASS\] //' | LC_ALL=C sort > "$R/task-8.got"
LC_ALL=C comm -23 "$R/task-8.got" "$R/task-8.expected" > "$R/task-8.extra"      # printed beyond the kept set
LC_ALL=C comm -13 "$R/task-8.got" "$R/task-8.expected" > "$R/task-8.missing"    # kept but not printed
LC_ALL=C comm -23 "$R/task-8.exceptions" "$R/task-8.cutnames" > "$R/task-8.badexc" # exceptions that are not cut rows of these suites
cmp -s "$R/task-8.extra" "$R/task-8.exceptions"; x=$?
f=$(grep -c '\[FAIL\]' "$R/task-8.log"); last=$(tail -n 1 "$R/task-8.log"); e=$(wc -l < "$R/task-8.exceptions" | tr -d ' ')
echo "extra-equals-exceptions=$x missing=$(wc -l < "$R/task-8.missing" | tr -d ' ') bad-exceptions=$(wc -l < "$R/task-8.badexc" | tr -d ' ') exceptions=$e fail-lines=$f last=$last"
[ "$x" -eq 0 ] && [ ! -s "$R/task-8.missing" ] && [ ! -s "$R/task-8.badexc" ] && [ "$e" -le 10 ] && [ "$f" -eq 0 ] && [ "$last" = "STATUS: PASSED" ] && echo CUT-OK
grep '^suite ' "$R/task-8.log"
```

Expected: `CUT-OK`. Quote the `suite` lines with their seconds, and the exceptions file's lines if it is not empty.

- [ ] **Step 6: Commit**

```bash
git add tests/sdd/state/test-merge-back.sh tests/sdd/state/test-board.sh
git commit -m "test(sdd-state): cut duplicate and detail checks from merge-back and board"
```

---

## Whole-branch acceptance (final review, before Finish)

After Task 8, the final review runs every suite on the finished branch:

1. Start in the background: `bash tests/sdd/test-sdd-state.sh > /Users/johnss51/.cache/hyperpowers/state-suite-plan/runs/final.log 2>&1; echo $? > /Users/johnss51/.cache/hyperpowers/state-suite-plan/runs/final.log.exit`. Note the start and end times.
2. The sorted `[PASS]` lines must equal the sorted union of two lists: the `check` column of all cut-list rows whose class starts with `KEEP-` (600 lines), and the task exceptions files. Every exception must be a cut-class row. No line may hold `[FAIL]`, there must be 17 `suite ...: PASSED` lines, and the last line must be `STATUS: PASSED`.
3. The run's wall time must be at most 45 minutes at the default job count. The goal is a suite that finishes well inside the 2-hour background limit on a loaded laptop. The review expects about 15-25 minutes. Over 45 minutes is a finding to report with the per-suite seconds, not a reason to cut more checks.
4. `bash tests/run-offline.sh` passes, apart from the load flakes already known on main: the stop-guard bench and brainstorm's `npm test` inside the sandbox. It now includes the state suites through the runner.

## Residuals this plan does not address

- Untested surfaces the review found stay untested: `claim PLAN final --release` (`sdd-state:711-719`), apply_target's own `.sync-applying` link guard (`sdd-state:4272`), and ledger_apply's `.rewrite` guard (`sdd-state:3850`).
- #37 (`no private fetch ref outlives a sync`) checks the `p1n` pair twice and never `p1p` or `multi_a`.
- `test-tracked-job.sh:265` keeps a 3-second wall-clock bound on `wait --max-ms 1000`. It has not failed so far.
- Several fixtures could be shared (12 containment and hostile-tree pairs, six takeover-after-killed-finish builds) for more speed.
