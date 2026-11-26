#!/usr/bin/env bash
# render-screen.cjs: a page goes in an iframe whose sandbox grants nothing,
# with every input character escaped; an image is an <img> from /files/; an
# unknown mode is a usage error.
set -u
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
R="$REPO_ROOT/skills/communication/scripts/render-screen.cjs"
FAILURES=0
pass() { echo "  [PASS] $1"; }
fail() { echo "  [FAIL] $1"; FAILURES=$((FAILURES + 1)); }
T=$(mktemp -d) || exit 2
trap 'rm -rf "$T"' EXIT
has() { if grep -Fq -- "$2" "$1"; then pass "$3"; else fail "$3 (expected: $2)"; fi; }
hasnt() { if grep -Fq -- "$2" "$1"; then fail "$3 (did not expect: $2)"; else pass "$3"; fi; }

printf '<html><body><script>alert(1)</script><p>hi</p></body></html>\n' > "$T/page.html"
node "$R" page "$T/page.html" "$T/page-screen.html"; rc=$?
if [ "$rc" -eq 0 ]; then pass "page mode exits 0"; else fail "page mode exits 0 (rc=$rc)"; fi
has "$T/page-screen.html" '<iframe class="show-page" sandbox srcdoc="&lt;html&gt;&lt;body&gt;&lt;script&gt;alert(1)&lt;/script&gt;' "the page is escaped srcdoc in a sandboxed iframe"
hasnt "$T/page-screen.html" 'allow-scripts' "the sandbox does not allow scripts"
hasnt "$T/page-screen.html" 'allow-same-origin' "the sandbox does not allow the same origin"
hasnt "$T/page-screen.html" '<script>' "no script tag reaches the screen"

node "$R" image 'show-1-shot one.png' "$T/image-screen.html"; rc=$?
if [ "$rc" -eq 0 ]; then pass "image mode exits 0"; else fail "image mode exits 0 (rc=$rc)"; fi
has "$T/image-screen.html" '<img class="show-image" src="/files/show-1-shot%20one.png"' "the image is served from /files/ with its name encoded"

node "$R" bogus "$T/page.html" "$T/x.html" 2>/dev/null; rc=$?
if [ "$rc" -eq 2 ]; then pass "an unknown mode is a usage error"; else fail "an unknown mode is a usage error (rc=$rc)"; fi

echo
[ "$FAILURES" -eq 0 ] && { echo "STATUS: PASSED"; exit 0; } || { echo "STATUS: FAILED ($FAILURES)"; exit 1; }
