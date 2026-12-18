#!/usr/bin/env bash
# Unit tests for skills/subagent-driven-development/scripts/sdd-common.sh:
# the key, plan naming, the lock, the ledger reader, containment and the
# one-rename helper. Runs under a temporary cache root and never
# touches the real ~/.cache. No pipefail: several checks pipe a producer into
# grep -q, and under pipefail the producer's SIGPIPE would read as a failure.
set -u

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
LIB="$REPO_ROOT/skills/subagent-driven-development/scripts/sdd-common.sh"

failures=0
TEST_ROOT=$(mktemp -d) || exit 2
[ -n "$TEST_ROOT" ] && [ -d "$TEST_ROOT" ] || exit 2
export XDG_CACHE_HOME="$TEST_ROOT/cache"
# The identity-fallback assertions need a host whose global git config sets no user.name or user.email (GIT_CONFIG_GLOBAL needs git 2.32+).
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
cleanup() { if [ -n "$TEST_ROOT" ] && [ -d "$TEST_ROOT" ]; then rm -rf "$TEST_ROOT"; fi; }
trap cleanup EXIT

pass() { echo "  [PASS] $1"; }
fail() { echo "  [FAIL] $1"; failures=$((failures + 1)); }

make_repo() { # <path>
    git init -q -b main "$1"
    git -C "$1" config user.name "Test Bot"
    git -C "$1" config user.email "test@example.com"
    git -C "$1" commit -q --allow-empty -m "initial"
}

echo "=== sdd-common.sh ==="

# shellcheck source=/dev/null
. "$LIB"

# --- key -------------------------------------------------------------------
repo_a="$TEST_ROOT/a"; make_repo "$repo_a"
repo_b="$TEST_ROOT/b"; make_repo "$repo_b"
git -C "$repo_a" worktree add -q "$TEST_ROOT/a-wt" -b wt >/dev/null 2>&1

key_a=$(hp_key "$repo_a"); key_wt=$(hp_key "$TEST_ROOT/a-wt"); key_b=$(hp_key "$repo_b")
if [ "$key_a" = "$key_wt" ]; then pass "a linked worktree shares its clone's key"; else fail "a linked worktree shares its clone's key ($key_a vs $key_wt)"; fi
if [ "$key_a" != "$key_b" ]; then pass "two clones have different keys"; else fail "two clones have different keys"; fi
if [ "$(hp_legacy_key "$repo_a")" != "$(hp_legacy_key "$TEST_ROOT/a-wt")" ]; then pass "the legacy key still differs per worktree"; else fail "the legacy key still differs per worktree"; fi
if [ "$key_a" = "$(hp_legacy_key "$repo_a")" ]; then pass "for the main checkout the new key equals the legacy key"; else fail "for the main checkout the new key equals the legacy key"; fi
ln -s "$repo_a" "$TEST_ROOT/a-link"
if [ "$(hp_key "$TEST_ROOT/a-link")" = "$key_a" ]; then pass "a symlinked path yields the physical key"; else fail "a symlinked path yields the physical key"; fi

# --- message prefix ----------------------------------------------------------
# Every message the library prints names the tool that called it.
root_px="$TEST_ROOT/px"; mkdir -p "$root_px/plans"; ln -s "$TEST_ROOT" "$root_px/plans/link"
msg=$(HP_PROG=probe-tool bash -c '. "$1"; hp_contained "$2" plans/link' probe-default "$LIB" "$root_px" 2>&1 >/dev/null)
case "$msg" in "probe-tool: "*) pass "a library message carries HP_PROG as its prefix" ;; *) fail "a library message carries HP_PROG as its prefix (got: $msg)" ;; esac
msg=$(bash -c '. "$1"; hp_contained "$2" plans/link' probe-default "$LIB" "$root_px" 2>&1 >/dev/null)
case "$msg" in "probe-default: "*) pass "without HP_PROG the prefix is the calling script's basename (\$0)" ;; *) fail "without HP_PROG the prefix is the calling script's basename (got: $msg)" ;; esac

# --- paths -----------------------------------------------------------------
case "$(hp_plain_root "$repo_a")" in
    "$XDG_CACHE_HOME/hyperpowers/sdd/$key_a") pass "plain root is sdd/<key> under the cache" ;;
    *) fail "plain root is sdd/<key> under the cache" ;;
esac

# --- plan naming -----------------------------------------------------------
mkdir -p "$repo_a/docs/x" "$repo_a/docs/y"
: > "$repo_a/docs/x/plan.md"; : > "$repo_a/docs/y/plan.md"
rel_x=$(cd "$repo_a" && hp_plan_rel docs/x/plan.md)
if [ "$rel_x" = "docs/x/plan.md" ]; then pass "hp_plan_rel is repo-relative"; else fail "hp_plan_rel is repo-relative (got $rel_x)"; fi
ws_rel=$(cd "$repo_a" && hp_plan_ws_name docs/x/plan.md)
ws_abs=$(hp_plan_ws_name "$repo_a/docs/x/plan.md")
ws_y=$(hp_plan_ws_name "$repo_a/docs/y/plan.md")
case "$ws_rel" in plan-????????) pass "workspace name is <slug>-<hash8>" ;; *) fail "workspace name is <slug>-<hash8> (got $ws_rel)" ;; esac
if [ "$ws_rel" = "$ws_abs" ]; then pass "relative and absolute plan paths name one workspace"; else fail "relative and absolute plan paths name one workspace"; fi
if [ "$ws_rel" != "$ws_y" ]; then pass "same basename in another directory names another workspace"; else fail "same basename in another directory names another workspace"; fi
if hp_plan_dir "$TEST_ROOT/nowhere/plan.md" >/dev/null 2>&1; then fail "hp_plan_dir fails outside a repository"; else pass "hp_plan_dir fails outside a repository"; fi
if hp_plan_dir "$repo_a/docs/x/missing.md" >/dev/null 2>&1; then fail "hp_plan_dir fails for a plan file that does not exist"; else pass "hp_plan_dir fails for a plan file that does not exist"; fi

ln -s "$TEST_ROOT/outside.md" "$repo_a/docs/x/link.md"; : > "$TEST_ROOT/outside.md"
if hp_plan_dir "$repo_a/docs/x/link.md" >/dev/null 2>&1; then fail "hp_plan_dir rejects a symlinked plan file"; else pass "hp_plan_dir rejects a symlinked plan file"; fi

# --- old git and no repository ---------------------------------------------
real_git=$(command -v git)
stub="$TEST_ROOT/stub"; mkdir -p "$stub"
printf '#!/bin/sh\ncase "$*" in *--path-format=absolute*) echo --path-format=absolute; exec "%s" "$@" ;; esac\nexec "%s" "$@"\n' "$real_git" "$real_git" > "$stub/git"
chmod +x "$stub/git"
stub_dir=$(PATH="$stub:$PATH" hp_common_dir "$repo_a")
if [ "$stub_dir" = "$(cd "$repo_a/.git" && pwd -P)" ]; then pass "hp_common_dir survives a git that echoes --path-format"; else fail "hp_common_dir survives a git that echoes --path-format (got '$stub_dir')"; fi
nogit="$TEST_ROOT/nogit"; mkdir -p "$nogit"
bad=0
if (cd "$nogit" && hp_plain_root "$nogit") >/dev/null 2>&1; then bad=1; fi
if (cd "$nogit" && hp_lock "$nogit") >/dev/null 2>&1; then bad=1; fi
sdd_root="$XDG_CACHE_HOME/hyperpowers/sdd"
if [ "$bad" -eq 0 ] && [ ! -e "$sdd_root/.lock" ] && [ ! -e "$sdd_root/.lock-history" ]; then pass "keyed paths and the lock fail outside a repository without unkeyed files"; else fail "keyed paths and the lock fail outside a repository without unkeyed files"; fi

# --- lock ------------------------------------------------------------------
# The staleness cases need owner pids that are certainly not live. A literal
# like 999999 is dead on macOS and can be a running process on a Linux host
# with a large pid_max, where every assertion below would become a 30 s wait
# and a false FAIL; a child this shell has reaped is dead on either.
dead_pid() { local p; ( exit 0 ) & p=$!; wait "$p" 2>/dev/null; printf '%s\n' "$p"; }
DEAD_A=$(dead_pid); DEAD_B=$(dead_pid)
while [ "$DEAD_B" = "$DEAD_A" ]; do DEAD_B=$(dead_pid); done
lock_repo="$TEST_ROOT/lock"; make_repo "$lock_repo"
# The repository lock sits beside the plain root.
lock_dir="$XDG_CACHE_HOME/hyperpowers/sdd/$(hp_key "$lock_repo").lock"
# The holder releases only once the caller has taken a wait step, so the
# caller blocks however the two are scheduled; the holder writes the release
# marker before it unlocks, so the caller finds it only if it took the lock
# after the release. HYPERPOWERS_TEST_LOCK_WAITED is hp_lock's test seam:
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
if grep -q "^pid=$$\$" "$lock_dir/owner" 2>/dev/null; then pass "the lock records this pid as its owner"; else fail "the lock records this pid as its owner"; fi
hp_unlock
if [ ! -d "$lock_dir" ]; then pass "hp_unlock removes the lock"; else fail "hp_unlock removes the lock"; fi
# Zero wait steps cannot take a lock by waiting: an old lock whose owner is
# alive (this shell) is refused at once and left in place. This is what makes
# the zero-step takeover checks below mean "taken over without waiting".
mkdir -p "$lock_dir"; printf 'session=live\npid=%s\nhost=x\ntime=t\n' "$$" > "$lock_dir/owner"; touch -t 202601010000 "$lock_dir"
# "At once" is shown by state, not time: the refusal is the give-up message
# naming the live owner (hp_lock's other exit 2 is a path it could not
# derive), and the wait seam was never touched, so no wait step was taken.
rm -f "$TEST_ROOT/zero.waited"
HYPERPOWERS_TEST_LOCK_WAITED="$TEST_ROOT/zero.waited" HYPERPOWERS_LOCK_WAIT_STEPS=0 hp_lock "$lock_repo" 2>"$TEST_ROOT/zero.err"; rc=$?
if [ "$rc" -eq 2 ] && grep -q '^session=live$' "$lock_dir/owner" && grep -q 'lock held: session=live ' "$TEST_ROOT/zero.err" && [ ! -e "$TEST_ROOT/zero.waited" ]; then pass "with zero wait steps an old lock whose owner lives is refused at once and kept"; else fail "with zero wait steps an old lock whose owner lives is refused at once and kept (rc=$rc, waited=$([ -e "$TEST_ROOT/zero.waited" ] && echo 1 || echo 0), stderr: $(cat "$TEST_ROOT/zero.err"))"; fi
rm -rf "$lock_dir"
mkdir -p "$lock_dir"; printf 'session=old\npid=%s\nhost=x\ntime=t\n' "$DEAD_A" > "$lock_dir/owner"
touch -t 202601010000 "$lock_dir"
# Zero wait steps: the takeover must succeed on its first pass, however slowly
# the host runs; a wall-clock bound here failed under load.
HYPERPOWERS_LOCK_WAIT_STEPS=0 hp_lock "$lock_repo"; rc=$?
if [ "$rc" -eq 0 ] && grep -q 'takeover' "$lock_dir-history" && [ ! -d "$lock_dir.takeover" ]; then pass "a stale lock with a dead pid is taken over, recorded, and the guard released"; else fail "a stale lock with a dead pid is taken over, recorded, and the guard released (rc=$rc)"; fi
hp_unlock
# Two contenders meeting one stale lock: exactly one takes over, the other
# waits for it, and the lock that remains belongs to the second one.
mkdir -p "$lock_dir"; printf 'session=old\npid=%s\nhost=x\ntime=t\n' "$DEAD_A" > "$lock_dir/owner"; touch -t 202601010000 "$lock_dir"
bash -c '. "$1"; hp_lock "$2" && { echo "$$" > "$3"; sleep 1; hp_unlock; }' _ "$LIB" "$lock_repo" "$TEST_ROOT/race1" &
bash -c '. "$1"; hp_lock "$2" && { echo "$$" > "$3"; sleep 1; hp_unlock; }' _ "$LIB" "$lock_repo" "$TEST_ROOT/race2" &
wait
if [ -f "$TEST_ROOT/race1" ] && [ -f "$TEST_ROOT/race2" ] && [ "$(grep -c takeover "$lock_dir-history")" -eq 2 ] && [ ! -d "$lock_dir" ]; then pass "two contenders on one stale lock serialize through the takeover guard"; else fail "two contenders on one stale lock serialize through the takeover guard"; fi
# A stale lock plus a stranded, backdated takeover guard is recovered.
mkdir -p "$lock_dir" "$lock_dir.takeover"; printf 'session=old\npid=%s\nhost=x\ntime=t\n' "$DEAD_A" > "$lock_dir/owner"
touch -t 202601010000 "$lock_dir" "$lock_dir.takeover"
HYPERPOWERS_LOCK_WAIT_STEPS=0 hp_lock "$lock_repo"; rc=$?
if [ "$rc" -eq 0 ] && [ ! -d "$lock_dir.takeover" ]; then pass "a stranded takeover guard is cleared and the lock taken"; else fail "a stranded takeover guard is cleared and the lock taken (rc=$rc)"; fi
hp_unlock
# A contender that paused after validating a stale lock cannot take the lock
# from the faster contender that replaced that owner meanwhile: its claim
# names a generation that is already taken, and the fresh owner survives.
mkdir -p "$lock_dir"; printf 'session=old\npid=%s\nhost=x\ntime=t\n' "$DEAD_A" > "$lock_dir/owner"; touch -t 202601010000 "$lock_dir"
paused_gen=$(hp_lock_generation "$(hp_lock_owner_text "$lock_dir")")
hp_lock "$lock_repo"; rc=$?
bash -c '. "$1"; hp_lock_claim "$2" "$3"' _ "$LIB" "$lock_dir" "$paused_gen" 2>/dev/null; claim_rc=$?
if [ "$rc" -eq 0 ] && [ "$claim_rc" -ne 0 ] && grep -q "^pid=$$\$" "$lock_dir/owner" 2>/dev/null && [ -d "$lock_dir/taken-$paused_gen" ] && [ -d "$lock_dir" ]; then pass "a paused contender's late claim fails and the fresh owner survives"; else fail "a paused contender's late claim fails and the fresh owner survives (rc=$rc claim_rc=$claim_rc)"; fi
hp_unlock
if [ ! -d "$lock_dir" ]; then pass "hp_unlock removes a taken-over lock and its markers"; else fail "hp_unlock removes a taken-over lock and its markers"; fi
# A claimant that died before renaming its identity over owner is the
# effective owner: the next contender follows the chain and takes over
# that generation, and the history names the dead claimant.
mkdir -p "$lock_dir"; printf 'session=old\npid=%s\nhost=x\ntime=t\n' "$DEAD_A" > "$lock_dir/owner"
dead_gen=$(hp_lock_generation "$(cat "$lock_dir/owner")")
mkdir -p "$lock_dir/taken-$dead_gen"; printf 'session=dead\npid=%s\nhost=x\ntime=t\n' "$DEAD_B" > "$lock_dir/taken-$dead_gen/owner"
chain_gen=$(hp_lock_generation "$(cat "$lock_dir/taken-$dead_gen/owner")")
touch -t 202601010000 "$lock_dir"
hp_lock "$lock_repo"; rc=$?
if [ "$rc" -eq 0 ] && grep -q "^pid=$$\$" "$lock_dir/owner" 2>/dev/null && [ -d "$lock_dir/taken-$chain_gen" ] && tail -n 1 "$lock_dir-history" | grep -q "session=dead pid=$DEAD_B"; then pass "a stranded claim is the effective owner and the next contender takes over its generation"; else fail "a stranded claim is the effective owner and the next contender takes over its generation (rc=$rc)"; fi
hp_unlock
# unlock refuses a lock another process owns.
mkdir -p "$lock_dir"; printf 'session=x\npid=%s\nhost=x\ntime=t\n' "$DEAD_B" > "$lock_dir/owner"
# shellcheck disable=SC2034 # read by hp_unlock from the sourced library
HP_LOCK_DIR=$lock_dir; hp_unlock
if [ -d "$lock_dir" ]; then pass "hp_unlock leaves a lock owned by another pid"; else fail "hp_unlock leaves a lock owned by another pid"; fi
rm -rf "$lock_dir"
# An interrupted holder releases the lock and stops. A suite started as a
# background job (`&`) inherits SIGINT ignored, and bash cannot trap a signal
# ignored at entry, so the holder is started through node, whose spawn resets
# every signal to its default in the child.
node -e 'const r = require("child_process").spawnSync(process.argv[1], process.argv.slice(2), { stdio: "inherit" }); process.exit(r.status === null ? 1 : r.status)' \
    bash -c '. "$1"; hp_lock "$2"; kill -INT $$; echo continued > "$3"; sleep 1' _ "$LIB" "$lock_repo" "$TEST_ROOT/continued" 2>/dev/null
if [ ! -d "$lock_dir" ] && [ ! -f "$TEST_ROOT/continued" ]; then pass "INT releases the lock and ends the holder"; else fail "INT releases the lock and ends the holder"; fi
trap cleanup EXIT

# --- concurrent appends ----------------------------------------------------
# Two processes append one line at a time with quoted heredocs, 200 times
# each: every line arrives whole (the spec's O_APPEND assumption on this
# filesystem; Task 17 runs this suite on ext4 too).
ap="$TEST_ROOT/append.md"; : > "$ap"
bash -c 'for i in $(seq 1 200); do cat >> "$1" <<EOF
alpha line $i of a controller writing its ledger entry with enough text to matter
EOF
done' _ "$ap" &
bash -c 'for i in $(seq 1 200); do cat >> "$1" <<EOF
beta line $i of another controller writing its ledger entry with enough text to matter
EOF
done' _ "$ap" &
wait
total=$(wc -l < "$ap" | tr -d ' ')
malformed=$(grep -vcE '^(alpha|beta) line [0-9]+ of (a|another) controller writing its ledger entry with enough text to matter$' "$ap")
if [ "$total" -eq 400 ] && [ "$malformed" -eq 0 ]; then pass "400 concurrent heredoc appends arrive whole, none interleaved"; else fail "400 concurrent heredoc appends arrive whole ($total lines, $malformed malformed)"; fi

# --- containment ------------------------------------------------------------
croot="$TEST_ROOT/contained"; outside_c="$TEST_ROOT/outside-contained"
mkdir -p "$croot/plans/ws" "$outside_c"; printf 'ledger\n' > "$croot/plans/ws/progress.md"; printf 'untouched\n' > "$outside_c/sentinel"
if hp_contained "$croot" "plans/ws/progress.md" 2>/dev/null; then pass "hp_contained accepts a path of real directories"; else fail "hp_contained accepts a path of real directories"; fi
if hp_contained "$croot" "plans/ws/task-1-report.md" 2>/dev/null; then pass "hp_contained accepts a leaf that does not exist yet"; else fail "hp_contained accepts a leaf that does not exist yet"; fi
ln -s "$outside_c" "$croot/plans/link-ws"
err=$(hp_contained "$croot" "plans/link-ws/progress.md" 2>&1); rc=$?
if [ "$rc" -ne 0 ] && grep -q 'plans/link-ws' < <(printf '%s\n' "$err"); then pass "hp_contained refuses a path under a symlinked directory and names the link"; else fail "hp_contained refuses a path under a symlinked directory and names the link (rc=$rc: $err)"; fi
ln -s "$outside_c/sentinel" "$croot/plans/ws/linked-ledger"
err=$(hp_contained "$croot" "plans/ws/linked-ledger" 2>&1); rc=$?
if [ "$rc" -ne 0 ] && grep -q 'linked-ledger' < <(printf '%s\n' "$err"); then pass "hp_contained refuses a leaf that is a symbolic link"; else fail "hp_contained refuses a leaf that is a symbolic link (rc=$rc: $err)"; fi
# --- lookup memo ---------------------------------------------------------------
# hp_memo_prime answers the plan repository's identity questions once, in the
# calling shell. Every check primes inside its own bash, so no memo reaches
# the checks after this section.
memo_git=$(command -v git)
memo_repo="$TEST_ROOT/memo repo"; make_repo "$memo_repo"
memo_dir=$(cd "$memo_repo" && pwd -P)
memo_plain="$TEST_ROOT/memo-plain"; make_repo "$memo_plain"
memo_plain=$(cd "$memo_plain" && pwd -P)
: > "$memo_repo/plan.md"; : > "$memo_plain/plan.md"
# shellcheck disable=SC2016
memo_ask='d=$2; hp_common_dir "$d"; hp_key "$d"; hp_git_toplevel "$d"; hp_plan_dir "$d/plan.md"; hp_plan_rel "$d/plan.md"'
for md in "$memo_dir" "$memo_plain"; do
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

other=$(bash -c '. "$1"; hp_memo_prime "$2"; hp_key "$3"' _ "$LIB" "$memo_dir" "$repo_b")
if [ "$other" = "$key_b" ]; then pass "a primed directory never answers for another"; else fail "a primed directory never answers for another"; fi

memo_bad=$(printf '\ncommon %s\t/nowhere\nkey %s\tdeadbeef' "$memo_dir" "$memo_dir")
poisoned=$(env HP_MEMO="$memo_bad" bash -c '. "$1"; hp_common_dir "$2"; hp_key "$2"' _ "$LIB" "$memo_dir")
expected=$(bash -c '. "$1"; hp_common_dir "$2"; hp_key "$2"' _ "$LIB" "$memo_dir")
if [ "$poisoned" = "$expected" ]; then pass "an HP_MEMO inherited from the environment answers nothing"; else fail "an HP_MEMO inherited from the environment answers nothing (got '$poisoned')"; fi
# A NUL byte in the ledger is dropped without a warning, as bash already
# dropped it, and the lines around it are still records.
printf 'Task 1: report DONE a\nTask 2: x\000y\nTask 3: report DONE c\n' > "$TEST_ROOT/nul-ledger"
nul_out=$(hp_ledger_records "$TEST_ROOT/nul-ledger" 2>"$TEST_ROOT/nul.err"); rc=$?
if [ "$rc" -eq 0 ] && [ ! -s "$TEST_ROOT/nul.err" ] && [ "$nul_out" = "$(printf 'Task 1: report DONE a\nTask 2: xy\nTask 3: report DONE c')" ]; then pass "a NUL byte in the ledger is dropped without a warning and its lines stay records"; else fail "a NUL byte in the ledger is dropped without a warning and its lines stay records (rc=$rc: $(tr '\n' '|' < "$TEST_ROOT/nul.err"))"; fi
# --- one rename(2) ---------------------------------------------------------
# hp_rename answers 0 for a rename, 4 when the destination refuses it as
# occupied, and 2 for any other refusal, which names the caller's prefix and
# the error code; without a prefix it prints nothing.
rn="$TEST_ROOT/rn"; mkdir -p "$rn/full" "$rn/dir" "$rn/ro"; printf 'a\n' > "$rn/src"; : > "$rn/full/x"; printf 'b\n' > "$rn/file"
hp_rename "$rn/src" "$rn/dst" 2>"$TEST_ROOT/rn.err"; rc=$?
if [ "$rc" -eq 0 ] && [ "$(cat "$rn/dst" 2>/dev/null)" = a ] && [ ! -e "$rn/src" ] && [ ! -s "$TEST_ROOT/rn.err" ]; then pass "hp_rename renames a file and answers 0"; else fail "hp_rename renames a file and answers 0 (rc=$rc: $(tr '\n' '|' < "$TEST_ROOT/rn.err"))"; fi
hp_rename "$rn/dir" "$rn/full" "sdd-test: could not move" 2>"$TEST_ROOT/rn.err"; rc=$?
if [ "$rc" -eq 4 ] && [ -d "$rn/dir" ] && [ -f "$rn/full/x" ] && [ ! -e "$rn/full/dir" ] && [ ! -s "$TEST_ROOT/rn.err" ]; then pass "hp_rename refuses a directory onto a non-empty directory with 4, nesting nothing and printing nothing"; else fail "hp_rename refuses a directory onto a non-empty directory with 4, nesting nothing and printing nothing (rc=$rc: $(tr '\n' '|' < "$TEST_ROOT/rn.err"))"; fi
# With codes after the prefix, a refusing destination is named too: one line.
hp_rename "$rn/dir" "$rn/full" "sdd-test: could not move" codes 2>"$TEST_ROOT/rn.err"; rc=$?
if [ "$rc" -eq 4 ] && [ -d "$rn/dir" ] && [ ! -e "$rn/full/dir" ] && grep -Eqx 'sdd-test: could not move: (ENOTEMPTY|EEXIST)' "$TEST_ROOT/rn.err" && [ "$(wc -l < "$TEST_ROOT/rn.err" | tr -d ' ')" = 1 ]; then pass "hp_rename names the code of a destination that refuses it when asked with codes"; else fail "hp_rename names the code of a destination that refuses it when asked with codes (rc=$rc: $(tr '\n' '|' < "$TEST_ROOT/rn.err"))"; fi
hp_rename "$rn/file" "$rn/full" 2>"$TEST_ROOT/rn.err"; rc=$?
if [ "$rc" -eq 4 ] && [ -f "$rn/file" ] && [ ! -e "$rn/full/file" ]; then pass "hp_rename refuses a file onto a directory with 4"; else fail "hp_rename refuses a file onto a directory with 4 (rc=$rc)"; fi
chmod 555 "$rn/ro"
hp_rename "$rn/file" "$rn/ro/file" "sdd-test: could not move $rn/file" 2>"$TEST_ROOT/rn.err"; rc=$?
hp_rename "$rn/file" "$rn/ro/file" 2>"$TEST_ROOT/rn2.err"; rc2=$?
chmod 755 "$rn/ro"
if [ "$rc" -eq 2 ] && [ "$(cat "$TEST_ROOT/rn.err")" = "sdd-test: could not move $rn/file: EACCES" ] && [ "$rc2" -eq 2 ] && [ ! -s "$TEST_ROOT/rn2.err" ] && [ -f "$rn/file" ]; then pass "hp_rename answers 2 for EACCES, naming the prefix and the code, and prints nothing without a prefix"; else fail "hp_rename answers 2 for EACCES, naming the prefix and the code, and prints nothing without a prefix (rc=$rc rc2=$rc2: $(tr '\n' '|' < "$TEST_ROOT/rn.err"))"; fi
# An error that carries no code is named by its message, where it printed
# "undefined"; a preloaded module makes renameSync throw one.
printf 'require("fs").renameSync=function(){throw new Error("no code here");};\n' > "$TEST_ROOT/rn-nocode.js"
printf 'c\n' > "$rn/nc"
NODE_OPTIONS="--require $TEST_ROOT/rn-nocode.js" hp_rename "$rn/nc" "$rn/nc2" "sdd-test: could not move" 2>"$TEST_ROOT/rn3.err"; rc=$?
if [ "$rc" -eq 2 ] && [ "$(cat "$TEST_ROOT/rn3.err")" = "sdd-test: could not move: no code here" ] && [ -f "$rn/nc" ] && [ ! -e "$rn/nc2" ]; then pass "hp_rename names an error without a code by its message"; else fail "hp_rename names an error without a code by its message (rc=$rc: $(tr '\n' '|' < "$TEST_ROOT/rn3.err"))"; fi
echo ""
if [ "$failures" -gt 0 ]; then echo "STATUS: FAILED ($failures failures)"; exit 1; fi
echo "STATUS: PASSED"
