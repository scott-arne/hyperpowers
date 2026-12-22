#!/usr/bin/env bash
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
PF="$REPO_ROOT/skills/requesting-code-review/scripts/codex-preflight"

FAILURES=0
pass() { echo "  [PASS] $1"; }
fail() { echo "  [FAIL] $1"; FAILURES=$((FAILURES + 1)); }
expect() { # <out> <fragment> <desc>
  grep -Fq "$2" < <(printf '%s\n' "$1") && pass "$3" || { fail "$3 (got: $1)"; }
}

work="$(mktemp -d "${TMPDIR:-/tmp}/pf-test.XXXXXX")"
trap 'rm -rf "$work"' EXIT

# Fake plugin install: registry + install dir with companion + manifest
install="$work/install"; mkdir -p "$install/scripts" "$install/.claude-plugin"
touch "$install/scripts/codex-companion.mjs"
printf '{"version":"9.9.9"}\n' > "$install/.claude-plugin/plugin.json"
registry="$work/installed_plugins.json"
cat > "$registry" <<EOF
{ "plugins": { "codex@openai-codex": [ { "installPath": "$install" } ] } }
EOF

# Fake repo + state root with a DEAD broker (purged sessionDir)
repo="$work/myrepo"; mkdir -p "$repo"; git -C "$repo" init -q
root="$work/state"; sd="$root/myrepo-0123456789abcdef"; mkdir -p "$sd"
cat > "$sd/broker.json" <<EOF
{ "endpoint": "unix:$work/gone/broker.sock", "pidFile": "x", "logFile": "x",
  "sessionDir": "$work/gone", "pid": $$ }
EOF

READY='{"ready":true}'
NOTREADY='{"ready":false,"auth":{"detail":"not authenticated"}}'

# The sweep never reaches the host's brokers here: preflight is pointed at
# a stub. SWEEP_RM, SWEEP_LINE, SWEEP_EXIT, SWEEP_SLEEP and SWEEP_IGNORE_TERM shape what it does; it
# appends its argv to $calls, and the health stub appends "health" after it,
# so the file's order is the call order.
calls="$work/calls"
sweep_stub="$work/sweep-stub"
# The pid file comes first: under load a short limit can end the stub before
# a later statement runs, and the limit cases read the pid to prove it is gone.
printf '%s\n' '#!/usr/bin/env bash' \
  "echo \$\$ > '$work/sweep.pid'" \
  "printf 'sweep %s\n' \"\$*\" >> '$calls'" \
  '[ -z "${SWEEP_IGNORE_TERM:-}" ] || trap "" TERM' \
  '[ -z "${SWEEP_RM:-}" ] || rm -f "$SWEEP_RM"' \
  '[ -z "${SWEEP_SLEEP:-}" ] || exec sleep "$SWEEP_SLEEP"' \
  '[ -z "${SWEEP_LINE:-}" ] || printf "%s\n" "$SWEEP_LINE"' \
  'exit "${SWEEP_EXIT:-0}"' > "$sweep_stub"
health_stub="$work/health-stub"
printf '%s\n' '#!/usr/bin/env bash' "echo health >> '$calls'" "echo '{\"status\":\"healthy\"}'" > "$health_stub"
noop_sweep="$work/noop-sweep"; printf '#!/usr/bin/env bash\nexit 0\n' > "$noop_sweep"
# Every call below that does not name a sweep gets the one that does nothing.
export HYPERPOWERS_BROKER_SWEEP_BIN="$noop_sweep"

run() { # <setup-json> [state-root]
  HYPERPOWERS_PLUGINS_FILE="$registry" \
  HYPERPOWERS_CODEX_SETUP_JSON="$1" \
  HYPERPOWERS_CODEX_STATE_ROOT="${2:-$root}" \
  HYPERPOWERS_PROBE_MAX_RETRIES=0 \
  bash "$PF" "$repo"
}

echo "codex-preflight:"

# stale broker beats setup (checked first; setup json ready is irrelevant here)
out="$(run "$READY")"
expect "$out" '"status":"stale-broker"' "dead broker -> stale-broker"
expect "$out" 'broker.json.stale-' "stale-broker carries recovery command"
expect "$out" "$sd/broker.json" "recovery names the repo state dir"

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

# healthy path: remove broker record entirely (absent is ok), ready -> ok
rm "$sd/broker.json"
out="$(run "$READY")"
expect "$out" '"status":"ok"' "ready + no broker -> ok"
expect "$out" "\"codexPath\":\"$install\"" "ok carries codexPath"
expect "$out" '"codexVersion":"9.9.9"' "ok carries codexVersion"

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
sweep_run SWEEP_LINE='retired: 0 stale record(s), 0 orphan broker(s)'
[ "$OUT" = "$BASELINE" ] && [ -z "$ERR" ] && pass "a sweep that retired nothing prints nothing" || fail "zero retirements (out: $OUT, err: $ERR)"
sweep_run SWEEP_LINE='retired: 2 stale record(s), 3 orphan broker(s)'
[ "$OUT" = "$BASELINE" ] && [ "$ERR" = "codex-preflight: retired 3 orphaned broker(s) and 2 stale record(s)" ] && pass "retirements get one stderr line with the counts" || fail "retirements (err: $ERR)"
sweep_run SWEEP_LINE='retired: 0 stale record(s), 1 orphan broker(s)'
[ "$ERR" = "codex-preflight: retired 1 orphaned broker(s) and 0 stale record(s)" ] && pass "a retired: line with only brokers reports them" || fail "incomplete sweep (err: $ERR)"
# The swept: line counts what was classified, which includes retirements that
# failed or were undone, so it alone never produces a report.
sweep_run SWEEP_LINE='swept: 2 stale record(s), 0 unknown record(s), 3 orphan broker(s), 1 unverifiable, 2 failure(s) (retired)'
[ "$OUT" = "$BASELINE" ] && [ -z "$ERR" ] && pass "a swept: line without a retired: line reports nothing" || fail "swept-only (err: $ERR)"
sweep_run SWEEP_EXIT=1
[ "$OUT" = "$BASELINE" ] && [ -z "$LEFT" ] && pass "a failing sweep leaves the JSON line and no temporary file" || fail "failing sweep (out: $OUT, left: $LEFT)"
# limited <description> <PATH> [ENV=value...]: the sleeping stub is ended at a
# 2-second limit, the JSON line is unchanged, preflight's stderr is empty, the
# stub's process is gone, and nothing is left in TMPDIR.
limited() {
  local desc=$1 path=$2; shift 2
  rm -f "$work/sweep.pid"
  sweep_run SWEEP_SLEEP=60 HYPERPOWERS_BROKER_SWEEP_TIMEOUT=2 PATH="$path" "$@"
  local pid; pid=$(cat "$work/sweep.pid" 2>/dev/null)
  if [ "$OUT" = "$BASELINE" ] && [ "$SECS" -lt 15 ] && [ -n "$pid" ] && ! kill -0 "$pid" 2>/dev/null && [ -z "$LEFT" ] && [ -z "$ERR" ]; then
    pass "$desc"
  else
    fail "$desc (${SECS}s, pid ${pid:-none}, left: $LEFT, out: $OUT, err: $ERR)"
  fi
}
if command -v timeout > /dev/null 2>&1 || command -v gtimeout > /dev/null 2>&1; then
  limited "a sweep past its limit is ended under timeout" "$PATH"
  limited "a sweep that ignores TERM is killed under timeout" "$PATH" SWEEP_IGNORE_TERM=1
else
  echo "  [SKIP] neither timeout nor gtimeout is on PATH"
fi
# A closed PATH: one directory of symlinks to the tools preflight and the stubs
# use, and no system directory, so a host that ships timeout in /usr/bin (Linux)
# still has none here.
nt="$work/no-timeout-bin"; mkdir -p "$nt"
for tool in node bash sh env cat ps sleep kill mkdir rm date mktemp dirname basename git grep sed awk tr head tail wc ls cp mv printf; do
  tool_path="$(command -v "$tool" 2>/dev/null)" && [ -x "$tool_path" ] && ln -sf "$tool_path" "$nt/$tool"
done
NT_PATH="$nt"
if PATH="$NT_PATH" command -v timeout > /dev/null 2>&1 || PATH="$NT_PATH" command -v gtimeout > /dev/null 2>&1; then
  fail "the no-timeout PATH still finds a timeout binary"
else
  limited "a sweep past its limit is ended by the watchdog without timeout" "$NT_PATH"
  limited "a sweep that ignores TERM is killed by the watchdog without timeout" "$NT_PATH" SWEEP_IGNORE_TERM=1
fi

# not ready -> not-ready with reason
out="$(run "$NOTREADY")"
expect "$out" '"status":"not-ready"' "ready:false -> not-ready"
expect "$out" 'not authenticated' "not-ready carries reason"

# CLI missing -> not-ready naming the failing dimension
CLIMISSING='{"ready":false,"codex":{"ok":false,"detail":"codex CLI not found"}}'
out="$(run "$CLIMISSING")"
expect "$out" '"status":"not-ready"' "cli missing -> not-ready"
expect "$out" 'codex CLI not found' "not-ready names the failing dimension"

# a failing helper is a preflight INTERNAL failure (non-zero), never ok
failing="$work/failing-helper"; printf '#!/usr/bin/env bash\nexit 1\n' > "$failing"; chmod +x "$failing"
HYPERPOWERS_PLUGINS_FILE="$registry" HYPERPOWERS_CODEX_SETUP_JSON="$READY" \
HYPERPOWERS_BROKER_STATE_DIR_BIN="$failing" \
bash "$PF" "$repo" >/dev/null 2>&1 && fail "failing helper -> non-zero exit" || pass "failing helper -> non-zero exit"

# garbage helper output is an internal failure too
garbage="$work/garbage-helper"; printf '#!/usr/bin/env bash\necho not-json\n' > "$garbage"; chmod +x "$garbage"
HYPERPOWERS_PLUGINS_FILE="$registry" HYPERPOWERS_CODEX_SETUP_JSON="$READY" \
HYPERPOWERS_BROKER_STATE_DIR_BIN="$garbage" \
bash "$PF" "$repo" >/dev/null 2>&1 && fail "garbage helper -> non-zero exit" || pass "garbage helper -> non-zero exit"

# not installed -> not-installed
out="$(HYPERPOWERS_PLUGINS_FILE="$work/nope.json" HYPERPOWERS_CODEX_SETUP_JSON="$READY" bash "$PF" "$repo")"
expect "$out" '"status":"not-installed"' "missing registry -> not-installed"

# every determinate status exits 0
run "$NOTREADY" >/dev/null; [ $? -eq 0 ] && pass "not-ready exits 0" || fail "not-ready exits 0"

echo
[ "$FAILURES" -eq 0 ] && { echo "ALL PASS"; exit 0; } || { echo "$FAILURES FAILURES"; exit 1; }
