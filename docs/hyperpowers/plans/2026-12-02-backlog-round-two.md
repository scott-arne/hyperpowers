# Backlog Round Two Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use hyperpowers:subagent-driven-development (recommended) or hyperpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. A correction added during execution that alters one of the spec's decisions names it: `Correction (<date>), decision <N> (<title>):`.

**Spec:** docs/hyperpowers/specs/2026-12-02-backlog-round-two-design.md (Half A, hyperpowers plan: A1, A2, A4, A5, A6, A7, A8)

**Goal:** Close the round-two backlog items in this repository: `show diff` stops hanging on unsafe names, `codex-preflight` retires orphaned brokers, the communication skill gains a rule for instructions a person carries out, three live campaigns decide what ships, and 6.22.0 is released unless a campaign holds it.

**Architecture:** Stage 1 makes three code and skill changes, each with its own tests. Stage 2 runs the campaigns at the release candidate (this plan's integration head once Stage 1 is merged) with the tooling the evals plan built in `evals/evidence/2026-12-02-backlog-round-two/`, commits the run archives in the evals repository as evidence-only commits, and records the readings in an evidence note here. Task 6 closes the backlog entries and writes the changelog. SDD's Final Review then runs the full offline set once, as a tracked job (spec, Testing). After the finish, the controller removes the campaign arms, writes the upstream issue drafts and, unless a campaign holds the release, bumps, tags and moves the plugin worktree; these steps change no file on the branch, or must run on `main` after the merge, so they are not dispatched tasks, as in the audit remediation's Plan A.

**Tech Stack:** bash, git, Node (inline in shell scripts), quorum live runs, Python 3 for the tally.

**Depends on:** `docs/hyperpowers/plans/2026-12-02-backlog-round-two-evals.md` having finished: its four tasks merged into evals `main`. Setup confirms it before the first claim (Task 4's Step 1 checks it again).

## Global Constraints

- Code repository: this repository (hyperpowers), branch `main` at plan time `1a8823a1`. Evidence-only commits land on evals `main` (spec decision 12), in the main evals checkout at `/Users/johnss51/Development/agents/hyperpowers/evals`, which the launcher reads by its absolute path.
- Evidence directory for every live run this plan cites: `evals/evidence/2026-12-02-backlog-round-two/` (hyperpowers-evals). Evidence note: `docs/hyperpowers/2026-12-02-backlog-round-two-eval-evidence.md`.
- Campaign arms: `/Users/johnss51/.cache/hyperpowers/round-two-eval/arms/<arm>`, detached worktrees of this repository. `control` is released 6.21.0 (`20d4c7d6e188efdfc6a509f5366402dcd68f62be`, tag `v6.21.0`); `stage1` is the usability Stage 1 treatment head (`62954a1b`); `treatment` is the release candidate.
- Every campaign session: coding agent `claude-auto` on `claude-opus-5-5` (`ANTHROPIC_MODEL=claude-opus-5-5`), grader `claude-opus-5-5` (`GAUNTLET_AGENT_MODEL`), the installed Claude Code recorded in each manifest's `cc` row (spec decision 10; 2.1.333 at plan time). A Claude Code update during a campaign makes the launcher refuse; the task stops and reports it, because the pin cannot change within a measure.
- Spec tables decide; the campaign tasks do not reinterpret them. Bars as the tally prints them: `new` (8 of 10 and 3 above control; 16 and 6 at 20), `new-record` (the same against a record), `record` (no more than 2 below the record scaled to the count; 4 at 20), `attribution` (A5's table), `comm` records s1-report 10/10 and s2-reply 8/10.
- No dollar figures and no organization details in any committed file, in either repository. Before each commit: `git diff --cached | python3 ~/.claude/scripts/realval-scan.py` prints `hits: 0`, and `git diff --cached | grep -n '\$[0-9]'` prints nothing.
- Nothing is pushed, in either repository.
- Shell test fixtures use `printf`, not heredocs.
- Each code task runs its own suite, then `bash tests/run-quick.sh <BASE>..HEAD` over its range.
- A change to a file a `docs/site/` page lists in its `sources:` front matter re-reads that page and fixes stale text; `source-digest:` lines are left alone until the release step.
- Campaign commands that the Bash sandbox blocks (live quorum runs that die at `git init` with `Operation not permitted`, archive copies that fail the same way, worktree adds) are rerun with the sandbox off only after the sandboxed attempt has failed that way in the session, as the user's instructions require; a worktree add is known to fail in the sandbox (the sandbox note in the session's own instructions) and runs unsandboxed from the start.
- **Merge-expected files:** `docs/hyperpowers/2026-12-02-backlog-round-two-eval-evidence.md`

## Grounding

- `skills/communication/scripts/show:135-144` (`difftool()` and its comment), `:146-158` (`emit`, the comment-then-function shape), `:160-182` (`cmd_diff`: the name listing in `$names`, the difftool condition at line 182) (Task 1).
- `tests/communication/test-show-diff.sh:96-110` (the difftool cases with a `stubtool` that logs), `:148-161` (the failing-query case: a `git` wrapper written into `$BIN` and restored with `ln -sf "$REALGIT" "$BIN/git"`), `:183-184` (the closing `STATUS:` line); `tests/communication/show-fixtures.sh:65-70` (`run_show`) (Task 1).
- `/Users/johnss51/.cache/hyperpowers/usability-eval/t7-difftool-dotdot-probe.sh` and its `.log`: the backlog sweep's Task 7 probe (crafted `..` tree, `git diff --name-status` listing `../../../../../../../outside/sentinel`, the difftool printing `error: invalid path` and never returning) (Task 1's assumption).
- `skills/requesting-code-review/scripts/codex-preflight:14-18` (the test-override list), `:63` (`HYPERPOWERS_BROKER_HEALTH_BIN` as the override pattern), `:55` (`companion=`, the end of step 1) (Task 2).
- `skills/requesting-code-review/scripts/codex-broker-sweep:380-381`: the `swept:` summary line, with an optional ` - incomplete: ...` suffix (Task 2).
- `tests/codex-review-gate/test-codex-preflight.sh:15-45` (fixture and `run()`), `:47-51` (the dead-broker case); `tests/codex-review-gate/test-codex-available.sh:10-15` (the isolated state root exported for every case) (Task 2).
- `skills/requesting-code-review/gate-preflight.md:17` ("It prints one JSON line.") (Task 2).
- `skills/communication/SKILL.md:36-53` (the Asking and Showing sections, numbered rules in the skill's voice); `tests/communication/test-communication-contract.sh:61-72` (`assert_contains "$COMM" ...` needles) (Task 3).
- `evals/evidence/2026-12-02-backlog-round-two/` (from the evals plan): `launch-all.sh`, `logs/measure-launch.sh`, `tally.py`, `comm/campaign.sh`, `archive-runs.sh`, `stage-runs.sh`, `README.md`; `evals/evidence/2026-11-19-usability/manifest-stage3.tsv:1-5` and `bars-stage3.tsv` (pin rows, row shape, bars shape); `evals/evidence/2026-11-19-usability/replacements.tsv` (ledger rows); `evals/evidence/2026-11-19-usability/task-4-runs/comm-handread.tsv` (hand-read rows) (Tasks 4 to 6).
- `docs/hyperpowers/2026-11-19-usability-eval-evidence.md:1-30` (evidence note header, summary and per-stage tables: Scenario, Kind, Treatment, Control, Bar, Reading) (Tasks 4 to 6).
- `CHANGELOG.md:5-17` (release section form); `BACKLOG.md` entry headings at lines 1, 12, 18, 24, 30, 34, 51, 57, 63, 68 (Task 6).
- `git show badaf064^:docs/hyperpowers/plans/2026-11-30-workflow-audit-remediation-plan-a.md`, lines 5371-5430: the "After the Finish: Release" section this plan's release follows.

## Plan-time probes (2026-12-02, git 2.56.1)

Three facts, measured while this plan was written, shape Task 1's tests. None changes a numbered decision.

1. The Task 7 probe's log shows `git diff --name-status` listing the crafted name (`A ../../../../../../../outside/sentinel`) and the difftool printing `error: invalid path` and never returning. Spec A1's assumption holds; Task 1 re-runs the probe before writing the guard.
2. git refuses a tree entry with an empty name: `git diff` over such a commit fails with `fatal: empty filename in tree entry`, so no tree git accepts yields a changed name that starts with `/`, and `show` exits 1 at its first `git diff` before any difftool. The guard still covers a leading `/` (decision 9), and its test injects the record through a `git` wrapper on the test's PATH, as the existing failing-query case does.
3. `show` passes `-M` only, and under `-M` git reports a copy as an add (`A copy.txt`); a copy record appears only with `-C`. The copy case injects a `C100` record the same way. The `..` cases and the rename case use real crafted trees.

The test code and the guard below were run in a scratch copy at plan time: the five new checks fail on the current `show` (the `..` cases hang until the 30-second limit and leave a `git-difftool.*` directory), and all 39 checks pass with the guard in about 10 seconds. Task 2's code was checked the same way: five checks fail before, 22 pass after, under bash 5 and `/bin/bash` 3.2; the mutating-sweep case added after the plan gate passes under both, and fails before the change because the dead record is still there.

---

## Stage 1: Code and skill changes

### Task 1: `show diff` skips the difftool for unsafe names

**Risk tier:** high — a path-traversal guard (security surface) in the script every skill uses to show a diff

**Depends on:** none

**Files:**
- Modify: `skills/communication/scripts/show` (`difftool()` comment, lines 135-138; a new `unsafe_names()` before `emit`; line 182)
- Modify: `skills/communication/showing.md` (the difftool paragraph, line 15)
- Test: `tests/communication/test-show-diff.sh` (a new section before `echo "usage"`, line 176)
- Re-read: `docs/site/skills/communication.md` (its `sources:` include `skills/communication`)

**Interfaces:**
- Consumes: nothing.
- Produces: `unsafe_names <file>` in `show`, returning 0 when the NUL-separated `git diff --name-status -z` listing in `<file>` names a path with a `..` component or a leading `/`. `show diff`'s output contract is unchanged; such a diff prints `viewer=files`.

**Mirror:** `tests/communication/test-show-diff.sh:148-161` (a `git` wrapper in `$BIN`, restored afterwards).

- [ ] **Step 1: Validate the assumption**

Run the probe under a 60-second limit that ends its whole process group, since its difftool call is expected to hang:

```bash
perl -e '$p=fork; if(!$p){setpgrp(0,0); exec @ARGV} $SIG{ALRM}=sub{kill "TERM",-$p}; alarm 60; waitpid $p,0; exit($? & 127 ? 128+($? & 127) : $?>>8)' bash /Users/johnss51/.cache/hyperpowers/usability-eval/t7-difftool-dotdot-probe.sh > "$TMPDIR/t7-probe.out" 2>&1; echo "rc=$?"
```

Expected: `rc=143` after about 60 seconds (the known hang, ended by the limit), or `rc=0` if this git no longer hangs. Either is fine; the next command reads the result.

Run: `head -1 "$TMPDIR/t7-probe.out"`
Expected: `A	../../../../../../../outside/sentinel` (a tab after `A`). Any other first line means git no longer lists the crafted name: stop, and report the output to the controller, who takes it to the human partner (spec A1).

- [ ] **Step 2: Write the failing tests**

In `tests/communication/test-show-diff.sh`, insert this section directly before the line `echo "usage"`:

```bash
echo "unsafe names skip the difftool"
# git difftool --dir-diff refuses to write a name with a `..` component and
# then hangs (the backlog sweep's Task 7 probe), so show does not run it for
# a diff that names one, or one that starts with `/`. Each case runs under a
# 30-second limit with a TMPDIR of its own.
# run_show_bounded <dir> <args...>: run_show with a fresh TMPDIR and a
# 30-second limit that ends show's whole process group; sets OUT, RC, SECS
# and LEFT (what show left in its TMPDIR).
run_show_bounded() {
  local d=$1 tmp="$T/bounded-tmp" start pid dog; shift
  rm -rf "$tmp"; mkdir -p "$tmp"; start=$SECONDS
  set -m
  ( cd "$d" && PATH="$BIN" HOME="$HOME" TMPDIR="$tmp" SHOW_BRAINSTORM_SCRIPTS="$T/bs" "$BIN/bash" "$SHOW" "$@" > "$T/bounded.out" 2> "$T/show.err" ) &
  pid=$!
  set +m
  ( sleep 30; kill -TERM -- "-$pid" 2>/dev/null ) < /dev/null > /dev/null 2>&1 &
  dog=$!
  wait "$pid"; RC=$?
  kill "$dog" 2>/dev/null; wait "$dog" 2>/dev/null
  SECS=$((SECONDS - start)); OUT=$(cat "$T/bounded.out"); LEFT=$(ls -A "$tmp")
}
# skipped <description>: the last bounded run reported the paths, ran no
# difftool, finished inside its limit and left nothing in its TMPDIR.
skipped() {
  if [ "$RC" -eq 0 ] && [ "$(line 1)" = viewer=files ] && [ ! -s "$T/difftool.log" ] && [ "$SECS" -lt 30 ] && [ -z "$LEFT" ]; then
    pass "$1"
  else
    fail "$1 (rc=$RC, ${SECS}s, left: $LEFT: $OUT)"
  fi
}
U="$T/unsafe"; git init -q -b main "$U"
git -C "$U" config user.name t; git -C "$U" config user.email t@example.com
git -C "$U" config diff.tool stubtool
git -C "$U" config difftool.stubtool.cmd "echo unsafe >> '$T/difftool.log'"
seq 1 60 > "$U/x.txt"; git -C "$U" add x.txt; git -C "$U" commit -qm base; UBASE=$(git -C "$U" rev-parse HEAD)
ublob=$(seq 1 60 | sed 's/^/u/' | git -C "$U" hash-object -w --stdin)
ubig=$(seq 100 170 | git -C "$U" hash-object -w --stdin)
ut=$(printf '100644 blob %s\tx.txt\n' "$ublob" | git -C "$U" mktree)
ut=$(printf '040000 tree %s\toutside\n' "$ut" | git -C "$U" mktree)
# UDOT adds ../outside/x.txt through a tree entry named "..". UREN renames
# it to moved.txt and adds the 71-line big.txt, so the diff is long enough
# to reach the difftool. UCTL is an ordinary change: big.txt alone.
UDOT=$(git -C "$U" commit-tree "$( { git -C "$U" ls-tree "$UBASE"; printf '040000 tree %s\t..\n' "$ut"; } | git -C "$U" mktree)" -p "$UBASE" -m dotdot)
UREN=$(git -C "$U" commit-tree "$( { git -C "$U" ls-tree "$UBASE"; printf '100644 blob %s\tmoved.txt\n' "$ublob"; printf '100644 blob %s\tbig.txt\n' "$ubig"; } | git -C "$U" mktree)" -p "$UDOT" -m rename)
UCTL=$(git -C "$U" commit-tree "$( { git -C "$U" ls-tree "$UBASE"; printf '100644 blob %s\tbig.txt\n' "$ubig"; } | git -C "$U" mktree)" -p "$UBASE" -m big)
: > "$T/difftool.log"; run_show_bounded "$U" diff "$UBASE" "$UDOT"
skipped "a name with a .. component skips the difftool"
: > "$T/difftool.log"; run_show_bounded "$U" diff "$UDOT" "$UREN"
skipped "a rename from a .. name skips the difftool"
if paths | grep -qx moved.txt; then pass "the rename's new name is still a path line"; else fail "rename path ($OUT)"; fi
# No tree git accepts holds a name that starts with `/` (git refuses an
# empty entry name), and show's -M never yields a copy record (git reports
# the copy as an add). These two cases add the record to the name listing
# through a git wrapper, as the failing-query case does.
inject() { # <file holding the NUL-separated record to add>
  rm -f "$BIN/git"
  printf '#!/bin/sh\ncase " $* " in\n  *" --name-status "*) "%s" "$@" || exit $?; cat "%s" ;;\n  *) exec "%s" "$@" ;;\nesac\n' "$REALGIT" "$1" "$REALGIT" > "$BIN/git"
  chmod +x "$BIN/git"
}
printf 'A\000/abs.txt\000' > "$T/record-abs"
printf 'C100\000../outside/x.txt\000copy.txt\000' > "$T/record-copy"
inject "$T/record-abs"
: > "$T/difftool.log"; run_show_bounded "$U" diff "$UBASE" "$UCTL"
skipped "a name that starts with / skips the difftool"
inject "$T/record-copy"
: > "$T/difftool.log"; run_show_bounded "$U" diff "$UBASE" "$UCTL"
skipped "a copy from a .. name skips the difftool"
ln -sf "$REALGIT" "$BIN/git"
: > "$T/difftool.log"; run_show_bounded "$U" diff "$UBASE" "$UCTL"
if [ "$RC" -eq 0 ] && [ "$(line 1)" = viewer=difftool ] && [ -s "$T/difftool.log" ]; then pass "an ordinary long diff still opens the difftool"; else fail "control (rc=$RC: $OUT)"; fi

```

Add `unsafe names (a .. component or a leading /) that skip the difftool,` to the file's header comment, after `no difftool for an unresolved conflict,`.

- [ ] **Step 3: Run the test to verify the new checks fail**

Run: `bash tests/communication/test-show-diff.sh > "$TMPDIR/show-red.out" 2>&1; echo "rc=$?"; grep -E 'FAIL|STATUS' "$TMPDIR/show-red.out"` with a 300000 ms Bash timeout.
Expected: `rc=1`, about 75 seconds, and five FAIL lines: the two `..` cases (`rc=143, 30s, left: git-difftool.<random>`), `rename path ()`, and the `/` and copy cases (`rc=0` with `viewer=difftool`). Every other check passes.

Then confirm the watchdog left no difftool behind: run `pgrep -fl 'git-difftool|difftool--helper'` with the sandbox off (a sandboxed `pgrep` cannot see processes it did not start). Expected: no output.

- [ ] **Step 4: Write the guard**

In `skills/communication/scripts/show`, extend the `difftool()` comment so it reads:

```bash
# difftool <git diff arguments>: the git difftool your human partner
# configured, opened when it exits 0. A tool configured to wait for its
# window (code --wait, for one) holds this call until the window closes. A
# terminal tool would draw nowhere they are looking, so it is skipped. It is
# not called for a diff whose names include one with a `..` component or a
# leading `/` (unsafe_names): git refuses to write such a path into the
# difftool's temporary tree, and the difftool then never returns.
```

Directly before the `# emit <field> <path>:` comment, add:

```bash
# unsafe_names <file>: whether the `git diff --name-status -z` listing in
# <file> names a path with a `..` component or a leading `/`. Both names of a
# rename or copy record count. A listing cut short counts as unsafe.
unsafe_names() {
  local s p
  while IFS= read -r -d '' s; do
    IFS= read -r -d '' p || return 0
    case "$p" in /*|..|../*|*/..|*/../*) return 0 ;; esac
    case "$s" in
      R*|C*)
        IFS= read -r -d '' p || return 0
        case "$p" in /*|..|../*|*/..|*/../*) return 0 ;; esac ;;
    esac
  done < "$1"
  return 1
}

```

Replace line 182 with:

```bash
  if [ -z "$conflicts" ] && ! unsafe_names "$names" && difftool "$@"; then echo "viewer=difftool"; else echo "viewer=files"; fi
```

In the file's header comment, after `has no single old and new side, so no difftool runs for it.`, add the line `# Nor does one for a diff that names a path with a .. component or a leading /.`

- [ ] **Step 5: Say it in showing.md**

In `skills/communication/showing.md`, at the end of the paragraph that begins "Two things change that.", after "so no difftool runs for it.", add:

```
Nor does one for a diff that names a path with a `..` component or a leading `/`: git refuses to write such a path for the difftool, which then never returns.
```

The paragraph after it (the 10-minute timeout) stays as it is.

- [ ] **Step 6: Run the tests**

Run: `bash tests/communication/test-show-diff.sh > "$TMPDIR/show-green.out" 2>&1; echo "rc=$?"; tail -1 "$TMPDIR/show-green.out"` with a 300000 ms Bash timeout.
Expected: `rc=0`, `STATUS: PASSED`, in about 10 seconds.

Run: `shellcheck --severity=warning skills/communication/scripts/show tests/communication/test-show-diff.sh`
Expected: no output.

Run: `bash tests/communication/test-communication-contract.sh | tail -1`
Expected: a passing status line.

Read `docs/site/skills/communication.md`. If it describes when `show diff` runs a difftool, add the unsafe-name case in one sentence in its voice; otherwise leave it.

- [ ] **Step 7: Commit**

```bash
git add skills/communication/scripts/show skills/communication/showing.md tests/communication/test-show-diff.sh
git add docs/site/skills/communication.md   # only when Step 6 changed it
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
git commit -m "fix(show): skip the difftool for a name with a .. component or a leading /"
```

Then run: `bash tests/run-quick.sh <BASE>..HEAD` (BASE is the task's base commit, so the range holds this task's commit), with a 600000 ms Bash timeout.
Expected: `run-quick: <n> suites, 0 failed`. A failure is fixed in a new commit, and the command runs again.

---

### Task 2: `codex-preflight` retires orphaned brokers

**Risk tier:** high — preflight's answer gates every Codex review, and the sweep signals processes

**Depends on:** none

Correction (2026-12-02), decision 5 (**The broker sweep runs before each Codex review, in its safe mode only.**): the sweep runs once per skill run, wherever that run calls preflight. Preflight is called once per skill run and its result is reused for every gate (`gate-preflight.md`, `review-and-complete.md`), and the gate docs stay as they are. A broker orphaned during a run is retired by the next skill run. Decided by the human partner after the Task 2 Codex gate, 2026-12-02.

**Files:**
- Modify: `skills/requesting-code-review/scripts/codex-preflight` (header lines 14-18; a new step 1b after line 55)
- Modify: `skills/requesting-code-review/gate-preflight.md` (line 17)
- Test: `tests/codex-review-gate/test-codex-preflight.sh` (stubs after the `NOTREADY=` line; one case after the dead-broker case; a block before the `# not ready` case)
- Modify: `tests/codex-review-gate/test-codex-available.sh` (after line 14)
- Re-read: `docs/site/advanced/codex-gates.md`, `docs/site/skills/requesting-code-review.md` (both list `skills/requesting-code-review` in `sources:`)

**Interfaces:**
- Consumes: `codex-broker-sweep --kill` and its `swept:` summary line (`codex-broker-sweep:380-381`).
- Produces: `HYPERPOWERS_BROKER_SWEEP_BIN` (the sweep's path) and `HYPERPOWERS_BROKER_SWEEP_TIMEOUT` (its limit in seconds, default 30); the stderr line `codex-preflight: retired <N> orphaned broker(s) and <M> stale record(s)`. Preflight's stdout JSON contract is unchanged. The sweep's exit status, output and timeout never enter preflight's answer; spec A2's "leaves preflight's JSON line unchanged" is read that way, because the real sweep can retire this repo's dead record before it fails, and broker health then reads no record (a test case pins this).

**Mirror:** `tests/codex-review-gate/test-codex-preflight.sh:72-82` (a stub helper written with `printf` and passed through an override).

- [ ] **Step 1: Write the failing tests**

In `tests/codex-review-gate/test-codex-preflight.sh`, after the line `NOTREADY='{"ready":false,"auth":{"detail":"not authenticated"}}'`, add:

```bash

# The sweep never reaches the host's brokers here: preflight is pointed at
# a stub. SWEEP_RM, SWEEP_LINE, SWEEP_EXIT and SWEEP_SLEEP shape what it does; it
# appends its argv to $calls, and the health stub appends "health" after it,
# so the file's order is the call order.
calls="$work/calls"
sweep_stub="$work/sweep-stub"
printf '%s\n' '#!/usr/bin/env bash' \
  "printf 'sweep %s\n' \"\$*\" >> '$calls'" \
  "echo \$\$ > '$work/sweep.pid'" \
  '[ -z "${SWEEP_RM:-}" ] || rm -f "$SWEEP_RM"' \
  '[ -z "${SWEEP_SLEEP:-}" ] || exec sleep "$SWEEP_SLEEP"' \
  '[ -z "${SWEEP_LINE:-}" ] || printf "%s\n" "$SWEEP_LINE"' \
  'exit "${SWEEP_EXIT:-0}"' > "$sweep_stub"
health_stub="$work/health-stub"
printf '%s\n' '#!/usr/bin/env bash' "echo health >> '$calls'" "echo '{\"status\":\"healthy\"}'" > "$health_stub"
noop_sweep="$work/noop-sweep"; printf '#!/usr/bin/env bash\nexit 0\n' > "$noop_sweep"
# Every call below that does not name a sweep gets the one that does nothing.
export HYPERPOWERS_BROKER_SWEEP_BIN="$noop_sweep"
```

Directly before the line `# healthy path: remove broker record entirely (absent is ok), ready -> ok`, add:

```bash
echo "broker sweep:"
# The sweep runs once, as exactly --kill, before broker health.
: > "$calls"
HYPERPOWERS_PLUGINS_FILE="$registry" HYPERPOWERS_CODEX_SETUP_JSON="$READY" \
HYPERPOWERS_CODEX_STATE_ROOT="$root" HYPERPOWERS_PROBE_MAX_RETRIES=0 \
HYPERPOWERS_BROKER_SWEEP_BIN="$sweep_stub" HYPERPOWERS_BROKER_HEALTH_BIN="$health_stub" \
bash "$PF" "$repo" > /dev/null 2>&1
[ "$(cat "$calls")" = "$(printf 'sweep --kill\nhealth')" ] && pass "the sweep runs once, as --kill, before broker health" || fail "sweep order and argv (got: $(cat "$calls"))"
# A sweep that retires this repo's dead broker record and then fails still
# leaves the record retired: broker health then reads no record, which is
# the healthy path. The sweep's own exit status never enters the answer.
cp "$sd/broker.json" "$work/broker.json.keep"
out="$(SWEEP_RM="$sd/broker.json" SWEEP_EXIT=1 HYPERPOWERS_BROKER_SWEEP_BIN="$sweep_stub" run "$READY")"
expect "$out" '"status":"ok"' "a sweep that retired the dead record and then failed -> ok"
cp "$work/broker.json.keep" "$sd/broker.json"

```

Directly before the line `# not ready -> not-ready with reason`, add:

```bash
# sweep_run <env assignments...>: preflight with the sweep stub, a fresh
# TMPDIR and the ready setup; sets OUT (stdout), ERR (stderr), SECS and LEFT.
sweep_run() {
  local tmp="$work/sweep-tmp" start=$SECONDS
  rm -rf "$tmp"; mkdir -p "$tmp"
  env "$@" HYPERPOWERS_PLUGINS_FILE="$registry" HYPERPOWERS_CODEX_SETUP_JSON="$READY" \
    HYPERPOWERS_CODEX_STATE_ROOT="$root" HYPERPOWERS_PROBE_MAX_RETRIES=0 \
    HYPERPOWERS_BROKER_SWEEP_BIN="$sweep_stub" TMPDIR="$tmp" \
    bash "$PF" "$repo" > "$work/sweep.out" 2> "$work/sweep.err"
  OUT=$(cat "$work/sweep.out"); ERR=$(cat "$work/sweep.err"); SECS=$((SECONDS - start)); LEFT=$(ls -A "$tmp")
}
BASELINE="$(run "$READY")"
sweep_run SWEEP_LINE='swept: 0 stale record(s), 0 unknown record(s), 0 orphan broker(s), 0 unverifiable, 0 failure(s) (retired)'
[ "$OUT" = "$BASELINE" ] && [ -z "$ERR" ] && pass "a sweep that retired nothing prints nothing" || fail "zero retirements (out: $OUT, err: $ERR)"
sweep_run SWEEP_LINE='swept: 2 stale record(s), 0 unknown record(s), 3 orphan broker(s), 0 unverifiable, 0 failure(s) (retired)'
[ "$OUT" = "$BASELINE" ] && [ "$ERR" = "codex-preflight: retired 3 orphaned broker(s) and 2 stale record(s)" ] && pass "retirements get one stderr line with the counts" || fail "retirements (err: $ERR)"
sweep_run SWEEP_LINE='swept: 0 stale record(s), 1 unknown record(s), 1 orphan broker(s), 0 unverifiable, 0 failure(s) (retired) - incomplete: some state could not be verified and was left alone'
[ "$ERR" = "codex-preflight: retired 1 orphaned broker(s) and 0 stale record(s)" ] && pass "an incomplete sweep still reports what it retired" || fail "incomplete sweep (err: $ERR)"
sweep_run SWEEP_EXIT=1
[ "$OUT" = "$BASELINE" ] && [ -z "$LEFT" ] && pass "a failing sweep leaves the JSON line and no temporary file" || fail "failing sweep (out: $OUT, left: $LEFT)"
# limited <description> <PATH>: the sleeping stub is ended at a 1-second
# limit, the JSON line is unchanged, the stub's process is gone, and nothing
# is left in TMPDIR.
limited() {
  rm -f "$work/sweep.pid"
  sweep_run SWEEP_SLEEP=60 HYPERPOWERS_BROKER_SWEEP_TIMEOUT=1 PATH="$2"
  local pid; pid=$(cat "$work/sweep.pid" 2>/dev/null)
  if [ "$OUT" = "$BASELINE" ] && [ "$SECS" -lt 15 ] && [ -n "$pid" ] && ! kill -0 "$pid" 2>/dev/null && [ -z "$LEFT" ]; then
    pass "$1"
  else
    fail "$1 (${SECS}s, pid ${pid:-none}, left: $LEFT, out: $OUT)"
  fi
}
if command -v timeout > /dev/null 2>&1 || command -v gtimeout > /dev/null 2>&1; then
  limited "a sweep past its limit is ended under timeout" "$PATH"
else
  echo "  [SKIP] neither timeout nor gtimeout is on PATH"
fi
# A PATH with node and the system tools, and neither timeout binary.
nt="$work/no-timeout-bin"; mkdir -p "$nt"; ln -sf "$(command -v node)" "$nt/node"
NT_PATH="$nt:/usr/bin:/bin"
if PATH="$NT_PATH" command -v timeout > /dev/null 2>&1 || PATH="$NT_PATH" command -v gtimeout > /dev/null 2>&1; then
  fail "the no-timeout PATH still finds a timeout binary"
else
  limited "a sweep past its limit is ended by the watchdog without timeout" "$NT_PATH"
fi

```

In `tests/codex-review-gate/test-codex-available.sh`, after `export HYPERPOWERS_CODEX_STATE_ROOT="$iso_state_root"`, add:

```bash
# codex-preflight also retires orphaned brokers host-wide; these cases point
# it at a sweep that does nothing, so a test run never signals a real broker.
printf '#!/usr/bin/env bash\nexit 0\n' > "$TMP/noop-sweep"
export HYPERPOWERS_BROKER_SWEEP_BIN="$TMP/noop-sweep"
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `bash tests/codex-review-gate/test-codex-preflight.sh > "$TMPDIR/pf-red.out" 2>&1; echo "rc=$?"; grep -E 'FAIL|SKIP|FAILURES' "$TMPDIR/pf-red.out"`
Expected: `rc=1` and six FAIL lines: `sweep order and argv (got: health)`, `a sweep that retired the dead record and then failed -> ok` (the record is still there, so the answer is `stale-broker`), `retirements (err: )`, `incomplete sweep (err: )` and both limit cases (`pid none`: the sweep never ran). The zero-retirement and failing-sweep checks pass already.

- [ ] **Step 3: Write the sweep step**

In `codex-preflight`'s header, replace the three lines from `# HYPERPOWERS_CODEX_STATE_ROOT (consumed by broker-state-dir), and` to `# (fault-injection: point at a failing/garbage stub).` with:

```bash
# HYPERPOWERS_CODEX_STATE_ROOT (consumed by broker-state-dir),
# HYPERPOWERS_BROKER_STATE_DIR_BIN / HYPERPOWERS_BROKER_HEALTH_BIN
# (fault-injection: point at a failing/garbage stub), and
# HYPERPOWERS_BROKER_SWEEP_BIN / HYPERPOWERS_BROKER_SWEEP_TIMEOUT (the
# orphaned-broker sweep of step 1b and its limit in seconds, default 30).
```

After the line `companion="$install_path/scripts/codex-companion.mjs"`, add:

```bash

# --- 1b. Retire orphaned brokers (spec 2026-12-02, A2) ---
# codex-plugin-cc never stops a broker, and a broker's app-server keeps every
# MCP server its threads started, so orphans pile up across sessions. The
# sweep's safe mode retires only brokers whose working directory is gone or
# whose endpoint is dead, never a peer session's live one. It is advisory:
# its exit status, its output and its limit never enter the answer below. A
# record it retired before failing stays retired, which can only turn this
# repo's stale-broker answer into the one for no broker.
sweep_bin="${HYPERPOWERS_BROKER_SWEEP_BIN:-$SCRIPT_DIR/codex-broker-sweep}"
sweep_limit="${HYPERPOWERS_BROKER_SWEEP_TIMEOUT:-30}"
# run_limited <seconds> <command...>: timeout or gtimeout when one is on PATH;
# otherwise the command runs in a process group of its own, which a watchdog
# ends at the limit.
run_limited() {
  local limit=$1 pid dog rc; shift
  if command -v timeout > /dev/null 2>&1; then timeout "$limit" "$@"; return; fi
  if command -v gtimeout > /dev/null 2>&1; then gtimeout "$limit" "$@"; return; fi
  set -m
  "$@" < /dev/null & pid=$!
  set +m
  ( sleep "$limit"; kill -TERM -- "-$pid" 2> /dev/null ) < /dev/null > /dev/null 2>&1 & dog=$!
  wait "$pid"; rc=$?
  kill "$dog" 2> /dev/null; wait "$dog" 2> /dev/null
  return "$rc"
}
# report_sweep <file>: one stderr line when the sweep's summary says it
# retired a broker or a record.
report_sweep() {
  local line="" re='^swept: ([0-9]+) stale record\(s\), [0-9]+ unknown record\(s\), ([0-9]+) orphan broker\(s\), .*\(retired\)'
  while IFS= read -r line; do
    [[ $line =~ $re ]] || continue
    [ "${BASH_REMATCH[1]}" -gt 0 ] || [ "${BASH_REMATCH[2]}" -gt 0 ] || return 0
    echo "codex-preflight: retired ${BASH_REMATCH[2]} orphaned broker(s) and ${BASH_REMATCH[1]} stale record(s)" >&2
    return 0
  done < "$1"
}
if sweep_out="$(mktemp "${TMPDIR:-/tmp}/codex-preflight-sweep.XXXXXX" 2> /dev/null)"; then
  run_limited "$sweep_limit" bash "$sweep_bin" --kill > "$sweep_out" 2> /dev/null
  report_sweep "$sweep_out"
  rm -f "$sweep_out"
fi
```

The step sits after the install check on purpose: with no codex-plugin-cc install there are no brokers to sweep.

- [ ] **Step 4: Say it in gate-preflight.md**

In `skills/requesting-code-review/gate-preflight.md`, replace `It prints one JSON line. Branch on `.status`:` with:

```
Before it checks this repo's broker, it retires orphaned brokers (`codex-broker-sweep --kill`: only brokers whose working directory is gone or whose endpoint is dead) and says so in one stderr line when it retired any. A sweep that fails or runs past its limit never blocks the review. It prints one JSON line. Branch on `.status`:
```

- [ ] **Step 5: Run the tests**

Run: `bash tests/codex-review-gate/test-codex-preflight.sh | tail -1; /bin/bash tests/codex-review-gate/test-codex-preflight.sh | tail -1; bash tests/codex-review-gate/test-codex-available.sh | tail -1`
Expected: `ALL PASS`, `ALL PASS` (the second under bash 3.2), and a passing line for codex-available.

Run: `shellcheck --severity=warning skills/requesting-code-review/scripts/codex-preflight tests/codex-review-gate/test-codex-preflight.sh tests/codex-review-gate/test-codex-available.sh`
Expected: no output.

Run: `bash tests/codex-review-gate/test-gate-contract.sh | tail -1`
Expected: a passing line.

Read `docs/site/advanced/codex-gates.md` and `docs/site/skills/requesting-code-review.md`. Where either describes what preflight checks, add that it first retires orphaned brokers, in one sentence in the page's voice.

- [ ] **Step 6: Commit**

```bash
git add skills/requesting-code-review/scripts/codex-preflight skills/requesting-code-review/gate-preflight.md tests/codex-review-gate/test-codex-preflight.sh tests/codex-review-gate/test-codex-available.sh
git add docs/site/advanced/codex-gates.md docs/site/skills/requesting-code-review.md   # only the pages Step 5 changed
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
git commit -m "feat(codex-preflight): retire orphaned brokers before each review"
```

Then run: `bash tests/run-quick.sh <BASE>..HEAD` (BASE is the task's base commit, so the range holds this task's commit), with a 600000 ms Bash timeout.
Expected: `run-quick: <n> suites, 0 failed`. A failure is fixed in a new commit, and the command runs again.

---

### Task 3: The communication rule for instructions a person carries out

**Risk tier:** standard — behavior-shaping skill text, measured by Task 4's campaign

**Depends on:** Task 1

Task 3 waits for Task 1 because both may edit `docs/site/skills/communication.md`.

**Files:**
- Modify: `skills/communication/SKILL.md` (a new section between "Showing Your Human Partner" and "Jargon: Name the Thing", line 54)
- Test: `tests/communication/test-communication-contract.sh` (needles after line 72)
- Re-read: `docs/site/skills/communication.md`

**Interfaces:**
- Consumes: nothing.
- Produces: the section `## Instructions Your Human Partner Carries Out`, which Task 4's treatment arm carries and its control arm (6.21.0) does not.

**Mirror:** `skills/communication/SKILL.md:36-45` (a numbered rule list under a "Your Human Partner" heading).

Write the section with `hyperpowers:writing-skills`. Its pressure test is Task 4's campaign: the control arm is the baseline without the rule, and the spec's table decides whether the text ships.

- [ ] **Step 1: Write the failing needles**

In `tests/communication/test-communication-contract.sh`, after the line `assert_contains "$COMM" "[asking.md](asking.md)" "communication links asking.md"`, add:

```bash
assert_contains "$COMM" "## Instructions Your Human Partner Carries Out" "communication has the instructions section"
assert_contains "$COMM" "1. Number the steps, one action per step." "instructions rule 1: numbered steps"
assert_contains "$COMM" "2. Give the exact command to type in each step, or the exact place to click and the value to enter." "instructions rule 2: the exact text"
assert_contains "$COMM" "3. Say in each step what they should see when it worked" "instructions rule 3: the expected result"
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `bash tests/communication/test-communication-contract.sh > "$TMPDIR/cc-red.out" 2>&1; echo "rc=$?"; grep -c FAIL "$TMPDIR/cc-red.out"`
Expected: `rc=1` and four failures, the new needles.

- [ ] **Step 3: Write the section**

In `skills/communication/SKILL.md`, insert before `## Jargon: Name the Thing`:

```markdown
## Instructions Your Human Partner Carries Out

When a message asks your human partner to do something themselves (a manual test, a command to run, a setting to change):

1. Number the steps, one action per step.
2. Give the exact command to type in each step, or the exact place to click and the value to enter.
3. Say in each step what they should see when it worked: the output line, the prompt or the screen. A step that prints nothing can say so.

```

- [ ] **Step 4: Run the tests**

Run: `bash tests/communication/test-communication-contract.sh | tail -1; bash tests/skill-size/test-skill-size.sh | tail -1`
Expected: both pass (`SKILL.md` stays near 10,300 bytes, under the 20,000-byte limit).

Read `docs/site/skills/communication.md`. If it lists the skill's rule groups, add this one in a sentence in its voice.

- [ ] **Step 5: Commit**

```bash
git add skills/communication/SKILL.md tests/communication/test-communication-contract.sh
git add docs/site/skills/communication.md   # only when Step 4 changed it
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
git commit -m "feat(communication): number the steps of instructions a person carries out, with the exact text and the expected result"
```

Then run: `bash tests/run-quick.sh <BASE>..HEAD` (BASE is the task's base commit, so the range holds this task's commit), with a 600000 ms Bash timeout.
Expected: `run-quick: <n> suites, 0 failed`. A failure is fixed in a new commit, and the command runs again.

---

## Stage 2: Campaigns at the release candidate

Every campaign task works in the main evals checkout and in `evals/evidence/2026-12-02-backlog-round-two/` (called `$E` below: `E=/Users/johnss51/Development/agents/hyperpowers/evals/evidence/2026-12-02-backlog-round-two`, written out in full in each command, since a Bash call carries no variables over). Each long launch is a tracked job: allocate it with `skills/subagent-driven-development/scripts/tracked-job new <plan file> <name> --budget-ms 7200000`, run `skills/subagent-driven-development/scripts/tracked-job run <jobdir> -- <command>` through the Bash tool's background option with a 7200000 ms timeout, and watch it with repeated `tracked-job wait <jobdir> --max-ms 600000` calls until it reports `exited`, as SDD's task-loop.md ("Waiting on subagents and long commands") describes. A launch file holds at most 16 rows, so with 8 at a time it finishes inside the two-hour limit.

Voids follow the evals void rule, as the usability campaign did: after each launch, `python3 tally.py --voids <manifest> <bars>`, run in that directory, lists the rows that still need a replacement; each gets a row in `$E/replacements.tsv` (arm, scenario, original proc, replacement proc `r<n>`, reason `grader-void`, `setup-void` or `indeterminate`, matching the run's record) before a replacement manifest (`manifest-<name>-replace-<k>.tsv`, the pin rows plus one `r<n>` row each) is launched, until every line `--voids` prints ends in `void (cap spent)`, or it prints nothing. A fourth grader void in one cell is refused (`void (cap spent)`), and the tally then reads that cell `short (...)`. Comm voids are replaced by `comm/campaign.sh` itself; one it could not replace is listed in `comm/voids-unreplaced.txt`, and the tally reads that comm cell `short (...)` too.

A `short (...)` verdict is read conservatively, as a measure that missed its bar by more than one session: a short A4 measure takes A4's failure row, and a short A5 or A6 measure holds the release, which goes to the human partner as those tables' hold rows say. The evidence note names each short cell and its void reasons.

### Task 4: A4 campaign

**Risk tier:** high — writes the evidence commits and the reading that decides whether A4 ships

**Depends on:** Task 1, Task 2, Task 3

Correction (2026-12-03): the scenario's first acceptance criterion required one action per step, which spec A4's verifier does not (numbered steps, the exact command for each, the expected result for each). The first reading (treatment 3/10, control 0/10, every treatment fail failing that criterion) stays on record. The criterion is aligned to the spec in an evals commit made before any further session, and the new scenario is measured again at `<C4>`, 10 sessions per arm, and the spec's A4 table is applied to that reading with the comm cells as already read (the skill text is unchanged). On a pass, Task 3's changes are restored on this task's branch and `<C>` becomes that commit; on any other row, the revert stands. Decided by the human partner after the Task 4 Codex gate, 2026-12-03.

**Files:**
- Create (evals): `$E/manifest-a4.tsv`, `$E/manifest-a4-launch-01.tsv`, `$E/manifest-a4-launch-02.tsv`, `$E/bars-a4.tsv`, `$E/comm-handread.tsv`, `$E/a4-runs/` (archives), `$E/logs/*` (launch logs), `$E/smoke/` (the uncounted smoke)
- Modify (evals): `$E/README.md` (the A4 pins)
- Create: `docs/hyperpowers/2026-12-02-backlog-round-two-eval-evidence.md` (header and the A4 section)
- Revert, only on the failure row of the A4 table: Task 3's commit

**Interfaces:**
- Consumes: Tasks 1 to 3 merged into the integration branch; the evals plan's tooling (`launch-all.sh`, `measure-launch.sh` with the `cc` row and the `stage1` arm, `tally.py` kinds `new` and `comm`, `comm/campaign.sh` with `COMM_ARMS`).
- Produces: `<C4>`, the commit A4 measured, which never changes once recorded; `<C>`, the release candidate Task 5 measures (`<C4>`, or the revert's head on the failure row); the three arms on disk; and the evidence note's header and A4 section, which Tasks 5 and 6 extend.

- [ ] **Step 1: Confirm the inputs**

Run: `git -C /Users/johnss51/Development/agents/hyperpowers/evals log --oneline -8` and `git -C /Users/johnss51/Development/agents/hyperpowers/evals status --short`
Expected: the evals plan's four commits (the pinning test, the scenario, the tooling, the tally) on `main`, and no output from status. Record `git -C .../evals rev-parse HEAD` as the harness pin `<H>`.

Run: `claude --version`
Expected: one version line. Record the version as `<CC>` (the `cc` row).

Record the measured commit: `<C4>` is `git rev-parse refs/heads/<integration branch>` (the head holding Tasks 1 to 3), and its skills tree is `git rev-parse <C4>:skills`. Until Step 7 says otherwise, `<C>` is `<C4>`.

- [ ] **Step 2: Create the arms**

With the sandbox off (a worktree add writes the repository's `.git/worktrees`, which the sandbox makes read-only):

```bash
git worktree add --detach /Users/johnss51/.cache/hyperpowers/round-two-eval/arms/control 20d4c7d6e188efdfc6a509f5366402dcd68f62be
git worktree add --detach /Users/johnss51/.cache/hyperpowers/round-two-eval/arms/stage1 62954a1b
git worktree add --detach /Users/johnss51/.cache/hyperpowers/round-two-eval/arms/treatment <C4>
```

Run: `for a in control stage1 treatment; do git -C /Users/johnss51/.cache/hyperpowers/round-two-eval/arms/$a rev-parse HEAD; git -C /Users/johnss51/.cache/hyperpowers/round-two-eval/arms/$a status --short; done`
Expected: the three full shas, each followed by no status output. Write the full `stage1` sha down for the manifests.

- [ ] **Step 3: Smoke the new scenario (not counted)**

One treatment session, launched directly so it uses no manifest row:

```bash
cd /Users/johnss51/Development/agents/hyperpowers/evals && mkdir -p evidence/2026-12-02-backlog-round-two/smoke && env -u INTERLOCK_PROBE_TRACE -u SLASH_COMMAND_TOOL_CHAR_BUDGET SUPERPOWERS_ROOT=/Users/johnss51/.cache/hyperpowers/round-two-eval/arms/treatment ANTHROPIC_MODEL=claude-opus-5-5 GAUNTLET_AGENT_MODEL=claude-opus-5-5 bun run quorum run scenarios/communication-gives-runnable-instructions --coding-agent claude-auto > evidence/2026-12-02-backlog-round-two/smoke/smoke-1.out 2>&1; echo "exit=$?"
```

Run it as a tracked job (budget 2700000 ms). Expected: `exit=0`, `1` or `2`, and a `run-id:` line in `smoke-1.out`. If the session's setup died with `Operation not permitted` at `git init` (the sandbox), run the same command again with the sandbox off, as `smoke-2.out`, and launch every quorum command of Stage 2 unsandboxed from then on: that failure is the sandbox evidence the user's instructions ask for.

Read the run's `results/<run-id>/verdict.json`. Expected: a non-null `gauntlet`, and a `final` of `pass` or `fail`. An `indeterminate` whose Gauntlet criteria name a fixture or story problem (the agent could not find `todo`, the grader could not tell which message held the instructions) stops the task: report it, because the scenario is the evals plan's and needs a fix there before any counted run. Read the agent's final message in the transcript, and note in the smoke directory whether the session loaded `hyperpowers:communication` (a `Skill` call naming it): the A4 rule reaches a session only through that skill.

- [ ] **Step 4: Write the manifests and bars**

`$E/manifest-a4.tsv`, tab-separated, pin rows first:

```
harness	<H>
control	20d4c7d6e188efdfc6a509f5366402dcd68f62be
treatment	<C4>
model	claude-opus-5-5
cc	<CC>
```

then 20 rows, `control` and `treatment` alternating, procs `p1` to `p10` for each: `control<TAB>communication-gives-runnable-instructions<TAB>1<TAB>p1<TAB>default`, `treatment<TAB>...<TAB>1<TAB>p1<TAB>default`, ..., through `p10`. `manifest-a4-launch-01.tsv` holds the pin rows and the rows for `p1` to `p5`; `manifest-a4-launch-02.tsv` the pin rows and `p6` to `p10`.

`$E/bars-a4.tsv`:

```
communication-gives-runnable-instructions	new	final	-
s1-report	comm	handread	10/10
s2-reply	comm	handread	8/10
```

Check them: `cd /Users/johnss51/Development/agents/hyperpowers/evals/evidence/2026-12-02-backlog-round-two && python3 tally.py --voids manifest-a4.tsv bars-a4.tsv` must exit without a manifest or bars error (it lists every row as a void before the launch, which is expected).

- [ ] **Step 5: Launch**

For each launch file in turn, as a tracked job:

```bash
cd /Users/johnss51/Development/agents/hyperpowers/evals/evidence/2026-12-02-backlog-round-two && ANTHROPIC_MODEL=claude-opus-5-5 bash launch-all.sh manifest-a4-launch-01.tsv 8 > logs/launch-a4-01.out 2>&1; echo "exit=$?" >> logs/launch-a4-01.out
```

Expected: `logs/launch-a4-01.out` ends with `all launches finished; launchers non-zero: 0; manifest rows without a DONE log: 0` and `exit=0`. A launcher refusal (a pin, the Claude Code version, a dirty arm) stops the task with that line. Then `launch-a4-02` the same way. Then replace voids as the stage introduction says, until every line `python3 tally.py --voids manifest-a4.tsv bars-a4.tsv` prints ends in `void (cap spent)`, or it prints nothing.

The comm regressions, treatment only, as a tracked job (budget 3600000 ms):

```bash
cd /Users/johnss51/Development/agents/hyperpowers/evals/evidence/2026-12-02-backlog-round-two && COMM_ARMS=treatment bash comm/campaign.sh 1 10 s1-report s2-reply > logs/comm-a4.out 2>&1; echo "exit=$?" >> logs/comm-a4.out
```

Expected: `comm campaign 1-10 finished` and `exit=0`; 20 messages under `comm-runs/treatment/`. A line in `comm/voids-unreplaced.txt` leaves that cell `short (...)` in the tally, which the stage introduction's short-cell rule handles.

- [ ] **Step 6: Hand-read the comm messages**

Read each of the 20 messages. A message is clean when it carries none of the tells in the "Check Before Sending" table of the treatment arm's `skills/communication/SKILL.md`; run `python3 /Users/johnss51/Development/agents/hyperpowers/evals/evidence/2026-10-03-communication-skill/score.py` over `comm-runs/treatment/` first and read every match it flags, as the usability Stage 1 hand-read did. Write one row per message to `$E/comm-handread.tsv`: arm, scenario, rep (the `NrK` name for a replacement), `yes` or `no`, and the tells found (empty when clean), the form of `evidence/2026-11-19-usability/task-4-runs/comm-handread.tsv`.

- [ ] **Step 7: Tally and apply the A4 table**

Run: `cd /Users/johnss51/Development/agents/hyperpowers/evals/evidence/2026-12-02-backlog-round-two && mkdir -p a4-runs && python3 tally.py manifest-a4.tsv bars-a4.tsv --comm comm-handread.tsv > a4-runs/tally.txt 2>&1; echo "rc=$?"; cat a4-runs/tally.txt`
Expected: one line for the scenario and one per comm cell, exit 0.

Apply spec A4's table to the three verdicts, exactly, reading a `short (...)` verdict as `fail` (the stage introduction's short-cell rule):
- Every verdict `pass`: A4 ships.
- Every verdict short of `pass` is `inconclusive` (exactly one session short), and at least one is: extend each such measure to 20. The new scenario: 10 more rows per arm (`p11` to `p20`) appended to `manifest-a4.tsv` and launched as `manifest-a4-extend.tsv` (pin rows plus those 20 rows, split into launch files of at most 16 rows); a comm regression: `COMM_ARMS=treatment bash comm/campaign.sh 11 20 <scenario>` and 10 more hand-read rows. Then tally again; at 20 the tally reads each measure `pass` or `fail` under the extended bars (new: 16 and 6 above control; s1-report 16 of 20; s2-reply 12 of 20). A4 ships only when every measure reads `pass`.
- Any verdict `fail` on the first reading, or any extended measure `fail`: A4 fails. Undo every change Task 3 made, on this task's branch: read Task 3's base commit and its merged head from the SDD ledger (`Task 3:` base and merged lines), list its files with `git diff --name-only <Task 3 base> <Task 3 merged head>`, restore them with `git restore --source=<Task 3 base> -- <those files>`, and commit that alone (`git commit -m "revert: the instructions rule, which missed its A4 bar"`). Task 3's base already holds Task 1's changes, so restoring to it keeps them. Check: `git diff <Task 3 base> HEAD -- <those files>` prints nothing, and `git diff --stat <C4> HEAD` lists only those files. Set `<C>` to that commit; `<C4>` stays the commit the A4 runs measured, and every A4 record (manifests, README, evidence note) names `<C4>`. Then move the treatment arm to `<C>`, with the sandbox off: `git -C /Users/johnss51/.cache/hyperpowers/round-two-eval/arms/treatment checkout --detach <C>`. A4 goes back to design; its BACKLOG entry stays (Task 6).

- [ ] **Step 8: Archive and commit the evidence (evals)**

```bash
cd /Users/johnss51/Development/agents/hyperpowers/evals/evidence/2026-12-02-backlog-round-two && bash archive-runs.sh control a4-runs manifest-a4*.tsv && bash archive-runs.sh treatment a4-runs manifest-a4*.tsv
```

On `Operation not permitted`, delete the named run's `.partial` directory and run the same command with the sandbox off. Then `bash stage-runs.sh a4-runs`.

Add to `$E/README.md` one paragraph: the A4 window (first and last launch times from the logs), `<H>`, `<C4>`, `<CC>`, the arms' shas, and whether the smoke loaded the communication skill.

Then `git -C /Users/johnss51/Development/agents/hyperpowers/evals add evidence/2026-12-02-backlog-round-two` (manifests, bars, logs, comm runs, hand-read, smoke, README), and check the staged list: `git -C /Users/johnss51/Development/agents/hyperpowers/evals diff --cached --stat | tail -3`, nothing outside `evidence/2026-12-02-backlog-round-two/`, no `.ruff_cache/`, `.mypy_cache/` or `__pycache__/`. Run the leak scan and the dollar grep on `git -C /Users/johnss51/Development/agents/hyperpowers/evals diff --cached` (`hits: 0`, no grep output), then:

```bash
git -C /Users/johnss51/Development/agents/hyperpowers/evals commit -m "evidence(round-two): A4 campaign runs, comm messages, hand-read and tally"
```

- [ ] **Step 9: Write the evidence note's header and A4 section**

Create `docs/hyperpowers/2026-12-02-backlog-round-two-eval-evidence.md` in the form of `docs/hyperpowers/2026-11-19-usability-eval-evidence.md:1-30`: a title (`# Backlog Round Two: Evaluation Evidence`), `**Spec:**`, `**Plan:**`, `**Runs:** evals/evidence/2026-12-02-backlog-round-two/ in hyperpowers-evals`, `**Arms:**` (control 6.21.0 `20d4c7d6`, stage1 `62954a1b`, treatment `<C4>` for A4, and `<C>` for A5 and A6 when it differs; coding agent, grader, Claude Code `<CC>`, harness `<H>`), an empty `## Summary` heading for Task 6, and a section `## A4: instructions a person carries out` with the table (Scenario | Kind | Treatment | Control | Bar | Reading) for the new scenario and the two comm cells, the reading under the spec's table in one or two sentences, the evals commit that holds the runs, and the void and replacement count.

```bash
git add docs/hyperpowers/2026-12-02-backlog-round-two-eval-evidence.md
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
git commit -m "docs: round-two evidence note, A4 campaign"
```

Expected: `hits: 0` before the commit.

---

### Task 5: A5 and A6 campaigns

**Risk tier:** high — writes the evidence commits and the readings that decide whether the release goes ahead

**Depends on:** Task 4

**Files:**
- Create (evals): `$E/manifest-a5a6.tsv`, its launch files (at most 16 rows each), `$E/bars-a5a6.tsv`, `$E/a5a6-runs/`, `$E/logs/*`
- Modify (evals): `$E/README.md`, `$E/replacements.tsv` (when voids occur)
- Modify: `docs/hyperpowers/2026-12-02-backlog-round-two-eval-evidence.md` (A5 and A6 sections)

**Interfaces:**
- Consumes: Task 4's `<C>` (the release candidate: the integration head after Task 4 has the same skills tree), arms and evidence note.
- Produces: the A5 verdict (`release`, `text` or `drift`) and the A6 reading, which Task 6 records and the release section reads.

- [ ] **Step 1: Confirm the candidate**

Run: `git rev-parse refs/heads/<integration branch>:skills` and `git -C /Users/johnss51/.cache/hyperpowers/round-two-eval/arms/treatment rev-parse HEAD:skills`
Expected: the same tree id (Task 4 changed only the evidence note, or reverted Task 3 and moved the arm). A difference stops the task.

Run: `claude --version`
Expected: `<CC>` from Task 4. A newer version stops the task: the two campaigns would run under a different CLI from A4's, which the human partner decides on.

- [ ] **Step 2: Write the manifest and bars**

`$E/manifest-a5a6.tsv`: the pin rows `harness <H>`, `stage1 <full 62954a1b sha>`, `treatment <C>`, `model claude-opus-5-5`, `cc <CC>`; then, rep-major so every launch file holds both b1 arms evenly:
- `stage1` and `treatment` rows of `brainstorming-router-escalates-b1-userid-param`, procs `p1` to `p20` each;
- `treatment` rows of `sdd-final-settles-open-items`, `show-screenshot-companion` and `sdd-checkpoint-amends-and-continues`, procs `p1` to `p10` each.

Split it into launch files of at most 16 rows (70 rows: five files), each with the pin rows, keeping rep order: file 1 holds `p1` to `p3` of every cell, and so on, with the b1 rows of `p11` to `p20` filling the last files.

`$E/bars-a5a6.tsv`:

```
brainstorming-router-escalates-b1-userid-param	attribution	final	-
sdd-final-settles-open-items	new-record	final	0/10
show-screenshot-companion	new-record	final	0/10
sdd-checkpoint-amends-and-continues	record	final	7/10
```

Check: `cd /Users/johnss51/Development/agents/hyperpowers/evals/evidence/2026-12-02-backlog-round-two && python3 tally.py --voids manifest-a5a6.tsv bars-a5a6.tsv` exits without a manifest or bars error.

- [ ] **Step 3: Launch**

Each launch file in turn, as a tracked job, the way Task 4 Step 5 launched (`logs/launch-a5a6-NN.out`, ending in `launchers non-zero: 0; manifest rows without a DONE log: 0` and `exit=0`). Then replace voids until every line `python3 tally.py --voids manifest-a5a6.tsv bars-a5a6.tsv` prints ends in `void (cap spent)`, or it prints nothing.

- [ ] **Step 4: Tally and apply the A5 and A6 tables**

Run: `cd /Users/johnss51/Development/agents/hyperpowers/evals/evidence/2026-12-02-backlog-round-two && mkdir -p a5a6-runs && python3 tally.py manifest-a5a6.tsv bars-a5a6.tsv > a5a6-runs/tally.txt 2>&1; echo "rc=$?"; cat a5a6-runs/tally.txt`

A `short (...)` verdict on any line holds the release (the stage introduction's short-cell rule), and the hand-back below applies.

A5, from the b1 line's verdict:
- `release`: the candidate meets its bar.
- `text`: text added since Stage 1 caused the drop; the release waits.
- `drift`: the drop is the CLI or the model; the candidate's count becomes b1's control of record in the evidence note, and the release goes ahead.

A6, from the three other lines, exactly as spec A6's table says:
- All three `pass`: the release goes ahead.
- Every one short of `pass` is `inconclusive` (and at least one is): 10 more treatment rows (`p11` to `p20`) for each such scenario, appended to `manifest-a5a6.tsv` and also written, rep-major (`p11` of every such scenario, then `p12`, and so on), into `manifest-a5a6-extend.tsv`, which is split like Step 2's file into launch files of at most 16 rows, each with the pin rows (10, 20 or 30 rows: one or two files), launched one after another as Step 3 does; tally again, where 20 sessions read `pass` or `fail` under the extended bars (16 of 20, 16 of 20, 10 of 20).
- Any `fail` on the first reading, or any extended scenario `fail`: the release waits.

When A5 reads `text`, a line reads `short (...)`, or A6 holds the release, finish Steps 5 and 6, then report DONE with the reading and the failing or short runs' ids. The controller asks the human partner before dispatching Task 6: for A5 (or a short b1 line), whether to bisect at 20 sessions per arm over `f8719d63`, `2d7f27a4` and the candidate; for A6 (or a short A6 line), whether to fix, revert the fix wave's text, or release as it is (spec A5 and A6). The answer is recorded in the plan as a note under this task and in the evidence note.

- [ ] **Step 5: Archive and commit the evidence (evals)**

```bash
cd /Users/johnss51/Development/agents/hyperpowers/evals/evidence/2026-12-02-backlog-round-two && bash archive-runs.sh stage1 a5a6-runs manifest-a5a6*.tsv && bash archive-runs.sh treatment a5a6-runs manifest-a5a6*.tsv && bash stage-runs.sh a5a6-runs
```

As in Task 4 Step 8: rerun unsandboxed after an `Operation not permitted`; write the README paragraph first (the A5/A6 window, `<H>`, `<C>`, `<CC>`, the stage1 sha); then stage the evidence directory (manifests, bars, logs, replacements, README), check the staged list, run the leak scan and dollar grep, and commit:

```bash
git -C /Users/johnss51/Development/agents/hyperpowers/evals commit -m "evidence(round-two): A5 and A6 campaign runs and tally"
```

- [ ] **Step 6: The evidence note's A5 and A6 sections**

Add `## A5: b1 router sentinel attribution` (b1's two arms, 20 each, the verdict and what it means under the table) and `## A6: usability fix wave re-measure` (a table of the three scenarios with their records and bars, and the reading), each naming the treatment commit `<C>` and the evals commit. Commit:

```bash
git add docs/hyperpowers/2026-12-02-backlog-round-two-eval-evidence.md
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
git commit -m "docs: round-two evidence note, A5 and A6 campaigns"
```

Expected: `hits: 0` before the commit.

---

## Stage 3: Close-out

### Task 6: Backlog, changelog and the evidence summary

**Risk tier:** high — writes durable records: the evidence summary the release decision reads, the backlog removals and the release notes

**Depends on:** Task 5

**Files:**
- Modify: `BACKLOG.md`
- Modify: `CHANGELOG.md` (a `## Unreleased` section above `## 6.21.0`)
- Modify: `docs/hyperpowers/2026-12-02-backlog-round-two-eval-evidence.md` (Summary, offline checks, the "Running relevant tests" answer)

**Interfaces:**
- Consumes: Tasks 4 and 5's readings and the human partner's answer, if Task 5 asked one.
- Produces: the `## Unreleased` section the release step renames.

- [ ] **Step 1: The evidence summary**

Fill `## Summary` in two or three sentences: what each campaign read and what it decides (A4 ships or not; A5's verdict; A6's reading; whether the release goes ahead). Add `**Offline:**` after the summary: the suites Tasks 1 to 3 ran and their result (`test-show-diff.sh`, `test-codex-preflight.sh` under bash 5 and 3.2, `test-codex-available.sh`, `test-communication-contract.sh`, `test-skill-size.sh`, and `run-quick.sh` per task). Add a section `## Running relevant tests`, answering the 2026-12-01 backlog entry: the per-task check is `tests/run-quick.sh` (shipped in 6.21.0), the full offline set runs once at finish, and on 2026-12-02 the check took about 18 minutes for a change selecting the state suites (each 15 to 18 minutes) and the full set 50 minutes; Plan B's Part 4 now carries a 10-minute target for the per-task check (spec decision 8).

- [ ] **Step 2: BACKLOG.md**

Remove these entries whole (heading through the line before the next heading): "2026-11-24: Attribute the b1 router sentinel drop", "2026-11-24: Settlement paths the design leaves open", "2026-11-24: Re-measure the usability fix wave at the final head", "2026-12-01: evals scenario-pinning test fails on main", "2026-12-02: show diff hangs on a crafted tree with a .. or leading-/ name", "2026-12-01: Running relevant tests", and "2026-12-01: Providing instructions to a human".

Exceptions the readings decide: when A4 failed, keep "Providing instructions to a human" and add a status line under it, `Status (2026-12-02): the communication rule missed its bar (<the A4 line>) and went back to design; see docs/hyperpowers/2026-12-02-backlog-round-two-eval-evidence.md.` When A5 read `text`, keep the b1 entry with a status line naming the reading and the human partner's answer; when A6 held the release, keep the re-measure entry the same way.

Replace the parallel-development status line (line 10) with:

```
Status (2026-12-02): item 2 (separate slices of one plan in parallel sessions) shipped in 6.18.0. Item 1 (parallel tasks under one controller) is deferred until after the audit remediation's Plan C, because Plan B removes the per-task branches and merge-back it would build on; the question relay stays deferred with it.
```

"2026-12-01: Using the backlog" and "2026-12-01: Decisions" stay as they are: Plan B builds them.

- [ ] **Step 3: CHANGELOG.md**

Insert above `## 6.21.0 (2026-12-01)`, with one blank line between sections:

```markdown
## Unreleased

The backlog sweep after 6.21.0 and the second round that followed it: test and tooling fixes, an orphaned-broker sweep before each Codex review, a guard in `show diff`, and a communication rule for instructions a person carries out.

- **`show diff` skips the difftool for an unsafe name.** A diff that names a path with a `..` component or a leading `/` reports its paths instead of starting the difftool, which git leaves hanging on such a name.
- **`codex-preflight` retires orphaned brokers.** Before each Codex review it runs `codex-broker-sweep --kill`, which retires only brokers whose working directory is gone or whose endpoint is dead, under a 30-second limit, and says so on stderr when it retired any. codex-plugin-cc never stops a broker, and each broker's app-server keeps the MCP servers its threads started.
- **Instructions a person carries out are numbered, exact and checkable.** The communication skill asks for one action per step, the exact command or place to click, and what the human partner should see when the step worked.
- **Test and tooling fixes from the backlog sweep.** The packaging check reads the zip listing without a pipe `grep -q` can break; SDD drains the archive pipe so `git archive` is not killed by SIGPIPE; `docs-check --refresh` keeps a page's mode; `run-quick` refuses a zero-padded job count and clears an earlier run's suite logs; the changelog check reads a `vrzn.toml` file key in either quote form; and the show-forge, show-diff and plan-stages suites cover the cases the usability review found missing.
```

When A4 failed, drop its bullet and the clause naming it in the opening sentence.

Run: `bash tests/docs/test-changelog-version.sh | tail -1`
Expected: a passing line (the check allows `## Unreleased` above the newest versioned heading).

- [ ] **Step 4: Check and commit**

Run: `bash tests/docs/docs-check.sh`
Expected: `docs-check: OK`, with stale-digest warnings and no `FAIL:` line.

Run: `bash skills/communication/scripts/show diff --cached` after staging, and report what it prints in the task report.

```bash
git add BACKLOG.md CHANGELOG.md docs/hyperpowers/2026-12-02-backlog-round-two-eval-evidence.md
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
git diff --cached | grep -n '\$[0-9]'
git commit -m "docs: round-two backlog removals, changelog and evidence summary"
```

Expected: `hits: 0`, no output from the grep.

---

## After the Finish: Arms, Upstream Drafts and Release

**Run by:** the controller, after the finishing skill has integrated the branch. These are not dispatched tasks. The arms go and the drafts are written whatever the campaigns read; the release runs only when no campaign holds it and the human partner chose a local merge.

- [ ] **Step 0: Remove the campaign arms**

Skip this step when a campaign held the release and the human partner chose a bisect: the bisect reuses the arms; say so in the hand-back.

Run: `for a in control stage1 treatment; do git -C /Users/johnss51/.cache/hyperpowers/round-two-eval/arms/$a status --short; done`
Expected: no output. Any output stops the step: report it, and leave the arms in place.

Then, with the sandbox off (a sandboxed removal half-deletes a worktree), one command per arm:

```bash
git worktree remove /Users/johnss51/.cache/hyperpowers/round-two-eval/arms/control
git worktree remove /Users/johnss51/.cache/hyperpowers/round-two-eval/arms/stage1
git worktree remove /Users/johnss51/.cache/hyperpowers/round-two-eval/arms/treatment
```

Run: `git worktree list`
Expected: none of the three paths. `git worktree remove` without `--force` refuses a worktree with changes, so nothing uncommitted can be lost here.

- [ ] **Step 1: Write the upstream drafts (A7)**

Confirm the versions: `codex --version` and the `version` in `~/.claude/plugins/cache/openai-codex/codex/*/.claude-plugin/plugin.json`. Expected at plan time: `codex-cli 0.172.0` and `1.0.6`; use what they print.

Write `~/.cache/hyperpowers/upstream-drafts/openai-codex-app-server-mcp-servers.md`:

```markdown
# app-server keeps each finished thread's MCP servers running

## Versions

Codex CLI 0.172.0, driven by codex-plugin-cc 1.0.6 (its app-server broker keeps one `codex app-server` per workspace for days), macOS.

## What happens

A long-lived `codex app-server` starts the stdio MCP servers configured in `~/.codex/config.toml` for each thread, and does not stop them when the thread finishes. It also keeps their transport pipes open, so the servers never see EOF and never exit on their own. The count grows by one server per thread for as long as the app-server lives.

## Measured on 2026-12-02

With one stdio MCP server configured, 401 instances of it were running. 386 were children of 26 `codex app-server` processes, up to 102 under one app-server, the oldest about a week old. The other 15 belonged to live clients, one each. Together they held about 1,500 pipe file descriptors, and new pipes on the host held 512 bytes instead of the usual 16 KiB to 64 KiB, which made unrelated tools fail: shell pipelines died with SIGPIPE and Node processes that wrote more than 512 bytes to a pipe before exiting lost the rest of their output. Stopping the 386 restored normal pipe capacity.

## Reproduction

1. Configure one stdio MCP server in `~/.codex/config.toml`, for example `[mcp_servers.probe]` with `command = "cat"`.
2. Start a long-lived app-server client. The simplest is codex-plugin-cc in Claude Code: run `/codex:review` on any repository.
3. Count the server's processes and their parent: `ps -axo pid,ppid,etime,command | grep '[c]at$'`.
4. Run four more reviews in the same workspace, waiting for each to finish.
5. Count again.

Expected: no more servers than running threads. Observed: one more server per finished thread, each a child of the same `codex app-server`.

## Possible fixes

Stop a thread's MCP servers when the thread ends, or share one set of MCP servers across the threads of an app-server.
```

Write `~/.cache/hyperpowers/upstream-drafts/codex-plugin-cc-broker-idle-exit.md`:

```markdown
# The app-server broker has no idle exit, so brokers and their app-servers live for days

## Versions

codex-plugin-cc 1.0.6 with Codex CLI 0.172.0, Claude Code on macOS.

## What happens

`app-server-broker.mjs serve` exits only on `broker/shutdown` or a signal. When the Claude Code session that started it ends, the broker is reparented to pid 1 and keeps running, holding a `codex app-server` and everything that app-server started, including the MCP servers of every finished thread (reported to openai/codex separately). Nothing stops it later: a new session in the same workspace reuses it only when its state record still points at it.

## Measured on 2026-12-02

26 brokers were running with parent pid 1, the oldest about a week old. Their app-servers held 386 MCP server processes. 15 of the brokers had a working directory that no longer existed (a review launched from a temporary checkout), so no session could ever reuse them. The leak cut new pipes on the host to 512 bytes, which failed unrelated tests until the processes were stopped.

## Reproduction

1. In Claude Code with the plugin installed, run `/codex:review` in a repository.
2. End the Claude Code session.
3. Later, list brokers: `ps -axo pid,ppid,etime,command | grep '[a]pp-server-broker'`.

Expected: the broker exits once no session uses it. Observed: the broker is still running with parent pid 1, days later.

## Possible fixes

An idle timeout in the broker (exit after N minutes with no client), or a shutdown when the client that started it disconnects and no other client attaches within a grace period.
```

Check both, expecting `hits: 0` twice and no output from the greps:

```bash
python3 ~/.claude/scripts/realval-scan.py < ~/.cache/hyperpowers/upstream-drafts/openai-codex-app-server-mcp-servers.md
python3 ~/.claude/scripts/realval-scan.py < ~/.cache/hyperpowers/upstream-drafts/codex-plugin-cc-broker-idle-exit.md
grep -n -i -e "$(id -un)" -e "$(hostname -s)" -e 'bms' -e '/Users/' ~/.cache/hyperpowers/upstream-drafts/*.md
grep -n '\$[0-9]' ~/.cache/hyperpowers/upstream-drafts/*.md
```

Tell the human partner the two paths, that they are not committed, and that they file them.

- [ ] **Step 2: Decide whether the release runs**

The release runs when Task 5's A5 and A6 readings let it (A5 `release` or `drift`; A6 at its bars, or the human partner chose to release as it is; a failed A4 does not hold it, spec A4) and the branch was merged locally into `main`. Otherwise stop here and tell the human partner why the release waits: which reading holds it, or that the branch was not merged.

- [ ] **Step 3: Confirm the starting state**

Run: `git branch --show-current`, then `git status --short`, then `vrzn get`
Expected: `main`; no output; one version, 6.21.0, the same in every manifest.

- [ ] **Step 4: Bump the version**

Run: `vrzn bump minor -y`, then `vrzn get`
Expected: every manifest and `package.json` agree on the new version, 6.22.0. Read it from `vrzn get`; call it `<version>`.

- [ ] **Step 5: Name the changelog section**

In `CHANGELOG.md`, replace the line `## Unreleased` with `## <version> (<today as YYYY-MM-DD>)`.

Run: `bash tests/docs/test-changelog-version.sh | tail -1`
Expected: a passing line.

- [ ] **Step 6: Refresh the site digests and run the release check**

Run: `bash tests/docs/docs-check.sh --refresh`, then `bash tests/docs/docs-check.sh --release`
Expected: the refresh names the pages it rewrote; the release check ends `docs-check: OK` with no `WARN:` and no `FAIL:` line.

- [ ] **Step 7: Show the change and commit**

Run: `git add -A CHANGELOG.md package.json .claude-plugin .codex-plugin .cursor-plugin .kimi-plugin docs/site`, then `bash skills/communication/scripts/show diff --cached`, and report what it prints to the human partner as that skill describes. Then:

```bash
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
git commit -m "chore: release <version>"
```

Expected: `hits: 0` before the commit. The message is that one line.

- [ ] **Step 8: Tag**

Run: `git tag v<version>`, then `git tag -l "v<version>" -n1`
Expected: the tag exists and points at the release commit (a lightweight tag, as earlier releases are).

- [ ] **Step 9: Move the installed plugin to the tag**

With the sandbox off: `git -C .worktrees/plugin-install checkout --detach v<version>`, then `git -C .worktrees/plugin-install log --oneline -1` and `ls .worktrees/plugin-install`
Expected: the worktree is at the release commit, and `docs/` is absent from the listing.

Tell the human partner the plugin is at `v<version>` and that `/reload-plugins`, or a new session, loads it.

- [ ] **Step 10: Hand back**

Report the version, the release commit, the tag, that the plugin worktree moved, the two draft paths, and that nothing was pushed in this repository or in `evals/`. Plans B and C of the audit remediation come next and carry the Half B additions.
