#!/usr/bin/env bash
# A shown page cannot forge a choice: its script would open the companion's
# WebSocket and send a choice, which the server appends to state/events. The
# positive control proves the harness sees a forgery: the same script as an
# ordinary screen does write the event. Then the page shown through
# `show file` must leave the events file without it, and the same wrapper
# with its sandbox attribute removed must write it, which proves Chrome runs
# such a frame's script within the time allowed. The shown page also loads
# an image from a marker listener on another port: a sandboxed frame runs no
# script but still loads images, so the request proves that frame rendered
# in that visit, and its absence fails the test rather than passing it.
# Needs a headless Chrome and a real companion server; prints SKIP when
# Chrome cannot start (in a sandbox, for one).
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
  [ -z "${MPID:-}" ] || kill "$MPID" 2>/dev/null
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

# visit <url> <marker path>: headless Chrome keeps the page open in real
# time for up to 8 seconds, and stops early once state/events holds the
# forged choice and the marker listener has seen the path. load's virtual
# time runs out before a frame's WebSocket connects, so a frame that could
# forge would still leave no event there; the frame checks use this.
# Headless Chrome given only a URL runs until it is stopped, so an exit of
# its own fails the test: the page may never have run.
# MARK_AT is the half-second check at which the marker first appeared and
# ALIVE_TO the last check that found Chrome running. When the loop runs to
# its end, its last sleep is followed by one more liveness check, counted as
# check 17, so a Chrome that died in that sleep fails and one that lived
# through it is credited with it. VISIT_FAILED is yes after a visit whose
# Chrome exited, so a caller does not report a pass on that visit.
visit() {
  local exited="" broke="" st i=0
  MARK_AT=""; ALIVE_TO=0; VISIT_FAILED=""
  : > "$T/marker.log"
  HOME="$REAL_HOME" "$CHROME" --headless=new --disable-gpu --no-first-run --user-data-dir="$T/chrome" "$1" >/dev/null 2>"$T/chrome.err" &
  CPID=$!
  for _ in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16; do
    i=$((i + 1))
    kill -0 "$CPID" 2>/dev/null || { exited=yes; break; }
    ALIVE_TO=$i
    if [ -z "$MARK_AT" ] && grep -qxF "$2" "$T/marker.log"; then MARK_AT=$i; fi
    grep -q '"choice":"forged"' "$STATE/events" 2>/dev/null && [ -n "$MARK_AT" ] && { broke=yes; break; }
    sleep 0.5
  done
  if [ -z "$exited" ] && [ -z "$broke" ]; then
    if kill -0 "$CPID" 2>/dev/null; then ALIVE_TO=$((i + 1)); else exited=yes; fi
  fi
  if [ -n "$exited" ]; then
    wait "$CPID"; st=$?
    VISIT_FAILED=yes
    fail "Chrome exited on its own (status $st) during the visit for $2 ($(head -c 200 "$T/chrome.err"))"
  else
    kill "$CPID" 2>/dev/null; wait "$CPID" 2>/dev/null
  fi
  CPID=""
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

# The marker listener records each request path. It answers no-store, so a
# later visit cannot take the image from Chrome's cache without a request.
node -e '
const http = require("http"), fs = require("fs");
const [log, portFile] = process.argv.slice(1);
const gif = Buffer.from("R0lGODlhAQABAIAAAAAAAP///yH5BAEAAAAALAAAAAABAAEAAAIBRAA7", "base64");
const server = http.createServer((req, res) => {
  fs.appendFileSync(log, req.url + "\n");
  res.writeHead(200, { "Content-Type": "image/gif", "Cache-Control": "no-store" });
  res.end(gif);
});
server.listen(0, "127.0.0.1", () => fs.writeFileSync(portFile, String(server.address().port)));
' "$T/marker.log" "$T/marker.port" 2>"$T/marker.err" &
MPID=$!
for _ in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20; do
  [ -s "$T/marker.port" ] && break
  sleep 0.25
done
MPORT=$(cat "$T/marker.port" 2>/dev/null)
[ -n "$MPORT" ] || { fail "the marker listener did not start ($(head -c 200 "$T/marker.err"))"; echo; echo "STATUS: FAILED ($FAILURES)"; exit 1; }

# Positive control: the forging script as an ordinary screen, a second
# later so its mtime makes it the newest screen.
sleep 1
printf '<h2>control</h2>%s\n' "$FORGE" > "$SCREENS/zz-control.html"
load "$URL"
[ -s "$T/dom.html" ] || { echo "SKIP: Chrome did not load the page ($(head -c 200 "$T/chrome.err"))"; exit 0; }
if grep -q '"choice":"forged"' "$STATE/events" 2>/dev/null; then pass "positive control: an ordinary screen's script forges a choice"; else fail "positive control: the harness did not see the forged choice"; fi
rm -f "$STATE/events" "$SCREENS/zz-control.html"

printf '<html><body><p>shown page</p><img src="http://127.0.0.1:%s/marker-shown.gif" alt="">%s</body></html>\n' "$MPORT" "$FORGE" > "$T/evil.html"
sleep 1
out=$(bash "$SHOW" file "$T/evil.html" 2>/dev/null)
WRAP=$(find "$SCREENS" -name 'show-*.html' -newer "$T/evil.html" | head -n 1)
load "${out#viewer=companion url=}"
# The dumped DOM holds the wrapper but not the frame's document, so this
# shows only that the shown page's screen was the one served.
if [ -n "$WRAP" ] && grep -q 'class="show-page"' "$T/dom.html" && grep -q 'shown page' "$T/dom.html"; then pass "the companion served the shown page's wrapper"; else fail "the companion did not serve the shown page's wrapper"; fi

# Control: the same wrapper without its sandbox attribute, as the newest
# screen, its marker renamed so the request names this copy. Its frame
# shares the companion's origin, so its script forges. That proves Chrome
# renders the frame and runs its script within visit's window, so the check
# after it tests the sandbox and not a frame that never ran. The control
# goes first so the check runs on a Chrome already warm.
rm -f "$STATE/events"
sleep 1
sed -e 's/<iframe class="show-page" sandbox /<iframe class="show-page" /' -e 's/marker-shown/marker-control/' "$WRAP" > "$SCREENS/zz-unsandboxed.html"
visit "$URL" /marker-control.gif
if grep -qxF /marker-control.gif "$T/marker.log"; then pass "control: the wrapper without sandbox rendered its frame (marker requested)"; else fail "control: the wrapper without sandbox never requested its marker, so its frame did not render"; fi
if grep -q '"choice":"forged"' "$STATE/events" 2>/dev/null; then pass "control: the same wrapper without sandbox forges a choice"; else fail "control: the wrapper without sandbox did not forge, so the frame never ran its script"; fi

# The shown page's wrapper is the newest screen again. No forged choice
# counts only when its frame rendered in this visit.
rm -f "$STATE/events" "$SCREENS/zz-unsandboxed.html"
visit "$URL" /marker-shown.gif
# The frame must stay open at least two seconds (four checks) after its
# marker arrived: a frame closed the moment it rendered could not have
# forged in time, and its silence would prove nothing.
if [ -n "$VISIT_FAILED" ]; then
  fail "the visit for the shown page failed, so the frame's lifetime and its silence prove nothing"
elif ! grep -qxF /marker-shown.gif "$T/marker.log"; then
  fail "the shown page's frame never requested its marker, so the absence of a forged choice proves nothing"
elif [ -z "$MARK_AT" ] || [ $((ALIVE_TO - MARK_AT)) -lt 4 ]; then
  fail "the shown page's frame was open for $((ALIVE_TO - ${MARK_AT:-ALIVE_TO})) checks after its marker, under the four that show it cannot forge"
elif grep -q '"choice":"forged"' "$STATE/events" 2>/dev/null; then
  fail "a page shown through show file forged a choice"
else
  pass "a page shown through show file rendered (marker requested), stayed open two seconds, and cannot forge a choice"
fi

echo
[ "$FAILURES" -eq 0 ] && { echo "STATUS: PASSED"; exit 0; } || { echo "STATUS: FAILED ($FAILURES)"; exit 1; }
