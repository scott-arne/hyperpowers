#!/usr/bin/env bash
# SDD state: handback, the stop guard's hand-back line, and the append rules it shares.
# Shared setup and helpers: lib.sh. Runs alone, or with the others through tests/sdd/test-sdd-state.sh.
# shellcheck source=tests/sdd/state/lib.sh
. "$(cd "$(dirname "$0")" && pwd)/lib.sh"
echo "handback"
mkplan hb "$PLAN_INDEP"; r=$MP_REPO; L="$MP_WS/progress.md"
hb() { out=$(run_state "$r" handback docs/plan.md "$@" 2>/dev/null); rc=$?; }
size() { wc -c < "$L" | tr -d ' '; }
hb --reason "a question only you can answer" --session s30
if [ "$rc" -eq 0 ] && [ "$out" = "status=handback" ] && tail -n 1 "$L" | grep -Eq '^handback s30 [0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}\.[0-9]{3}Z: a question only you can answer$'; then pass "handback appends a millisecond-stamped line"; else fail "handback line (rc=$rc: $out / $(tail -n 1 "$L"))"; fi
out=$(cd "$r" && CLAUDE_CODE_SESSION_ID=s31 bash "$SDD_STATE" handback docs/plan.md --reason "stopped by your human partner"); rc=$?
if [ "$rc" -eq 0 ] && tail -n 1 "$L" | grep -q '^handback s31 '; then pass "handback takes the session from CLAUDE_CODE_SESSION_ID when --session is omitted"; else fail "session from env (rc=$rc: $out)"; fi
hb --reason x --session 72cc3565-6224-4818-baa9-5be5404b7993
if [ "$rc" -eq 0 ] && tail -n 1 "$L" | grep -q '^handback 72cc3565-6224-4818-baa9-5be5404b7993 '; then pass "handback accepts a UUID-shaped session id"; else fail "UUID session (rc=$rc: $out)"; fi
# A reason or a session id carrying a completion mark would read as a finished task.
sz=$(size)
hb --reason "BLOCKED because Task 2: complete marker is missing" --session s30
if [ "$rc" -eq 2 ] && [ -z "$out" ] && [ "$(size)" = "$sz" ]; then pass "handback refuses a reason that carries a completion mark"; else fail "completion mark in reason (rc=$rc: $out)"; fi
hb --reason x --session 's Task 2: complete'
if [ "$rc" -eq 2 ] && [ -z "$out" ] && [ "$(size)" = "$sz" ]; then pass "handback refuses a session id that carries a completion mark"; else fail "completion mark in session (rc=$rc: $out)"; fi
hb --reason "$(printf 'two\nlines')" --session s30
if [ "$rc" -eq 2 ] && [ "$(size)" = "$sz" ]; then pass "handback refuses a reason of two lines"; else fail "two-line reason (rc=$rc: $out)"; fi
# A held lock is busy, and nothing is written. The lock sits beside the plain root.
lock="$XDG_CACHE_HOME/hyperpowers/sdd/$(state_key "$r").lock"; mkdir -p "$lock"; printf 'pid=1\n' > "$lock/owner"
out=$(cd "$r" && HYPERPOWERS_LOCK_WAIT_STEPS=2 bash "$SDD_STATE" handback docs/plan.md --reason x --session s30 2>/dev/null); rc=$?
rm -rf "$lock"
if [ "$rc" -eq 3 ] && [ "$out" = "status=busy" ] && [ "$(size)" = "$sz" ]; then pass "handback under a held lock is busy"; else fail "busy (rc=$rc: $out)"; fi
# A foreign --code-repo is refused once the plan line names the code root.
run_state "$r" start docs/plan.md 1 >/dev/null 2>&1; sz=$(size)
make_repo "$TEST_ROOT/foreign"; git -C "$TEST_ROOT/foreign" commit -q --amend --allow-empty -m foreign
hb --reason x --session s30 --code-repo "$TEST_ROOT/foreign"
if [ "$rc" -eq 9 ] && [ "${out%% expected=*}" = "status=wrong-repo" ] && [ "$(size)" = "$sz" ]; then pass "handback refuses a foreign --code-repo and writes nothing"; else fail "foreign code repo (rc=$rc: $out)"; fi
# An unended fragment is marked and kept in fragments.log before the line; a symlinked fragments.log is never written through.
tab=$(printf '\t')
printf 'Task 2: complete (commits 1111111..22' >> "$L"
hb --reason after --session s30
if [ "$rc" -eq 0 ] && grep -q "^Task 2: complete (commits 1111111\.\.22${tab}#fragment\$" "$L" && grep -q ' Task 2: complete (commits 1111111..22$' "$MP_WS/fragments.log" && tail -n 1 "$L" | grep -q ': after$'; then pass "an append ends an unended fragment with a marker and keeps it in fragments.log"; else fail "fragment marker (rc=$rc: $out)"; fi
out=$(run_state "$r" status docs/plan.md 2>/dev/null)
case "$out" in "status=ok done=none "*) pass "the marked fragment is no completion" ;; *) fail "fragment read as done ($out)" ;; esac
rm -f "$MP_WS/fragments.log"; printf 'Task 3: comp' >> "$L"; printf 'precious\n' > "$TEST_ROOT/target"; ln -s "$TEST_ROOT/target" "$MP_WS/fragments.log"; sz=$(size)
hb --reason x --session s30
if [ "$rc" -eq 2 ] && [ "$out" = "status=error" ] && [ "$(cat "$TEST_ROOT/target")" = precious ] && [ "$(size)" = "$sz" ]; then pass "an append does not write through a symlinked fragments.log"; else fail "symlinked fragments.log (rc=$rc: $out)"; fi
rm -rf "$MP_WS"
hb --reason x --session s30
if [ "$rc" -eq 2 ] && [ "$out" = "status=no-workspace" ]; then pass "handback without a ledger is no-workspace"; else fail "no workspace (rc=$rc: $out)"; fi
state_suite_status
