# SDD Lookup Memo Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use hyperpowers:subagent-driven-development (recommended) or hyperpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. A correction added during execution that alters one of the spec's decisions names it: `Correction (<date>), decision <N> (<title>):`.

**Spec:** none

**Goal:** One `sdd-state` or `sdd-dir` call asks git for the plan repository's identity (git dir, top level, common dir, state key) once instead of three to five times each.

**Architecture:** A new `hp_memo_prime <dir>` in `sdd-common.sh` runs two git commands in the calling shell and records the answers in a shell variable, `HP_MEMO`, which every later `$( )` subshell inherits. The existing lookups (`hp_common_dir`, `hp_key`, `hp_plan_dir`, `hp_plan_rel`) and one new one (`hp_git_toplevel`) read the memo first and ask git only on a miss. The state branch and remote config stay live reads: `sdd-state sync` re-reads them after its fetch to refuse a stamp when either changed (`sdd-state:4365`), and `hp_stamp_valid` compares the stamp against them (`sdd-common.sh:95`). Only the prime writes the memo, and only `resolve_plan_basic` in `sdd-state` and the plan branch of `sdd-dir` call the prime, so the state checkout (which a call can remove and re-create) is never memoized.

**Tech Stack:** bash (3.2 compatible), git.

## Why (profiling evidence)

The state suite (`tests/sdd/test-sdd-state.sh`) no longer finishes inside Claude Code's 2-hour limit for a background command on a loaded host: two runs on 2026-11-16 stopped at 814 and 803 of 920 checks. It makes about 1,120 `sdd-state` calls, and process starts dominate each call. A git shim counted the starts on a fresh 3-task plan: `board` starts 33 git processes, but only 16 of them are distinct. The repeats are `rev-parse --git-common-dir` (5), `rev-parse --git-dir` (5), `hash-object --stdin` of the common dir (3 of 5), `rev-parse --show-toplevel` (3) and the two `config --get hyperpowers.state*` lookups (5 between them).

Candidate fields (from profiling-performance):

- **hypothesis:** memoize the plan repository's identity lookups for the length of one process.
- **why-it-applies:** about half of each call's git starts repeat an answer that cannot change during the call; each also costs the `$( )` fork around it.
- **expected-payoff-vs-bound:** the bound is process creation. Expected `board` and `next` drop from 33 to about 20 git starts, and every other subcommand by a similar count. This is a hypothesis until the bench below measures it.
- **confidence:** medium (the repeats are counted, the saving is not yet measured).
- **complexity-cost:** moderate (one library section, five call sites, one test section).

**Benchmark (execution metadata):** `bash /Users/johnss51/.cache/hyperpowers/state-suite-profile/bench.sh <scripts dir> 7 <out.tsv>`. The baseline is `/Users/johnss51/.cache/hyperpowers/sdd/193a951fd4f675975a919be372c5015a95aa0491/perf-memo/baseline.json`: 317 git starts over the 7-call sequence (sdd-dir 92, register 44, board 33, next 33, claim 46, snapshot 36, board 33), wall median 30,458 ms (stdev 3,636 ms). The coordinator runs the bench and the full state suite; the implementer does not.

## Global Constraints

- `sdd-common.sh` stays bash 3.2 compatible and free of side effects at source time other than the `unset` this plan adds: no `set -e`, no trap, no output (its header, lines 4-6).
- No here-string in `tests/` (`tests/hooks/test-no-heredocs-in-hooks.sh`).
- `HP_MEMO` is never exported, and an inherited value is discarded when the library is sourced: a value from the environment must never answer a lookup.
- A prime that cannot read every answer cleanly records nothing, and every lookup then behaves exactly as it does today.
- Only answers that cannot change while one call runs are memoized. `hyperpowers.stateBranch` and `hyperpowers.stateRemote` are never memoized.
- Correctness rule: `tests/sdd/test-sdd-state.sh` prints the same 920 `[PASS]` lines as `/Users/johnss51/.cache/hyperpowers/state-suite-profile/ref-1115.txt`, no `[FAIL]` line, and exits 0; the other suites named in Step 6 pass.
- No dollar figures anywhere.
- **Merge-expected files:** none

## Grounding

- `skills/subagent-driven-development/scripts/sdd-common.sh:21-43`: `hp_physical_dir`, `hp_common_dir` (with the git 2.23-2.30 `--path-format` guard) and `hp_key`, the functions the memo answers for.
- `skills/subagent-driven-development/scripts/sdd-common.sh:55-56`: `hp_state_branch` and `hp_state_remote`, which stay unchanged (live reads).
- `skills/subagent-driven-development/scripts/sdd-state:4356-4370`: `stamp_fetched`, which re-reads the remote and branch after the fetch; the reason they are not memoized.
- `skills/subagent-driven-development/scripts/sdd-common.sh:243-259`: `hp_plan_dir` and `hp_plan_rel`, which repeat `rev-parse --git-dir` and `--show-toplevel`.
- `skills/subagent-driven-development/scripts/sdd-common.sh:13-18`: naming and comment style of the library (an `hp_` prefix, a block comment above each function saying why).
- `skills/subagent-driven-development/scripts/sdd-state:96-110`: `resolve_plan_basic`, which runs in the main shell and sets the plan globals.
- `skills/subagent-driven-development/scripts/sdd-dir:31-50`: the plan branch that computes `plan_dir` and checks it is in a repository.
- `tests/sdd/test-sdd-common.sh:100-107`: test shape for a git stub on PATH (`printf` a `#!/bin/sh` script into a stub directory) and a `pass`/`fail` line per check.
- Error handling: library functions return 1 silently and leave the message to the caller (`sdd-common.sh:243-251`).

---

### Task 1: Memoize the plan repository's identity lookups

**Risk tier:** high — changes how the state key and the state checkout path are derived, which every SDD script and the session-start hook trust.

**Depends on:** none

**Files:**
- Modify: `skills/subagent-driven-development/scripts/sdd-common.sh` (after line 16; lines 24-43, 243-259)
- Modify: `skills/subagent-driven-development/scripts/sdd-state:96-110`
- Modify: `skills/subagent-driven-development/scripts/sdd-dir:38-45`
- Test: `tests/sdd/test-sdd-common.sh` (a new section before the closing summary)
- Modify: the `source-digest:` of every `docs/site/` page that `bash tests/docs/docs-check.sh` reports stale after the change

**Interfaces:**
- Consumes: nothing from other tasks.
- Produces:
  - `hp_memo_prime <absolute directory>`: returns 0 always; records `gitdir`, `toplevel`, `common` and `key` for that exact directory string, or nothing.
  - `hp_memo_prime_plan <plan file>`: primes the plan file's physical directory when the plan is a regular file that is not a symlink; returns 0 always.
  - `hp_memo_get <field> <dir>`: returns 0 and sets `HP_MEMO_VAL` when the memo holds the field for that directory string, else returns 1.
  - `hp_git_toplevel <dir>`: prints the directory's top level, from the memo or from `git -C <dir> rev-parse --show-toplevel`.

**Mirror:** `tests/sdd/test-sdd-common.sh:100-107`, the git stub and `pass`/`fail` shape.

- [ ] **Step 1: Write the failing tests**

Insert this section in `tests/sdd/test-sdd-common.sh` immediately before the final `echo ""` that precedes the `STATUS` lines:

```bash
# --- lookup memo ---------------------------------------------------------------
# hp_memo_prime answers the plan repository's identity questions once, in the
# calling shell. Every check primes inside its own bash, so no memo reaches
# the checks after this section.
memo_git=$(command -v git)
memo_repo="$TEST_ROOT/memo repo"; make_repo "$memo_repo"
memo_dir=$(cd "$memo_repo" && pwd -P)
git -C "$memo_repo" config hyperpowers.stateBranch memo/state
git -C "$memo_repo" config hyperpowers.stateRemote upstream
memo_plain="$TEST_ROOT/memo-plain"; make_repo "$memo_plain"
memo_plain=$(cd "$memo_plain" && pwd -P)
memo_empty="$TEST_ROOT/memo-empty"; make_repo "$memo_empty"
memo_empty=$(cd "$memo_empty" && pwd -P)
git -C "$memo_empty" config hyperpowers.stateBranch ""
: > "$memo_repo/plan.md"; : > "$memo_plain/plan.md"; : > "$memo_empty/plan.md"
# shellcheck disable=SC2016
memo_ask='d=$2; hp_common_dir "$d"; hp_key "$d"; hp_state_branch "$d"; hp_state_remote "$d"; hp_git_toplevel "$d"; hp_plan_dir "$d/plan.md"; hp_plan_rel "$d/plan.md"'
for md in "$memo_dir" "$memo_plain" "$memo_empty"; do
  cold=$(bash -c '. "$1"; '"$memo_ask" _ "$LIB" "$md" 2>&1)
  warm=$(bash -c '. "$1"; hp_memo_prime "$2"; '"$memo_ask" _ "$LIB" "$md" 2>&1)
  if [ -n "$cold" ] && [ "$cold" = "$warm" ]; then pass "primed lookups return what git returns ($(basename "$md"))"; else fail "primed lookups return what git returns ($(basename "$md")): cold '$cold' warm '$warm'"; fi
done

memo_log="$TEST_ROOT/memo-log"; mkdir -p "$memo_log"
printf '#!/bin/sh\necho "$*" >> "%s/calls"\nexec "%s" "$@"\n' "$memo_log" "$memo_git" > "$memo_log/git"
chmod +x "$memo_log/git"
: > "$memo_log/calls"
# shellcheck disable=SC2016
memo_identity='d=$2; hp_common_dir "$d"; hp_key "$d"; hp_git_toplevel "$d"; hp_plan_dir "$d/plan.md"; hp_plan_rel "$d/plan.md"'
cold=$(bash -c '. "$1"; '"$memo_identity" _ "$LIB" "$memo_dir" 2>&1)
warm=$(bash -c '. "$1"; hp_memo_prime "$2"; PATH="$3:$PATH"; '"$memo_identity"'; k=$(hp_key "$d"); [ -n "$k" ] && echo sub' _ "$LIB" "$memo_dir" "$memo_log" 2>&1)
if [ "$warm" = "$cold
sub" ] && [ ! -s "$memo_log/calls" ]; then pass "after a prime the lookups start no git, in a subshell too"; else fail "after a prime the lookups start no git (calls: $(tr '\n' ';' < "$memo_log/calls"))"; fi

memo_count() { bash -c '. "$1"; PATH="$3:$PATH" hp_memo_prime "$2"; printf "%s" "${HP_MEMO-}" | grep -c .' _ "$LIB" "$1" "$2"; }
if [ "$(memo_count "$memo_dir" "$stub")" = 0 ]; then pass "a git that echoes --path-format records nothing"; else fail "a git that echoes --path-format records nothing"; fi
if [ "$(memo_count "$nogit" /nonexistent)" = 0 ]; then pass "a directory outside any repository records nothing"; else fail "a directory outside any repository records nothing"; fi
if [ "$(cd "$memo_dir" && memo_count . /nonexistent)" = 0 ]; then pass "a relative directory records nothing"; else fail "a relative directory records nothing"; fi
if [ "$(memo_count "$memo_dir" /nonexistent)" = 4 ]; then pass "a clean prime records four answers"; else fail "a clean prime records four answers (got $(memo_count "$memo_dir" /nonexistent))"; fi

# sync re-reads the state config after its fetch to catch a change made
# meanwhile, so a prime must never freeze it.
live=$(bash -c '. "$1"; hp_memo_prime "$2"; git -C "$2" config hyperpowers.stateBranch moved/state; git -C "$2" config hyperpowers.stateRemote moved; hp_state_branch "$2"; hp_state_remote "$2"' _ "$LIB" "$memo_dir")
git -C "$memo_repo" config hyperpowers.stateBranch memo/state
git -C "$memo_repo" config hyperpowers.stateRemote upstream
if [ "$live" = "moved/state
moved" ]; then pass "the state branch and remote stay live reads after a prime"; else fail "the state branch and remote stay live reads after a prime (got '$live')"; fi

other=$(bash -c '. "$1"; hp_memo_prime "$2"; hp_key "$3"' _ "$LIB" "$memo_dir" "$repo_b")
if [ "$other" = "$key_b" ]; then pass "a primed directory never answers for another"; else fail "a primed directory never answers for another"; fi

memo_bad=$(printf '\ncommon %s\t/nowhere\nkey %s\tdeadbeef' "$memo_dir" "$memo_dir")
poisoned=$(env HP_MEMO="$memo_bad" bash -c '. "$1"; hp_common_dir "$2"; hp_key "$2"' _ "$LIB" "$memo_dir")
expected=$(bash -c '. "$1"; hp_common_dir "$2"; hp_key "$2"' _ "$LIB" "$memo_dir")
if [ "$poisoned" = "$expected" ]; then pass "an HP_MEMO inherited from the environment answers nothing"; else fail "an HP_MEMO inherited from the environment answers nothing (got '$poisoned')"; fi
```

`$stub`, `$nogit`, `$repo_b` and `$key_b` are set earlier in this file (lines 39-42 and 101-108); keep the new section after them.

- [ ] **Step 2: Run the tests to verify they fail**

Run: `bash tests/sdd/test-sdd-common.sh 2>&1 | grep -E 'FAIL|STATUS'`
Expected: `[FAIL]` lines in the lookup-memo section (the functions do not exist yet; the poisoned-environment check may already pass), and `STATUS: FAILED`.

- [ ] **Step 3: Add the memo to `sdd-common.sh`**

After line 16 (`HP_PROG=...`), add:

```bash
# The lookup memo (below) lives for one process. A value inherited from the
# environment is not this process's and must never answer a lookup.
unset HP_MEMO HP_MEMO_VAL
```

After `hp_physical_dir` (line 21), add:

```bash
# --- lookup memo ---------------------------------------------------------------
# One sdd-state or sdd-dir call asks the same questions about the plan's
# repository many times: its git and common directories, its top level and
# its state key. Each answer costs a git process,
# and most callers run in a $( ) subshell, so a cache filled there would be
# lost. hp_memo_prime asks once, in the calling shell, for one absolute
# directory, and records the answers in HP_MEMO, which subshells inherit.
# Only the prime writes the memo, and only for a directory its caller names:
# the state checkout, which a call may remove and re-create, is never primed.
# Only answers that cannot change while one call runs are kept. The state
# branch and remote config are not among them: sync re-reads both after its
# fetch to refuse a stamp when either changed. A prime that cannot read every
# answer cleanly records nothing, and each lookup asks git as before.
# Entries are "\n<field> <dir>\t<value>"; a directory holding a newline or a
# tab, or a value holding a newline, is never recorded.
hp_memo_get() { # <field> <dir>: 0 and HP_MEMO_VAL set when the memo holds it
  local nl=$'\n' tab=$'\t' p
  p="$nl$1 $2$tab"
  case "${HP_MEMO-}" in *"$p"*) ;; *) return 1 ;; esac
  HP_MEMO_VAL=${HP_MEMO#*"$p"}
  HP_MEMO_VAL=${HP_MEMO_VAL%%"$nl"*}
}
hp_memo_prime() { # <absolute directory>
  local d=$1 nl=$'\n' tab=$'\t' out gd top cdir common key
  case "$d" in /*) ;; *) return 0 ;; esac
  case "$d" in *"$nl"*|*"$tab"*) return 0 ;; esac
  hp_memo_get common "$d" && return 0
  out=$(git -C "$d" rev-parse --path-format=absolute --git-dir --show-toplevel --git-common-dir 2>/dev/null) || return 0
  # Exactly three lines. Git 2.23-2.30 echoes --path-format as a fourth.
  case "$out" in *"$nl"*"$nl"*"$nl"*) return 0 ;; *"$nl"*"$nl"*) ;; *) return 0 ;; esac
  gd=${out%%"$nl"*}; out=${out#*"$nl"}
  top=${out%%"$nl"*}; cdir=${out#*"$nl"}
  case "$gd" in /*) ;; *) return 0 ;; esac
  case "$top" in /*) ;; *) return 0 ;; esac
  case "$cdir" in /*) ;; *) return 0 ;; esac
  [ -d "$cdir" ] || return 0
  common=$(hp_physical_dir "$cdir") || return 0
  key=$(printf '%s' "$common" | git -C "$d" hash-object --stdin 2>/dev/null) || return 0
  [ -n "$key" ] || return 0
  case "$top$common$key" in *"$nl"*) return 0 ;; esac
  HP_MEMO="${HP_MEMO-}${nl}gitdir $d${tab}$gd${nl}toplevel $d${tab}$top${nl}common $d${tab}$common${nl}key $d${tab}$key"
  return 0
}
# <plan file>: prime the plan's physical directory, as hp_plan_dir derives it.
hp_memo_prime_plan() {
  local d
  [ -L "$1" ] && return 0
  [ -f "$1" ] || return 0
  d=$(cd "$(dirname "$1")" 2>/dev/null && pwd -P) || return 0
  hp_memo_prime "$d"
}
# <dir> -> its top level, as git -C <dir> rev-parse --show-toplevel prints it.
hp_git_toplevel() {
  if hp_memo_get toplevel "$1"; then printf '%s\n' "$HP_MEMO_VAL"; return 0; fi
  git -C "$1" rev-parse --show-toplevel
}
```

Make `hp_common_dir` (line 24) and `hp_key` (line 39) read the memo first. The first line of each body becomes:

```bash
hp_common_dir() {
  local d
  if hp_memo_get common "$1"; then printf '%s\n' "$HP_MEMO_VAL"; return 0; fi
```

```bash
hp_key() {
  local d
  if hp_memo_get key "$1"; then printf '%s\n' "$HP_MEMO_VAL"; return 0; fi
```

Leave `hp_state_branch` and `hp_state_remote` (lines 55-56) unchanged.

In `hp_plan_dir`, replace `git -C "$d" rev-parse --git-dir >/dev/null 2>&1 || return 1` with:

```bash
  hp_memo_get gitdir "$d" || git -C "$d" rev-parse --git-dir >/dev/null 2>&1 || return 1
```

In `hp_plan_rel`, replace `top=$(hp_physical_dir "$(git -C "$d" rev-parse --show-toplevel)")` with:

```bash
  top=$(hp_physical_dir "$(hp_git_toplevel "$d")")
```

- [ ] **Step 4: Prime from the two entry points**

In `sdd-state`, `resolve_plan_basic` becomes:

```bash
resolve_plan_basic() {
  PLAN=$1
  if [ $# -ge 3 ]; then
    PLAN_DIR=$2; WS=$3
    hp_memo_prime "$PLAN_DIR"
  else
    hp_memo_prime_plan "$PLAN"
    PLAN_DIR=$(hp_plan_dir "$PLAN") || { echo "sdd-state: plan file is not inside a git repository: $PLAN" >&2; exit 2; }
    WS=$(hp_plan_ws_name "$PLAN")
  fi
  REPO=$(hp_physical_dir "$(hp_git_toplevel "$PLAN_DIR")")
  SLUG=${WS%-*}
  BRANCH=$(hp_state_branch "$PLAN_DIR")
  REMOTE=$(hp_state_remote "$PLAN_DIR")
  CO=$(hp_checkout_path "$PLAN_DIR")
}
```

In `sdd-dir`, after the `plan_dir=$(cd "$(dirname "$plan")" ...) || { ... }` block, prime and use the memo for the repository check:

```bash
  hp_memo_prime "$plan_dir"
  hp_memo_get gitdir "$plan_dir" || git -C "$plan_dir" rev-parse --git-dir >/dev/null 2>&1 || {
    echo "sdd-dir: plan file directory is not inside a git repository: $plan" >&2
    exit 2
  }
```

- [ ] **Step 5: Run the library tests to verify they pass**

Run: `bash tests/sdd/test-sdd-common.sh 2>&1 | grep -E 'FAIL|STATUS'`
Expected: no `[FAIL]` line, `STATUS: PASSED`.

- [ ] **Step 6: Run the fast suites that source the library**

Run each, one per `bash` call, and expect each to exit 0:

```bash
bash tests/sdd/test-sdd-layout.sh
bash tests/sdd/test-sdd-contract.sh
bash tests/sdd/test-sdd-state-finish-receipt.sh
bash tests/claude-code/test-sdd-dir-path.sh
bash tests/claude-code/test-codex-review-dir-path.sh
bash tests/hooks/test-session-start.sh
bash tests/hooks/test-no-heredocs-in-hooks.sh
bash tests/shell-lint/test-lint-shell.sh
```

Do not run `tests/sdd/test-sdd-state.sh`: it takes more than an hour, and the coordinator runs it with the benchmark after the task.

- [ ] **Step 7: Re-take the stale page digests**

Run: `bash tests/docs/docs-check.sh`
For each page it reports with a stale `source-digest`, run `bash tests/docs/docs-check.sh --digest <page>` and write the printed value into that page's `source-digest:` line. Re-read the page's text for anything the change made untrue (expected: nothing, since behavior is unchanged). Re-run `bash tests/docs/docs-check.sh` and expect exit 0.

- [ ] **Step 8: Commit**

```bash
git add skills/subagent-driven-development/scripts/sdd-common.sh skills/subagent-driven-development/scripts/sdd-state skills/subagent-driven-development/scripts/sdd-dir tests/sdd/test-sdd-common.sh docs/site
git commit -m "perf(sdd): one call asks git about the plan repository once"
```

## Coordinator acceptance (after Task 1, before Finish)

The controller runs these itself, serially, on the implemented commit. Task 1 is not accepted until all three hold; a failure reverts the task's commit (optimizing-performance keep/revert policy) and is reported with its numbers.

1. Benchmark: `bash /Users/johnss51/.cache/hyperpowers/state-suite-profile/bench.sh /Users/johnss51/Development/agents/hyperpowers/skills/subagent-driven-development/scripts 7 /Users/johnss51/.cache/hyperpowers/sdd/193a951fd4f675975a919be372c5015a95aa0491/perf-memo/attempt1.tsv`. Pass: every call's pass-0 git count is lower than the baseline's, every pass exits 0, and the 7-call sequence's median wall time is lower than the baseline median by more than the baseline's standard deviation (3,636 ms). Record the counts, median, min, max and standard deviation in `perf-memo/attempts.tsv`.
2. Full state suite: `bash /Users/johnss51/.cache/hyperpowers/state-suite-profile/stamped-run.sh /Users/johnss51/Development/agents/hyperpowers /Users/johnss51/.cache/hyperpowers/state-suite-profile/stamped-memo.txt`, as a background command with the 2-hour timeout. The wrapper always exits 0 and timestamps every line, so the verdict comes from the checker, not the wrapper: `bash /Users/johnss51/.cache/hyperpowers/state-suite-profile/accept-suite.sh /Users/johnss51/.cache/hyperpowers/state-suite-profile/stamped-memo.txt /Users/johnss51/.cache/hyperpowers/state-suite-profile/ref-1115.txt`. Pass: it exits 0 and prints `ACCEPT: 920 of 920 PASS lines identical` (it rejects a run whose last record is not `exit 0 end`, any `[FAIL]` line, and any difference in the timestamp-stripped `[PASS]` lines). Only a completed run satisfies this step; `--prefix` output is a progress reading, never acceptance. The suite is one stateful script with no way to resume partway, so if the host's load stops the background run at the 2-hour limit, the controller gives the human partner this one command to run in a terminal, where no limit applies: `bash /Users/johnss51/.cache/hyperpowers/state-suite-profile/stamped-run.sh /Users/johnss51/Development/agents/hyperpowers /Users/johnss51/.cache/hyperpowers/state-suite-profile/stamped-memo.txt`. The controller then runs the checker on that output; Task 1 is not accepted until it prints `ACCEPT: 920 of 920 PASS lines identical`. The elapsed time of each run is reported as a result.
3. Report per the optimizing-performance Final Report, from `perf-memo/attempts.tsv`.
