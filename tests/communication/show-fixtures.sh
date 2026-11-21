# shellcheck shell=bash
# Shared by the show tests: a PATH that holds only the tools show needs, so a
# host's own code, zed or curl is never found; stub viewers; and a stub of
# brainstorming's start-server.sh that creates a session directory as the
# real one does, marks its URL live for the stub curl, and prints the
# server-started line. Source it after setting T to a fresh directory.

# make_bin: fills $T/bin with links to the real tools and a stub curl that
# answers 200 for a URL listed in $T/live-urls and 000 otherwise.
make_bin() {
  local t p
  BIN="$T/bin"; mkdir -p "$BIN"
  for t in bash sh git node mktemp mkdir rm find dirname basename cat cp mv wc date sleep readlink tr sed awk grep head tail cut sort chmod ls env touch uname expr; do
    p=$(command -v "$t") || { echo "missing tool: $t" >&2; exit 2; }
    ln -sf "$p" "$BIN/$t"
  done
  cat > "$BIN/curl" <<EOF
#!/bin/sh
for a; do u=\$a; done
if grep -qxF "\$u" "$T/live-urls" 2>/dev/null; then printf 200; else printf 000; fi
EOF
  chmod +x "$BIN/curl"
}

# make_stub <name> <exit status>: a viewer stub that logs its arguments to
# $T/<name>.log and exits with the status.
make_stub() {
  printf '#!/bin/sh\nprintf "%%s\\n" "$*" >> "%s/%s.log"\nexit %s\n' "$T" "$1" "$2" > "$BIN/$1"
  chmod +x "$BIN/$1"
}

# make_stub_companion: $T/bs/start-server.sh; STUB_START_FAIL=1 makes it fail.
# Under CODEX_CI the real script runs the server in the foreground unless
# --background is passed, and then does not return while the server runs
# (Git Bash does the same); the stub fails there instead of hanging the test.
make_stub_companion() {
  mkdir -p "$T/bs"
  cat > "$T/bs/start-server.sh" <<EOF
#!/usr/bin/env bash
printf '%s\n' "\$*" >> "$T/start.log"
[ "\${STUB_START_FAIL:-0}" = 1 ] && { echo '{"error": "stub failure"}'; exit 1; }
case " \$* " in
  *" --background "*) ;;
  *) [ -n "\${CODEX_CI:-}" ] && { echo '{"error": "stub: foreground mode would not return"}'; exit 1; } ;;
esac
pd=""
while [ \$# -gt 0 ]; do case "\$1" in --project-dir) pd=\$2; shift 2 ;; *) shift ;; esac; done
n=\$(wc -l < "$T/start.log" | tr -d ' ')
s="\$pd/.hyperpowers/brainstorm/stub-\$n"; mkdir -p "\$s/content" "\$s/state"
url="http://localhost:9/?key=stub-\$n"
line="{\"type\":\"server-started\",\"url\":\"\$url\",\"screen_dir\":\"\$s/content\",\"state_dir\":\"\$s/state\"}"
printf '%s\n' "\$line" > "\$s/state/server-info"
printf '%s\n' "\$url" >> "$T/live-urls"
printf '%s\n' "\$line"
EOF
  chmod +x "$T/bs/start-server.sh"
}

# run_show <dir> <args...>: show from <dir> on the stub PATH; sets OUT and RC.
# shellcheck disable=SC2034 # OUT and RC are read by the sourcing test
run_show() {
  local d=$1; shift
  OUT=$(cd "$d" && PATH="$BIN" HOME="$HOME" SHOW_BRAINSTORM_SCRIPTS="$T/bs" "$BIN/bash" "$SHOW" "$@" 2>"$T/show.err"); RC=$?
}
