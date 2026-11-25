#!/usr/bin/env bash
# Fast tests for start-server.sh shell-only platform decisions.
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
START_SCRIPT="$REPO_ROOT/skills/brainstorming/scripts/start-server.sh"

TEST_DIR="${TMPDIR:-/tmp}/brainstorm-start-test-$$"
passed=0
failed=0

cleanup() {
  rm -rf "$TEST_DIR"
}
trap cleanup EXIT

pass() {
  echo "  PASS: $1"
  passed=$((passed + 1))
}

fail() {
  echo "  FAIL: $1"
  echo "    $2"
  failed=$((failed + 1))
}

make_fake_uname() {
  local fake_bin="$1"
  cat > "$fake_bin/uname" <<'EOF'
#!/usr/bin/env bash
if [[ "${1:-}" == "-s" ]]; then
  echo "MINGW64_NT-10.0"
else
  /usr/bin/uname "$@"
fi
EOF
  chmod +x "$fake_bin/uname"
}

echo ""
echo "--- start-server.sh platform detection ---"

mkdir -p "$TEST_DIR/fake-bin" "$TEST_DIR/project"
make_fake_uname "$TEST_DIR/fake-bin"

cat > "$TEST_DIR/fake-bin/node" <<'EOF'
#!/usr/bin/env bash
echo "CAPTURED_OWNER_PID=${BRAINSTORM_OWNER_PID:-__UNSET__}"
printf 'CAPTURED_ARGV=%s\n' "$@"
exit 0
EOF
chmod +x "$TEST_DIR/fake-bin/node"

captured=$(
  PATH="$TEST_DIR/fake-bin:$PATH" \
    MSYSTEM="" \
    bash "$START_SCRIPT" --project-dir "$TEST_DIR/project" --foreground 2>/dev/null || true
)
owner_pid_value=$(echo "$captured" | grep "CAPTURED_OWNER_PID=" | head -1 | sed 's/CAPTURED_OWNER_PID=//')

if [[ "$owner_pid_value" == "" || "$owner_pid_value" == "__UNSET__" ]]; then
  pass "clears BRAINSTORM_OWNER_PID when uname reports a Windows-like shell"
else
  fail "clears BRAINSTORM_OWNER_PID when uname reports a Windows-like shell" \
       "expected empty or unset, got '$owner_pid_value'"
fi

if grep -Eq '^CAPTURED_ARGV=--brainstorm-server-id=[A-Za-z0-9_-]{32,64}$' < <(printf '%s\n' "$captured"); then
  pass "passes shell-safe server instance id argv"
else
  fail "passes shell-safe server instance id argv" \
       "expected exact --brainstorm-server-id=<safe id> argv line, got: $captured"
fi

server_id_file=$(find "$TEST_DIR/project/.hyperpowers/brainstorm" -name server-instance-id -print 2>/dev/null | head -1)
server_id_value=""
if [[ -n "$server_id_file" ]]; then
  server_id_value="$(tr -d '\r\n' < "$server_id_file")"
fi
if [[ "$server_id_value" =~ ^[A-Za-z0-9_-]{32,64}$ ]]; then
  pass "writes shell-safe server-instance-id state file"
else
  fail "writes shell-safe server-instance-id state file" \
       "expected valid id in state, got '$server_id_value'"
fi

rm -rf "$TEST_DIR/project"/*

cat > "$TEST_DIR/fake-bin/node" <<'EOF'
#!/usr/bin/env bash
echo "FOREGROUND_MODE=true"
exit 0
EOF
chmod +x "$TEST_DIR/fake-bin/node"

captured=$(
  PATH="$TEST_DIR/fake-bin:$PATH" \
    MSYSTEM="" \
    bash "$START_SCRIPT" --project-dir "$TEST_DIR/project" 2>/dev/null || true
)

if grep -q "FOREGROUND_MODE=true" < <(printf '%s\n' "$captured"); then
  pass "auto-foregrounds when uname reports a Windows-like shell"
else
  fail "auto-foregrounds when uname reports a Windows-like shell" \
       "expected foreground node path, got: $captured"
fi

echo ""
echo "--- start-server.sh owner PID resolution ---"

# Owner resolution asks ps for the parent of $PPID. These runs leave uname
# alone (a non-Windows host) and replace ps, so the result does not depend on
# whether the host lets this shell run ps.
mkdir -p "$TEST_DIR/owner-bin"
cat > "$TEST_DIR/owner-bin/node" <<'EOF'
#!/usr/bin/env bash
echo "CAPTURED_OWNER_PID=${BRAINSTORM_OWNER_PID:-__UNSET__}"
exit 0
EOF
chmod +x "$TEST_DIR/owner-bin/node"

rm -rf "$TEST_DIR/project"/*
cat > "$TEST_DIR/owner-bin/ps" <<'EOF'
#!/bin/sh
echo " 4242"
EOF
chmod +x "$TEST_DIR/owner-bin/ps"

captured=$(
  PATH="$TEST_DIR/owner-bin:$PATH" \
    MSYSTEM="" \
    bash "$START_SCRIPT" --project-dir "$TEST_DIR/project" --foreground 2>/dev/null || true
)
owner_pid_value=$(echo "$captured" | grep "CAPTURED_OWNER_PID=" | head -1 | sed 's/CAPTURED_OWNER_PID=//')

if [[ "$owner_pid_value" == "4242" ]]; then
  pass "passes the grandparent PID that ps reports as BRAINSTORM_OWNER_PID"
else
  fail "passes the grandparent PID that ps reports as BRAINSTORM_OWNER_PID" \
       "expected 4242, got '$owner_pid_value'"
fi

rm -rf "$TEST_DIR/project"/*
captured=$(
  PATH="$TEST_DIR/owner-bin:$PATH" \
    MSYSTEM="" \
    bash "$START_SCRIPT" --project-dir "$TEST_DIR/project" --foreground --no-owner-watch 2>/dev/null || true
)
owner_pid_value=$(echo "$captured" | grep "CAPTURED_OWNER_PID=" | head -1 | sed 's/CAPTURED_OWNER_PID=//')

# Only the marker counts: an unknown argument exits before node runs, which
# prints no CAPTURED_OWNER_PID line and leaves the value empty.
if [[ "$owner_pid_value" == "__UNSET__" ]]; then
  pass "--no-owner-watch leaves BRAINSTORM_OWNER_PID empty though ps reports a parent"
else
  fail "--no-owner-watch leaves BRAINSTORM_OWNER_PID empty though ps reports a parent" \
       "expected __UNSET__, got '$owner_pid_value'"
fi

# A sandbox can refuse to exec ps. The only PID left is then $PPID, the shell
# running start-server.sh, which exits with it: watching that PID stops the
# server at its first lifecycle check.
rm -rf "$TEST_DIR/project"/*
cat > "$TEST_DIR/owner-bin/ps" <<'EOF'
#!/bin/sh
echo "ps: operation not permitted" >&2
exit 126
EOF
chmod +x "$TEST_DIR/owner-bin/ps"

captured=$(
  PATH="$TEST_DIR/owner-bin:$PATH" \
    MSYSTEM="" \
    bash "$START_SCRIPT" --project-dir "$TEST_DIR/project" --foreground 2>/dev/null || true
)
owner_pid_value=$(echo "$captured" | grep "CAPTURED_OWNER_PID=" | head -1 | sed 's/CAPTURED_OWNER_PID=//')

if [[ "$owner_pid_value" == "" || "$owner_pid_value" == "__UNSET__" ]]; then
  pass "clears BRAINSTORM_OWNER_PID when ps cannot be run"
else
  fail "clears BRAINSTORM_OWNER_PID when ps cannot be run" \
       "expected empty or unset, got '$owner_pid_value'"
fi

echo ""
echo "--- start-server.sh leaves a pid recorded in its own session directory alone ---"

# The script used to kill whatever pid server.pid named in its session
# directory, with no check that the pid was a brainstorm server. The directory
# is named "$$-$(date +%s)", so this case pins date and runs the script through
# exec (which keeps the pid) to put a live helper's pid exactly where the old
# block looked. The old block killed the helper; the start must leave it alone.
mkdir -p "$TEST_DIR/collide-bin"
cat > "$TEST_DIR/collide-bin/node" <<'EOF'
#!/usr/bin/env bash
exit 0
EOF
cat > "$TEST_DIR/collide-bin/date" <<'EOF'
#!/bin/sh
if [ "$1" = "+%s" ]; then echo 1700000000; else exec /bin/date "$@"; fi
EOF
chmod +x "$TEST_DIR/collide-bin/node" "$TEST_DIR/collide-bin/date"
rm -rf "$TEST_DIR/project"/*
sleep 600 &
STALE_PID=$!

PATH="$TEST_DIR/collide-bin:$PATH" MSYSTEM="" bash -c '
  state="$1/.hyperpowers/brainstorm/$$-1700000000/state"
  mkdir -p "$state"
  echo "$2" > "$state/server.pid"
  exec bash "$3" --project-dir "$1" --foreground' _ "$TEST_DIR/project" "$STALE_PID" "$START_SCRIPT" >/dev/null 2>&1
start_rc=$?

# The start overwrites server.pid with its own server's pid, so a pinned pid
# still in the file (or no file at all) means the start never used this
# directory and the case would be passing without the collision it exists
# to test.
collided_pid_file=""
for f in "$TEST_DIR/project/.hyperpowers/brainstorm/"*-1700000000/state/server.pid; do
  if [[ -f "$f" ]]; then collided_pid_file="$f"; fi
done

if [[ "$start_rc" -ne 0 ]]; then
  fail "a pid recorded in this start's own session directory is never signalled" \
       "start-server.sh exited $start_rc, so the collision was never exercised"
elif [[ -z "$collided_pid_file" || "$(cat "$collided_pid_file")" == "$STALE_PID" ]]; then
  fail "a pid recorded in this start's own session directory is never signalled" \
       "the start never overwrote the pinned server.pid, so the collision was never exercised"
elif kill -0 "$STALE_PID" 2>/dev/null; then
  pass "a pid recorded in this start's own session directory is never signalled"
else
  fail "a pid recorded in this start's own session directory is never signalled" \
       "the process named by server.pid is gone"
fi
kill "$STALE_PID" 2>/dev/null || true
wait "$STALE_PID" 2>/dev/null || true

echo ""
echo "--- start-server.sh background mode where nohup cannot detach ---"

# macOS nohup exits 127 without running its command when it cannot detach
# from the console, which Claude Code's Bash sandbox makes it do (Task 5's
# probe, 2026-11-20). The background start must still launch the server.
mkdir -p "$TEST_DIR/nohup-bin"
cat > "$TEST_DIR/nohup-bin/nohup" <<'EOF'
#!/bin/sh
echo "nohup: can't detach from console: Inappropriate ioctl for device" >&2
exit 127
EOF
cat > "$TEST_DIR/nohup-bin/node" <<'EOF'
#!/usr/bin/env bash
echo '{"type":"server-started","port":9,"url":"http://localhost:9/?key=stub"}'
sleep 3
EOF
chmod +x "$TEST_DIR/nohup-bin/nohup" "$TEST_DIR/nohup-bin/node"
rm -rf "$TEST_DIR/project"/*
captured=$(
  PATH="$TEST_DIR/nohup-bin:$PATH" \
    MSYSTEM="" \
    bash "$START_SCRIPT" --project-dir "$TEST_DIR/project" --background 2>/dev/null
)
start_rc=$?

if [[ "$start_rc" -eq 0 && "$captured" == *'"type":"server-started"'* ]]; then
  pass "background mode starts the server when nohup cannot detach"
else
  fail "background mode starts the server when nohup cannot detach" \
       "expected exit 0 and the server-started line, got rc=$start_rc: $captured"
fi

echo ""
echo "--- start-server.sh --detached-only ---"

# --detached-only is for a caller that must return at once, such as
# communication's show. Where start-server would auto-foreground because
# detached processes are reaped, it must refuse, name the reason, and never
# start node. An unknown argument also exits 1 before node, so the message
# is checked as well.
mkdir -p "$TEST_DIR/detached-bin" "$TEST_DIR/detached-win-bin"
cat > "$TEST_DIR/detached-bin/node" <<EOF
#!/usr/bin/env bash
echo ran >> "$TEST_DIR/detached-node-ran"
echo '{"type":"server-started","port":9,"url":"http://localhost:9/?key=stub"}'
sleep 3
EOF
chmod +x "$TEST_DIR/detached-bin/node"
make_fake_uname "$TEST_DIR/detached-win-bin"

rm -rf "$TEST_DIR/detached-project" "$TEST_DIR/detached-node-ran"
captured=$(
  PATH="$TEST_DIR/detached-bin:$PATH" \
    MSYSTEM="" CODEX_CI=1 \
    bash "$START_SCRIPT" --project-dir "$TEST_DIR/detached-project" --detached-only 2>/dev/null
)
start_rc=$?
if [[ "$start_rc" -eq 1 && "$captured" == '{"error": '*CODEX_CI* && ! -e "$TEST_DIR/detached-node-ran" ]]; then
  pass "--detached-only under CODEX_CI refuses, names CODEX_CI, and never runs node"
else
  fail "--detached-only under CODEX_CI refuses, names CODEX_CI, and never runs node" \
       "got rc=$start_rc, node ran: $([[ -e "$TEST_DIR/detached-node-ran" ]] && echo yes || echo no): $captured"
fi

rm -rf "$TEST_DIR/detached-project" "$TEST_DIR/detached-node-ran"
captured=$(
  PATH="$TEST_DIR/detached-win-bin:$TEST_DIR/detached-bin:$PATH" \
    MSYSTEM="" CODEX_CI="" \
    bash "$START_SCRIPT" --project-dir "$TEST_DIR/detached-project" --detached-only 2>/dev/null
)
start_rc=$?
if [[ "$start_rc" -eq 1 && "$captured" == '{"error": '*Windows-like* && ! -e "$TEST_DIR/detached-node-ran" ]]; then
  pass "--detached-only in a Windows-like shell refuses, names it, and never runs node"
else
  fail "--detached-only in a Windows-like shell refuses, names it, and never runs node" \
       "got rc=$start_rc, node ran: $([[ -e "$TEST_DIR/detached-node-ran" ]] && echo yes || echo no): $captured"
fi

# Only background mode writes the server's output to state/server.log.
rm -rf "$TEST_DIR/detached-project" "$TEST_DIR/detached-node-ran"
captured=$(
  PATH="$TEST_DIR/detached-bin:$PATH" \
    MSYSTEM="" CODEX_CI="" \
    bash "$START_SCRIPT" --project-dir "$TEST_DIR/detached-project" --detached-only 2>/dev/null
)
start_rc=$?
detached_log=$(find "$TEST_DIR/detached-project/.hyperpowers/brainstorm" -name server.log -print 2>/dev/null | head -1)
if [[ "$start_rc" -eq 0 && "$captured" == *'"type":"server-started"'* && -e "$TEST_DIR/detached-node-ran" && -n "$detached_log" ]] \
   && grep -q '"type":"server-started"' "$detached_log"; then
  pass "--detached-only on a plain host starts the server in background mode"
else
  fail "--detached-only on a plain host starts the server in background mode" \
       "expected exit 0, the server-started line and state/server.log, got rc=$start_rc, log '${detached_log}': $captured"
fi

echo ""
echo "--- Results: $passed passed, $failed failed ---"
if [[ $failed -gt 0 ]]; then
  exit 1
fi