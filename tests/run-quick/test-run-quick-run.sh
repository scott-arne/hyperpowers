#!/usr/bin/env bash
# Proves the execution mode of tests/run-quick.sh: the selected suites run in
# parallel, each gets one PASS or FAIL line, a failure keeps its log and names
# the log directory, and the exit status is non-zero when any suite failed.
# The suites are stubs in a fixture repository; nothing of this repository's
# own suites is run.
#
# Fixture files are written with printf (heredocs under tests/ can deadlock
# on small macOS pipes).

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
QUICK="$REPO_ROOT/tests/run-quick.sh"

failures=0
TEST_ROOT=$(mktemp -d) || { echo "mktemp failed" >&2; exit 1; }
[ -n "$TEST_ROOT" ] && [ -d "$TEST_ROOT" ] || { echo "no temporary directory" >&2; exit 1; }
TEST_ROOT=$(cd "$TEST_ROOT" && pwd -P) || exit 1
case "$TEST_ROOT" in "" | / | "$REPO_ROOT" | "$REPO_ROOT"/*) echo "refusing temporary root $TEST_ROOT" >&2; exit 1 ;; esac
cleanup() {
  case "$TEST_ROOT" in "" | / | "$REPO_ROOT" | "$REPO_ROOT"/*) return ;; esac
  rm -rf "$TEST_ROOT"
}
trap cleanup EXIT

# A caller's log directory or job count must not reach the runs below.
unset OUT RUN_QUICK_JOBS RUN_QUICK_SLOW_SECS

pass() { echo "  [PASS] ${1}"; }
fail() { echo "  [FAIL] ${1}"; failures=$((failures + 1)); }

ALWAYS="tests/shell-lint/test-lint-shell.sh tests/packaging/test-skill-frontmatter.sh tests/packaging/test-package-skill.sh tests/packaging/test-no-orphan-skill-files.sh tests/skill-size/test-skill-size.sh"

# make_fixture NAME: print the path of a fresh repository on branch main whose
# always-run suites pass, with these suites and one rule for each:
#   src/ok.txt    -> tests/ok.sh       passes
#   src/bad.txt   -> tests/bad.sh      prints "boom" and exits 3
#   src/node.txt  -> tests/node.mjs    passes under node
#   src/npm.txt   -> pkg/package.json  `npm test` passes
#   src/pair.txt  -> tests/left.sh tests/right.sh, which pass only when both
#                    are running at the same time
#   src/die.txt   -> tests/zz-die.sh   kills its worker before a record is written;
#                    named to sort last, because xargs launches nothing more
#                    once a worker has died of a signal
#   src/slow.txt  -> tests/slow.sh     sleeps 2 seconds, then passes
#   src/none.txt  -> no rule, so a map doubt
# and a tests/run-offline.sh that prints "stub offline set ran", leaves
# tests/full.ran behind and exits 7, to prove that a doubt never runs it.
make_fixture() {
  local dir="$TEST_ROOT/${1}" suite name
  mkdir -p "$dir/src" "$dir/tests" "$dir/pkg"
  for suite in $ALWAYS tests/ok.sh; do
    mkdir -p "$dir/$(dirname "$suite")"
    printf '%s\n' '#!/usr/bin/env bash' 'echo fine' > "$dir/$suite"
  done
  printf '%s\n' '#!/usr/bin/env bash' 'echo boom' 'exit 3' > "$dir/tests/bad.sh"
  printf '%s\n' 'console.log("node ran");' > "$dir/tests/node.mjs"
  printf '%s\n' '{ "name": "fixture", "version": "1.0.0", "scripts": { "test": "node -e \"console.log(1)\"" } }' > "$dir/pkg/package.json"
  # Each of the pair announces itself, then waits up to 60 seconds for the
  # other's announcement: run one after the other, the first one times out.
  printf '%s\n' '#!/usr/bin/env bash' \
    'here=$(cd "$(dirname "$0")" && pwd)' \
    ': > "$here/left.started"' \
    'n=0' \
    'while [ ! -f "$here/right.started" ]; do n=$((n + 1)); [ "$n" -lt 300 ] || exit 1; sleep 0.2; done' \
    > "$dir/tests/left.sh"
  printf '%s\n' '#!/usr/bin/env bash' \
    'here=$(cd "$(dirname "$0")" && pwd)' \
    ': > "$here/right.started"' \
    'n=0' \
    'while [ ! -f "$here/left.started" ]; do n=$((n + 1)); [ "$n" -lt 300 ] || exit 1; sleep 0.2; done' \
    > "$dir/tests/right.sh"
  printf '%s\n' '#!/usr/bin/env bash' 'echo "stub offline set ran"' ': > "$(dirname "$0")/full.ran"' 'exit 7' > "$dir/tests/run-offline.sh"
  printf '%s\n' '#!/usr/bin/env bash' 'kill -9 "$PPID"' > "$dir/tests/zz-die.sh"
  printf '%s\n' '#!/usr/bin/env bash' 'sleep 2' > "$dir/tests/slow.sh"
  for name in ok bad node npm pair die slow none; do printf '%s\n' "$name" > "$dir/src/$name.txt"; done
  printf '%s\t%s\n' \
    'src/ok.txt' 'tests/ok.sh' \
    'src/bad.txt' 'tests/bad.sh' \
    'src/node.txt' 'tests/node.mjs' \
    'src/npm.txt' 'pkg/package.json' \
    'src/pair.txt' 'tests/left.sh tests/right.sh' \
    'src/die.txt' 'tests/zz-die.sh' \
    'src/slow.txt' 'tests/slow.sh' \
    > "$dir/tests/quick-map.tsv"
  printf '%s\n' '*.started' > "$dir/.gitignore"
  git init -q -b main "$dir"
  git -C "$dir" config user.email test@example.com
  git -C "$dir" config user.name test
  git -C "$dir" add -A
  git -C "$dir" commit -q -m fixture
  git -C "$dir" switch -q -c work
  printf '%s\n' "$dir"
}

# run_quick DIR [ARGS...]: run the script on the fixture; its output lands in
# $out and its exit status in $status. OUT is unset unless the caller set it.
run_quick() {
  local dir="${1}"
  shift
  status=0
  out="$(bash "$QUICK" --root "$dir" "$@" 2>&1)" || status=$?
}

# run_quick_split DIR [ARGS...]: like run_quick, with stdout in $out and
# stderr in $err.
run_quick_split() {
  local dir="${1}"
  shift
  status=0
  out="$(bash "$QUICK" --root "$dir" "$@" 2> "$TEST_ROOT/stderr")" || status=$?
  err="$(cat "$TEST_ROOT/stderr")"
}

# has_line TEXT PREFIX: TEXT has a line that starts with PREFIX.
has_line() {
  local nl='
'
  case "$nl${1}" in *"$nl${2}"*) return 0 ;; *) return 1 ;; esac
}

# matches TEXT ERE: a line of TEXT matches ERE. grep reads all of its input,
# so the printf on the left of the pipe never meets a closed pipe.
matches() {
  printf '%s\n' "${1}" | grep -E "${2}" > /dev/null
}

# slow_lines_ok: every slow-suite line in $slow_err names a suite whose
# seconds exceed the threshold of 1 and agree with its line in $slow_out, and
# tests/slow.sh is among them. Under load a fast fixture suite can run past one
# second too, so the number of lines is not fixed.
slow_lines_ok() {
  local line suite secs seen=0 re='^run-quick: slow suite ([^ ]+) \(([0-9]+)s\)$'
  while IFS= read -r line; do
    case "$line" in *'slow suite'*) ;; *) continue ;; esac
    [[ "$line" =~ $re ]] || return 1
    suite=${BASH_REMATCH[1]}
    secs=${BASH_REMATCH[2]}
    [ "$secs" -gt 1 ] || return 1
    has_line "$slow_out" "PASS $suite (${secs}s)" || return 1
    [ "$suite" != tests/slow.sh ] || seen=1
  done < <(printf '%s\n' "$slow_err")
  [ "$seen" -eq 1 ]
}

# check LABEL COMMAND...: pass when the command succeeds; print $out when not.
check() {
  local label="${1}"
  shift
  if "$@"; then
    pass "$label"
  else
    fail "$label"
    printf '%s\n' "$out" | sed 's/^/      /'
  fi
}

echo "=== run-quick execution ==="

d="$(make_fixture all-pass)"
printf 'changed\n' >> "$d/src/ok.txt"
run_quick "$d"
check "every suite passing exits 0" [ "$status" -eq 0 ]
check "a passing suite gets a PASS line" has_line "$out" "PASS tests/ok.sh ("
for suite in $ALWAYS; do
  check "the always-run suite $suite gets a PASS line" has_line "$out" "PASS $suite ("
done
check "the summary counts the suites" has_line "$out" "run-quick: 6 suites, 0 failed"
check "there is one line per suite and one summary line" [ "$(printf '%s\n' "$out" | wc -l | tr -d ' ')" -eq 7 ]

d="$(make_fixture one-fails)"
printf 'changed\n' >> "$d/src/ok.txt"
printf 'changed\n' >> "$d/src/bad.txt"
OUT="$TEST_ROOT/logs-one-fails" run_quick "$d"
check "a failing suite makes the exit status 1" [ "$status" -eq 1 ]
check "the failing suite gets a FAIL line with its exit status" has_line "$out" "FAIL tests/bad.sh (exit 3, "
check "the FAIL line names the suite's log" grep -Fq "log: $TEST_ROOT/logs-one-fails/tests_bad.sh.log)" < <(printf '%s\n' "$out")
check "the suites beside it still get their PASS lines" has_line "$out" "PASS tests/ok.sh ("
check "the summary counts the failure and names the log directory" has_line "$out" "run-quick: 7 suites, 1 failed (logs: $TEST_ROOT/logs-one-fails)"
check "the failing suite's output is in its log" grep -qx boom "$TEST_ROOT/logs-one-fails/tests_bad.sh.log"

d="$(make_fixture temp-logs)"
printf 'changed\n' >> "$d/src/bad.txt"
run_quick "$d"
logdir="$(printf '%s\n' "$out" | sed -n 's/^run-quick: .* failed (logs: \(.*\))$/\1/p')"
check "without OUT a failure prints a log directory that exists" test -d "${logdir:-/nonexistent}"
check "that directory holds the failing suite's log" grep -qx boom "$logdir/tests_bad.sh.log"
# Only a directory the script made for itself is removed here.
case "$logdir" in */quick-logs.*) rm -rf "$logdir" ;; esac

d="$(make_fixture node-suite)"
printf 'changed\n' >> "$d/src/node.txt"
OUT="$TEST_ROOT/logs-node" run_quick "$d"
check "a .mjs suite runs under node" has_line "$out" "PASS tests/node.mjs ("
check "its output is in its log" grep -qx "node ran" "$TEST_ROOT/logs-node/tests_node.mjs.log"

if command -v npm > /dev/null 2>&1; then
  d="$(make_fixture npm-suite)"
  printf 'changed\n' >> "$d/src/npm.txt"
  run_quick "$d"
  check "a package.json suite runs npm test in its directory" has_line "$out" "PASS pkg/package.json ("
else
  echo "  [SKIP] a package.json suite runs npm test in its directory (no npm on PATH)"
fi

d="$(make_fixture parallel)"
printf 'changed\n' >> "$d/src/pair.txt"
RUN_QUICK_JOBS=8 run_quick "$d"
check "two suites that need each other running both pass" has_line "$out" "PASS tests/left.sh ("
check "the second of the pair passes too" has_line "$out" "PASS tests/right.sh ("
check "the parallel run exits 0" [ "$status" -eq 0 ]

d="$(make_fixture bad-jobs)"
RUN_QUICK_JOBS=0 run_quick "$d"
check "RUN_QUICK_JOBS=0 is a usage error" [ "$status" -eq 2 ]
RUN_QUICK_JOBS=many run_quick "$d"
check "a RUN_QUICK_JOBS that is not a number is a usage error" [ "$status" -eq 2 ]
RUN_QUICK_JOBS=00 run_quick "$d"
check "RUN_QUICK_JOBS=00 is a usage error" [ "$status" -eq 2 ]
RUN_QUICK_JOBS=05 run_quick "$d"
check "a RUN_QUICK_JOBS with a leading zero is a usage error" [ "$status" -eq 2 ]
RUN_QUICK_JOBS=9223372036854775808 run_quick "$d"
check "a RUN_QUICK_JOBS past the integer range is a usage error" [ "$status" -eq 2 ]
check "the over-long job count gets the usage message" has_line "$out" "run-quick: RUN_QUICK_JOBS must be a positive integer"

d="$(make_fixture bad-jobs-doubt)"
printf 'changed\n' >> "$d/src/none.txt"
RUN_QUICK_JOBS=0 run_quick "$d"
check "RUN_QUICK_JOBS=0 on a map doubt is a usage error" [ "$status" -eq 2 ]
check "the usage message is printed" has_line "$out" "run-quick: RUN_QUICK_JOBS must be a positive integer"
check "the full set did not start" test ! -e "$d/tests/full.ran"

d="$(make_fixture bad-slow-secs)"
RUN_QUICK_SLOW_SECS=0 run_quick "$d"
check "RUN_QUICK_SLOW_SECS=0 is a usage error" [ "$status" -eq 2 ]
RUN_QUICK_SLOW_SECS='' run_quick "$d"
check "an empty RUN_QUICK_SLOW_SECS is a usage error" [ "$status" -eq 2 ]
check "the slow-threshold usage message is printed" has_line "$out" "run-quick: RUN_QUICK_SLOW_SECS must be a positive integer"
RUN_QUICK_SLOW_SECS=soon run_quick "$d"
check "a RUN_QUICK_SLOW_SECS that is not a number is a usage error" [ "$status" -eq 2 ]
# A value past bash's integer range would wrap in the comparison and read
# every suite as slow, so anything longer than 9 digits is refused.
RUN_QUICK_SLOW_SECS=9223372036854775808 run_quick "$d"
check "a RUN_QUICK_SLOW_SECS past the integer range is a usage error" [ "$status" -eq 2 ]
check "the over-long slow threshold gets the usage message" has_line "$out" "run-quick: RUN_QUICK_SLOW_SECS must be a positive integer"
RUN_QUICK_SLOW_SECS=1234567890 run_quick "$d"
check "a 10-digit RUN_QUICK_SLOW_SECS is a usage error" [ "$status" -eq 2 ]
RUN_QUICK_SLOW_SECS=999999999 run_quick "$d"
check "a 9-digit RUN_QUICK_SLOW_SECS is accepted" [ "$status" -eq 0 ]

d="$(make_fixture bad-slow-secs-doubt)"
printf 'changed\n' >> "$d/src/none.txt"
RUN_QUICK_SLOW_SECS=0 run_quick "$d"
check "RUN_QUICK_SLOW_SECS=0 on a map doubt is a usage error" [ "$status" -eq 2 ]
check "the full set did not start on a bad slow threshold" test ! -e "$d/tests/full.ran"

d="$(make_fixture slow-suite)"
printf 'changed\n' >> "$d/src/slow.txt"
RUN_QUICK_SLOW_SECS=1 run_quick_split "$d"
slow_out=$out
slow_err=$err
check "a suite over the threshold is named on stderr" matches "$slow_err" '^run-quick: slow suite tests/slow\.sh \(([2-9]|[0-9]{2,})s\)$'
check "only suites over the threshold are named, the slow suite among them" slow_lines_ok
run_quick_split "$d"
check "with the default threshold no slow suite is named" [ -z "$(printf '%s\n' "$err" | grep 'slow suite')" ]
strip_secs() { printf '%s\n' "$1" | sed 's/[0-9?]*s)/Ns)/; s/[0-9?]*s,/Ns,/'; }
check "stdout is the same with and without the slow lines" [ "$(strip_secs "$slow_out")" = "$(strip_secs "$out")" ]

d="$(make_fixture stale-record)"
printf 'changed\n' >> "$d/src/ok.txt"
printf 'changed\n' >> "$d/src/die.txt"
mkdir -p "$TEST_ROOT/logs-stale"
printf '0 1\n' > "$TEST_ROOT/logs-stale/tests_zz-die.sh.rc"
OUT="$TEST_ROOT/logs-stale" run_quick "$d"
check "a suite that dies without a record is not read as a pass from a stale record" has_line "$out" "FAIL tests/zz-die.sh (exit missing, "
check "the suite beside it still passes" has_line "$out" "PASS tests/ok.sh ("
check "the summary counts the one failure" has_line "$out" "run-quick: 7 suites, 1 failed (logs: $TEST_ROOT/logs-stale)"
check "a dead worker makes the exit status 1" [ "$status" -eq 1 ]

d="$(make_fixture stale-log)"
printf 'changed\n' >> "$d/src/ok.txt"
mkdir -p "$TEST_ROOT/logs-reused"
printf 'old\n' > "$TEST_ROOT/logs-reused/tests_gone.sh.log"
printf '0 1\n' > "$TEST_ROOT/logs-reused/tests_gone.sh.rc"
OUT="$TEST_ROOT/logs-reused" run_quick "$d"
check "a reused log directory passes" [ "$status" -eq 0 ]
check "a log from a suite this run did not select is removed" test ! -e "$TEST_ROOT/logs-reused/tests_gone.sh.log"
check "its record is removed too" test ! -e "$TEST_ROOT/logs-reused/tests_gone.sh.rc"
check "this run's own log is kept" test -f "$TEST_ROOT/logs-reused/tests_ok.sh.log"

d="$(make_fixture own-logs)"
printf 'changed\n' >> "$d/src/ok.txt"
mkdir -p "$TEST_ROOT/tmp-own"
TMPDIR="$TEST_ROOT/tmp-own" run_quick "$d"
check "an all-pass run with no OUT exits 0" [ "$status" -eq 0 ]
check "the log directory it made is removed" [ -z "$(ls -A "$TEST_ROOT/tmp-own")" ]

d="$(make_fixture map-doubt)"
printf 'changed\n' >> "$d/src/none.txt"
printf 'changed\n' >> "$d/src/ok.txt"
run_quick_split "$d"
check "a map doubt makes the exit status 1 when every suite passed" [ "$status" -eq 1 ]
check "the suites the map selects still run" has_line "$out" "PASS tests/ok.sh ("
check "the summary, the last line, counts the map doubt and names no log directory" [ "$(printf '%s\n' "$out" | tail -n 1)" = "run-quick: 6 suites, 0 failed, 1 map doubt(s)" ]
check "the map doubt is named on stderr" has_line "$err" "run-quick: map doubt: no rule matches src/none.txt"
check "a map doubt never runs the full set" test ! -e "$d/tests/full.ran"

d="$(make_fixture map-doubt-fail)"
printf 'changed\n' >> "$d/src/none.txt"
printf 'changed\n' >> "$d/src/bad.txt"
OUT="$TEST_ROOT/logs-doubt" run_quick "$d"
check "a map doubt with a failing suite exits 1" [ "$status" -eq 1 ]
check "the summary counts the failure and the doubt and names the log directory" has_line "$out" "run-quick: 6 suites, 1 failed, 1 map doubt(s) (logs: $TEST_ROOT/logs-doubt)"

d="$(make_fixture map-doubt-logs)"
printf 'changed\n' >> "$d/src/none.txt"
printf 'changed\n' >> "$d/src/ok.txt"
mkdir -p "$TEST_ROOT/tmp-doubt"
TMPDIR="$TEST_ROOT/tmp-doubt" run_quick "$d"
check "a map doubt with no OUT exits 1" [ "$status" -eq 1 ]
check "the log directory it made is removed when no suite failed" [ -z "$(ls -A "$TEST_ROOT/tmp-doubt")" ]

d="$(make_fixture map-doubt-out)"
printf 'changed\n' >> "$d/src/none.txt"
printf 'changed\n' >> "$d/src/ok.txt"
OUT="$TEST_ROOT/logs-doubt-pass" run_quick "$d"
check "a map doubt with a caller's OUT exits 1" [ "$status" -eq 1 ]
check "a caller's log directory is kept" test -f "$TEST_ROOT/logs-doubt-pass/tests_ok.sh.log"
check "its summary, the last line, names no log directory" [ "$(printf '%s\n' "$out" | tail -n 1)" = "run-quick: 6 suites, 0 failed, 1 map doubt(s)" ]

d="$(make_fixture command-doubt)"
run_quick "$d" nosuch..work
check "a command doubt exits 2" [ "$status" -eq 2 ]
check "a command doubt runs no suite" [ -z "$(printf '%s\n' "$out" | grep -E '^(PASS|FAIL) ')" ]
check "a command doubt never runs the full set" test ! -e "$d/tests/full.ran"

d="$(make_fixture offline-alias)"
printf 'src/ok.txt\ttests/ok.sh ./tests/run-offline.sh\n' > "$TEST_ROOT/offline-alias.tsv"
printf '%s\n' src/ok.txt > "$TEST_ROOT/offline-alias-paths"
run_quick "$d" --map "$TEST_ROOT/offline-alias.tsv" --paths-from "$TEST_ROOT/offline-alias-paths"
check "a rule naming ./tests/run-offline.sh exits 1" [ "$status" -eq 1 ]
check "a rule naming ./tests/run-offline.sh never runs the full set" test ! -e "$d/tests/full.ran"

d="$(make_fixture diff-doubt)"
printf 'changed\n' >> "$d/src/ok.txt"
git -C "$d" add -A
git -C "$d" commit -q -m "change ok"
tree=$(git -C "$d" rev-parse 'work^{tree}')
rm -f "$d/.git/objects/${tree:0:2}/${tree:2}"
run_quick "$d" main..work
check "a range whose diff fails exits 2" [ "$status" -eq 2 ]
check "the failed diff is named" has_line "$out" "run-quick: git diff main..work failed"
check "a failed diff runs no suite" [ -z "$(printf '%s\n' "$out" | grep '^PASS ')" ]

echo
if [ "$failures" -gt 0 ]; then
  echo "FAILED: $failures"
  exit 1
fi
echo "All run-quick execution tests passed"
