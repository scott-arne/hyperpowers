#!/usr/bin/env bash
# Unit tests for skills/subagent-driven-development/scripts/sdd-common.sh:
# the state key, config lookups, the backend file, plan naming, the lock, and
# the private-index commit. Runs under a temporary cache root and never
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
case "$(hp_zero_oid "$repo_a")" in 0000000000000000000000000000000000000000) pass "the zero oid matches the repository's hash length" ;; *) fail "the zero oid matches the repository's hash length ($(hp_zero_oid "$repo_a"))" ;; esac

# --- message prefix ----------------------------------------------------------
# Every message the library prints names the tool that called it.
root_px="$TEST_ROOT/px"; mkdir -p "$root_px/plans"; ln -s "$TEST_ROOT" "$root_px/plans/link"
msg=$(HP_PROG=probe-tool bash -c '. "$1"; hp_contained "$2" plans/link' probe-default "$LIB" "$root_px" 2>&1 >/dev/null)
case "$msg" in "probe-tool: "*) pass "a library message carries HP_PROG as its prefix" ;; *) fail "a library message carries HP_PROG as its prefix (got: $msg)" ;; esac
msg=$(bash -c '. "$1"; hp_contained "$2" plans/link' probe-default "$LIB" "$root_px" 2>&1 >/dev/null)
case "$msg" in "probe-default: "*) pass "without HP_PROG the prefix is the calling script's basename (\$0)" ;; *) fail "without HP_PROG the prefix is the calling script's basename (got: $msg)" ;; esac

# --- config ----------------------------------------------------------------
if [ "$(hp_state_branch "$repo_a")" = "hyperpowers/state" ]; then pass "default state branch"; else fail "default state branch"; fi
if [ "$(hp_state_remote "$repo_a")" = "origin" ]; then pass "default state remote"; else fail "default state remote"; fi
git -C "$repo_b" config hyperpowers.stateBranch team/state
git -C "$repo_b" config hyperpowers.stateRemote upstream
if [ "$(hp_state_branch "$repo_b")" = "team/state" ] && [ "$(hp_state_remote "$repo_b")" = "upstream" ]; then pass "config overrides branch and remote"; else fail "config overrides branch and remote"; fi
if hp_has_remote "$repo_a"; then fail "no remote configured means hp_has_remote fails"; else pass "no remote configured means hp_has_remote fails"; fi
git -C "$repo_a" remote add origin "$TEST_ROOT/nowhere.git"
if hp_has_remote "$repo_a"; then pass "a configured remote means hp_has_remote succeeds"; else fail "a configured remote means hp_has_remote succeeds"; fi

# --- paths and backend -----------------------------------------------------
case "$(hp_checkout_path "$repo_a")" in
    "$XDG_CACHE_HOME/hyperpowers/state/$key_a") pass "checkout path is state/<key> under the cache" ;;
    *) fail "checkout path is state/<key> under the cache (got $(hp_checkout_path "$repo_a"))" ;;
esac
case "$(hp_plain_root "$repo_a")" in
    "$XDG_CACHE_HOME/hyperpowers/sdd/$key_a") pass "plain root is sdd/<key> under the cache" ;;
    *) fail "plain root is sdd/<key> under the cache" ;;
esac
if [ "$(hp_backend "$repo_a")" = "none" ]; then pass "no backend file reads as none"; else fail "no backend file reads as none"; fi
hp_write_backend "$repo_a" "plain source=abc"
if [ "$(hp_backend "$repo_a")" = "plain" ] && [ -f "$(hp_checkout_path "$repo_a").backend" ] && [ ! -e "$(hp_checkout_path "$repo_a").backend.tmp.$$" ]; then pass "backend file written atomically and read by first word"; else fail "backend file written atomically and read by first word"; fi
hp_write_backend "$repo_a" branch
if [ "$(hp_backend "$repo_a")" = "branch" ]; then pass "backend file rewritten"; else fail "backend file rewritten"; fi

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
for fn in hp_checkout_path hp_plain_root hp_stamp_path hp_backend; do
    if (cd "$nogit" && $fn "$nogit") >/dev/null 2>&1; then bad=1; fi
done
if (cd "$nogit" && hp_lock "$nogit") >/dev/null 2>&1; then bad=1; fi
state_root="$XDG_CACHE_HOME/hyperpowers/state"
if [ "$bad" -eq 0 ] && [ ! -e "$state_root/.lock" ] && [ ! -e "$state_root/.backend" ] && [ ! -e "$state_root/.fetched" ] && [ ! -e "$state_root/.lock-history" ]; then pass "keyed paths and the lock fail outside a repository without unkeyed files"; else fail "keyed paths and the lock fail outside a repository without unkeyed files"; fi

# --- lock ------------------------------------------------------------------
# The staleness cases need owner pids that are certainly not live. A literal
# like 999999 is dead on macOS and can be a running process on a Linux host
# with a large pid_max, where every assertion below would become a 30 s wait
# and a false FAIL; a child this shell has reaped is dead on either.
dead_pid() { local p; ( exit 0 ) & p=$!; wait "$p" 2>/dev/null; printf '%s\n' "$p"; }
DEAD_A=$(dead_pid); DEAD_B=$(dead_pid)
while [ "$DEAD_B" = "$DEAD_A" ]; do DEAD_B=$(dead_pid); done
lock_repo="$TEST_ROOT/lock"; make_repo "$lock_repo"
lock_dir="$(hp_checkout_path "$lock_repo").lock"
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
# An interrupted holder releases the lock and stops.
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

# --- private-index commit --------------------------------------------------
co="$TEST_ROOT/co"
git init -q -b hyperpowers/state "$co"
mkdir -p "$co/plans/p1" "$co/plans/p2"
printf 'ledger\n' > "$co/plans/p1/progress.md"
printf 'other\n' > "$co/plans/p2/progress.md"
# A failing pre-commit hook and a staged unrelated file: neither may matter.
mkdir -p "$co/.git/hooks"; printf '#!/bin/sh\nexit 1\n' > "$co/.git/hooks/pre-commit"; chmod +x "$co/.git/hooks/pre-commit"
git -C "$co" add plans/p2/progress.md
git -C "$co" config commit.gpgsign true
sha1=$(hp_commit_paths "$co" hyperpowers/state "first" plans/p1)
if [ -n "$sha1" ] && [ "$sha1" != none ] && git -C "$co" cat-file -e "$sha1" 2>/dev/null; then pass "hp_commit_paths creates a root commit on an unborn branch"; else fail "hp_commit_paths creates a root commit on an unborn branch (got '$sha1')"; fi
if git -C "$co" ls-tree -r --name-only "$sha1" | grep -qx 'plans/p1/progress.md' && ! git -C "$co" ls-tree -r --name-only "$sha1" | grep -q 'plans/p2'; then pass "the commit holds only the given paths, not the shared index's staged file"; else fail "the commit holds only the given paths, not the shared index's staged file"; fi
if [ "$(git -C "$co" rev-parse hyperpowers/state)" = "$sha1" ]; then pass "the branch ref moved to the new commit"; else fail "the branch ref moved to the new commit"; fi
if [ "$(hp_commit_paths "$co" hyperpowers/state "again" plans/p1)" = none ]; then pass "an unchanged path commits nothing"; else fail "an unchanged path commits nothing"; fi
git -C "$co" config --unset user.email
printf 'more\n' >> "$co/plans/p1/progress.md"
sha2=$(hp_commit_paths "$co" hyperpowers/state "second" plans/p1)
if [ "$(git -C "$co" log -1 --format=%ae "$sha2")" = "hyperpowers@localhost" ]; then pass "a missing user.email falls back to the hyperpowers identity"; else fail "a missing user.email falls back to the hyperpowers identity"; fi
git -C "$co" config user.email test@example.com; git -C "$co" config --unset user.name
printf 'again\n' >> "$co/plans/p1/progress.md"
sha3=$(hp_commit_paths "$co" hyperpowers/state "third" plans/p1)
if [ "$(git -C "$co" log -1 --format=%an "$sha3")" = "hyperpowers" ]; then pass "a missing user.name falls back to the hyperpowers identity"; else fail "a missing user.name falls back to the hyperpowers identity"; fi
if [ "$(git -C "$co" rev-parse "$sha3^")" = "$sha2" ] && [ "$(git -C "$co" rev-parse "$sha2^")" = "$sha1" ]; then pass "successive commits chain"; else fail "successive commits chain"; fi
rm -rf "$co/plans/p1"
sha4=$(hp_commit_paths "$co" hyperpowers/state "remove" plans/p1)
if [ "$sha4" != none ] && ! git -C "$co" ls-tree -r --name-only "$sha4" | grep -q 'plans/p1'; then pass "a removed directory commits as a deletion"; else fail "a removed directory commits as a deletion"; fi
mkdir -p "$co/plans/p3"; printf 'kept on disk\n' > "$co/plans/p3/progress.md"
sha5=$(hp_commit_paths "$co" hyperpowers/state "p3" plans/p3)
printf 'recreated after verification\n' > "$co/plans/p3/progress.md"
sha6=$(hp_commit_paths --remove "$co" hyperpowers/state "remove p3" plans/p3)
if [ -n "$sha6" ] && [ "$sha6" != none ] && ! git -C "$co" ls-tree -r --name-only "$sha6" | grep -q 'plans/p3' && [ "$(git -C "$co" rev-parse "$sha6^")" = "$sha5" ] && [ "$(cat "$co/plans/p3/progress.md")" = "recreated after verification" ]; then pass "--remove drops the path from the tip without reading the working tree"; else fail "--remove drops the path from the tip without reading the working tree (got '$sha6')"; fi
if [ "$(hp_commit_paths --remove "$co" hyperpowers/state "remove p3 again" plans/p3)" = none ]; then pass "--remove of a path the tip lacks commits nothing"; else fail "--remove of a path the tip lacks commits nothing"; fi
rm -rf "$co/plans/p3"
# A remove with no paths at all would drop every tracked file from the tip.
tip_before=$(git -C "$co" rev-parse hyperpowers/state)
hp_commit_paths --remove "$co" hyperpowers/state "remove nothing" >/dev/null 2>&1; rc=$?
if [ "$rc" -eq 2 ] && [ "$(git -C "$co" rev-parse hyperpowers/state)" = "$tip_before" ]; then pass "--remove with no paths refuses and leaves the branch where it was"; else fail "--remove with no paths refuses and leaves the branch where it was (rc=$rc)"; fi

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
# Two concurrent first commits on an unborn branch: one creates it, the other chains.
co2="$TEST_ROOT/co2"; git init -q -b hyperpowers/state "$co2"; mkdir -p "$co2/plans/a" "$co2/plans/b"
printf 'a\n' > "$co2/plans/a/progress.md"; printf 'b\n' > "$co2/plans/b/progress.md"
bash -c '. "$1"; hp_commit_paths "$2" hyperpowers/state a plans/a' _ "$LIB" "$co2" > "$TEST_ROOT/co2.a" &
bash -c '. "$1"; hp_commit_paths "$2" hyperpowers/state b plans/b' _ "$LIB" "$co2" > "$TEST_ROOT/co2.b" &
wait
if [ "$(git -C "$co2" rev-list --count hyperpowers/state)" -eq 2 ] && git -C "$co2" ls-tree -r --name-only hyperpowers/state | grep -qx 'plans/a/progress.md' && git -C "$co2" ls-tree -r --name-only hyperpowers/state | grep -qx 'plans/b/progress.md'; then pass "two concurrent first commits both land in order"; else fail "two concurrent first commits both land in order ($(cat "$TEST_ROOT/co2.a") / $(cat "$TEST_ROOT/co2.b"))"; fi


# --- tree refusal ----------------------------------------------------------
# One validation of a whole tree, used before a checkout is created and
# before a commit is applied: a dossier holds plain files, and the recovery
# sidecars are local state, never branch content.
tr_repo="$TEST_ROOT/treefusal"; make_repo "$tr_repo"
tr_idx="$TEST_ROOT/treefusal.index"
tr_blob=$(printf 'a file\n' | git -C "$tr_repo" hash-object -w --stdin)
tr_sent=$(printf 'hyperpowers-state 1\n' | git -C "$tr_repo" hash-object -w --stdin)
tr_link=$(printf '/etc/passwd' | git -C "$tr_repo" hash-object -w --stdin)
# <name> <extra cacheinfo>... -> a commit whose tree holds the root files,
# one plain workspace and whatever else the caller names.
tr_commit() {
    local spec
    rm -f "$tr_idx"
    GIT_INDEX_FILE=$tr_idx git -C "$tr_repo" update-index --add --cacheinfo "100644,$tr_sent,.hyperpowers-state"
    GIT_INDEX_FILE=$tr_idx git -C "$tr_repo" update-index --add --cacheinfo "100644,$tr_blob,.gitignore"
    GIT_INDEX_FILE=$tr_idx git -C "$tr_repo" update-index --add --cacheinfo "100644,$tr_blob,.gitattributes"
    GIT_INDEX_FILE=$tr_idx git -C "$tr_repo" update-index --add --cacheinfo "100644,$tr_blob,README.md"
    GIT_INDEX_FILE=$tr_idx git -C "$tr_repo" update-index --add --cacheinfo "100644,$tr_blob,plans/plan-deadbeef/progress.md"
    for spec in "$@"; do
        GIT_INDEX_FILE=$tr_idx git -C "$tr_repo" update-index --add --cacheinfo "$spec"
    done
    printf 'tree under test\n' | git -C "$tr_repo" commit-tree "$(GIT_INDEX_FILE=$tr_idx git -C "$tr_repo" write-tree)"
}
tr_clean=$(tr_commit)
tr_out=$(hp_tree_refusal "$tr_repo" "$tr_clean"); tr_rc=$?
if [ "$tr_rc" -eq 0 ] && [ -z "$tr_out" ]; then pass "hp_tree_refusal passes the root files and a plain workspace in silence"; else fail "hp_tree_refusal passes the root files and a plain workspace in silence (rc=$tr_rc: $tr_out)"; fi
tr_out=$(hp_tree_refusal "$tr_repo" "$(tr_commit "120000,$tr_link,plans/plan-deadbeef/task-1-report.md")"); tr_rc=$?
if [ "$tr_rc" -eq 1 ] && [ "$tr_out" = "symbolic link plans/plan-deadbeef/task-1-report.md" ]; then pass "hp_tree_refusal names a symbolic link and its path"; else fail "hp_tree_refusal names a symbolic link and its path (rc=$tr_rc: $tr_out)"; fi
tr_out=$(hp_tree_refusal "$tr_repo" "$(tr_commit "160000,$tr_clean,plans/plan-deadbeef/vendor")"); tr_rc=$?
if [ "$tr_rc" -eq 1 ] && [ "$tr_out" = "submodule entry plans/plan-deadbeef/vendor" ]; then pass "hp_tree_refusal names a submodule entry and its path"; else fail "hp_tree_refusal names a submodule entry and its path (rc=$tr_rc: $tr_out)"; fi
tr_out=$(hp_tree_refusal "$tr_repo" "$(tr_commit "100644,$tr_blob,.rewrite/plan-deadbeef.journal")"); tr_rc=$?
if [ "$tr_rc" -eq 1 ] && [ "$tr_out" = "recovery sidecar .rewrite/plan-deadbeef.journal" ]; then pass "hp_tree_refusal names a committed rewrite journal, regular as it is"; else fail "hp_tree_refusal names a committed rewrite journal, regular as it is (rc=$tr_rc: $tr_out)"; fi
tr_out=$(hp_tree_refusal "$tr_repo" "$(tr_commit "100644,$tr_blob,.sync-applying")"); tr_rc=$?
if [ "$tr_rc" -eq 1 ] && [ "$tr_out" = "recovery sidecar .sync-applying" ]; then pass "hp_tree_refusal names a committed sync marker"; else fail "hp_tree_refusal names a committed sync marker (rc=$tr_rc: $tr_out)"; fi
tr_out=$(hp_tree_refusal "$tr_repo" "$(tr_commit "100644,$tr_blob,.restore/12345.1")"); tr_rc=$?
if [ "$tr_rc" -eq 1 ] && [ "$tr_out" = "recovery sidecar .restore/12345.1" ]; then pass "hp_tree_refusal names a committed restore copy"; else fail "hp_tree_refusal names a committed restore copy (rc=$tr_rc: $tr_out)"; fi
# The sidecar names as exact entries: a blob at .restore or .rewrite would
# otherwise pass the whole-tree check, reach disk, and have the next
# recover_apply refuse every publishing subcommand on the tracked sidecar.
tr_out=$(hp_tree_refusal "$tr_repo" "$(tr_commit "100644,$tr_blob,.restore")"); tr_rc=$?
if [ "$tr_rc" -eq 1 ] && [ "$tr_out" = "recovery sidecar .restore" ]; then pass "hp_tree_refusal names a root blob at the restore sidecar's own name"; else fail "hp_tree_refusal names a root blob at the restore sidecar's own name (rc=$tr_rc: $tr_out)"; fi
tr_out=$(hp_tree_refusal "$tr_repo" "$(tr_commit "100644,$tr_blob,.rewrite")"); tr_rc=$?
if [ "$tr_rc" -eq 1 ] && [ "$tr_out" = "recovery sidecar .rewrite" ]; then pass "hp_tree_refusal names a root blob at the rewrite sidecar's own name"; else fail "hp_tree_refusal names a root blob at the rewrite sidecar's own name (rc=$tr_rc: $tr_out)"; fi
tr_out=$(hp_tree_refusal "$tr_repo" "$(tr_commit "100644,$tr_blob,.sync-applying/held")"); tr_rc=$?
if [ "$tr_rc" -eq 1 ] && [ "$tr_out" = "recovery sidecar .sync-applying/held" ]; then pass "hp_tree_refusal names a tree at the sync marker's name"; else fail "hp_tree_refusal names a tree at the sync marker's name (rc=$tr_rc: $tr_out)"; fi
tr_out=$(hp_tree_refusal "$tr_repo" "$(tr_commit "120000,$tr_link,escape")"); tr_rc=$?
if [ "$tr_rc" -eq 1 ] && [ "$tr_out" = "symbolic link escape" ]; then pass "hp_tree_refusal reaches a link at the tree's root"; else fail "hp_tree_refusal reaches a link at the tree's root (rc=$tr_rc: $tr_out)"; fi
# A tree this host cannot read is its own sentence. The refusal above is
# parsed as two kind words and a path, so free text pushed through that
# parser came out garbled, with a remedy that does not apply here.
tr_err=$(hp_refuse_tip "$tr_repo" 0000000000000000000000000000000000000001 2>&1 >/dev/null); tr_rc=$?
if [ "$tr_rc" -eq 2 ] && printf '%s' "$tr_err" | grep -q 'could not be read as a tree' && ! printf '%s' "$tr_err" | grep -q 'tree this'; then pass "hp_refuse_tip reports an unreadable tree in its own words"; else fail "hp_refuse_tip reports an unreadable tree in its own words (rc=$tr_rc: $tr_err)"; fi

# --- pid liveness ----------------------------------------------------------
sleep 0.01 & gone_pid=$!; wait "$gone_pid" 2>/dev/null
if hp_pid_gone "$gone_pid"; then pass "hp_pid_gone: a reaped pid is gone"; else fail "hp_pid_gone: a reaped pid is gone"; fi
if ! hp_pid_gone $$; then pass "hp_pid_gone: our own pid is alive"; else fail "hp_pid_gone: our own pid is alive"; fi
if ! hp_pid_gone 1; then pass "hp_pid_gone: a pid we may not signal (EPERM) is alive"; else fail "hp_pid_gone: a pid we may not signal (EPERM) is alive"; fi

# --- fetch stamp --------------------------------------------------------------
repo_st="$TEST_ROOT/st"; make_repo "$repo_st"
stamp_st=$(hp_stamp_path "$repo_st"); mkdir -p "$(dirname "$stamp_st")"
if ! hp_stamp_ok "$repo_st"; then pass "hp_stamp_ok: no stamp is not ok"; else fail "hp_stamp_ok: no stamp is not ok"; fi
: > "$stamp_st"
if ! hp_stamp_ok "$repo_st"; then pass "hp_stamp_ok: an empty stamp (a pre-6.17 file) is not ok"; else fail "hp_stamp_ok: an empty stamp is not ok"; fi
if [ "$(hp_remote_fingerprint "$repo_st")" = none ]; then pass "hp_remote_fingerprint: a remote without a URL is none"; else fail "hp_remote_fingerprint: a remote without a URL is none (got: $(hp_remote_fingerprint "$repo_st"))"; fi
printf 'origin hyperpowers/state none\n' > "$stamp_st"
if hp_stamp_ok "$repo_st"; then pass "hp_stamp_ok: the configured remote, branch and fingerprint are ok"; else fail "hp_stamp_ok: the configured remote, branch and fingerprint are ok"; fi
printf 'origin hyperpowers/state\n' > "$stamp_st"
if ! hp_stamp_ok "$repo_st"; then pass "hp_stamp_ok: a stamp without the fingerprint is not ok"; else fail "hp_stamp_ok: a stamp without the fingerprint is not ok"; fi
git -C "$repo_st" remote add origin "$TEST_ROOT/one.git"
fp_one=$(hp_remote_fingerprint "$repo_st")
if [ "${#fp_one}" -eq 12 ] && [ "$fp_one" != none ]; then pass "hp_remote_fingerprint: a URL gives twelve hex digits"; else fail "hp_remote_fingerprint: a URL gives twelve hex digits (got: $fp_one)"; fi
printf 'origin hyperpowers/state %s\n' "$fp_one" > "$stamp_st"
if hp_stamp_ok "$repo_st"; then pass "hp_stamp_ok: the stamp matches the current URL"; else fail "hp_stamp_ok: the stamp matches the current URL"; fi
git -C "$repo_st" remote set-url origin "$TEST_ROOT/two.git"
if ! hp_stamp_ok "$repo_st"; then pass "hp_stamp_ok: a repointed remote invalidates the stamp"; else fail "hp_stamp_ok: a repointed remote invalidates the stamp"; fi
git -C "$repo_st" config hyperpowers.stateBranch other/state
printf 'origin other/state %s\n' "$(hp_remote_fingerprint "$repo_st")" > "$stamp_st"
if hp_stamp_ok "$repo_st"; then pass "hp_stamp_ok: the stamp follows the configured branch"; else fail "hp_stamp_ok: the stamp follows the configured branch"; fi
# A digest that cannot be computed is a failure, never an empty identity.
mkdir -p "$TEST_ROOT/fakebin"; printf '#!/bin/sh\nexit 9\n' > "$TEST_ROOT/fakebin/node"; chmod 755 "$TEST_ROOT/fakebin/node"
fp_fail=$(PATH="$TEST_ROOT/fakebin:$PATH" hp_remote_fingerprint "$repo_st"); rc=$?
if [ "$rc" -eq 1 ] && [ -z "$fp_fail" ]; then pass "hp_remote_fingerprint: a failing node is return 1 with no output"; else fail "hp_remote_fingerprint: a failing node is return 1 with no output (rc=$rc: '$fp_fail')"; fi
if [ "$(hp_url_fingerprint "$TEST_ROOT/one.git")" = "$fp_one" ]; then pass "hp_url_fingerprint: the URL's own digest is the remote's"; else fail "hp_url_fingerprint: the URL's own digest is the remote's"; fi
if ! PATH="$TEST_ROOT/fakebin:$PATH" hp_stamp_ok "$repo_st"; then pass "hp_stamp_ok: a stamp is not ok when the fingerprint cannot be computed"; else fail "hp_stamp_ok: a stamp is not ok when the fingerprint cannot be computed"; fi

# --- kept copies beside a referent -----------------------------------------
# The plain-cache reclaim can move the whole root while a pointer still names
# the workspace inside it: the copy is then under the staging name a claim in
# progress carries, or under the quarantine it becomes.
kc_root="$TEST_ROOT/cache/hyperpowers/sdd/keptkey0000000000001"
kc_ref="$kc_root/plans/some-plan-deadbeef"
if hp_kept_copy_exists "$kc_ref"; then fail "hp_kept_copy_exists: no copy anywhere is 1"; else pass "hp_kept_copy_exists: no copy anywhere is 1"; fi
mkdir -p "$kc_root/plans/some-plan-deadbeef.imported-20240101T000000Z-1"
if hp_kept_copy_exists "$kc_ref"; then pass "hp_kept_copy_exists: a kept copy beside the live referent"; else fail "hp_kept_copy_exists: a kept copy beside the live referent"; fi
mv "$kc_root" "$kc_root.claiming-1"
if hp_kept_copy_exists "$kc_ref"; then pass "hp_kept_copy_exists: a kept copy under a root a claim is staging"; else fail "hp_kept_copy_exists: a kept copy under a root a claim is staging"; fi
mv "$kc_root.claiming-1/plans/some-plan-deadbeef.imported-20240101T000000Z-1" "$kc_root.claiming-1/plans/some-plan-deadbeef.importing-4242"
if hp_kept_copy_exists "$kc_ref"; then pass "hp_kept_copy_exists: an import's backup under a staged root counts too"; else fail "hp_kept_copy_exists: an import's backup under a staged root counts too"; fi
mv "$kc_root.claiming-1/plans/some-plan-deadbeef.importing-4242" "$kc_root.claiming-1/plans/some-plan-deadbeef.imported-20240101T000000Z-1"
mv "$kc_root.claiming-1" "$kc_root.reclaiming-1"
if hp_kept_copy_exists "$kc_ref"; then pass "hp_kept_copy_exists: a kept copy under a quarantined root"; else fail "hp_kept_copy_exists: a kept copy under a quarantined root"; fi
rm -rf "$kc_root.reclaiming-1"
if hp_kept_copy_exists "$kc_ref"; then fail "hp_kept_copy_exists: the quarantine deleted is 1 again"; else pass "hp_kept_copy_exists: the quarantine deleted is 1 again"; fi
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
