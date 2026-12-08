#!/usr/bin/env bash
# run-quick: the per-task check. Runs an always-run set plus the suites that
# tests/quick-map.tsv selects for the changed paths. The full offline set
# (tests/run-offline.sh) stays the check at finish.
# Design: docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md
# (Part 2).
#
# Usage: run-quick.sh [--list] [--root DIR] [--map FILE] [--paths-from FILE]
#                     [<base>..<head>]
#   --list          print the selected suites, one per line, and run nothing
#   --root DIR      the repository to work in (default: the one holding this
#                   script)
#   --map FILE      the map to read (default: tests/quick-map.tsv under the
#                   root)
#   --paths-from FILE  take the changed paths from FILE, one per line, and
#                   ask git nothing; the map's own test uses it to put every
#                   tracked path through the rules
#   <base>..<head>  the commits to compare. With no range, the merge base with
#                   main is compared to the working tree, so committed and
#                   uncommitted changes both count. A new file counts once it
#                   is staged, because git diff does not list untracked files.
#
# The map holds one rule per line: a glob, a tab, and one or more suites
# separated by spaces. Lines starting with # and blank lines are ignored. A
# glob is a bash case pattern matched against the whole repository-relative
# path, so * also matches "/": skills/* covers every file under skills/. A
# path that matches several rules selects the union of their suites. A renamed
# file counts under its old and its new path, a deleted file under its path.
#
# Every doubt selects the full offline set: a changed path no rule matches, a
# map line that does not parse, a suite name that is not a file, or a range
# git cannot resolve. --list then prints the one line tests/run-offline.sh,
# and the reason goes to stderr. An empty diff selects the always-run set.
#
# exit: 0 every suite passed, or --list | 1 a suite failed | 2 usage
set -u

# The always-run set: shell lint, frontmatter, packaging and the size test.
ALWAYS='tests/shell-lint/test-lint-shell.sh
tests/packaging/test-skill-frontmatter.sh
tests/packaging/test-package-skill.sh
tests/packaging/test-no-orphan-skill-files.sh
tests/skill-size/test-skill-size.sh'
FULL=tests/run-offline.sh

usage() {
  echo 'usage: run-quick.sh [--list] [--root DIR] [--map FILE] [--paths-from FILE] [<base>..<head>]' >&2
  exit 2
}

list=0
root=""
map=""
paths_from=""
range=""
have_range=0
while [ $# -gt 0 ]; do
  case "$1" in
    --list) list=1; shift ;;
    --root) [ $# -ge 2 ] || usage; root=$2; shift 2 ;;
    --map) [ $# -ge 2 ] || usage; map=$2; shift 2 ;;
    --paths-from) [ $# -ge 2 ] || usage; paths_from=$2; shift 2 ;;
    -*) usage ;;
    *) [ "$have_range" -eq 0 ] || usage; range=$1; have_range=1; shift ;;
  esac
done

[ -z "$paths_from" ] || [ "$have_range" -eq 0 ] || usage
# A relative --map or --paths-from is read from where the caller stood, not
# from the root.
case "$map" in '' | /*) ;; *) map="$PWD/$map" ;; esac
case "$paths_from" in '' | /*) ;; *) paths_from="$PWD/$paths_from" ;; esac
[ -n "$root" ] || root="$(dirname "$0")/.."
cd "$root" || { echo "run-quick: cannot enter $root" >&2; exit 2; }
[ -n "$map" ] || map=tests/quick-map.tsv

# A function that meets a doubt prints the reason on stdout and returns 1, so
# the caller's command substitution holds either the answer or the reason.
doubt() { printf '%s\n' "$1"; }

# changed_paths: print each changed path, one per line, or a doubt. Every
# field after the status letter is a path, which is how a rename counts under
# both names.
changed_paths() {
  local base head status
  if [ -n "$paths_from" ]; then
    [ -f "$paths_from" ] || { doubt "no path list at $paths_from"; return 1; }
    cat "$paths_from"
    return 0
  fi
  if [ "$have_range" -eq 1 ]; then
    case "$range" in
      *..*) base=${range%%..*}; head=${range#*..} ;;
      *) doubt "range $range is not <base>..<head>"; return 1 ;;
    esac
    git rev-parse -q --verify "$base^{commit}" > /dev/null 2>&1 \
      || { doubt "git cannot resolve $base"; return 1; }
    git rev-parse -q --verify "$head^{commit}" > /dev/null 2>&1 \
      || { doubt "git cannot resolve $head"; return 1; }
    status=$(git -c core.quotepath=off diff --name-status -M "$base" "$head" -- 2> /dev/null) \
      || { doubt "git diff $range failed"; return 1; }
  else
    base=$(git merge-base main HEAD 2> /dev/null) \
      || { doubt "no merge base with main"; return 1; }
    status=$(git -c core.quotepath=off diff --name-status -M "$base" -- 2> /dev/null) \
      || { doubt "git diff against the merge base failed"; return 1; }
  fi
  printf '%s\n' "$status" | awk -F '\t' 'NF >= 2 { for (i = 2; i <= NF; i++) print $i }'
}

# read_map: fill globs[] and suites[] from the map, or print a doubt.
rules=0
globs=()
suites=()
read_map() {
  local line glob rest suite tab
  tab=$(printf '\t')
  [ -f "$map" ] || { doubt "no map at $map"; return 1; }
  while IFS= read -r line || [ -n "$line" ]; do
    case "$line" in '#'*) continue ;; esac
    case "$line" in *[![:space:]]*) ;; *) continue ;; esac
    case "$line" in
      *"$tab"*) ;;
      *) doubt "map line does not parse (no tab): $line"; return 1 ;;
    esac
    glob=${line%%"$tab"*}
    rest=${line#*"$tab"}
    case "$rest" in
      *"$tab"*) doubt "map line does not parse (more than one tab): $line"; return 1 ;;
    esac
    [ -n "$glob" ] || { doubt "map line does not parse (no glob): $line"; return 1; }
    case "$rest" in
      *[![:space:]]*) ;;
      *) doubt "map line does not parse (no suite): $line"; return 1 ;;
    esac
    set -f
    for suite in $rest; do
      if [ ! -f "$suite" ]; then
        set +f
        doubt "map names $suite, which is not a file"
        return 1
      fi
    done
    set +f
    globs[rules]=$glob
    suites[rules]=$rest
    rules=$((rules + 1))
  done < "$map"
}

# select_suites: print the always-run set and what the rules add, sorted and
# without repeats, or print a doubt.
select_suites() {
  local suite path paths picked i hit
  while IFS= read -r suite; do
    [ -f "$suite" ] || { doubt "always-run suite $suite is not a file"; return 1; }
  done < <(printf '%s\n' "$ALWAYS")
  paths=$(changed_paths) || { printf '%s\n' "$paths"; return 1; }
  read_map || return 1
  picked=$ALWAYS
  while IFS= read -r path; do
    [ -n "$path" ] || continue
    hit=0
    i=0
    while [ "$i" -lt "$rules" ]; do
      # shellcheck disable=SC2254 # the map's glob is a pattern by design
      case "$path" in
        ${globs[$i]})
          hit=1
          picked="$picked ${suites[$i]}"
          ;;
      esac
      i=$((i + 1))
    done
    [ "$hit" -eq 1 ] || { doubt "no rule matches $path"; return 1; }
  done < <(printf '%s\n' "$paths")
  printf '%s\n' "$picked" | tr ' ' '\n' | grep -v '^$' | LC_ALL=C sort -u
}

# Checked before the selection is acted on, so a bad value never lets the
# full offline set start either. --list runs nothing and ignores it. A value
# with a leading zero (0, 00, 05) is refused: only [1-9][0-9]* is a job count.
# A value longer than 9 digits is refused too: past bash's integer range it
# would wrap in an arithmetic comparison.
jobs=${RUN_QUICK_JOBS:-4}
if [ "$list" -eq 0 ]; then
  case "$jobs" in
    '' | *[!0-9]* | 0* | ??????????*) echo "run-quick: RUN_QUICK_JOBS must be a positive integer" >&2; exit 2 ;;
  esac
fi

# Suites that run longer than this many seconds are named on stderr, so a
# suite that has grown slow shows up before it makes the check unusable.
slow_secs=${RUN_QUICK_SLOW_SECS-300}
if [ "$list" -eq 0 ]; then
  case "$slow_secs" in
    '' | *[!0-9]* | 0* | ??????????*) echo "run-quick: RUN_QUICK_SLOW_SECS must be a positive integer" >&2; exit 2 ;;
  esac
fi

if ! selected=$(select_suites); then
  echo "run-quick: full offline set: $selected" >&2
  if [ "$list" -eq 1 ]; then
    echo "$FULL"
    exit 0
  fi
  exec bash "$FULL"
fi

if [ "$list" -eq 1 ]; then
  printf '%s\n' "$selected"
  exit 0
fi

# Logs go to $OUT, or to a fresh temporary directory that is removed when
# every suite passed and kept, and named, when one failed.
made_out=0
if [ -z "${OUT:-}" ]; then
  OUT=$(mktemp -d "${TMPDIR:-/tmp}/quick-logs.XXXXXX") || { echo "run-quick: no log directory" >&2; exit 2; }
  made_out=1
fi
mkdir -p "$OUT" || { echo "run-quick: no log directory" >&2; exit 2; }
resolved=$(cd "$OUT" && pwd -P) || { echo "run-quick: cannot resolve $OUT" >&2; exit 2; }
OUT=$resolved

# One record per suite, "<exit status> <seconds>", read below. xargs's own
# status is not used, so a suite that dies without a record reads as failed.
# A record left in a reused $OUT by an earlier run is removed first, or it
# would read as this run's result.
while IFS= read -r suite; do
  name=$(printf '%s' "$suite" | tr '/' '_')
  rm -f "$OUT/$name.rc" || { echo "run-quick: cannot remove $OUT/$name.rc" >&2; exit 2; }
  [ ! -e "$OUT/$name.rc" ] || { echo "run-quick: cannot remove $OUT/$name.rc" >&2; exit 2; }
done < <(printf '%s\n' "$selected")
# A suite an earlier run selected and this one does not would leave its log
# and record beside this run's, read as part of it.
for f in "$OUT"/tests_*.log "$OUT"/tests_*.rc; do
  [ -e "$f" ] || continue
  rm -f "$f" || { echo "run-quick: cannot remove $f" >&2; exit 2; }
done
# A suite is run by its name: package.json is `npm test` in its directory, a
# JavaScript file runs under node, and anything else under bash.
# shellcheck disable=SC2016 # the script is expanded by the inner bash
printf '%s\n' "$selected" | xargs -P "$jobs" -I{} bash -c '
  name=$(printf "%s" "$1" | tr "/" "_")
  start=$(date +%s)
  case "$1" in
    package.json | */package.json) (cd "$(dirname "$1")" && npm test) > "$2/$name.log" 2>&1 ;;
    *.mjs | *.cjs | *.js) node "$1" > "$2/$name.log" 2>&1 ;;
    *) bash "$1" > "$2/$name.log" 2>&1 ;;
  esac
  rc=$?
  echo "$rc $(($(date +%s) - start))" > "$2/$name.rc"
' _ {} "$OUT"

total=0
failed=0
while IFS= read -r suite; do
  name=$(printf '%s' "$suite" | tr '/' '_')
  total=$((total + 1))
  rc=missing
  secs='?'
  [ -f "$OUT/$name.rc" ] && read -r rc secs < "$OUT/$name.rc"
  case "$secs" in
    '' | *[!0-9]*) ;;
    *) [ "$secs" -le "$slow_secs" ] || echo "run-quick: slow suite $suite (${secs}s)" >&2 ;;
  esac
  if [ "$rc" = 0 ]; then
    echo "PASS $suite (${secs}s)"
  else
    echo "FAIL $suite (exit $rc, ${secs}s, log: $OUT/$name.log)"
    failed=$((failed + 1))
  fi
done < <(printf '%s\n' "$selected")

if [ "$failed" -gt 0 ]; then
  echo "run-quick: $total suites, $failed failed (logs: $OUT)"
  exit 1
fi
echo "run-quick: $total suites, 0 failed"
if [ "$made_out" -eq 1 ]; then
  case "$OUT" in '' | /) ;; *) rm -rf "${OUT:?}" ;; esac
fi
exit 0
