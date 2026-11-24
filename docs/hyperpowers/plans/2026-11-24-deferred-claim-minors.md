# Deferred Claim Minors Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use hyperpowers:subagent-driven-development (recommended) or hyperpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. A correction added during execution that alters one of the spec's decisions names it: `Correction (<date>), decision <N> (<title>):`.

**Spec:** none

**Goal:** Close the two Minors the claim-links-and-renames plan deferred: `claim_path_ok` calls a malformed claim path a symbolic link, and a node warning can get into the amend refresh's rename error message.

**Architecture:** Plan 2026-11-23-claim-links-and-renames (merged into main at 94546d94, receipt `/Users/johnss51/.cache/hyperpowers/receipts/2026-11-23-claim-links-and-renames-30c9757c-20261124T021302Z`) deferred two Minors, and its final reviewer agreed they could wait. This plan fixes both. Each is a few lines in `skills/subagent-driven-development/scripts/sdd-state`, with one new check.

Minor 1. `claim_path_ok` (`sdd-state:295-299`) runs `hp_contained "$ROOT" "plans/$WS/claims/$1"` and prints "is or lies under a symbolic link" for any nonzero answer. `hp_contained` (`sdd-common.sh:689-703`) answers 1 for a link and 2 for a malformed path: an absolute or empty path, or an empty, `.` or `..` component. No input reaches the 2 today. `WS` always comes from `hp_ws_name_of_rel` (`sdd-common.sh:338`), which builds `<basename>-<hash8>` (never empty, no slash, never `.` or `..`), and the leaf is `task-<N>` or `final`. Even so, the message names the wrong cause. Task 1 gives the 2 its own message, "is not a valid claim path". The refusal and the caller's `status=error` (rc 2) stay as they are. No command can make `hp_contained` answer 2 here, so the new check takes the function out of `sdd-state` with `sed` and calls it with a stub `hp_contained` that answers 1, then 2. Measured on 2026-11-24 at 94546d94 with `/Users/johnss51/.cache/hyperpowers/probe-minors/cpo.sh`: both stubs print the link message today.

Minor 2. The amend refresh moves the plan to its aside name with `rerr=$(hp_rename "$p" "$aside" rename codes 2>&1)` (`sdd-state:2932`) and strips a leading `rename: ` (`sdd-state:2933`). `2>&1` captures all of node's stderr, so a warning node prints at startup comes before the `rename: <code>` line. `rerr` then does not start with `rename: `, and the message at `sdd-state:2945` reads `renaming <plan> failed (<warning>` with a line break, then `rename: EPERM); ...`. Before 94546d94 the inline node call wrote the code to stdout and sent stderr to `/dev/null`, so this could not happen. `hp_rename` writes the `<prefix>: <code>` line in its `catch` and calls `process.exit` straight after it, so that line is the last thing node writes to stderr. Task 2 keeps only the last line of `rerr` and strips `rename: ` from it. A last line without that prefix becomes empty, so the message says `unknown error`, as it does today when `rerr` is empty. This is pure parameter expansion: no pipe and no subprocess. Measured with `/Users/johnss51/.cache/hyperpowers/probe-minors/rr.sh`, a `node` shim on `PATH` that prints `(node:1) Warning: a test warning` to stderr before running the real node: today's expansion gives the warning and `rename: EPERM` on two lines, and the new one gives `EPERM`.

**Tech Stack:** bash, node (already required), `skills/subagent-driven-development/scripts/sdd-state`, `tests/sdd/state/test-claim-branches.sh`, `tests/sdd/state/test-amend.sh`, `tests/docs/docs-check.sh`, `tests/shell-lint/test-lint-shell.sh`.

## Global Constraints

- Work lands on the integration branch `deferred-claim-minors`, which starts at 94546d94 (main) plus this plan's commit. The branch merges into `main` after this plan finishes.
- No commit message, comment or file says or implies that an AI wrote it; no `Co-Authored-By` line; no dollar figures; no emojis.
- Never rename an existing check or weaken its assertion. A new check's name must match no existing check name: the uniqueness grep in each task runs before anything is added and must print nothing.
- Run every test command below outside the sandbox (`dangerouslyDisableSandbox: true`), in the foreground, with a 600000 ms timeout, one at a time. A state suite runs alone as `bash tests/sdd/state/test-<name>.sh`; an implementer never runs `tests/sdd/test-sdd-state.sh` (it runs all 17 state suites at once and takes over an hour). A suite that runs past the 600000 ms tool limit is not a failure: wait for it to finish and report its result.
- Line numbers below are as of 94546d94. An earlier task moves them; find the place by the quoted text, not the number.
- Every commit that changes `sdd-state` refreshes the `source-digest:` line of `docs/site/advanced/sdd-internals.md` and `docs/site/skills/subagent-driven-development.md`, the two pages whose `sources:` list names it. `bash tests/docs/docs-check.sh --digest <page>` prints the new value, and `bash tests/docs/docs-check.sh` must then print `docs-check: OK`. Before refreshing, read the sections of those pages that describe the behaviour the commit changes, and fix any sentence the change makes false.
- After each change: `bash -n skills/subagent-driven-development/scripts/sdd-state`, and `bash tests/shell-lint/test-lint-shell.sh` ends `All shell lint script tests passed`.
- Every comment line a task adds or rewrites in a script under `skills/` is at most 79 columns: `git diff -U0 -- skills | grep '^+[^+]' | awk 'length > 80'` prints no comment line (the `+` takes one column). The suites under `tests/sdd/state/` keep their own style, one comment line above each check whatever its length (for example `tests/sdd/state/test-claim-branches.sh:192`).
- A behaviour test is run red first and the report quotes the failing line.
- **Merge-expected files:** `docs/site/advanced/sdd-internals.md`, `docs/site/skills/subagent-driven-development.md`, `skills/subagent-driven-development/scripts/sdd-state`

## Grounding

- The helper being fixed and its block comment: `skills/subagent-driven-development/scripts/sdd-state:289-299` (`claim_path_ok`).
- The return codes it reads: `skills/subagent-driven-development/scripts/sdd-common.sh:681-703` (`hp_contained`: 1 for a link, 2 for a malformed path).
- Workspace names are computed, never taken from input: `skills/subagent-driven-development/scripts/sdd-common.sh:330-345` (`hp_plan_ws_name`, `hp_ws_name_of_rel`).
- The rename helper and where it writes the code line: `skills/subagent-driven-development/scripts/sdd-common.sh:677-679` (`hp_rename`).
- The capture being fixed and the message it feeds: `skills/subagent-driven-development/scripts/sdd-state:2928-2950`.
- A check with a pass/fail line and the state-suite helpers: `tests/sdd/state/test-claim-branches.sh:192-200` (`pass`, `fail`, `$SDD_STATE` from `tests/sdd/state/lib.sh:15`).
- A function-level check that takes a function out of a script: none: no existing pattern; the state suites drive `sdd-state` end to end, and Task 1 says why its check cannot.
- The amend helpers that pass extra environment through `env`: `tests/sdd/state/test-amend.sh:258-268` (`aw_amend`, `aw_retry`).
- The check Task 2 mirrors, an EPERM rename refused because of the plan's user-immutable flag, guarded on `chflags`: `tests/sdd/state/test-amend.sh:371-380`.
- Digest refresh in a fix commit: commit 99ce1ff8 (two `source-digest:` lines).

---

### Task 1: claim_path_ok names a malformed claim path as such

**Risk tier:** high — edits `sdd-state`, whose status lines and return codes the SDD machinery trusts; only one stderr message on a path no input reaches changes, and the refusal, the status line and the return code stay as they are.

**Depends on:** none

**Files:**
- Modify: `skills/subagent-driven-development/scripts/sdd-state:289-299` (`claim_path_ok` and its block comment)
- Test: `tests/sdd/state/test-claim-branches.sh` (one new check, appended after the last check, before `state_suite_status`)
- Modify: `docs/site/advanced/sdd-internals.md` (`source-digest:` line)
- Modify: `docs/site/skills/subagent-driven-development.md` (`source-digest:` line)

**Interfaces:**
- Consumes: `hp_contained <root> <relative path>` from `sdd-common.sh`, answering 0, 1 (link) or 2 (malformed path).
- Produces: `claim_path_ok <leaf>`, unchanged in signature and return codes (0 usable, 1 refused). On a refusal it prints exactly one stderr line: `sdd-state: $WSDIR/claims/<leaf> is or lies under a symbolic link; refusing to use it as a claim` when `hp_contained` answered 1, and `sdd-state: $WSDIR/claims/<leaf> is not a valid claim path; refusing to use it as a claim` for any other nonzero answer.

**Mirror:** `tests/sdd/state/test-claim-branches.sh:198`, a pass/fail line whose failure text carries the observed values.

- [ ] **Step 1: Confirm the check name is new**

Run: `grep -rnF "claim_path_ok names a malformed claim path" tests/`
Expected: no output.

- [ ] **Step 2: Write the failing check**

Append before the final `state_suite_status` line of `tests/sdd/state/test-claim-branches.sh`:

```bash
# claim_path_ok names a malformed claim path (hp_contained's answer 2) as such and a link (its 1) as a link. No command reaches the 2, since the workspace name is computed and the leaf is task-N or final, so the function is taken out of sdd-state and called with a stub hp_contained.
sed -n '/^claim_path_ok() {$/,/^}$/p' "$SDD_STATE" > "$TEST_ROOT/cpo.sh"
cpo_link=$( (hp_contained() { return 1; }; . "$TEST_ROOT/cpo.sh"; ROOT=/r WS=w WSDIR=/r/plans/w claim_path_ok task-1) 2>&1 ); cpo_lrc=$?
cpo_bad=$( (hp_contained() { return 2; }; . "$TEST_ROOT/cpo.sh"; ROOT=/r WS=w WSDIR=/r/plans/w claim_path_ok task-1) 2>&1 ); cpo_brc=$?
if [ -s "$TEST_ROOT/cpo.sh" ] && [ "$cpo_lrc" -eq 1 ] && [ "$cpo_brc" -eq 1 ] && [ "$cpo_link" = "sdd-state: /r/plans/w/claims/task-1 is or lies under a symbolic link; refusing to use it as a claim" ] && [ "$cpo_bad" = "sdd-state: /r/plans/w/claims/task-1 is not a valid claim path; refusing to use it as a claim" ]; then pass "claim_path_ok names a malformed claim path as such, not as a symbolic link"; else fail "claim_path_ok names a malformed claim path as such, not as a symbolic link (link rc=$cpo_lrc: $cpo_link | malformed rc=$cpo_brc: $cpo_bad)"; fi
```

- [ ] **Step 3: Run it red**

Run: `bash tests/sdd/state/test-claim-branches.sh`
Expected: the new check prints `[FAIL] claim_path_ok names a malformed claim path as such, not as a symbolic link (link rc=1: ... | malformed rc=1: sdd-state: /r/plans/w/claims/task-1 is or lies under a symbolic link; ...)`. Every other check passes. Quote the failing line in the report.

- [ ] **Step 4: Fix claim_path_ok**

Replace the function body at `sdd-state:295-299`:

```bash
claim_path_ok() {
  hp_contained "$ROOT" "plans/$WS/claims/$1" 2>/dev/null && return 0
  echo "sdd-state: $WSDIR/claims/$1 is or lies under a symbolic link; refusing to use it as a claim" >&2
  return 1
}
```

with:

```bash
claim_path_ok() {
  local rc=0
  hp_contained "$ROOT" "plans/$WS/claims/$1" 2>/dev/null || rc=$?
  case "$rc" in
    0) return 0 ;;
    1) echo "sdd-state: $WSDIR/claims/$1 is or lies under a symbolic link; refusing to use it as a claim" >&2 ;;
    *) echo "sdd-state: $WSDIR/claims/$1 is not a valid claim path; refusing to use it as a claim" >&2 ;;
  esac
  return 1
}
```

Then append one sentence to the block comment above it (`sdd-state:289-294`, the paragraph ending "and a takeover would write through it."), wrapped at 79 columns:

```bash
# hp_contained's 2, a malformed path, gets a message of its own: no input
# makes one today, since the workspace name is computed.
```

- [ ] **Step 5: Run it green and check the rest**

Run each, one at a time:

```bash
bash -n skills/subagent-driven-development/scripts/sdd-state
bash tests/sdd/state/test-claim-branches.sh
bash tests/sdd/state/test-next.sh
bash tests/sdd/state/test-board.sh
bash tests/sdd/state/test-final.sh
bash tests/sdd/state/test-merge-back.sh
bash tests/shell-lint/test-lint-shell.sh
git diff -U0 -- skills | grep '^+[^+]' | awk 'length > 80'
```

Expected: the new check prints `[PASS]`; each state suite ends with 0 failures; the link checks the previous plan's Task 1 added to these five suites (`grep -rn "symbolic link" tests/sdd/state/test-{claim-branches,next,board,final,merge-back}.sh` lists them) still pass, which proves the 1 still prints the link message; lint ends `All shell lint script tests passed`; the width command prints no comment line.

- [ ] **Step 6: Refresh the digests**

```bash
bash tests/docs/docs-check.sh --digest docs/site/advanced/sdd-internals.md
bash tests/docs/docs-check.sh --digest docs/site/skills/subagent-driven-development.md
```

Read the claim paragraphs of both pages (`grep -n "claim" docs/site/advanced/sdd-internals.md docs/site/skills/subagent-driven-development.md`). Neither describes `claim_path_ok`'s messages, so no prose changes unless a sentence is now false. Put each printed digest on its page's `source-digest:` line. Then `bash tests/docs/docs-check.sh` prints `docs-check: OK`.

- [ ] **Step 7: Commit**

```bash
git add skills/subagent-driven-development/scripts/sdd-state tests/sdd/state/test-claim-branches.sh docs/site/advanced/sdd-internals.md docs/site/skills/subagent-driven-development.md
git commit -m "fix(sdd-state): name a malformed claim path as such, not as a link"
```

---

### Task 2: the amend refresh keeps only the rename's code line

**Risk tier:** high — edits `sdd-state`'s amend refresh, which moves the user's plan file; only how one error message is built changes, and no outcome, return code or file operation does.

**Depends on:** Task 1

Task 1 edits `sdd-state` and refreshes the same two digests; running after it keeps the digests in one order.

**Files:**
- Modify: `skills/subagent-driven-development/scripts/sdd-state:2928-2933` (the comment above the aside rename and the line after it)
- Test: `tests/sdd/state/test-amend.sh` (one new check, directly after the `uchg` block that ends at line 380)
- Modify: `docs/site/advanced/sdd-internals.md` (`source-digest:` line)
- Modify: `docs/site/skills/subagent-driven-development.md` (`source-digest:` line)

**Interfaces:**
- Consumes: `hp_rename <src> <dest> rename codes`, which on failure writes `rename: <code>` to stderr as its last line and returns 2 or 4; the test seam `HYPERPOWERS_TEST_WRITER_AT=amend-refresh-before-rename:uchg`; the helpers `aw_amend <label> [VAR=value...]`, `aw_retry <label>`, `aw_asides`, and the variables `$aw`, `$awt`, `$aw_jn`, `$wsaw`, `$seam_aw`, `$TEST_ROOT` of `tests/sdd/state/test-amend.sh`.
- Produces: nothing other tasks use.

**Mirror:** `tests/sdd/state/test-amend.sh:371-380`, the `uchg` check: its seam, its `chflags nouchg` cleanup, its assertions, its `aw_retry`, and its `[SKIP]` line when `chflags` is missing.

- [ ] **Step 1: Confirm the check name is new**

Run: `grep -rnF "a node warning on stderr stays out of the refresh's rename error" tests/`
Expected: no output.

- [ ] **Step 2: Write the failing check**

Insert directly after the `fi` that closes the `uchg` block's `if command -v chflags` (the line after `echo "  [SKIP] a plan the refresh cannot rename is named with the rename's error, not an aside to remove: chflags is not available"`):

```bash
# A warning node prints on stderr before hp_rename's code line stays out of the refresh's message: the rename's error is still named by its code alone. The node shim on PATH prints one warning line for the rename helper's script and runs the real node.
if command -v chflags >/dev/null 2>&1; then
  mkdir -p "$TEST_ROOT/aw-shim"
  cat > "$TEST_ROOT/aw-shim/node" <<SHIM
#!/usr/bin/env bash
case "\$*" in *renameSync*) echo "(node:1) Warning: a test warning" >&2 ;; esac
exec "$(command -v node)" "\$@"
SHIM
  chmod +x "$TEST_ROOT/aw-shim/node"
  aw_amend uchgwarn HYPERPOWERS_TEST_WRITER_AT=amend-refresh-before-rename:uchg "PATH=$TEST_ROOT/aw-shim:$PATH"
  chflags nouchg "$awt/docs/plan.md" 2>/dev/null
  n_aw=$(git -C "$aw" hash-object "$TEST_ROOT/aw.uchgwarn")
  if [ -f "$seam_aw" ] && [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [ -f "$awt/docs/plan.md" ] && [ "$(aw_asides)" = 0 ] && [ ! -e "$aw_jn" ] && grep -qF "renaming $awt/docs/plan.md failed (EPERM); the plan was left in place" "$TEST_ROOT/aw.err" && [ -f "$wsaw/amends/$n_aw" ]; then pass "a node warning on stderr stays out of the refresh's rename error message"; else fail "a node warning on stderr stays out of the refresh's rename error message (seam=$([ -f "$seam_aw" ] && echo 1 || echo 0) rc=$rc: $out: $(tr '\n' '|' < "$TEST_ROOT/aw.err"))"; fi
  aw_retry uchgwarn
else
  echo "  [SKIP] a node warning on stderr stays out of the refresh's rename error message: chflags is not available"
fi
```

The heredoc delimiter is unquoted on purpose: `$(command -v node)` is expanded when the test writes the shim, so the shim runs the real node by absolute path and never calls itself; `\$*` and `\$@` stay for the shim to expand. The warning goes to `aw.err` from every `hp_rename` call in the run, so the check asserts only on the message line, as the `uchg` check does.

- [ ] **Step 3: Run it red**

Run: `bash tests/sdd/state/test-amend.sh`
Expected: the new check prints `[FAIL] a node warning on stderr stays out of the refresh's rename error message (seam=1 rc=2: status=error: ...renaming .../docs/plan.md failed ((node:1) Warning: a test warning|rename: EPERM); the plan was left in place...)`. Every other check passes. Quote the failing line in the report.

- [ ] **Step 4: Keep only the code line**

In `sdd-state`, replace the last sentence of the comment above the rename (`sdd-state:2931`):

```bash
  # file of that name. With codes it names the error code of every failure.
```

with:

```bash
  # file of that name. With codes it names the error code of every failure,
  # on the last line it writes; node may print a warning before it, so only
  # that line is kept.
```

and replace the line after the `if` (`sdd-state:2933`):

```bash
    rerr=${rerr#rename: }
```

with:

```bash
    rerr=${rerr##*$'\n'}
    case "$rerr" in "rename: "*) rerr=${rerr#rename: } ;; *) rerr="" ;; esac
```

Leave `if ! rerr=$(hp_rename "$p" "$aside" rename codes 2>&1); then` as it is.

- [ ] **Step 5: Run it green and check the rest**

Run each, one at a time:

```bash
bash -n skills/subagent-driven-development/scripts/sdd-state
bash tests/sdd/state/test-amend.sh
bash tests/shell-lint/test-lint-shell.sh
git diff -U0 -- skills | grep '^+[^+]' | awk 'length > 80'
```

Expected: the new check prints `[PASS]`; `test-amend.sh` ends with 0 failures, including the `uchg` check (the code with no warning), the `dir` check (an rc 4 refusal, whose message names the aside, not the code) and the `dirlink` check (the rename goes through); lint ends `All shell lint script tests passed`; the width command prints no comment line.

- [ ] **Step 6: Refresh the digests**

```bash
bash tests/docs/docs-check.sh --digest docs/site/advanced/sdd-internals.md
bash tests/docs/docs-check.sh --digest docs/site/skills/subagent-driven-development.md
```

Read the amend paragraphs of both pages (`grep -n "amend" docs/site/advanced/sdd-internals.md docs/site/skills/subagent-driven-development.md`). Neither quotes the rename error message, so no prose changes unless a sentence is now false. Put each printed digest on its page's `source-digest:` line. Then `bash tests/docs/docs-check.sh` prints `docs-check: OK`.

- [ ] **Step 7: Commit**

```bash
git add skills/subagent-driven-development/scripts/sdd-state tests/sdd/state/test-amend.sh docs/site/advanced/sdd-internals.md docs/site/skills/subagent-driven-development.md
git commit -m "fix(sdd-state): keep only the rename's code line in the amend refresh message"
```
