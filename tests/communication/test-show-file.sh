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
if grep -qxF -- "--project-dir $HOME/.cache/hyperpowers/show-companion --open --no-owner-watch --background" "$T/start.log"; then pass "the companion starts under its own project directory with --open, --no-owner-watch and --background"; else fail "start arguments ($(cat "$T/start.log"))"; fi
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

# Under CODEX_CI start-server runs the server in the foreground unless told
# --background, and show's command substitution would wait for the server to
# exit. The stub fails there, so only a --background start gets a companion.
: > "$T/live-urls"
OUT=$(cd "$T/work" && PATH="$BIN" HOME="$HOME" SHOW_BRAINSTORM_SCRIPTS="$T/bs" CODEX_CI=1 "$BIN/bash" "$SHOW" file "$T/work/shot one.png" 2>/dev/null); RC=$?
if [ "$RC" -eq 0 ] && [ "$OUT" = "viewer=companion url=http://localhost:9/?key=stub-4" ]; then pass "under CODEX_CI the companion still starts in the background"; else fail "CODEX_CI start (rc=$RC: $OUT)"; fi

run_show "$T/work" file "$T/work/missing.png"
if [ "$RC" -eq 2 ]; then pass "a missing file is a usage error"; else fail "missing file (rc=$RC)"; fi
run_show "$T/work" file
if [ "$RC" -eq 2 ]; then pass "file without a path is a usage error"; else fail "no path (rc=$RC)"; fi

echo
[ "$FAILURES" -eq 0 ] && { echo "STATUS: PASSED"; exit 0; } || { echo "STATUS: FAILED ($FAILURES)"; exit 1; }
