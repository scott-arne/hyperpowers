#!/usr/bin/env bash
# Behavior tests for the receipt finish leaves behind: the durable copy of
# the workspace it removes, published in two phases (a dot-prefixed staging
# built before anything is removed, renamed into place only after the
# removal and its commit succeed), and the prune that reclaims old ones.
# Everything runs under a temporary cache root and never touches the real
# ~/.cache. No pipefail: several checks pipe a producer into grep -q, and
# under pipefail the producer's SIGPIPE would read as a failure.
set -u

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
SDD_DIR="$REPO_ROOT/skills/subagent-driven-development/scripts/sdd-dir"
SDD_STATE="$REPO_ROOT/skills/subagent-driven-development/scripts/sdd-state"

failures=0
TEST_ROOT=$(mktemp -d) || exit 2
[ -n "$TEST_ROOT" ] && [ -d "$TEST_ROOT" ] || exit 2
# git prints worktree paths physically; a symlinked temp root (macOS /var)
# would make the receipt paths disagree with the workspace paths.
TEST_ROOT=$(cd "$TEST_ROOT" && pwd -P) || exit 2
export XDG_CACHE_HOME="$TEST_ROOT/cache"
# As in the sibling suite: a host-global hyperpowers.stateBranch, or a
# clone.defaultRemoteName other than origin, would fail this suite there and
# nowhere else (GIT_CONFIG_GLOBAL needs git 2.32+).
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
cleanup() { if [ -n "$TEST_ROOT" ] && [ -d "$TEST_ROOT" ]; then chmod 700 "$XDG_CACHE_HOME/hyperpowers/receipts" 2>/dev/null; rm -rf "$TEST_ROOT"; fi; }
trap cleanup EXIT

pass() { echo "  [PASS] $1"; }
fail() { echo "  [FAIL] $1"; failures=$((failures + 1)); }

make_repo() { # <path>
    git init -q -b main "$1"
    git -C "$1" config user.name "Test Bot"
    git -C "$1" config user.email "test@example.com"
    git -C "$1" commit -q --allow-empty -m "initial"
}
run_state() { ( cd "$1" && shift && bash "$SDD_STATE" "$@" ); }
run_sdd_dir() { ( cd "$1" && shift && bash "$SDD_DIR" "$@" ); }
# finish removes a dossier only for the session holding claims/final, and
# claim final waits for every task's completion line, which these ledgers
# do not carry: the receipt cases write the final claim in place.
hold_final() { # <ws> <session>
    mkdir -p "$1/claims/final" && printf 'session=%s\n' "$2" > "$1/claims/final/owner"
}

repo="$TEST_ROOT/r"; make_repo "$repo"
mkdir -p "$repo/docs"; printf '# Plan\n\n### Task 1: one\n' > "$repo/docs/plan.md"
git -C "$repo" add docs/plan.md; git -C "$repo" commit -qm plan
ws=$(run_sdd_dir "$repo" docs/plan.md 2>/dev/null)
printf '# SDD ledger — plan: docs/plan.md\nsession s1: mode worktree on main at %s started 2026-10-23T00:00:00Z\n' "$repo" > "$ws/progress.md"

RECEIPTS="$XDG_CACHE_HOME/hyperpowers/receipts"
echo "=== finish writes a receipt ==="
hold_final "$ws" s1
out=$(run_state "$repo" finish docs/plan.md --session s1); rc=$?
r=$(printf '%s' "$out" | sed -n 's/.*receipt=\([^ ]*\).*/\1/p')
# The marker goes in before the rename (it says the removal and its commit
# are done), so a renamed receipt carries it beside the ledger.
if [ "$rc" -eq 0 ] && [ -n "$r" ] && [ -f "$r/progress.md" ] && [ -f "$r/FINISHED" ] && [ "$(find "$r" -mindepth 1 | wc -l | tr -d ' ')" = 2 ] && [ ! -d "$ws" ]; then pass "a finish with no hook log and no jobs writes a receipt with the ledger alone"; else fail "a finish with no hook log and no jobs writes a receipt with the ledger alone (rc=$rc: $out)"; fi
case "$(basename "$r")" in .staging-*) fail "the receipt is renamed out of staging" ;; *) pass "the receipt is renamed out of staging" ;; esac
ws=$(run_sdd_dir "$repo" docs/plan.md 2>/dev/null)
printf '# SDD ledger — plan: docs/plan.md\nsession s2: mode worktree on main at %s started 2026-10-23T00:00:00Z\n' "$repo" > "$ws/progress.md"
printf '{"ts":"2026-10-23T00:00:01.000Z","session":"s2","decision":"block","reason":"open-tasks"}\n' > "$ws/stop-guard.jsonl"
mkdir -p "$ws/jobs/a-x-0001" "$ws/jobs/b-x-0002" "$ws/jobs/c-x-0003"
printf '{"name":"a","state":"allocated"}\n' > "$ws/jobs/a-x-0001/meta.json"
printf '{"name":"b","state":"lost"}\n' > "$ws/jobs/b-x-0002/meta.json"; printf 'noise\n' > "$ws/jobs/b-x-0002/out.log"
printf '{"name":"c","state":"exited"}\n' > "$ws/jobs/c-x-0003/meta.json"; printf '0\n' > "$ws/jobs/c-x-0003/exit"; printf 'noise\n' > "$ws/jobs/c-x-0003/out.log"
# a job that never got its metadata, and a write-failure record beside the ledger: neither is copied, neither stops the finish
mkdir -p "$ws/jobs/d-x-0004"; printf 'noise\n' > "$ws/jobs/d-x-0004/out.log"
printf '2026-10-23T00:00:00Z handback s2 2026-10-23T00:00:0\n' > "$ws/fragments.log"
hold_final "$ws" s2
out=$(run_state "$repo" finish docs/plan.md --session s2); rc=$?
r=$(printf '%s' "$out" | sed -n 's/.*receipt=\([^ ]*\).*/\1/p')
if [ "$rc" -eq 0 ] && [ -f "$r/stop-guard.jsonl" ] && [ -f "$r/jobs/a-x-0001/meta.json" ] && [ -f "$r/jobs/b-x-0002/meta.json" ] && [ ! -e "$r/jobs/b-x-0002/exit" ] && [ -f "$r/jobs/c-x-0003/exit" ] && [ ! -e "$r/jobs/b-x-0002/out.log" ] && [ ! -e "$r/jobs/d-x-0004" ] && [ ! -e "$r/fragments.log" ]; then pass "the receipt copies the hook log, every meta.json and the exit files that exist, and nothing else"; else fail "the receipt copies the hook log, every meta.json and the exit files that exist, and nothing else (rc=$rc: $out)"; fi
ws=$(run_sdd_dir "$repo" docs/plan.md 2>/dev/null)
printf '# SDD ledger — plan: docs/plan.md\nsession s3: mode worktree on main at %s started 2026-10-23T00:00:00Z\n' "$repo" > "$ws/progress.md"
chmod 500 "$RECEIPTS"
hold_final "$ws" s3
out=$(run_state "$repo" finish docs/plan.md --session s3 2>"$TEST_ROOT/stage.err"); rc=$?
chmod 700 "$RECEIPTS"
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [ -f "$ws/progress.md" ] && grep -q 'could not be staged' "$TEST_ROOT/stage.err"; then pass "a receipt that cannot be staged stops finish with the workspace intact and says why"; else fail "a receipt that cannot be staged stops finish with the workspace intact and says why (rc=$rc: $out; $(cat "$TEST_ROOT/stage.err"))"; fi
# a failure after staging (the removal refused) removes the staging and leaves no receipt.
hold_final "$ws" s3
out=$(HYPERPOWERS_TEST_FAIL_REMOVE=1 run_state "$repo" finish docs/plan.md --session s3); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [ -f "$ws/progress.md" ] && ! ls -d "$RECEIPTS"/.staging-* >/dev/null 2>&1 && [ "$(find "$RECEIPTS" -maxdepth 1 -mindepth 1 ! -name '.*' | wc -l | tr -d ' ')" = 2 ]; then pass "a finish that fails after staging removes the staging and writes no receipt"; else fail "a finish that fails after staging removes the staging and writes no receipt (rc=$rc: $out)"; fi
# a rename that fails after the removal: the record stays as a FINISHED staging and finish still succeeds.
hold_final "$ws" s3
out=$(HYPERPOWERS_TEST_FAIL_RENAME=1 run_state "$repo" finish docs/plan.md --session s3); rc=$?
r=$(printf '%s' "$out" | sed -n 's/.*receipt=\([^ ]*\).*/\1/p')
case "$(basename "$r")" in .staging-*) staged=1 ;; *) staged=0 ;; esac
if [ "$rc" -eq 0 ] && printf '%s' "$out" | grep -q '^status=finished' && [ "$staged" = 1 ] && [ -f "$r/FINISHED" ] && [ -f "$r/progress.md" ] && [ ! -d "$ws" ]; then pass "a rename that fails after the removal leaves a FINISHED staging as the receipt"; else fail "a rename that fails after the removal leaves a FINISHED staging as the receipt (rc=$rc: $out)"; fi
# neither the rename nor the marker: finish still succeeds and says receipt=none with the staging path.
ws=$(run_sdd_dir "$repo" docs/plan.md 2>/dev/null)
printf '# SDD ledger — plan: docs/plan.md\nsession s4: mode worktree on main at %s started 2026-10-23T00:00:00Z\n' "$repo" > "$ws/progress.md"
hold_final "$ws" s4
out=$(HYPERPOWERS_TEST_FAIL_RENAME=1 HYPERPOWERS_TEST_FAIL_MARKER=1 run_state "$repo" finish docs/plan.md --session s4); rc=$?
st=$(printf '%s' "$out" | sed -n 's/.*staging=\([^ ]*\).*/\1/p')
if [ "$rc" -eq 0 ] && printf '%s' "$out" | grep -q '^status=finished' && printf '%s' "$out" | grep -q ' receipt=none staging=' && [ -f "$st/progress.md" ] && [ ! -e "$st/FINISHED" ] && [ ! -d "$ws" ]; then pass "a staging that can be neither renamed nor marked is reported as receipt=none with its path"; else fail "a staging that can be neither renamed nor marked is reported as receipt=none with its path (rc=$rc: $out)"; fi
# an append that lands after the staging is in the receipt: the record is
# refreshed from the copy the removal verified, not from the older bytes.
ws=$(run_sdd_dir "$repo" docs/plan.md 2>/dev/null)
printf '# SDD ledger — plan: docs/plan.md\nsession s5: mode worktree on main at %s started 2026-10-23T00:00:00Z\n' "$repo" > "$ws/progress.md"
hold_final "$ws" s5
out=$(cd "$repo" && HYPERPOWERS_TEST_WRITER_AT="finish-after-stage:progress.md" bash "$SDD_STATE" finish docs/plan.md --session s5); rc=$?
r=$(printf '%s' "$out" | sed -n 's/.*receipt=\([^ ]*\).*/\1/p')
if [ "$rc" -eq 0 ] && [ -f "$r/progress.md" ] && grep -q '^concurrent write$' "$r/progress.md" && [ ! -d "$ws" ]; then pass "a line appended after the staging is in the receipt the finish publishes"; else fail "a line appended after the staging is in the receipt the finish publishes (rc=$rc: $out)"; fi
# the published receipt carries no owner file: it only ever meant "a finish is still building this"
if [ ! -e "$r/owner" ] && [ -f "$r/FINISHED" ]; then pass "the owner file does not outlive the staging"; else fail "the owner file does not outlive the staging ($(ls -A "$r" | tr '\n' ' '))"; fi
# another repository's finish took the final name in the same second: the
# rename never replaces it or nests inside it, the receipt takes a suffix.
ws=$(run_sdd_dir "$repo" docs/plan.md 2>/dev/null)
printf '# SDD ledger — plan: docs/plan.md\nsession s6: mode worktree on main at %s started 2026-10-23T00:00:00Z\n' "$repo" > "$ws/progress.md"
hold_final "$ws" s6
out=$(cd "$repo" && HYPERPOWERS_TEST_OCCUPY_RECEIPT=1 bash "$SDD_STATE" finish docs/plan.md --session s6); rc=$?
r=$(printf '%s' "$out" | sed -n 's/.*receipt=\([^ ]*\).*/\1/p')
if [ "$rc" -eq 0 ] && [ "${r%-2}" != "$r" ] && [ -f "$r/FINISHED" ] && grep -q '^session s6' "$r/progress.md" && [ "$(cat "${r%-2}/progress.md")" = "theirs" ]; then pass "a receipt whose name is taken is published beside it under a numeric suffix"; else fail "a receipt whose name is taken is published beside it under a numeric suffix (rc=$rc: $out)"; fi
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
# a plan name with a space: one token on the line, decoded with the script's %20 convention
mkdir -p "$repo/docs"; printf '# Plan\n\n### Task 1: one\n' > "$repo/docs/my plan.md"
git -C "$repo" add "docs/my plan.md"; git -C "$repo" commit -qm "plan with a space"
wsx=$(run_sdd_dir "$repo" "docs/my plan.md" 2>/dev/null)
printf '# SDD ledger — plan: docs/my plan.md\nsession s7: mode worktree on main at %s started 2026-10-23T00:00:00Z\n' "$repo" > "$wsx/progress.md"
hold_final "$wsx" s7
out=$(run_state "$repo" finish "docs/my plan.md" --session s7); rc=$?
r=$(printf '%s' "$out" | sed -n 's/.*receipt=\([^ ]*\).*/\1/p')
dec=$(printf '%s' "$r" | sed 's/%20/ /g')
if [ "$rc" -eq 0 ] && [ -n "$r" ] && [ "$r" != "$dec" ] && [ -f "$dec/progress.md" ] && [ ! -d "$wsx" ]; then pass "a plan name with a space leaves receipt= one token that decodes to the receipt"; else fail "a plan name with a space leaves receipt= one token that decodes to the receipt (rc=$rc: $out)"; fi
rm -rf "$dec"
# a finished receipt keeps its marker harmlessly, and the hook and analyzer accept it by name alone (Tasks 6 and 14).
young_final=$(find "$RECEIPTS" -maxdepth 1 -mindepth 1 ! -name '.*' | wc -l | tr -d ' ')
young_staging=$(find "$RECEIPTS" -maxdepth 1 -mindepth 1 -name '.staging-*' | wc -l | tr -d ' ')
old="$RECEIPTS/old-ws-20200101T000000Z"; mkdir -p "$old"; printf 'x\n' > "$old/progress.md"; touch -t 202001010000 "$old" "$old/progress.md"
stale="$RECEIPTS/.staging-old2-20200101T000000Z"; mkdir -p "$stale"; touch -t 202001010000 "$stale"
finished="$RECEIPTS/.staging-old3-20200101T000000Z"; mkdir -p "$finished"; printf 'x\n' > "$finished/progress.md"; : > "$finished/FINISHED"; touch -t 202001010000 "$finished" "$finished/progress.md" "$finished/FINISHED"
out=$(run_state "$repo" prune --receipts --days 30); rc=$?
if [ "$rc" -eq 0 ] && printf '%s' "$out" | grep -q "old-ws-20200101T000000Z" && printf '%s' "$out" | grep -q ".staging-old2.*stale=1" && printf '%s' "$out" | grep -q ".staging-old3" && ! printf '%s' "$out" | grep -q ".staging-old3.*stale=1" && [ -d "$old" ] && printf '%s' "$out" | grep -q '^status=listed receipts=3$'; then pass "prune --receipts lists old receipts, marks stale stagings, and leaves everything without --apply"; else fail "prune --receipts lists old receipts, marks stale stagings, and leaves everything without --apply (rc=$rc: $out)"; fi
out=$(run_state "$repo" prune --receipts --days 30 --apply); rc=$?
if [ "$rc" -eq 0 ] && [ ! -d "$old" ] && [ ! -d "$stale" ] && [ ! -d "$finished" ] && [ "$(find "$RECEIPTS" -maxdepth 1 -mindepth 1 ! -name '.*' | wc -l | tr -d ' ')" = "$young_final" ] && [ "$(find "$RECEIPTS" -maxdepth 1 -mindepth 1 -name '.staging-*' | wc -l | tr -d ' ')" = "$young_staging" ] && printf '%s' "$out" | grep -q '^status=pruned receipts=3$'; then pass "prune --receipts --apply removes only the old ones and keeps every young one"; else fail "prune --receipts --apply removes only the old ones and keeps every young one (rc=$rc: $out)"; fi
out=$(run_state "$repo" prune --receipts --days 30); rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "status=listed receipts=0" ]; then pass "a receipt younger than --days is left out of the listing"; else fail "a receipt younger than --days is left out of the listing (rc=$rc: $out)"; fi
out=$(run_state "$repo" prune --receipts --repo "$repo" 2>/dev/null); rc=$?
if [ "$rc" -eq 2 ] && [ -z "$out" ]; then pass "prune refuses --receipts together with --repo"; else fail "prune refuses --receipts together with --repo (rc=$rc: $out)"; fi
# a receipt that cannot be deleted is an error, and only confirmed removals are counted
bad="$RECEIPTS/bad-ws-20200101T000000Z"; mkdir -p "$bad/held"; : > "$bad/held/f"; printf 'x\n' > "$bad/progress.md"; chmod 555 "$bad/held"; touch -t 202001010000 "$bad"
out=$(run_state "$repo" prune --receipts --days 30 --apply 2>"$TEST_ROOT/prune.err"); rc=$?
chmod 755 "$bad/held" 2>/dev/null
if [ "$rc" -eq 2 ] && printf '%s' "$out" | grep -q '^status=error$' && ! printf '%s' "$out" | grep -q '^status=pruned' && grep -q 'could not be deleted' "$TEST_ROOT/prune.err" && [ -f "$bad/held/f" ]; then pass "a receipt that cannot be deleted makes prune an error and is not counted"; else fail "a receipt that cannot be deleted makes prune an error and is not counted (rc=$rc: $out; $(cat "$TEST_ROOT/prune.err"))"; fi
rm -rf "$bad"
# a staging a live finish owns is never pruned, whatever --days says; one whose owner is gone is
act="$RECEIPTS/.staging-active-20200101T000000Z"; mkdir -p "$act"; printf 'x\n' > "$act/progress.md"; printf 'pid=%s\n' "$$" > "$act/owner"; touch -t 202001010000 "$act"
sh -c 'exit 0' & deadpid=$!; wait "$deadpid" 2>/dev/null
gone="$RECEIPTS/.staging-gone-20200101T000000Z"; mkdir -p "$gone"; printf 'x\n' > "$gone/progress.md"; printf 'pid=%s\n' "$deadpid" > "$gone/owner"; touch -t 202001010000 "$gone"
out=$(run_state "$repo" prune --receipts --days 0 --apply); rc=$?
if [ "$rc" -eq 0 ] && [ -d "$act" ] && [ -f "$act/progress.md" ] && [ ! -d "$gone" ] && printf '%s' "$out" | grep -q '.staging-active.*active=1'; then pass "prune leaves a staging whose owner is alive and removes one whose owner is gone"; else fail "prune leaves a staging whose owner is alive and removes one whose owner is gone (rc=$rc: $out)"; fi
# a workspace with no ledger is a workspace with no record to keep: finish says so and removes nothing
wsn=$(run_sdd_dir "$repo" docs/plan.md 2>/dev/null); rm -f "$wsn/progress.md"
hold_final "$wsn" s8
out=$(run_state "$repo" finish docs/plan.md --session s8 2>"$TEST_ROOT/noledger.err"); rc=$?
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && grep -q 'no progress.md' "$TEST_ROOT/noledger.err" && [ -d "$wsn" ]; then pass "a workspace with no ledger is refused with the reason named"; else fail "a workspace with no ledger is refused with the reason named (rc=$rc: $out; $(cat "$TEST_ROOT/noledger.err"))"; fi

echo "=== finish refuses while a tracked job is live ==="
# job_ws <session> <meta.json text>: the plan's workspace with a ledger and
# one job, soak-x-0001, whose metadata is the text given.
job_ws() {
    ws=$(run_sdd_dir "$repo" docs/plan.md 2>/dev/null)
    rm -rf "$ws/jobs"
    printf '# SDD ledger — plan: docs/plan.md\nsession %s: mode worktree on main at %s started 2026-10-23T00:00:00Z\n' "$1" "$repo" > "$ws/progress.md"
    mkdir -p "$ws/jobs/soak-x-0001"
    printf '%s\n' "$2" > "$ws/jobs/soak-x-0001/meta.json"
    printf 'output\n' > "$ws/jobs/soak-x-0001/out.log"
}
receipts_now() { find "$RECEIPTS" -maxdepth 1 -mindepth 1 | wc -l | tr -d ' '; }
# kept <before>: the workspace, the job's files and the receipt count are as they were.
kept() { [ -f "$ws/progress.md" ] && [ -f "$ws/jobs/soak-x-0001/out.log" ] && [ -e "$ws/jobs/soak-x-0001/meta.json" ] && [ "$(receipts_now)" = "$1" ]; }
job_ws s9 '{"name":"soak","state":"running"}'
n=$(receipts_now)
hold_final "$ws" s9
out=$(run_state "$repo" finish docs/plan.md --session s9); rc=$?
if [ "$rc" -eq 13 ] && [ "$out" = "status=live-jobs jobs=soak-x-0001" ] && kept "$n"; then pass "finish refuses a running job with no exit and removes nothing"; else fail "finish refuses a running job with no exit and removes nothing (rc=$rc: $out)"; fi
hold_final "$ws" s9
out=$(run_state "$repo" finish docs/plan.md --session s9 --force); rc=$?
if [ "$rc" -eq 13 ] && [ "$out" = "status=live-jobs jobs=soak-x-0001" ] && kept "$n"; then pass "--force does not finish over a live job"; else fail "--force does not finish over a live job (rc=$rc: $out)"; fi
mkdir -p "$ws/jobs/test-x-0002"; printf '{"name":"test","state":"running"}\n' > "$ws/jobs/test-x-0002/meta.json"
hold_final "$ws" s9
out=$(run_state "$repo" finish docs/plan.md --session s9); rc=$?
if [ "$rc" -eq 13 ] && [ "$out" = "status=live-jobs jobs=soak-x-0001,test-x-0002" ] && kept "$n"; then pass "the refusal names every live job, comma-separated"; else fail "the refusal names every live job, comma-separated (rc=$rc: $out)"; fi
job_ws s10 '{"name":"soak","state":"lost-unswept"}'
hold_final "$ws" s10
out=$(run_state "$repo" finish docs/plan.md --session s10); rc=$?
if [ "$rc" -eq 13 ] && [ "$out" = "status=live-jobs jobs=soak-x-0001" ] && kept "$n"; then pass "finish refuses a lost-unswept job"; else fail "finish refuses a lost-unswept job (rc=$rc: $out)"; fi
job_ws s11 '{"name":"soak","state":"running"'
hold_final "$ws" s11
out=$(run_state "$repo" finish docs/plan.md --session s11); rc=$?
if [ "$rc" -eq 13 ] && [ "$out" = "status=live-jobs jobs=soak-x-0001" ] && kept "$n"; then pass "a meta.json that does not parse counts as live"; else fail "a meta.json that does not parse counts as live (rc=$rc: $out)"; fi
job_ws s12 '{}'; rm -f "$ws/jobs/soak-x-0001/meta.json"; mkdir "$ws/jobs/soak-x-0001/meta.json"
hold_final "$ws" s12
out=$(run_state "$repo" finish docs/plan.md --session s12); rc=$?
if [ "$rc" -eq 13 ] && [ "$out" = "status=live-jobs jobs=soak-x-0001" ] && kept "$n" && [ -d "$ws/jobs/soak-x-0001/meta.json" ]; then pass "a meta.json that cannot be read counts as live"; else fail "a meta.json that cannot be read counts as live (rc=$rc: $out)"; fi
# tracked-job's allocation staging is not a job, whatever its metadata says
job_ws s13 '{"name":"soak","state":"exited"}'; mkdir -p "$ws/jobs/.new-abc123"; printf '{"name":"x","state":"running"}\n' > "$ws/jobs/.new-abc123/meta.json"
hold_final "$ws" s13
out=$(run_state "$repo" finish docs/plan.md --session s13); rc=$?
if [ "$rc" -eq 0 ] && [ "${out%% *}" = "status=finished" ] && [ ! -d "$ws" ]; then pass "a .new-* staging directory with a running meta.json does not block finish"; else fail "a .new-* staging directory with a running meta.json does not block finish (rc=$rc: $out)"; fi
job_ws s14 '{"name":"soak","state":"running"}'; printf '0\n' > "$ws/jobs/soak-x-0001/exit"
hold_final "$ws" s14
out=$(run_state "$repo" finish docs/plan.md --session s14); rc=$?
r=$(printf '%s' "$out" | sed -n 's/.*receipt=\([^ ]*\).*/\1/p')
if [ "$rc" -eq 0 ] && [ "${out%% *}" = "status=finished" ] && [ ! -d "$ws" ] && [ -f "$r/jobs/soak-x-0001/exit" ]; then pass "a running state with an exit file present finishes"; else fail "a running state with an exit file present finishes (rc=$rc: $out)"; fi
job_ws s15 '{"name":"soak","state":"exited"}'
hold_final "$ws" s15
out=$(run_state "$repo" finish docs/plan.md --session s15); rc=$?
if [ "$rc" -eq 0 ] && [ "${out%% *}" = "status=finished" ] && [ ! -d "$ws" ]; then pass "an exited job does not block finish"; else fail "an exited job does not block finish (rc=$rc: $out)"; fi

if [ "$failures" -gt 0 ]; then echo "STATUS: FAILED ($failures failures)"; exit 1; fi
echo "STATUS: PASSED"
