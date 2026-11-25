#!/usr/bin/env bash
# render-screen.cjs: a unified diff renders removed lines on the left and
# added lines on the right of one row, context on both sides, with every
# input character escaped; a removed line that starts with "--" stays a
# removed line; binary and renamed files get their own headings; a mode
# change and an added file's mode show under the file's heading; a non-empty
# diff with no file it can read (a conflict's combined diff) fails; a page
# goes in an iframe whose sandbox grants nothing; an image is an <img> from
# /files/.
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

cat > "$T/fixture.diff" <<'EOF'
diff --git a/a.txt b/a.txt
index 1111111..2222222 100644
--- a/a.txt
+++ b/a.txt
@@ -1,4 +1,3 @@
 keep <me>
-<b>old</b> & "q"
--- sql comment
+<i>new</i>
 tail
diff --git a/logo.png b/logo.png
index 3333333..4444444 100644
Binary files a/logo.png and b/logo.png differ
diff --git a/old.txt b/new.txt
similarity index 100%
rename from old.txt
rename to new.txt
EOF

node "$R" diff "$T/fixture.diff" "$T/diff.html"; rc=$?
if [ "$rc" -eq 0 ]; then pass "diff mode exits 0"; else fail "diff mode exits 0 (rc=$rc)"; fi
has "$T/diff.html" '<td class="ln">1</td><td class="ctx">keep &lt;me&gt;</td><td class="ln">1</td><td class="ctx">keep &lt;me&gt;</td>' "context shows on both sides, escaped"
has "$T/diff.html" '<td class="ln">2</td><td class="del">&lt;b&gt;old&lt;/b&gt; &amp; &quot;q&quot;</td><td class="ln">2</td><td class="add">&lt;i&gt;new&lt;/i&gt;</td>' "a removed line and its replacement share a row, escaped"
has "$T/diff.html" '<td class="ln">3</td><td class="del">-- sql comment</td><td class="ln"></td><td class="empty"></td>' "a removed line starting with -- stays a removed line"
has "$T/diff.html" '<td class="ln">4</td><td class="ctx">tail</td><td class="ln">3</td><td class="ctx">tail</td>' "line numbers follow each side"
has "$T/diff.html" '<h3 class="show-file">logo.png</h3>' "the binary file has a heading"
has "$T/diff.html" 'Binary file, not shown.' "a binary file is not rendered"
has "$T/diff.html" '<h3 class="show-file">old.txt -&gt; new.txt</h3>' "a rename names both paths"
hasnt "$T/diff.html" '<b>old' "no input HTML survives unescaped"

cat > "$T/mode.diff" <<'EOF'
diff --git a/tool.sh b/tool.sh
old mode 100644
new mode 100755
EOF
node "$R" diff "$T/mode.diff" "$T/mode.html"; rc=$?
if [ "$rc" -eq 0 ]; then pass "a mode-only diff exits 0"; else fail "a mode-only diff exits 0 (rc=$rc)"; fi
has "$T/mode.html" '<h3 class="show-file">tool.sh</h3>' "a mode-only file has a heading"
has "$T/mode.html" '<p class="show-mode">mode 100644 -&gt; 100755</p>' "a mode change shows under its file's heading"

cat > "$T/newexec.diff" <<'EOF'
diff --git a/run.sh b/run.sh
new file mode 100755
index 0000000..1111111
--- /dev/null
+++ b/run.sh
@@ -0,0 +1 @@
+#!/bin/sh
EOF
node "$R" diff "$T/newexec.diff" "$T/newexec.html"; rc=$?
if [ "$rc" -eq 0 ]; then pass "an added executable exits 0"; else fail "an added executable exits 0 (rc=$rc)"; fi
has "$T/newexec.html" '<h3 class="show-file">run.sh</h3>' "an added executable has a heading"
has "$T/newexec.html" '<p class="show-mode">new file mode 100755</p>' "an added file's mode shows under its heading"

# The conflict marker is assembled from parts: the heredoc fence in
# tests/hooks/test-no-heredocs-in-hooks.sh reads three '<' in a row as a
# here-string.
open_marker="<<""<<""<<""<"
printf '%s\n' 'diff --cc f.txt' 'index 32efb83,4c0d57e..0000000' '--- a/f.txt' '+++ b/f.txt' \
  '@@@ -2,3 -2,3 +2,7 @@@' '  2' "++$open_marker HEAD" ' +main5' '++=======' '+ side5' \
  '++>>>>>>> side' > "$T/cc.diff"
node "$R" diff "$T/cc.diff" "$T/cc.html" 2>/dev/null; rc=$?
if [ "$rc" -ne 0 ] && [ ! -e "$T/cc.html" ]; then pass "a non-empty diff with no file it can read fails and writes nothing"; else fail "a non-empty diff with no file it can read fails and writes nothing (rc=$rc)"; fi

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
