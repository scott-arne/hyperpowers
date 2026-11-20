#!/usr/bin/env bash
# The asking guard: the node unit matrix, then the bash wrapper's own
# behavior: the registration, the refusal through the wrapper and through
# run-hook.cmd, silence after a paragraph and for a subagent, and the
# hook-error line when node is missing or the module fails.
set -u
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
FAILURES=0
# Fail closed: an empty TEST_ROOT would aim every later write at the filesystem
# root, and under bash 3.2 `cd ""` succeeds and the EXIT trap would delete the
# current directory.
TEST_ROOT=$(mktemp -d) || { echo "cannot create a temporary directory" >&2; exit 1; }
[ -n "$TEST_ROOT" ] || { echo "mktemp returned an empty path" >&2; exit 1; }
TEST_ROOT=$(cd "$TEST_ROOT" && pwd -P) || { echo "cannot resolve the temporary directory" >&2; exit 1; }
[ -n "$TEST_ROOT" ] || { echo "the resolved temporary directory is empty" >&2; exit 1; }
trap 'rm -rf "$TEST_ROOT"' EXIT
pass() { echo "  [PASS] $1"; }
fail() { echo "  [FAIL] $1"; FAILURES=$((FAILURES + 1)); }

HOOK="$REPO_ROOT/hooks/ask-guard"

echo "=== ask guard: unit matrix ==="
if node --test "$REPO_ROOT/hooks/lib/ask-guard.test.mjs" > "$TEST_ROOT/node.log" 2>&1; then pass "node --test hooks/lib/ask-guard.test.mjs"; else fail "node --test hooks/lib/ask-guard.test.mjs"; tail -n 40 "$TEST_ROOT/node.log"; fi

echo "=== ask guard: registration ==="
if node -e 'const h=JSON.parse(require("fs").readFileSync(process.argv[1],"utf8")).hooks.PreToolUse;const e=Array.isArray(h)?h.filter(x=>x.matcher==="AskUserQuestion"):[];if(e.length!==1)process.exit(1);const c=e[0].hooks;if(!Array.isArray(c)||c.length!==1||c[0].type!=="command"||!c[0].command.includes("run-hook.cmd\" ask-guard")||c[0].timeout!==10||c[0].shell!=="bash")process.exit(1)' "$REPO_ROOT/hooks/hooks.json"; then pass "hooks.json registers PreToolUse AskUserQuestion -> run-hook.cmd ask-guard with a 10 s timeout"; else fail "hooks.json registers PreToolUse AskUserQuestion -> run-hook.cmd ask-guard with a 10 s timeout"; fi
if grep -q 'ask-guard' "$REPO_ROOT/hooks/hooks-codex.json" "$REPO_ROOT/hooks/hooks-cursor.json" 2>/dev/null; then fail "the Codex and Cursor hook files do not register the guard"; else pass "the Codex and Cursor hook files do not register the guard"; fi
head -n 1 "$HOOK" > "$TEST_ROOT/shebang" 2>/dev/null
if [ -x "$HOOK" ] && grep -q '^#!/usr/bin/env bash$' "$TEST_ROOT/shebang"; then pass "the wrapper is an executable bash script"; else fail "the wrapper is an executable bash script"; fi

echo "=== ask guard: wrapper ==="
export XDG_CACHE_HOME="$TEST_ROOT/cache"
LOG="$XDG_CACHE_HOME/hyperpowers/ask-guard/s-wrap.jsonl"
bare='{"type":"user","isSidechain":false,"message":{"role":"user","content":"fix it"}}'
ask='{"type":"assistant","isSidechain":false,"message":{"role":"assistant","content":[{"type":"tool_use","id":"toolu_w","name":"AskUserQuestion","input":{}}]}}'
para='{"type":"assistant","isSidechain":false,"message":{"role":"assistant","content":[{"type":"text","text":"one two three four five six seven eight nine ten one two three four five six seven eight nine ten one two three four five six seven eight nine ten"}]}}'
printf '%s\n' "$bare" "$ask" > "$TEST_ROOT/none.jsonl"
printf '%s\n' "$bare" "$para" "$ask" > "$TEST_ROOT/para.jsonl"
# payload <transcript> [<extra fields, each with a leading comma>]
payload() { printf '{"session_id":"s-wrap","transcript_path":"%s","hook_event_name":"PreToolUse","tool_name":"AskUserQuestion","tool_input":{"questions":[]},"tool_use_id":"toolu_w"%s}' "$1" "${2:-}"; }
out=$(payload "$TEST_ROOT/none.jsonl" | bash "$HOOK"); rc=$?
printf '%s' "$out" > "$TEST_ROOT/deny.out"
if [ "$rc" -eq 0 ] && grep -q '"permissionDecision":"deny"' "$TEST_ROOT/deny.out" && grep -q 'hyperpowers asking guard: before this question' "$TEST_ROOT/deny.out"; then pass "a widget call with no paragraph is refused through the wrapper"; else fail "a widget call with no paragraph is refused through the wrapper (rc=$rc: $out)"; fi
out=$(payload "$TEST_ROOT/none.jsonl" | bash "$REPO_ROOT/hooks/run-hook.cmd" ask-guard); rc=$?
printf '%s' "$out" > "$TEST_ROOT/runhook.out"
if [ "$rc" -eq 0 ] && grep -q '"permissionDecision":"deny"' "$TEST_ROOT/runhook.out"; then pass "the refusal comes through run-hook.cmd"; else fail "the refusal comes through run-hook.cmd (rc=$rc: $out)"; fi
out=$(payload "$TEST_ROOT/para.jsonl" | bash "$HOOK"); rc=$?
if [ "$rc" -eq 0 ] && [ -z "$out" ] && tail -n 1 "$LOG" | grep -q '"reason":"context-sent"'; then pass "a widget call after a paragraph passes, logged as context-sent"; else fail "a widget call after a paragraph passes, logged as context-sent (rc=$rc: $out)"; fi
before=$(wc -l < "$LOG")
out=$(payload "$TEST_ROOT/none.jsonl" ',"agent_id":"a9"' | bash "$HOOK"); rc=$?
if [ "$rc" -eq 0 ] && [ -z "$out" ] && [ "$(wc -l < "$LOG")" = "$before" ]; then pass "a subagent's call is silent and unlogged"; else fail "a subagent's call is silent and unlogged (rc=$rc: $out)"; fi
nopath="$TEST_ROOT/bin"; mkdir -p "$nopath"
for tool in bash date mkdir dirname sed head; do ln -s "$(command -v "$tool")" "$nopath/$tool"; done
out=$(payload "$TEST_ROOT/none.jsonl" | PATH="$nopath" bash "$HOOK"); rc=$?
tail -n 1 "$LOG" > "$TEST_ROOT/log.last" 2>/dev/null
if [ "$rc" -eq 0 ] && [ -z "$out" ] && grep -q '"reason":"hook-error","detail":"node not found"' "$TEST_ROOT/log.last"; then pass "without node the call passes and hook-error is logged"; else fail "without node the call passes and hook-error is logged (rc=$rc: $out)"; fi
out=$(payload "$TEST_ROOT/none.jsonl" | ASK_GUARD_FAULT=throw bash "$HOOK"); rc=$?
tail -n 1 "$LOG" > "$TEST_ROOT/log.last" 2>/dev/null
if [ "$rc" -eq 0 ] && [ -z "$out" ] && grep -q '"reason":"hook-error","detail":"module exit 1"' "$TEST_ROOT/log.last"; then pass "a module failure passes and logs hook-error"; else fail "a module failure passes and logs hook-error (rc=$rc: $out)"; fi
out=$(printf 'not json' | bash "$HOOK"); rc=$?
if [ "$rc" -eq 0 ] && [ -z "$out" ]; then pass "malformed input exits 0 silently"; else fail "malformed input exits 0 silently (rc=$rc: $out)"; fi
if cat "$TEST_ROOT"/*.out | grep -q '"permissionDecision":"allow"'; then fail "no output in this suite carries an allow"; else pass "no output in this suite carries an allow"; fi

# The inner run must stop before any check runs. A shim stands in for mktemp
# because macOS mktemp falls back to its own directory when TMPDIR is unusable.
# ASK_GUARD_NO_MKTEMP_CHECK keeps a broken guard from recursing.
if [ -z "${ASK_GUARD_NO_MKTEMP_CHECK:-}" ]; then
  mkdir -p "$TEST_ROOT/failing-mktemp"
  printf '#!/bin/sh\nexit 1\n' > "$TEST_ROOT/failing-mktemp/mktemp"; chmod +x "$TEST_ROOT/failing-mktemp/mktemp"
  ASK_GUARD_NO_MKTEMP_CHECK=1 PATH="$TEST_ROOT/failing-mktemp:$PATH" bash "$0" > "$TEST_ROOT/mktemp-fail.out" 2>&1; rc=$?
  if [ "$rc" -ne 0 ] && ! grep -q '\[PASS\]' "$TEST_ROOT/mktemp-fail.out"; then pass "the suite exits before any check when mktemp fails"; else fail "the suite exits before any check when mktemp fails (rc=$rc)"; fi
fi

echo ""
if [ "$FAILURES" -gt 0 ]; then echo "STATUS: FAILED ($FAILURES failures)"; exit 1; fi
echo "STATUS: PASSED"
