#!/usr/bin/env bash
# show diff: the inline threshold, the viewer order (companion, configured
# difftool, code, zed, none), no viewer for an unresolved conflict and only
# the companion for a mode change or an added or deleted executable, editor
# files materialized from git objects for every argument form, a crafted ".."
# path refused before anything is written, the companion page's file names
# under diff.noprefix and diff.mnemonicPrefix, a modified symlink's target
# written as git stores it, cleanup and its refusals, and the age sweep. Every viewer is a stub on a PATH holding only the tools show
# needs.
set -u
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
SHOW="$REPO_ROOT/skills/communication/scripts/show"
FAILURES=0
pass() { echo "  [PASS] $1"; }
fail() { echo "  [FAIL] $1"; FAILURES=$((FAILURES + 1)); }
T=$(mktemp -d) || exit 2
T=$(cd "$T" && pwd -P) || exit 2
trap 'chmod -R u+w "$T" 2>/dev/null; rm -rf "$T"' EXIT
export HOME="$T/home"; mkdir -p "$HOME"
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
# shellcheck source=tests/communication/show-fixtures.sh
. "$SCRIPT_DIR/show-fixtures.sh"
make_bin; make_stub_companion
ROOT="$HOME/.cache/hyperpowers/show"
COMP="$HOME/.cache/hyperpowers/show-companion/.hyperpowers/brainstorm"
dirs_under_root() { find "$ROOT" -mindepth 1 -maxdepth 1 -name 'show.*' 2>/dev/null | wc -l | tr -d ' '; }
field() { printf '%s\n' "$OUT" | sed -n "1s/.*$1=\\([^ ]*\\).*/\\1/p"; }
same() { git -C "$R" show "$1" > "$T/expected" 2>/dev/null; cmp -s "$T/expected" "$2"; }

R="$T/repo"; git init -q -b main "$R"
git -C "$R" config user.name t; git -C "$R" config user.email t@example.com
seq 1 60 > "$R/modified.txt"; seq 101 130 > "$R/old name.txt"; printf 'gone\n' > "$R/deleted.txt"; printf '\000\001bin' > "$R/logo.bin"
git -C "$R" add -A; git -C "$R" commit -qm base; BASE=$(git -C "$R" rev-parse HEAD)
git -C "$R" switch -q -c side; printf 'side\n' >> "$R/modified.txt"; git -C "$R" commit -qam side; git -C "$R" switch -q main
{ seq 1 30; echo changed; seq 32 60; } > "$R/modified.txt"
git -C "$R" rm -q deleted.txt; git -C "$R" mv "old name.txt" "new name.txt"; seq 1 50 > "$R/added.txt"; printf '\000\002bin2' > "$R/logo.bin"
git -C "$R" add -A; git -C "$R" commit -qm change; HEAD1=$(git -C "$R" rev-parse HEAD)

echo "inline"
run_show "$R" diff "$BASE" "$HEAD1" -- deleted.txt
if [ "$RC" -eq 0 ] && [ "$(printf '%s\n' "$OUT" | sed -n 1p)" = viewer=inline ] && printf '%s\n' "$OUT" | grep -qx -- '-gone' && [ ! -e "$T/start.log" ]; then pass "a diff of 40 lines or fewer prints inline and starts nothing"; else fail "inline (rc=$RC)"; fi

echo "conflict"
# Both sides rewrite every line, so the conflicted diff is well over 40 lines.
C="$T/conflict"; git init -q -b main "$C"
git -C "$C" config user.name t; git -C "$C" config user.email t@example.com
seq 1 60 > "$C/f.txt"; git -C "$C" add -A; git -C "$C" commit -qm base
git -C "$C" switch -q -c side; seq 101 160 > "$C/f.txt"; git -C "$C" commit -qam side
git -C "$C" switch -q main; seq 201 260 > "$C/f.txt"; git -C "$C" commit -qam main
git -C "$C" merge -q side >/dev/null 2>&1
run_show "$C" diff
if [ "$RC" -eq 3 ] && [ "$OUT" = viewer=none ] && [ ! -e "$T/start.log" ]; then pass "a long diff with an unresolved conflict opens no viewer and starts no companion"; else fail "conflict (rc=$RC: $OUT)"; fi

echo "companion"
# Every later viewer would open too, so the companion answering proves it
# comes first.
git -C "$R" config diff.tool stubtool
git -C "$R" config difftool.stubtool.cmd "echo \"\$LOCAL \$REMOTE\" >> '$T/difftool.log'"
make_stub code 0; make_stub zed 0
run_show "$R" diff "$BASE" "$HEAD1"
key=${OUT##*key=}
if [ "$RC" -eq 0 ] && [ "$OUT" = "viewer=companion url=http://localhost:9/?key=$key" ] && [ -d "$COMP/$key/content" ]; then pass "a long diff opens in the companion first"; else fail "companion (rc=$RC: $OUT)"; fi
page=$(grep -l 'class="show-diff"' "$COMP/$key/content"/show-*.html 2>/dev/null | head -n 1)
if [ -n "$page" ] && grep -Fq '<td class="add">changed</td>' "$page"; then pass "the companion page holds the diff"; else fail "companion page ($(ls "$COMP/$key/content" 2>/dev/null))"; fi
if [ "$(dirs_under_root)" = 0 ] && [ ! -e "$T/difftool.log" ] && [ ! -e "$T/code.log" ] && [ ! -e "$T/zed.log" ]; then pass "nothing is materialized and no difftool or editor runs"; else fail "companion side effects (dirs $(dirs_under_root))"; fi
# A screen directory nothing can write to makes to_companion fail while the
# companion still answers. The EXIT trap restores write permission too, so an
# interrupted run can still be removed.
chmod a-w "$COMP/$key/content"
run_show "$R" diff "$BASE" "$HEAD1"
chmod u+w "$COMP/$key/content"
if [ "$RC" -eq 0 ] && [ "$OUT" = viewer=difftool ] && [ -s "$T/difftool.log" ]; then pass "a live companion that cannot take the screen falls through to the difftool"; else fail "companion fall-through (rc=$RC: $OUT)"; fi
rm -f "$T/difftool.log"

echo "mode change"
# One record changes only tool.sh's mode, which a viewer comparing contents
# would show as two identical files.
M="$T/modes"; git init -q -b main "$M"
git -C "$M" config user.name t; git -C "$M" config user.email t@example.com
git -C "$M" config diff.tool stubtool
git -C "$M" config difftool.stubtool.cmd "echo \"\$LOCAL \$REMOTE\" >> '$T/mode-difftool.log'"
seq 1 60 > "$M/big.txt"; printf '#!/bin/sh\n' > "$M/tool.sh"
git -C "$M" add -A; git -C "$M" commit -qm base; MBASE=$(git -C "$M" rev-parse HEAD)
seq 61 120 > "$M/big.txt"; chmod +x "$M/tool.sh"; git -C "$M" add big.txt; git -C "$M" add --chmod=+x tool.sh
git -C "$M" commit -qm modes; MHEAD=$(git -C "$M" rev-parse HEAD)
run_show "$M" diff "$MBASE" "$MHEAD"
mkey=${OUT##*key=}
if [ "$RC" -eq 0 ] && [ "$(field viewer)" = companion ] && grep -Fqs '<p class="show-mode">mode 100644 -&gt; 100755</p>' "$COMP/$mkey/content"/show-*.html; then pass "the companion page shows a mode change"; else fail "mode change in the companion (rc=$RC: $OUT)"; fi
# An added or deleted executable carries its mode on a "new file mode" or
# "deleted file mode" line, not on "old mode".
seq 121 180 > "$M/big.txt"; printf '#!/bin/sh\n' > "$M/run.sh"; chmod +x "$M/run.sh"; git -C "$M" add big.txt; git -C "$M" add --chmod=+x run.sh
git -C "$M" commit -qm add-exec; MADD=$(git -C "$M" rev-parse HEAD)
seq 181 240 > "$M/big.txt"; git -C "$M" rm -q run.sh; git -C "$M" add big.txt
git -C "$M" commit -qm del-exec; MDEL=$(git -C "$M" rev-parse HEAD)
run_show "$M" diff "$MHEAD" "$MADD"
akey=${OUT##*key=}
if [ "$RC" -eq 0 ] && [ "$(field viewer)" = companion ] && grep -Fqs '<p class="show-mode">new file mode 100755</p>' "$COMP/$akey/content"/show-*.html; then pass "the companion page shows an added executable's mode"; else fail "added executable in the companion (rc=$RC: $OUT)"; fi
run_show "$M" diff "$MADD" "$MDEL"
dkey=${OUT##*key=}
if [ "$RC" -eq 0 ] && [ "$(field viewer)" = companion ] && grep -Fqs '<p class="show-mode">deleted file mode 100755</p>' "$COMP/$dkey/content"/show-*.html; then pass "the companion page shows a deleted executable's mode"; else fail "deleted executable in the companion (rc=$RC: $OUT)"; fi
echo "diff prefixes"
# diff.noprefix and diff.mnemonicPrefix change the a/ and b/ the companion page
# reads its file names from; a binary entry has no ---/+++ lines to fall back on.
P="$T/prefixes"; git init -q -b main "$P"
git -C "$P" config user.name t; git -C "$P" config user.email t@example.com
seq 1 60 > "$P/notes.txt"; printf '\000\001bin' > "$P/picture.bin"
git -C "$P" add -A; git -C "$P" commit -qm base; PBASE=$(git -C "$P" rev-parse HEAD)
seq 61 120 > "$P/notes.txt"; printf '\000\002bin2' > "$P/picture.bin"
git -C "$P" add -A; git -C "$P" commit -qm change; PHEAD=$(git -C "$P" rev-parse HEAD)
git -C "$P" config diff.noprefix true
run_show "$P" diff "$PBASE" "$PHEAD"
pkey=${OUT##*key=}
ppage=$(ls -t "$COMP/$pkey/content"/show-*.html 2>/dev/null | head -n 1)
if [ "$RC" -eq 0 ] && [ -n "$ppage" ] && grep -Fq '<h3 class="show-file">picture.bin</h3>' "$ppage" && grep -Fq '<h3 class="show-file">notes.txt</h3>' "$ppage"; then pass "with diff.noprefix the companion page still names a binary file"; else fail "diff.noprefix page names (rc=$RC: $OUT)"; fi
git -C "$P" config --unset diff.noprefix; git -C "$P" config diff.mnemonicPrefix true
seq 121 180 > "$P/notes.txt"
run_show "$P" diff
pkey=${OUT##*key=}
ppage=$(ls -t "$COMP/$pkey/content"/show-*.html 2>/dev/null | head -n 1)
if [ "$RC" -eq 0 ] && [ -n "$ppage" ] && grep -Fq '<h3 class="show-file">notes.txt</h3>' "$ppage"; then pass "with diff.mnemonicPrefix the companion page names files without i/ or w/"; else fail "diff.mnemonicPrefix page names (rc=$RC: $OUT)"; fi
# From here on no companion answers or starts, so the later viewers are reached.
: > "$T/live-urls"; export STUB_START_FAIL=1
run_show "$M" diff "$MBASE" "$MHEAD"
if [ "$RC" -eq 3 ] && [ "$OUT" = viewer=none ] && [ ! -s "$T/mode-difftool.log" ] && [ ! -s "$T/code.log" ] && [ ! -s "$T/zed.log" ] && [ "$(dirs_under_root)" = 0 ]; then pass "with no companion a mode change opens no difftool or editor"; else fail "mode change without the companion (rc=$RC: $OUT)"; fi
run_show "$M" diff "$MHEAD" "$MADD"
if [ "$RC" -eq 3 ] && [ "$OUT" = viewer=none ] && [ ! -s "$T/mode-difftool.log" ] && [ ! -s "$T/code.log" ] && [ ! -s "$T/zed.log" ] && [ "$(dirs_under_root)" = 0 ]; then pass "with no companion an added executable opens no difftool or editor"; else fail "added executable without the companion (rc=$RC: $OUT)"; fi
run_show "$M" diff "$MADD" "$MDEL"
if [ "$RC" -eq 3 ] && [ "$OUT" = viewer=none ] && [ ! -s "$T/mode-difftool.log" ] && [ ! -s "$T/code.log" ] && [ ! -s "$T/zed.log" ] && [ "$(dirs_under_root)" = 0 ]; then pass "with no companion a deleted executable opens no difftool or editor"; else fail "deleted executable without the companion (rc=$RC: $OUT)"; fi

echo "difftool"
run_show "$R" diff "$BASE" "$HEAD1"
if [ "$RC" -eq 0 ] && [ "$OUT" = viewer=difftool ] && [ -s "$T/difftool.log" ] && [ "$(dirs_under_root)" = 0 ]; then pass "with no companion a configured difftool opens and nothing is materialized"; else fail "difftool (rc=$RC: $OUT)"; fi
git -C "$R" config difftool.stubtool.cmd 'exit 1'
run_show "$R" diff "$BASE" "$HEAD1"
if [ "$RC" -eq 0 ] && [ "$(field viewer)" = code ]; then pass "a difftool that fails falls through to code"; else fail "difftool failure (rc=$RC: $OUT)"; fi
run_show "$R" cleanup "$(field cleanup)"
git -C "$R" config diff.tool vimdiff
printf '#!/bin/sh\necho "$*" >> "%s/vim.log"\n' "$T" > "$BIN/vim"; chmod +x "$BIN/vim"
run_show "$R" diff "$BASE" "$HEAD1"
if [ "$(field viewer)" = code ] && [ ! -e "$T/vim.log" ]; then pass "a terminal difftool is skipped, not run"; else fail "terminal tool (rc=$RC: $OUT)"; fi
run_show "$R" cleanup "$(field cleanup)"
git -C "$R" config --unset diff.tool

echo "code and the materialized sides"
: > "$T/code.log"
run_show "$R" diff "$BASE" "$HEAD1"
D=$(field cleanup)
if [ "$RC" -eq 0 ] && [ "$(field viewer)" = code ] && [ "$(field binary)" = 1 ] && printf '%s\n' "$OUT" | grep -qx 'binary-path=logo.bin'; then pass "code opens and the binary file is named, not opened"; else fail "code line (rc=$RC: $OUT)"; fi
if [ "$(wc -l < "$T/code.log" | tr -d ' ')" = 4 ] && grep -qxF -- "--diff $D/old/modified.txt $D/new/modified.txt" "$T/code.log"; then pass "code gets one --diff per text file"; else fail "code calls ($(cat "$T/code.log"))"; fi
if same "$BASE:modified.txt" "$D/old/modified.txt" && same "$HEAD1:modified.txt" "$D/new/modified.txt"; then pass "a modified file's sides come from the two commits"; else fail "modified sides"; fi
if [ ! -s "$D/old/added.txt" ] && same "$HEAD1:added.txt" "$D/new/added.txt"; then pass "an added file's old side is empty"; else fail "added sides"; fi
if same "$BASE:deleted.txt" "$D/old/deleted.txt" && [ ! -s "$D/new/deleted.txt" ]; then pass "a deleted file's new side is empty"; else fail "deleted sides"; fi
if same "$BASE:old name.txt" "$D/old/old name.txt" && same "$HEAD1:new name.txt" "$D/new/new name.txt"; then pass "a rename pairs the old and new paths"; else fail "rename sides"; fi
if [ ! -e "$D/old/logo.bin" ] && [ ! -e "$D/new/logo.bin" ] && [ -f "$D/.show-materialized" ]; then pass "no binary side is written and the marker is present"; else fail "binary and marker"; fi
if [ -d "$D" ]; then pass "the files outlive an editor that returned at once"; else fail "the directory was removed"; fi
run_show "$R" cleanup "$D"

echo "argument forms"
check_form() { # <description> <old spec> <new spec or WORKTREE> <args...>
  local desc=$1 old=$2 new=$3; shift 3
  run_show "$R" diff "$@"
  local d; d=$(field cleanup)
  local ok=1
  same "$old:modified.txt" "$d/old/modified.txt" || ok=0
  if [ "$new" = WORKTREE ]; then cmp -s "$R/modified.txt" "$d/new/modified.txt" || ok=0; else same "$new:modified.txt" "$d/new/modified.txt" || ok=0; fi
  if [ "$ok" = 1 ]; then pass "$desc"; else fail "$desc (rc=$RC: $OUT)"; fi
  [ -z "$d" ] || run_show "$R" cleanup "$d"
}
check_form "A..B reads A and B" "$BASE" "$HEAD1" "$BASE..$HEAD1"
check_form "A...B reads the merge base and B" "$BASE" "$HEAD1" "side...$HEAD1"
{ seq 1 30; echo changed; seq 32 60; echo staged; seq 1 45; } > "$R/modified.txt"; git -C "$R" add modified.txt
seq 200 260 >> "$R/modified.txt"
check_form "--cached reads HEAD and the index" "$HEAD1" ":0" --cached
check_form "--staged is --cached" "$HEAD1" ":0" --staged
check_form "one revision reads it and the working tree" "$HEAD1" WORKTREE HEAD
git -C "$R" show :modified.txt > "$T/index-copy"
run_show "$R" diff
d=$(field cleanup)
if [ "$RC" -eq 0 ] && cmp -s "$T/index-copy" "$d/old/modified.txt" && cmp -s "$R/modified.txt" "$d/new/modified.txt"; then pass "no revision reads the index and the working tree"; else fail "index vs worktree (rc=$RC: $OUT)"; fi
[ -z "$d" ] || run_show "$R" cleanup "$d"
git -C "$R" reset -q --hard "$HEAD1"

echo "symlink"
# A modified symbolic link reaches the editors (its mode does not change), and
# its working-tree side is the link's target, written as git stores it: with
# no trailing newline.
S="$T/symlink"; git init -q -b main "$S"
git -C "$S" config user.name t; git -C "$S" config user.email t@example.com
seq 1 60 > "$S/big.txt"; ln -s target-one "$S/link"
git -C "$S" add -A; git -C "$S" commit -qm base
seq 61 120 > "$S/big.txt"; rm "$S/link"; ln -s target-two "$S/link"
run_show "$S" diff HEAD
d=$(field cleanup)
printf 'target-two' > "$T/link-expected"
if [ "$RC" -eq 0 ] && [ "$(field viewer)" = code ] && cmp -s "$T/link-expected" "$d/new/link" && printf 'target-one' | cmp -s - "$d/old/link"; then pass "a modified symlink's working-tree side is its target with no trailing newline"; else fail "symlink sides (rc=$RC: $OUT)"; fi
[ -z "$d" ] || run_show "$S" cleanup "$d"

echo "zed and none"
make_stub code 1; make_stub zed 0
run_show "$R" diff "$BASE" "$HEAD1"
if [ "$RC" -eq 0 ] && [ "$(field viewer)" = zed ]; then pass "zed opens when code fails"; else fail "zed (rc=$RC: $OUT)"; fi
run_show "$R" cleanup "$(field cleanup)"
make_stub zed 1
run_show "$R" diff "$BASE" "$HEAD1"
if [ "$RC" -eq 3 ] && [ "$OUT" = viewer=none ] && [ "$(dirs_under_root)" = 0 ]; then pass "no viewer prints viewer=none, exit 3, and the unused files are removed"; else fail "none (rc=$RC: $OUT, dirs $(dirs_under_root))"; fi

echo "crafted paths"
# git mktree takes a tree entry named "..", which only git fsck flags. Six of
# them lead from a side's old/ or new/ directory up to $T, so the added file
# ../../../../../../outside/sentinel lands on $T/outside/sentinel.
X="$T/crafted"; git init -q -b main "$X"
git -C "$X" config user.name t; git -C "$X" config user.email t@example.com
seq 1 60 > "$X/big.txt"; git -C "$X" add -A; git -C "$X" commit -qm base; XBASE=$(git -C "$X" rev-parse HEAD)
xt=$(printf 'evil\n' | git -C "$X" hash-object -w --stdin)
xt=$(printf '100644 blob %s\tsentinel\n' "$xt" | git -C "$X" mktree)
xt=$(printf '040000 tree %s\toutside\n' "$xt" | git -C "$X" mktree)
for _ in 1 2 3 4 5; do xt=$(printf '040000 tree %s\t..\n' "$xt" | git -C "$X" mktree); done
xb=$(seq 61 120 | git -C "$X" hash-object -w --stdin)
xt=$(printf '040000 tree %s\t..\n100644 blob %s\tbig.txt\n' "$xt" "$xb" | git -C "$X" mktree)
XHEAD=$(git -C "$X" commit-tree "$xt" -p "$XBASE" -m crafted)
mkdir -p "$T/outside"; printf 'keep me\n' > "$T/outside/sentinel"; cp "$T/outside/sentinel" "$T/sentinel.copy"
make_stub code 0; : > "$T/code.log"
list_outside() { find "$T" \( -path "$ROOT" -o -path "$T/before.list" -o -path "$T/after.list" \) -prune -o -print > "$T/$1.list"; sort -o "$T/$1.list" "$T/$1.list"; }
list_outside before
run_show "$X" diff "$XBASE" "$XHEAD"
list_outside after
if cmp -s "$T/sentinel.copy" "$T/outside/sentinel" && cmp -s "$T/before.list" "$T/after.list"; then pass "a crafted .. path changes no file outside the show root and creates none"; else fail "crafted path escaped ($(wc -c < "$T/outside/sentinel" 2>/dev/null) sentinel bytes)"; fi
if [ "$RC" -eq 3 ] && [ "$OUT" = viewer=none ] && [ ! -s "$T/code.log" ] && [ "$(dirs_under_root)" = 0 ] && grep -Fq "show: refused: path ../../../../../../outside/sentinel " "$T/show.err"; then pass "a crafted .. path is refused by name and opens no viewer"; else fail "crafted path (rc=$RC: $OUT, dirs $(dirs_under_root))"; fi

echo "cleanup refusals"
make_stub code 0
run_show "$R" diff "$BASE" "$HEAD1"; KEEP=$(field cleanup)
mkdir -p "$T/elsewhere/show.x"; : > "$T/elsewhere/show.x/.show-materialized"
mkdir -p "$ROOT/show.nomark"
ln -s "$KEEP" "$ROOT/show.link"
for target in "$T/elsewhere/show.x" "$ROOT" "$HOME/.cache/hyperpowers" "$ROOT/show.link" "$ROOT/show.link/" "$ROOT/show.nomark" "$KEEP/.."; do
  run_show "$R" cleanup "$target"
  if [ "$RC" -eq 4 ] && [ -e "$target" ]; then pass "cleanup refuses $target"; else fail "cleanup refuses $target (rc=$RC)"; fi
done
if [ -d "$KEEP" ] && [ -f "$KEEP/.show-materialized" ]; then pass "the link's target survives"; else fail "the link's target was touched"; fi
run_show "$R" cleanup "$KEEP"
if [ "$RC" -eq 0 ] && [ ! -e "$KEEP" ]; then pass "cleanup removes a directory show created"; else fail "cleanup (rc=$RC)"; fi
rm -f "$ROOT/show.link"; rmdir "$ROOT/show.nomark"

echo "age sweep"
for n in old new oldnomark; do mkdir -p "$ROOT/show.$n"; done
: > "$ROOT/show.old/.show-materialized"; : > "$ROOT/show.new/.show-materialized"
node -e 'const fs = require("fs"); const t = Date.now() / 1000 - 2 * 86400; for (const p of process.argv.slice(1)) fs.utimesSync(p, t, t);' "$ROOT/show.old" "$ROOT/show.oldnomark"
run_show "$R" diff "$BASE" "$HEAD1" -- deleted.txt
if [ ! -e "$ROOT/show.old" ] && [ -d "$ROOT/show.new" ] && [ -d "$ROOT/show.oldnomark" ] && grep -q refused "$T/show.err"; then pass "the next call removes its own directories older than a day and refuses an unmarked one"; else fail "sweep ($(ls "$ROOT"))"; fi

echo "usage"
run_show "$R" diff --stat; if [ "$RC" -eq 2 ]; then pass "an unsupported option is a usage error"; else fail "--stat (rc=$RC)"; fi
run_show "$R" diff no-such-rev; if [ "$RC" -eq 1 ]; then pass "a revision git does not know is a git failure"; else fail "no-such-rev (rc=$RC)"; fi
run_show "$R" bogus; if [ "$RC" -eq 2 ]; then pass "an unknown form is a usage error"; else fail "bogus (rc=$RC)"; fi
run_show "$R" cleanup; if [ "$RC" -eq 2 ]; then pass "cleanup without a directory is a usage error"; else fail "cleanup no arg (rc=$RC)"; fi

echo
[ "$FAILURES" -eq 0 ] && { echo "STATUS: PASSED"; exit 0; } || { echo "STATUS: FAILED ($FAILURES)"; exit 1; }
