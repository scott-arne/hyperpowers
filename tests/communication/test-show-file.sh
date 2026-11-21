#!/usr/bin/env bash
# show file: an image or an HTML page goes into the display companion as a
# fresh screen; a live companion is reused, a dead one replaced; an
# unsupported type or a companion that cannot start prints viewer=none.
set -u
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
SHOW="$REPO_ROOT/skills/communication/scripts/show"
FAILURES=0
pass() { echo "  [PASS] $1"; }
fail() { echo "  [FAIL] $1"; FAILURES=$((FAILURES + 1)); }
T=$(mktemp -d) || exit 2
T=$(cd "$T" && pwd -P) || exit 2
trap 'rm -rf "$T"' EXIT
export HOME="$T/home"; mkdir -p "$HOME"
# shellcheck source=tests/communication/show-fixtures.sh
. "$SCRIPT_DIR/show-fixtures.sh"
make_bin; make_stub_companion
COMP="$HOME/.cache/hyperpowers/show-companion/.hyperpowers/brainstorm"
mkdir -p "$T/work"
printf 'PNG-BYTES' > "$T/work/shot one.png"
printf '<html><body><script>alert(1)</script></body></html>\n' > "$T/work/report.html"
printf 'notes\n' > "$T/work/notes.txt"

run_show "$T/work" file "$T/work/shot one.png"
if [ "$RC" -eq 0 ] && [ "$OUT" = "viewer=companion url=http://localhost:9/?key=stub-1" ]; then pass "an image opens in a started companion"; else fail "an image opens in a started companion (rc=$RC: $OUT)"; fi
if grep -qxF -- "--project-dir $HOME/.cache/hyperpowers/show-companion --open --no-owner-watch --detached-only" "$T/start.log"; then pass "the companion starts under its own project directory with --open, --no-owner-watch and --detached-only"; else fail "start arguments ($(cat "$T/start.log"))"; fi
img=$(find "$COMP/stub-1/content" -name 'show-*-shot_one.png' | head -n 1)
if [ -n "$img" ] && cmp -s "$img" "$T/work/shot one.png"; then pass "the image is copied into the screen directory under a safe name"; else fail "image copy ($(ls "$COMP/stub-1/content"))"; fi
screens=$(find "$COMP/stub-1/content" -name 'show-*.html' | wc -l | tr -d ' ')
if [ "$screens" = 1 ] && grep -Fq '<img class="show-image" src="/files/show-' "$COMP/stub-1/content"/show-*.html; then pass "one wrapper screen shows the image"; else fail "image screen ($screens screens)"; fi
if [ -z "$(find "$COMP/stub-1/content" -name '.show-*' -print)" ]; then pass "no partial screen is left behind"; else fail "a partial screen was left behind"; fi

run_show "$T/work" file "$T/work/report.html"
starts=$(wc -l < "$T/start.log" | tr -d ' ')
page=$(grep -l 'show-page' "$COMP/stub-1/content"/show-*.html 2>/dev/null | head -n 1)
if [ "$RC" -eq 0 ] && [ "$starts" = 1 ] && [ -n "$page" ]; then pass "a live companion is reused for the next file"; else fail "reuse (rc=$RC starts=$starts)"; fi
if [ -n "$page" ] && grep -Fq ' sandbox srcdoc="' "$page" && ! grep -Fq 'allow-scripts' "$page" && ! grep -Fq '<script>' "$page"; then pass "the page is wrapped in a sandboxed iframe"; else fail "page wrapper"; fi

: > "$T/live-urls"
run_show "$T/work" file "$T/work/shot one.png"
if [ "$RC" -eq 0 ] && [ "$OUT" = "viewer=companion url=http://localhost:9/?key=stub-2" ]; then pass "a companion that no longer answers is replaced"; else fail "dead companion replaced (rc=$RC: $OUT)"; fi

run_show "$T/work" file "$T/work/notes.txt"
if [ "$RC" -eq 3 ] && [ "$OUT" = "viewer=none" ]; then pass "an unsupported type prints viewer=none, exit 3"; else fail "unsupported type (rc=$RC: $OUT)"; fi

: > "$T/live-urls"
OUT=$(cd "$T/work" && PATH="$BIN" HOME="$HOME" SHOW_BRAINSTORM_SCRIPTS="$T/bs" STUB_START_FAIL=1 "$BIN/bash" "$SHOW" file "$T/work/shot one.png" 2>/dev/null); RC=$?
if [ "$RC" -eq 3 ] && [ "$OUT" = "viewer=none" ]; then pass "a companion that cannot start prints viewer=none, exit 3"; else fail "start failure (rc=$RC: $OUT)"; fi

# Under CODEX_CI detached processes are reaped: a --background start passes
# start-server's alive check and dies once show returns, and a foreground one
# never returns. start-server refuses --detached-only there, so show prints
# viewer=none rather than a URL nothing serves.
: > "$T/live-urls"
OUT=$(cd "$T/work" && PATH="$BIN" HOME="$HOME" SHOW_BRAINSTORM_SCRIPTS="$T/bs" CODEX_CI=1 "$BIN/bash" "$SHOW" file "$T/work/shot one.png" 2>/dev/null); RC=$?
if [ "$RC" -eq 3 ] && [ "$OUT" = "viewer=none" ]; then pass "under CODEX_CI with no live companion show prints viewer=none, exit 3"; else fail "CODEX_CI with no live companion (rc=$RC: $OUT)"; fi

# A started server that does not answer is no companion.
OUT=$(cd "$T/work" && PATH="$BIN" HOME="$HOME" SHOW_BRAINSTORM_SCRIPTS="$T/bs" STUB_START_DEAD=1 "$BIN/bash" "$SHOW" file "$T/work/shot one.png" 2>/dev/null); RC=$?
if [ "$RC" -eq 3 ] && [ "$OUT" = "viewer=none" ]; then pass "a started companion that does not answer prints viewer=none, exit 3"; else fail "started companion not answering (rc=$RC: $OUT)"; fi

# Under CODEX_CI a companion that answers (one started with --foreground in a
# persistent terminal, say) is still reused. The dead sessions are removed so
# the live one is the newest whatever the clock's resolution.
rm -rf "${COMP:?}"/*
run_show "$T/work" file "$T/work/shot one.png"
live_url=${OUT#viewer=companion url=}
before=$(wc -l < "$T/start.log" | tr -d ' ')
OUT=$(cd "$T/work" && PATH="$BIN" HOME="$HOME" SHOW_BRAINSTORM_SCRIPTS="$T/bs" CODEX_CI=1 "$BIN/bash" "$SHOW" file "$T/work/report.html" 2>/dev/null); RC=$?
after=$(wc -l < "$T/start.log" | tr -d ' ')
if [ "$RC" -eq 0 ] && [ "$OUT" = "viewer=companion url=$live_url" ] && [ "$before" = "$after" ]; then pass "under CODEX_CI a live companion is reused"; else fail "CODEX_CI reuse (rc=$RC starts $before->$after: $OUT, live $live_url)"; fi

# A newer session that no longer answers does not hide an older live one:
# every session is tried before a start, which CODEX_CI would refuse. The
# live session's server-info is dated back so the dead one is newer whatever
# the clock's resolution.
touch -t 202001010000 "$COMP/${live_url##*key=}/state/server-info"
CODEX_CI="" STUB_START_DEAD=1 bash "$T/bs/start-server.sh" --project-dir "$HOME/.cache/hyperpowers/show-companion" >/dev/null
before=$(wc -l < "$T/start.log" | tr -d ' ')
OUT=$(cd "$T/work" && PATH="$BIN" HOME="$HOME" SHOW_BRAINSTORM_SCRIPTS="$T/bs" CODEX_CI=1 "$BIN/bash" "$SHOW" file "$T/work/report.html" 2>/dev/null); RC=$?
after=$(wc -l < "$T/start.log" | tr -d ' ')
if [ "$RC" -eq 0 ] && [ "$OUT" = "viewer=companion url=$live_url" ] && [ "$before" = "$after" ]; then pass "under CODEX_CI a newer dead session does not hide an older live companion"; else fail "CODEX_CI older live companion behind a newer dead one (rc=$RC starts $before->$after: $OUT, live $live_url)"; fi

run_show "$T/work" file "$T/work/missing.png"
if [ "$RC" -eq 2 ]; then pass "a missing file is a usage error"; else fail "missing file (rc=$RC)"; fi
run_show "$T/work" file
if [ "$RC" -eq 2 ]; then pass "file without a path is a usage error"; else fail "no path (rc=$RC)"; fi

echo
[ "$FAILURES" -eq 0 ] && { echo "STATUS: PASSED"; exit 0; } || { echo "STATUS: FAILED ($FAILURES)"; exit 1; }
