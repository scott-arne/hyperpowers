#!/usr/bin/env bash
# show diff: the inline threshold, a long diff reported as paths with no
# viewer started, the stat line and one path line per changed file for every
# argument form, a configured difftool opening (and a terminal one skipped),
# no difftool for an unresolved conflict, a mode change reported like any
# other change, and the usage errors. Every viewer is a stub on a PATH
# holding only the tools show needs, so a host's own code, zed, difftool or
# companion is never reached.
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
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
# shellcheck source=tests/communication/show-fixtures.sh
. "$SCRIPT_DIR/show-fixtures.sh"
make_bin; make_stub_companion
line() { printf '%s\n' "$OUT" | sed -n "${1}p"; }
paths() { printf '%s\n' "$OUT" | sed -n 's/^path=//p'; }
gone() { printf '%s\n' "$OUT" | sed -n 's/^deleted=//p'; }
stat_line() { printf '%s\n' "$OUT" | sed -n 's/^stat=//p'; }
# nothing_started: no companion, difftool or editor ran, whatever the test
# left in their logs before.
nothing_started() {
  [ ! -e "$T/start.log" ] && [ ! -s "$T/difftool.log" ] && [ ! -s "$T/code.log" ] && [ ! -s "$T/zed.log" ]
}
: > "$T/difftool.log"; : > "$T/code.log"; : > "$T/zed.log"
make_stub code 0; make_stub zed 0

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
if [ "$RC" -eq 0 ] && [ "$(line 1)" = viewer=inline ] && printf '%s\n' "$OUT" | grep -qx -- '-gone' && nothing_started; then pass "a diff of 40 lines or fewer prints inline and starts nothing"; else fail "inline (rc=$RC)"; fi

echo "a long diff"
run_show "$R" diff "$BASE" "$HEAD1"
if [ "$RC" -eq 0 ] && [ "$(line 1)" = viewer=files ] && nothing_started; then pass "a long diff opens no viewer and starts no companion"; else fail "long diff (rc=$RC: $OUT)"; fi
if ! printf '%s\n' "$OUT" | grep -q '^@@\|^+++\|^--- '; then pass "the diff itself is not printed"; else fail "the diff was printed"; fi
case "$(stat_line)" in
  [0-9]*' files changed, '*' insertions(+), '*' deletions(-)') pass "the stat line carries git's summary with no leading space" ;;
  *) fail "stat line ($(stat_line))" ;;
esac
got=$(paths | sort | tr '\n' ' ')
if [ "$got" = "added.txt logo.bin modified.txt new name.txt " ]; then pass "every file that still exists gets a path line, binary and renamed ones included"; else fail "path lines ($got)"; fi
# A path line is something to open. A file the diff removed is not there to
# open, so it is reported as deleted= instead of as a dead path.
if [ "$(gone)" = deleted.txt ]; then pass "a deleted file gets a deleted= line, not a path= line"; else fail "deleted lines ($(gone))"; fi
if ! paths | grep -qx deleted.txt; then pass "the deleted file is not among the paths"; else fail "deleted.txt is still a path"; fi

echo "argument forms"
check_form() { # <description> <expected paths> <args...>
  local desc=$1 want=$2; shift 2
  run_show "$R" diff "$@"
  local got; got=$(paths | sort | tr '\n' ' ')
  if [ "$RC" -eq 0 ] && [ "$(line 1)" = viewer=files ] && [ "$got" = "$want" ]; then pass "$desc"; else fail "$desc (rc=$RC, paths: $got)"; fi
}
check_form "A B reads A and B" "added.txt logo.bin modified.txt new name.txt " "$BASE" "$HEAD1"
check_form "A..B reads A and B" "added.txt logo.bin modified.txt new name.txt " "$BASE..$HEAD1"
check_form "A...B reads the merge base and B" "added.txt logo.bin modified.txt new name.txt " "side...$HEAD1"
{ seq 1 30; echo changed; seq 32 60; echo staged; seq 1 45; } > "$R/modified.txt"; git -C "$R" add modified.txt
seq 200 260 >> "$R/modified.txt"
check_form "--cached reads HEAD and the index" "modified.txt " --cached
check_form "--staged is --cached" "modified.txt " --staged
check_form "one revision reads it and the working tree" "modified.txt " HEAD
check_form "no revision reads the index and the working tree" "modified.txt "
check_form "paths after -- limit the diff" "added.txt " "$BASE" "$HEAD1" -- added.txt
git -C "$R" reset -q --hard "$HEAD1"

echo "mode change"
# A viewer comparing contents alone would show tool.sh's two sides as
# identical; the path line names it like any other change.
M="$T/modes"; git init -q -b main "$M"
git -C "$M" config user.name t; git -C "$M" config user.email t@example.com
seq 1 60 > "$M/big.txt"; printf '#!/bin/sh\n' > "$M/tool.sh"
git -C "$M" add -A; git -C "$M" commit -qm base; MBASE=$(git -C "$M" rev-parse HEAD)
seq 61 120 > "$M/big.txt"; chmod +x "$M/tool.sh"; git -C "$M" add big.txt; git -C "$M" add --chmod=+x tool.sh
git -C "$M" commit -qm modes; MHEAD=$(git -C "$M" rev-parse HEAD)
run_show "$M" diff "$MBASE" "$MHEAD"
got=$(paths | sort | tr '\n' ' ')
if [ "$RC" -eq 0 ] && [ "$(line 1)" = viewer=files ] && [ "$got" = "big.txt tool.sh " ]; then pass "a mode change gets a path line like any other change"; else fail "mode change (rc=$RC, paths: $got)"; fi

echo "difftool"
git -C "$R" config diff.tool stubtool
git -C "$R" config difftool.stubtool.cmd "echo \"\$LOCAL \$REMOTE\" >> '$T/difftool.log'"
run_show "$R" diff "$BASE" "$HEAD1"
if [ "$RC" -eq 0 ] && [ "$(line 1)" = viewer=difftool ] && [ -s "$T/difftool.log" ] && [ -n "$(stat_line)" ] && [ "$(paths | wc -l | tr -d ' ')" = 4 ]; then pass "a configured difftool opens and the stat and path lines still print"; else fail "difftool (rc=$RC: $OUT)"; fi
if [ ! -s "$T/code.log" ] && [ ! -s "$T/zed.log" ] && [ ! -e "$T/start.log" ]; then pass "no editor and no companion is tried"; else fail "difftool side effects"; fi
: > "$T/difftool.log"
git -C "$R" config difftool.stubtool.cmd 'exit 1'
run_show "$R" diff "$BASE" "$HEAD1"
if [ "$RC" -eq 0 ] && [ "$(line 1)" = viewer=files ] && [ -n "$(stat_line)" ]; then pass "a difftool that fails reports the paths"; else fail "difftool failure (rc=$RC: $OUT)"; fi
git -C "$R" config diff.tool vimdiff
printf '#!/bin/sh\necho "$*" >> "%s/vim.log"\n' "$T" > "$BIN/vim"; chmod +x "$BIN/vim"
run_show "$R" diff "$BASE" "$HEAD1"
if [ "$(line 1)" = viewer=files ] && [ ! -e "$T/vim.log" ]; then pass "a terminal difftool is skipped, not run"; else fail "terminal tool (rc=$RC: $OUT)"; fi
git -C "$R" config --unset diff.tool

echo "conflict"
# Both sides rewrite every line, so the conflicted diff is well over 40 lines.
C="$T/conflict"; git init -q -b main "$C"
git -C "$C" config user.name t; git -C "$C" config user.email t@example.com
git -C "$C" config diff.tool stubtool
git -C "$C" config difftool.stubtool.cmd "echo conflict >> '$T/difftool.log'"
seq 1 60 > "$C/f.txt"; git -C "$C" add -A; git -C "$C" commit -qm base
git -C "$C" switch -q -c side; seq 101 160 > "$C/f.txt"; git -C "$C" commit -qam side
git -C "$C" switch -q main; seq 201 260 > "$C/f.txt"; git -C "$C" commit -qam main
git -C "$C" merge -q side >/dev/null 2>&1
: > "$T/difftool.log"
run_show "$C" diff
if [ "$RC" -eq 0 ] && [ "$(line 1)" = viewer=files ] && [ "$(paths)" = f.txt ] && [ ! -s "$T/difftool.log" ]; then pass "a long diff with an unresolved conflict runs no difftool and reports the path"; else fail "conflict (rc=$RC: $OUT)"; fi

echo "the report describes the diff that was classified"
# A difftool that waits holds show for as long as its window is open. The
# stat and the paths are taken before it runs, so a tree that changes while
# it is open cannot make the report describe a diff nobody saw.
D="$T/drift"; git init -q -b main "$D"
git -C "$D" config user.name t; git -C "$D" config user.email t@example.com
printf 'seed\n' > "$D/seed.txt"; git -C "$D" add -A; git -C "$D" commit -qm base
seq 1 60 > "$D/one.txt"; git -C "$D" add one.txt
cat > "$T/drift-tool.sh" <<EOF
#!/bin/sh
i=0; while [ \$i -lt 50 ]; do echo line; i=\$((i + 1)); done > "$D/sneak.txt"
git -C "$D" add sneak.txt
exit 0
EOF
chmod +x "$T/drift-tool.sh"
git -C "$D" config diff.tool stubtool
git -C "$D" config difftool.stubtool.cmd "$T/drift-tool.sh"
run_show "$D" diff --cached
got=$(paths | sort | tr '\n' ' ')
if [ "$RC" -eq 0 ] && [ "$(line 1)" = viewer=difftool ] && [ "$got" = "one.txt " ]; then pass "a difftool that changes the tree does not change the reported paths"; else fail "drift paths (rc=$RC, paths: $got)"; fi
case "$(stat_line)" in 1' file changed'*) pass "the stat describes the diff that was opened, not the tree after it" ;; *) fail "drift stat ($(stat_line))" ;; esac

echo "a failing metadata query"
# A stat or path query that fails must not leave show printing viewer=files
# with no summary and no paths and still exiting 0.
REALGIT=$(command -v git)
rm -f "$BIN/git"   # it is a symlink to the real git; writing through it would hit the binary
cat > "$BIN/git" <<EOF
#!/bin/sh
for a in "\$@"; do [ "\$a" = --shortstat ] && exit 9; done
exec "$REALGIT" "\$@"
EOF
chmod +x "$BIN/git"
run_show "$R" diff "$BASE" "$HEAD1"
if [ "$RC" -eq 1 ]; then pass "a failing stat query is a git failure, not a report with no stat"; else fail "failing stat (rc=$RC: $OUT)"; fi
ln -sf "$REALGIT" "$BIN/git"

echo "paths git allows but a line does not"
# A newline in a name would split one path over two lines. git quotes such a
# name; so does show, so the caller still reads one path per line.
N="$T/odd"; git init -q -b main "$N"
git -C "$N" config user.name t; git -C "$N" config user.email t@example.com
printf 'seed\n' > "$N/seed.txt"; git -C "$N" add -A; git -C "$N" commit -qm base
seq 1 60 > "$N/big.txt"; printf 'a\n' > "$N/$(printf 'we\nird').txt"; printf 'b\n' > "$N/pipe|name.txt"
git -C "$N" add -A
run_show "$N" diff --cached
if [ "$RC" -eq 0 ] && [ "$(printf '%s\n' "$OUT" | wc -l | tr -d ' ')" = 5 ]; then pass "every path is one line, a newline in a name included"; else fail "odd-name line count (rc=$RC: $OUT)"; fi
if printf '%s\n' "$OUT" | grep -qxF 'path="we\nird.txt"'; then pass "a name holding a newline is quoted the way git quotes it"; else fail "newline name not quoted"; fi
if printf '%s\n' "$OUT" | grep -qxF 'path=pipe|name.txt'; then pass "a name holding a pipe is reported, not swallowed by the duplicate check"; else fail "pipe name missing"; fi

echo "usage"
run_show "$R" diff --stat; if [ "$RC" -eq 2 ]; then pass "an unsupported option is a usage error"; else fail "--stat (rc=$RC)"; fi
run_show "$R" diff a b c; if [ "$RC" -eq 2 ]; then pass "more than two revisions is a usage error"; else fail "three revisions (rc=$RC)"; fi
run_show "$R" diff no-such-rev; if [ "$RC" -eq 1 ]; then pass "a revision git does not know is a git failure"; else fail "no-such-rev (rc=$RC)"; fi
run_show "$R" bogus; if [ "$RC" -eq 2 ]; then pass "an unknown form is a usage error"; else fail "bogus (rc=$RC)"; fi
run_show "$R" cleanup "$T"; if [ "$RC" -eq 2 ]; then pass "cleanup is gone and is a usage error"; else fail "cleanup (rc=$RC)"; fi

echo
[ "$FAILURES" -eq 0 ] && { echo "STATUS: PASSED"; exit 0; } || { echo "STATUS: FAILED ($FAILURES)"; exit 1; }
