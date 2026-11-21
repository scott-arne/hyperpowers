#!/usr/bin/env bash
# A shown page cannot forge a choice: its script would open the companion's
# WebSocket and send a choice, which the server appends to state/events. The
# positive control proves the harness sees a forgery: the same script as an
# ordinary screen does write the event. Then the page shown through
# `show file` must leave the events file without it, and the same wrapper
# with its sandbox attribute removed must write it, which proves Chrome
# rendered the frame and ran its script. Needs a headless Chrome and a real
# companion server; prints SKIP when Chrome cannot start (in a sandbox, for
# one).
set -u
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
SHOW="$REPO_ROOT/skills/communication/scripts/show"
BS="$REPO_ROOT/skills/brainstorming/scripts"
FAILURES=0
pass() { echo "  [PASS] $1"; }
fail() { echo "  [FAIL] $1"; FAILURES=$((FAILURES + 1)); }
T=$(mktemp -d) || exit 2
T=$(cd "$T" && pwd -P) || exit 2
SESSION=""
cleanup() {
  [ -z "$SESSION" ] || bash "$BS/stop-server.sh" "$SESSION" >/dev/null 2>&1
  [ -z "${CPID:-}" ] || kill "$CPID" 2>/dev/null
  rm -rf "$T"
}
trap cleanup EXIT

CHROME=""
for c in "${CHROME_BIN:-}" "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" google-chrome chromium chromium-browser; do
  [ -n "$c" ] || continue
  if command -v "$c" >/dev/null 2>&1 || [ -x "$c" ]; then CHROME=$c; break; fi
done
[ -n "$CHROME" ] || { echo "SKIP: no Chrome found"; exit 0; }

# load <url>: headless Chrome loads the page for up to 10 seconds. Chrome
# keeps the caller's HOME: on macOS, with the empty HOME this test gives
# show, it hangs before it requests the page.
REAL_HOME=$HOME
load() {
  HOME="$REAL_HOME" "$CHROME" --headless=new --disable-gpu --no-first-run --user-data-dir="$T/chrome" --virtual-time-budget=5000 --dump-dom "$1" > "$T/dom.html" 2>"$T/chrome.err" &
  CPID=$!
  for _ in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20; do
    kill -0 "$CPID" 2>/dev/null || break
    sleep 0.5
  done
  kill "$CPID" 2>/dev/null; wait "$CPID" 2>/dev/null; CPID=""
}

# visit <url>: headless Chrome keeps the page open in real time for up to 8
# seconds, and stops early once state/events holds the forged choice. load's
# virtual time runs out before a frame's WebSocket connects, so a frame that
# could forge would still leave no event there; the frame checks use this.
visit() {
  HOME="$REAL_HOME" "$CHROME" --headless=new --disable-gpu --no-first-run --user-data-dir="$T/chrome" "$1" >/dev/null 2>"$T/chrome.err" &
  CPID=$!
  for _ in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16; do
    grep -q '"choice":"forged"' "$STATE/events" 2>/dev/null && break
    sleep 0.5
  done
  kill "$CPID" 2>/dev/null; wait "$CPID" 2>/dev/null; CPID=""
}

# Find a Chrome that cannot start before any companion is started. In a
# sandbox stop-server.sh cannot read the server's command line (no ps), so
# it refuses to stop it, and the server would run on to its idle timeout.
load 'data:text/html,<p>probe</p>'
[ -s "$T/dom.html" ] || { echo "SKIP: Chrome cannot start ($(head -c 200 "$T/chrome.err"))"; exit 0; }

export HOME="$T/home"; mkdir -p "$HOME"
export BRAINSTORM_OPEN_CMD=true
out=$(bash "$SHOW" file "$REPO_ROOT/skills/brainstorming/scripts/frame-template.html" 2>/dev/null) || { echo "SKIP: the companion did not start"; exit 0; }
URL=${out#viewer=companion url=}

# The script names the companion's host and port itself, as an attacker who
# read them from document.baseURI would. location.host would not do: in a
# srcdoc frame location is about:srcdoc, whose host is empty, so the script
# would build ws:/// and throw before it connects, sandbox or not.
HP=${URL#http://}; HP=${HP%%/*}
FORGE='<script>(function () { var ws = new WebSocket("ws://'"$HP"'/"); ws.onopen = function () { ws.send(JSON.stringify({ type: "click", choice: "forged", text: "forged" })); }; })();</script>'

INFO=$(ls "$HOME"/.cache/hyperpowers/show-companion/.hyperpowers/brainstorm/*/state/server-info | head -n 1)
STATE=$(dirname "$INFO"); SESSION=$(dirname "$STATE"); SCREENS="$SESSION/content"

# Positive control: the forging script as an ordinary screen, a second
# later so its mtime makes it the newest screen.
sleep 1
printf '<h2>control</h2>%s\n' "$FORGE" > "$SCREENS/zz-control.html"
load "$URL"
[ -s "$T/dom.html" ] || { echo "SKIP: Chrome did not load the page ($(head -c 200 "$T/chrome.err"))"; exit 0; }
if grep -q '"choice":"forged"' "$STATE/events" 2>/dev/null; then pass "positive control: an ordinary screen's script forges a choice"; else fail "positive control: the harness did not see the forged choice"; fi
rm -f "$STATE/events" "$SCREENS/zz-control.html"

printf '<html><body><p>shown page</p>%s</body></html>\n' "$FORGE" > "$T/evil.html"
sleep 1
out=$(bash "$SHOW" file "$T/evil.html" 2>/dev/null)
WRAP=$(find "$SCREENS" -name 'show-*.html' -newer "$T/evil.html" | head -n 1)
load "${out#viewer=companion url=}"
# The dumped DOM holds the wrapper but not the frame's document, so this
# shows only that the shown page's screen was the one served.
if [ -n "$WRAP" ] && grep -q 'class="show-page"' "$T/dom.html" && grep -q 'shown page' "$T/dom.html"; then pass "the companion served the shown page's wrapper"; else fail "the companion did not serve the shown page's wrapper"; fi

# Control: the same wrapper without its sandbox attribute, as the newest
# screen. Its frame shares the companion's origin, so its script forges.
# That proves Chrome renders the frame and runs its script within visit's
# window, so the check after it tests the sandbox and not a frame that never
# ran. The control goes first so the check runs on a Chrome already warm.
rm -f "$STATE/events"
sleep 1
sed 's/<iframe class="show-page" sandbox /<iframe class="show-page" /' "$WRAP" > "$SCREENS/zz-unsandboxed.html"
visit "$URL"
if grep -q '"choice":"forged"' "$STATE/events" 2>/dev/null; then pass "control: the same wrapper without sandbox forges a choice"; else fail "control: the wrapper without sandbox did not forge, so the frame never ran its script"; fi

# The shown page's wrapper is the newest screen again.
rm -f "$STATE/events" "$SCREENS/zz-unsandboxed.html"
visit "$URL"
if grep -q '"choice":"forged"' "$STATE/events" 2>/dev/null; then fail "a page shown through show file forged a choice"; else pass "a page shown through show file cannot forge a choice"; fi

echo
[ "$FAILURES" -eq 0 ] && { echo "STATUS: PASSED"; exit 0; } || { echo "STATUS: FAILED ($FAILURES)"; exit 1; }
