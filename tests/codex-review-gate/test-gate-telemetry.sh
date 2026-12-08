#!/usr/bin/env bash
# shellcheck disable=SC2015,SC1010
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
GT="$REPO_ROOT/skills/requesting-code-review/scripts/gate-telemetry"
UL="$REPO_ROOT/skills/requesting-code-review/scripts/ungated-ledger"

FAILURES=0
pass() { echo "  [PASS] $1"; }
fail() { echo "  [FAIL] $1"; FAILURES=$((FAILURES + 1)); }
expect() { grep -Fq "$2" < <(printf '%s\n' "$1") && pass "$3" || fail "$3 (missing: $2)"; }

work="$(mktemp -d "${TMPDIR:-/tmp}/gt-test.XXXXXX")"
trap 'rm -rf "$work"' EXIT
export XDG_CACHE_HOME="$work/cache"

repo="$work/repo"; mkdir -p "$repo"; git -C "$repo" init -q
git -C "$repo" -c user.email=t@t -c user.name=t commit -q --allow-empty -m one
b="$(git -C "$repo" rev-parse HEAD)"
git -C "$repo" -c user.email=t@t -c user.name=t commit -q --allow-empty -m two
h="$(git -C "$repo" rev-parse HEAD)"
key="$(printf '%s' "$(git -C "$repo" rev-parse --absolute-git-dir)" | git -C "$repo" hash-object --stdin)"

# Synthetic scratch: 3 SDD tasks, 1 with a fix brief; 2 parseable gate runs
# (task at 2/3, final at 4/3 = backstopped), 1 unparseable gate-round.json,
# 1 old-format run dir with NO gate-round.json at all.
sdd="$XDG_CACHE_HOME/hyperpowers/sdd/$key"; mkdir -p "$sdd"
for n in 1 2 3; do echo brief > "$sdd/task-$n-brief.md"; echo report > "$sdd/task-$n-report.md"; done
echo fix > "$sdd/task-2-codex-fix-brief.md"
echo fix2 > "$sdd/task-2-codex-fix-brief-2.md"
cr="$XDG_CACHE_HOME/hyperpowers/codex-review/$key"
mkdir -p "$cr/run-aaa" "$cr/run-bbb" "$cr/run-old" "$cr/run-noformat"
printf '{"round":2,"ceiling":3,"gate":"task"}\n' > "$cr/run-aaa/gate-round.json"
printf '{"round":4,"ceiling":3,"gate":"final"}\n' > "$cr/run-bbb/gate-round.json"
printf 'not json\n' > "$cr/run-old/gate-round.json"
touch "$cr/run-noformat/spec-review-prompt.md"
printf '# Review dossier\n' > "$cr/run-aaa/dossier.md"

# Ledger: one pending, one swept, one doc (unsweepable-class) event
bash "$UL" append --class degraded-gate --gate task --base "$b" --head "$h" --status stale-broker --note x "$repo" >/dev/null
out="$(bash "$UL" append --class incomplete-review --gate task --base "$b" --head "$h" --status incomplete --note y "$repo")"
id2="$(printf '%s' "$out" | node -e 'console.log(JSON.parse(require("fs").readFileSync(0,"utf8")).id)')"
bash "$UL" mark-swept --ref "$id2" --verdict approved --note done "$repo" >/dev/null
bash "$UL" append --class degraded-gate --gate spec --status not-ready --note z "$repo" >/dev/null

# --- 6.6.0: tierSkips is exclusive (spec 3.4) ---
LEDGER="$XDG_CACHE_HOME/hyperpowers/ungated/$key/ledger.jsonl"
mkdir -p "$(dirname "$LEDGER")"
cat >> "$LEDGER" <<'EOFEV'
{"v":1,"id":"ts-1","event":"ungated","class":"tier-skip","gate":"task","ts":"2026-08-09T00:00:00Z","repo":"/tmp/r","base":"a","head":"b","status":null,"sweepable":false,"gateDir":null,"note":"Task 1: mech","tierDeclared":"low","tierEffective":"low"}
EOFEV
out="$( (cd "$repo" && bash "$GT") )"
expect "$out" "Tier skips: 1" "markdown reports the tier-skip count"
json="$( (cd "$repo" && bash "$GT" --json) )"
expect "$json" '"tierSkips":1' "json carries tierSkips"
# Exclusivity: the tier-skip event must not raise doc-recorded or pending.
docrec_before_note="doc-recorded count must equal the non-tier-skip sweepable=false events only"
expect "$out" "doc-recorded: 1" "$docrec_before_note"

echo "gate-telemetry:"

md="$( (cd "$repo" && bash "$GT") )"
expect "$md" 'stale-broker: 1' "degrades bucketed by token"
expect "$md" 'not-ready: 1' "doc degrade counted"
expect "$md" 'Backstop rate' "backstop metric present"
expect "$md" '1/2' "backstop rate 1 of 2 parseable runs"
expect "$md" 'final: mean 4, first-round 0/1, backstops 1/1 [4]' "rounds and backstops bucketed by gate type"
expect "$md" 'task: mean 2, first-round 0/1, backstops 0/1 [2]' "non-backstopped type bucketed too"
expect "$md" 'old-format runs: 1' "run dirs without round data reported"
expect "$md" 'Fix-cycle rate' "fix-cycle metric present"
expect "$md" '1/3' "fix rate 1 of 3 tasks"
expect "$md" 'Pending: 1' "pending backlog"
expect "$md" 'Oldest pending: 0 day(s)' "oldest pending age computed"
expect "$md" 'Swept: 1' "sweep outcomes counted"
expect "$md" 'skipped: 1' "unparseable artifact reported"
expect "$md" 'Dossiers: 1/2' "dossier presence counted"

js="$( (cd "$repo" && bash "$GT" --json) )"
printf '%s' "$js" | node -e 'const d=JSON.parse(require("fs").readFileSync(0,"utf8"));const r=d.repos[0];if(r.pending!==1||r.backstops!==1||r.skipped<1||r.oldFormatRuns!==1||r.byGate.final.backstops!==1||r.byGate.task.runs!==1||r.oldestPendingDays!==0)process.exit(1)' \
  && pass "--json parses with matching numbers incl. byGate/age/old-format" || fail "--json parses with matching numbers incl. byGate/age/old-format"
printf '%s' "$js" | node -e 'const d=JSON.parse(require("fs").readFileSync(0,"utf8"));if(d.repos[0].dossiers!==1)process.exit(1)' \
  && pass "--json carries dossiers count" || fail "--json carries dossiers count"

# Second fixture key so --all has something to aggregate across.
key2="deadbeef2222222222222222222222222222dead"
mkdir -p "$XDG_CACHE_HOME/hyperpowers/codex-review/$key2/run-ccc"
printf '{"round":1,"ceiling":4,"gate":"spec"}\n' > "$XDG_CACHE_HOME/hyperpowers/codex-review/$key2/run-ccc/gate-round.json"

# Degrade metric purity: the class-3 event carries status "incomplete" but
# must NOT appear under Degrades (preflight tokens only).
grep -q 'incomplete: 1' < <(printf '%s\n' "$md") && fail "class-3 status stays out of Degrades" || pass "class-3 status stays out of Degrades"

alljs="$(bash "$GT" --json --all)"
grep -Fq "$key" < <(printf '%s\n' "$alljs") && pass "--all covers the fixture key" || fail "--all covers the fixture key"
printf '%s' "$alljs" | node -e 'const d=JSON.parse(require("fs").readFileSync(0,"utf8"));const a=d.aggregate;if(d.repos.length!==2||a.runs!==3||a.backstops!==1||a.pending!==1||a.oldestPendingDays!==0||a.swept.approved!==1||a.byGate.spec.runs!==1||a.byGate.final.backstops!==1)process.exit(1)' \
  && pass "--all aggregate sums incl. byGate/age/swept-by-verdict" || fail "--all aggregate sums incl. byGate/age/swept-by-verdict"
printf '%s' "$alljs" | node -e 'const d=JSON.parse(require("fs").readFileSync(0,"utf8"));if(d.aggregate.dossiers!==1)process.exit(1)' \
  && pass "--all aggregate sums dossiers" || fail "--all aggregate sums dossiers"
allmd="$(bash "$GT" --all)"
grep -Fq 'Fleet aggregate (2 repos)' < <(printf '%s\n' "$allmd") && pass "--all markdown has fleet section" || fail "--all markdown has fleet section"
grep -Fq 'Backstop rate: 1/3' < <(printf '%s\n' "$allmd") && pass "fleet backstop rate combined" || fail "fleet backstop rate combined"
grep -Fq 'spec: mean 1, first-round 1/1, backstops 0/1 [1]' < <(printf '%s\n' "$allmd") && pass "fleet rounds-by-gate present" || fail "fleet rounds-by-gate present"
grep -Fq 'Oldest pending: 0 day(s)' < <(printf '%s\n' "$allmd") && pass "fleet oldest-pending present" || fail "fleet oldest-pending present"
grep -Fq '(approved:1)' < <(printf '%s\n' "$allmd") && pass "fleet swept-by-verdict present" || fail "fleet swept-by-verdict present"
grep -Fq 'Dossiers: 1/2' < <(printf '%s\n' "$allmd") && pass "fleet dossier count present" || fail "fleet dossier count present"

bash "$GT" "$work" >/dev/null 2>&1 && fail "non-repo without --all exits 2" || pass "non-repo without --all exits 2"

# --- 6.6.0: swept counts exclude tier-skip refs ---
cat >> "$LEDGER" <<'EOFEV'
{"v":1,"id":"sw-ts","event":"swept","ref":"ts-1","verdict":"approved","ts":"2026-08-09T00:00:01Z"}
EOFEV
out="$( (cd "$repo" && bash "$GT") )"
expect "$out" "Tier skips: 1" "tier-skip count unchanged by swept ref"
json="$( (cd "$repo" && bash "$GT" --json) )"
node -e 'const d=JSON.parse(process.argv[1]);const r=d.repos[0];process.exit(Object.values(r.swept||{}).reduce((a,b)=>a+b,0)===1?0:1)' "$json" && pass "swept counts exclude tier-skip refs" || fail "swept counts exclude tier-skip refs"

# --- Churn metrics (2026-09-05 spec): meanRounds and firstRound derived from rounds array ---
churnrepo="$work/churnrepo"; mkdir -p "$churnrepo"; git -C "$churnrepo" init -q
git -C "$churnrepo" -c user.email=t@t -c user.name=t commit -q --allow-empty -m init
key3="$(printf '%s' "$(git -C "$churnrepo" rev-parse --absolute-git-dir)" | git -C "$churnrepo" hash-object --stdin)"
cr3="$XDG_CACHE_HOME/hyperpowers/codex-review/$key3"
mkdir -p "$cr3/run-r1a" "$cr3/run-r1b" "$cr3/run-r3a" "$cr3/run-r3b"
printf '{"round":1,"ceiling":5,"gate":"task"}\n' > "$cr3/run-r1a/gate-round.json"
printf '{"round":1,"ceiling":5,"gate":"task"}\n' > "$cr3/run-r1b/gate-round.json"
printf '{"round":3,"ceiling":5,"gate":"task"}\n' > "$cr3/run-r3a/gate-round.json"
printf '{"round":3,"ceiling":5,"gate":"task"}\n' > "$cr3/run-r3b/gate-round.json"

churnjs="$(bash "$GT" "$churnrepo" --json)"
node -e 'const d=JSON.parse(process.argv[1]);const g=d.repos[0].byGate.task;process.exit(g.meanRounds===2&&g.firstRound===2?0:1)' "$churnjs" && pass "churn metrics: meanRounds=2, firstRound=2" || fail "churn metrics: meanRounds=2, firstRound=2"

churnmd="$(bash "$GT" "$churnrepo")"
expect "$churnmd" "mean 2" "churn markdown contains mean 2"
expect "$churnmd" "first-round 2/4" "churn markdown contains first-round 2/4"

# Fleet churn: the aggregate must carry the derived fields, computed over every
# repository's rounds — task rounds here are [2] (key) and [1,1,3,3] (key3).
fleetjs="$(bash "$GT" --json --all)"
node -e 'const d=JSON.parse(process.argv[1]);const g=d.aggregate.byGate.task;process.exit(g.meanRounds===2&&g.firstRound===2&&g.runs===5?0:1)' "$fleetjs" && pass "fleet churn: aggregate meanRounds=2, firstRound=2 over 5 runs" || fail "fleet churn: aggregate meanRounds=2, firstRound=2 over 5 runs"
fleetmd="$(bash "$GT" --all | sed -n '/Fleet aggregate/,$p')"
expect "$fleetmd" "task: mean 2, first-round 2/5" "fleet markdown churn line, fleet section only"

# A malformed round record is excluded from the mean, not counted as 0.
mkdir -p "$cr3/run-bad"
printf '{"round":"x","ceiling":5,"gate":"task"}\n' > "$cr3/run-bad/gate-round.json"
badjs="$(bash "$GT" "$churnrepo" --json)"
node -e 'const d=JSON.parse(process.argv[1]);const g=d.repos[0].byGate.task;process.exit(g.meanRounds===2&&g.runs===5?0:1)' "$badjs" && pass "churn ignores a non-numeric round" || fail "churn ignores a non-numeric round"

# --since bounds the cohort by run-directory mtime and accepts ISO-8601 only.
touch -t 202001010000 "$cr3/run-r1a" "$cr3/run-r1b"
sincejs="$(bash "$GT" --since 2025-01-01T00:00:00Z "$churnrepo" --json)"
node -e 'const d=JSON.parse(process.argv[1]);const g=d.repos[0].byGate.task;process.exit(g.runs===3&&g.meanRounds===3?0:1)' "$sincejs" && pass "--since drops runs older than the timestamp" || fail "--since drops runs older than the timestamp"
sincedate="$(bash "$GT" --since 2025-01-01 "$churnrepo" --json)"
node -e 'const d=JSON.parse(process.argv[1]);process.exit(d.repos[0].byGate.task.runs===3?0:1)' "$sincedate" && pass "--since accepts a date-only ISO-8601 value" || fail "--since accepts a date-only ISO-8601 value"
sinceleap="$(bash "$GT" --since 2024-02-29 "$churnrepo" --json)"
node -e 'const d=JSON.parse(process.argv[1]);process.exit(d.repos[0].byGate.task.runs===3?0:1)' "$sinceleap" && pass "--since accepts a leap year date" || fail "--since accepts a leap year date"
for bad in not-a-date 09/05/2026 2026 "2025-01-01 00:00" 2025-02-30 2025-02-29 2025-04-31 2025-13-01 2025-01-01T25:00; do
  stderr="$(bash "$GT" --since "$bad" "$churnrepo" 2>&1 >/dev/null)"
  rc=$?
  if [ "$rc" -eq 2 ] && grep -q '\--since' < <(printf '%s\n' "$stderr"); then
    pass "--since rejects '$bad' (exit 2, diagnostic)"
  else
    fail "--since rejects '$bad' (exit 2, diagnostic)"
  fi
done
stderr="$(bash "$GT" "$churnrepo" --since 2>&1 >/dev/null)"
rc=$?
[ "$rc" -eq 2 ] && grep -q '\--since' < <(printf '%s\n' "$stderr") && pass "--since without an operand exits 2 with diagnostic" || fail "--since without an operand exits 2 with diagnostic"

# --until bounds a cohort from above: [since, until) creates disjoint windows.
untiljs="$(bash "$GT" --until 2025-01-01T00:00:00Z "$churnrepo" --json)"
node -e 'const d=JSON.parse(process.argv[1]);const g=d.repos[0].byGate.task;process.exit(g.runs===2&&g.meanRounds===1?0:1)' "$untiljs" && pass "--until drops runs at or after the timestamp" || fail "--until drops runs at or after the timestamp"
untilcount="$(bash "$GT" --until 2025-01-01 "$churnrepo" --json | node -e 'const d=JSON.parse(require("fs").readFileSync(0,"utf8"));console.log(d.repos[0].byGate.task.runs)')"
sincecount="$(bash "$GT" --since 2025-01-01 "$churnrepo" --json | node -e 'const d=JSON.parse(require("fs").readFileSync(0,"utf8"));console.log(d.repos[0].byGate.task.runs)')"
allcount="$(bash "$GT" "$churnrepo" --json | node -e 'const d=JSON.parse(require("fs").readFileSync(0,"utf8"));console.log(d.repos[0].byGate.task.runs)')"
[ "$((untilcount + sincecount))" -eq "$allcount" ] && pass "unbounded count equals --until count plus --since count (disjoint split)" || fail "unbounded count equals --until count plus --since count (disjoint split)"
stderr="$(bash "$GT" --until 09/05/2026 "$churnrepo" 2>&1 >/dev/null)"
rc=$?
[ "$rc" -eq 2 ] && grep -q '\--until' < <(printf '%s\n' "$stderr") && pass "--until rejects non-ISO format (exit 2, diagnostic)" || fail "--until rejects non-ISO format (exit 2, diagnostic)"
stderr="$(bash "$GT" "$churnrepo" --until 2>&1 >/dev/null)"
rc=$?
[ "$rc" -eq 2 ] && pass "--until without an operand exits 2" || fail "--until without an operand exits 2"
stderr="$(bash "$GT" --since 2025-01-02 --until 2025-01-01 "$churnrepo" 2>&1 >/dev/null)"
rc=$?
[ "$rc" -eq 2 ] && pass "--until before --since exits 2" || fail "--until before --since exits 2"

# Additional malformed round fixtures (null, "", false, [], 0, -1, 1.5) to verify
# the filter excludes them before conversion. Valid rounds remain [1,1,3,3].
mkdir -p "$cr3/run-null" "$cr3/run-empty" "$cr3/run-false" "$cr3/run-array" "$cr3/run-zero" "$cr3/run-neg" "$cr3/run-frac"
printf '{"round":null,"ceiling":5,"gate":"task"}\n' > "$cr3/run-null/gate-round.json"
printf '{"round":"","ceiling":5,"gate":"task"}\n' > "$cr3/run-empty/gate-round.json"
printf '{"round":false,"ceiling":5,"gate":"task"}\n' > "$cr3/run-false/gate-round.json"
printf '{"round":[],"ceiling":5,"gate":"task"}\n' > "$cr3/run-array/gate-round.json"
printf '{"round":0,"ceiling":5,"gate":"task"}\n' > "$cr3/run-zero/gate-round.json"
printf '{"round":-1,"ceiling":5,"gate":"task"}\n' > "$cr3/run-neg/gate-round.json"
printf '{"round":1.5,"ceiling":5,"gate":"task"}\n' > "$cr3/run-frac/gate-round.json"
allbadjs="$(bash "$GT" "$churnrepo" --json)"
node -e 'const d=JSON.parse(process.argv[1]);const g=d.repos[0].byGate.task;process.exit(g.meanRounds===2&&g.firstRound===2&&g.runs===12?0:1)' "$allbadjs" && pass "churn excludes all malformed rounds (12 total runs, 4 valid)" || fail "churn excludes all malformed rounds (12 total runs, 4 valid)"

# --- The window bounds every walk, not just the gate-run walk ---
# A windowed report must not mix a bounded run cohort with whole-history SDD
# and ledger counters. Fixture: one artifact of each kind before the window,
# one inside it, and one exactly at --until (excluded: the window is half-open).
wrepo="$work/windowrepo"; mkdir -p "$wrepo"; git -C "$wrepo" init -q
git -C "$wrepo" -c user.email=t@t -c user.name=t commit -q --allow-empty -m init
key4="$(printf '%s' "$(git -C "$wrepo" rev-parse --absolute-git-dir)" | git -C "$wrepo" hash-object --stdin)"
sddw="$XDG_CACHE_HOME/hyperpowers/sdd/$key4"; mkdir -p "$sddw"
crw="$XDG_CACHE_HOME/hyperpowers/codex-review/$key4"
mkdir -p "$crw/run-before" "$crw/run-inside" "$crw/run-edge"
for n in 1 2 3; do echo brief > "$sddw/task-$n-brief.md"; done
echo fix > "$sddw/task-1-codex-fix-brief.md"
echo fix > "$sddw/task-2-codex-fix-brief.md"
printf '{"round":1,"ceiling":5,"gate":"task"}\n' > "$crw/run-before/gate-round.json"
printf '{"round":3,"ceiling":5,"gate":"task"}\n' > "$crw/run-inside/gate-round.json"
printf '{"round":5,"ceiling":5,"gate":"task"}\n' > "$crw/run-edge/gate-round.json"
touch -t 202401010000 "$sddw/task-2-brief.md" "$sddw/task-2-codex-fix-brief.md" "$crw/run-before"
touch -t 202506010000 "$sddw/task-1-brief.md" "$sddw/task-1-codex-fix-brief.md" "$crw/run-inside"
touch -t 202601010000 "$sddw/task-3-brief.md" "$crw/run-edge"
# The bound is read back from the boundary artifact itself, so the exclusivity
# check does not depend on the machine timezone.
edge="$(node -e 'console.log(new Date(require("fs").statSync(process.argv[1]).mtimeMs).toISOString().replace(/\.000Z$/,"Z"))' "$crw/run-edge")"
edgeplus="$(node -e 'console.log(new Date(Date.parse(process.argv[1])+1000).toISOString().replace(/\.000Z$/,"Z"))' "$edge")"
LEDGERW="$XDG_CACHE_HOME/hyperpowers/ungated/$key4/ledger.jsonl"
mkdir -p "$(dirname "$LEDGERW")"
cat > "$LEDGERW" <<EOFEV
{"v":1,"id":"w-before","event":"ungated","class":"degraded-gate","gate":"task","ts":"2024-06-01T00:00:00Z","sweepable":true,"status":"stale-broker","note":"x"}
{"v":1,"id":"w-inside","event":"ungated","class":"degraded-gate","gate":"task","ts":"2025-06-01T00:00:00Z","sweepable":true,"status":"needs-attention","note":"y"}
{"v":1,"id":"w-edge","event":"ungated","class":"degraded-gate","gate":"task","ts":"$edge","sweepable":true,"status":"edge-token","note":"z"}
{"v":1,"id":"w-nots","event":"ungated","class":"degraded-gate","gate":"task","sweepable":true,"status":"no-timestamp","note":"q"}
EOFEV

wholejs="$(bash "$GT" "$wrepo" --json)"
node -e 'const r=JSON.parse(process.argv[1]).repos[0];process.exit(r.tasks===3&&r.fixBriefs===2&&r.byGate.task.runs===3&&r.pending===4&&(r.unwindowable||0)===0?0:1)' "$wholejs" \
  && pass "an unwindowed report still counts every SDD artifact, run, and ledger event" || fail "an unwindowed report still counts every SDD artifact, run, and ledger event"

winjs="$(bash "$GT" --since 2025-01-01 --until "$edge" "$wrepo" --json)"
node -e 'const r=JSON.parse(process.argv[1]).repos[0];process.exit(r.tasks===1?0:1)' "$winjs" \
  && pass "the SDD walk is windowed: a task brief outside the window is excluded, one inside is counted" || fail "the SDD walk is windowed: a task brief outside the window is excluded, one inside is counted"
node -e 'const r=JSON.parse(process.argv[1]).repos[0];process.exit(r.fixBriefs===1?0:1)' "$winjs" \
  && pass "a fix brief outside the window is excluded from the fix-cycle rate" || fail "a fix brief outside the window is excluded from the fix-cycle rate"
node -e 'const r=JSON.parse(process.argv[1]).repos[0];const g=r.byGate.task;process.exit(g.runs===1&&g.rounds[0]===3?0:1)' "$winjs" \
  && pass "the run walk keeps its window (only the in-window run)" || fail "the run walk keeps its window (only the in-window run)"
node -e 'const r=JSON.parse(process.argv[1]).repos[0];process.exit(r.pending===1&&r.degrades["needs-attention"]===1&&r.degrades["stale-broker"]===undefined?0:1)' "$winjs" \
  && pass "the ungated walk is windowed by each event timestamp" || fail "the ungated walk is windowed by each event timestamp"
node -e 'const r=JSON.parse(process.argv[1]).repos[0];process.exit(r.unwindowable===1?0:1)' "$winjs" \
  && pass "an event with no usable timestamp is excluded and counted as unwindowable" || fail "an event with no usable timestamp is excluded and counted as unwindowable"

inclusivejs="$(bash "$GT" --since 2025-01-01 --until "$edgeplus" "$wrepo" --json)"
node -e 'const r=JSON.parse(process.argv[1]).repos[0];process.exit(r.tasks===2&&r.byGate.task.runs===2&&r.pending===2?0:1)' "$inclusivejs" \
  && pass "--until is exclusive for the SDD and ledger walks too (boundary artifacts appear one second later)" || fail "--until is exclusive for the SDD and ledger walks too (boundary artifacts appear one second later)"

alljsw="$(bash "$GT" --all --json --since 2025-01-01 --until "$edge")"
node -e 'const d=JSON.parse(process.argv[1]);process.exit(d.repos.length===1&&d.aggregate.repos===1&&d.repos[0].key===process.argv[2]?0:1)' "$alljsw" "$key4" \
  && pass "a key whose observations all fall outside the window is not counted in repos" || fail "a key whose observations all fall outside the window is not counted in repos"
allnw="$(bash "$GT" --all --json)"
node -e 'const d=JSON.parse(process.argv[1]);process.exit(d.repos.length===4&&d.aggregate.repos===4?0:1)' "$allnw" \
  && pass "an unwindowed fleet read still enumerates every key" || fail "an unwindowed fleet read still enumerates every key"

winmd="$(bash "$GT" --since 2025-01-01 --until "$edge" "$wrepo")"
expect "$winmd" "Unwindowable events" "the unwindowable counter is visible in the markdown report"
expect "$winmd" "Fix-cycle rate: 1/1" "windowed markdown reports the windowed fix-cycle rate"
wholemd="$(bash "$GT" "$wrepo")"
grep -q 'Unwindowable' < <(printf '%s\n' "$wholemd") && fail "an unwindowed report adds no unwindowable line" || pass "an unwindowed report adds no unwindowable line"


# --- The SDD walk enters plan workspaces, and the window cuts a task cohort ---
# Production layout (subagent-driven-development/scripts/sdd-dir): a plan's
# briefs live in sdd/<key>/plans/<slug>-<hash8>/ with fix briefs beside them.
# A non-recursive read of the key root saw only legacy root-level artifacts, so
# every brief a current SDD run writes was invisible to the reporter.
prepo="$work/planrepo"; mkdir -p "$prepo"; git -C "$prepo" init -q
git -C "$prepo" -c user.email=t@t -c user.name=t commit -q --allow-empty -m init
key5="$(printf '%s' "$(git -C "$prepo" rev-parse --absolute-git-dir)" | git -C "$prepo" hash-object --stdin)"
sddp="$XDG_CACHE_HOME/hyperpowers/sdd/$key5"
wsA="$sddp/plans/2026-09-05-alpha-a1b2c3d4"
wsB="$sddp/plans/2026-09-05-beta-b2c3d4e5"
mkdir -p "$sddp" "$wsA" "$wsB"
for n in 1 2 3 4; do echo brief > "$wsA/task-$n-brief.md"; done
echo fix > "$wsA/task-1-codex-fix-brief.md"
echo fix > "$wsA/task-2-codex-fix-brief.md"
echo fix > "$wsA/task-4-codex-fix-brief.md"
echo brief > "$wsB/task-3-brief.md"
echo fix > "$wsB/task-3-codex-fix-brief.md"
echo brief > "$sddp/task-7-brief.md"
echo fix > "$sddp/task-7-codex-fix-brief.md"
# Task A/2's brief predates the window while its fix brief lands inside it;
# task A/4's brief is inside while its fix brief lands after --until.
touch -t 202301010000 "$wsA/task-2-brief.md"
touch -t 202506010000 "$wsA/task-1-brief.md" "$wsA/task-1-codex-fix-brief.md" \
  "$wsA/task-2-codex-fix-brief.md" "$wsA/task-3-brief.md" "$wsA/task-4-brief.md" \
  "$wsB/task-3-brief.md" "$wsB/task-3-codex-fix-brief.md" \
  "$sddp/task-7-brief.md" "$sddp/task-7-codex-fix-brief.md"
touch -t 202701010000 "$wsA/task-4-codex-fix-brief.md"

pjs="$(bash "$GT" "$prepo" --json)"
node -e 'const r=JSON.parse(process.argv[1]).repos[0];process.exit(r.tasks===6&&r.fixBriefs===5?0:1)' "$pjs" \
  && pass "plan-workspace briefs are counted alongside legacy root-level ones (6 tasks, 5 fix briefs)" || fail "plan-workspace briefs are counted alongside legacy root-level ones (6 tasks, 5 fix briefs)"
node -e 'const r=JSON.parse(process.argv[1]).repos[0];process.exit(r.tasks===6?0:1)' "$pjs" \
  && pass "two workspaces each holding a task-3-brief.md are two tasks, not one" || fail "two workspaces each holding a task-3-brief.md are two tasks, not one"
pmd="$(bash "$GT" "$prepo")"
expect "$pmd" "Fix-cycle rate: 5/6 tasks" "unwindowed markdown reports the plan-scoped fix-cycle rate"

# Windowed [2025-01-01, 2026-01-01): the cohort is the five tasks whose briefs
# are in the window (A/2's is not), and only a cohort task's in-window fix
# brief counts (A/4's fix brief is later than --until).
pwjs="$(bash "$GT" --since 2025-01-01 --until 2026-01-01 "$prepo" --json)"
node -e 'const r=JSON.parse(process.argv[1]).repos[0];process.exit(r.tasks===5&&r.fixBriefs===3?0:1)' "$pwjs" \
  && pass "a windowed plan-workspace read counts the in-window cohort (3/5)" || fail "a windowed plan-workspace read counts the in-window cohort (3/5)"
node -e 'const r=JSON.parse(process.argv[1]).repos[0];process.exit(r.fixBriefs<=r.tasks?0:1)' "$pwjs" \
  && pass "the windowed fix-cycle numerator never exceeds its denominator" || fail "the windowed fix-cycle numerator never exceeds its denominator"
pwmd="$(bash "$GT" --since 2025-01-01 --until 2026-01-01 "$prepo")"
expect "$pwmd" "Fix-cycle rate: 3/5 tasks" "windowed markdown reports the cohort fix-cycle rate"
# A legacy root-level layout keeps working on its own.
lrepo="$work/legacyrepo"; mkdir -p "$lrepo"; git -C "$lrepo" init -q
git -C "$lrepo" -c user.email=t@t -c user.name=t commit -q --allow-empty -m init
key6="$(printf '%s' "$(git -C "$lrepo" rev-parse --absolute-git-dir)" | git -C "$lrepo" hash-object --stdin)"
sddl="$XDG_CACHE_HOME/hyperpowers/sdd/$key6"; mkdir -p "$sddl"
for n in 1 2 3; do echo brief > "$sddl/task-$n-brief.md"; done
echo fix > "$sddl/task-2-codex-fix-brief.md"
lmd="$(bash "$GT" "$lrepo")"
expect "$lmd" "Fix-cycle rate: 1/3 tasks" "a cache with only root-level artifacts is counted as before"
# One cohort rule, not a window special case: a fix brief with no task brief
# beside it has no task to count against, so it raises neither side. Counting
# it was how an unwindowed read could also print more fixes than tasks.
echo fix > "$sddl/task-9-codex-fix-brief.md"
lmd2="$(bash "$GT" "$lrepo")"
expect "$lmd2" "Fix-cycle rate: 1/3 tasks" "an orphan fix brief with no task brief counts for neither side"

# A task brief before --since with its fix brief inside the window belongs to
# neither the numerator nor the denominator. Filtering the two file kinds by
# their own mtimes printed "Fix-cycle rate: 1/0 tasks" for exactly this shape.
orepo="$work/cohortrepo"; mkdir -p "$orepo"; git -C "$orepo" init -q
git -C "$orepo" -c user.email=t@t -c user.name=t commit -q --allow-empty -m init
key7="$(printf '%s' "$(git -C "$orepo" rev-parse --absolute-git-dir)" | git -C "$orepo" hash-object --stdin)"
sddo="$XDG_CACHE_HOME/hyperpowers/sdd/$key7"; mkdir -p "$sddo"
echo brief > "$sddo/task-1-brief.md"
echo fix > "$sddo/task-1-codex-fix-brief.md"
touch -t 202301010000 "$sddo/task-1-brief.md"
touch -t 202506010000 "$sddo/task-1-codex-fix-brief.md"
ojs="$(bash "$GT" --since 2025-01-01 --until 2026-01-01 "$orepo" --json)"
node -e 'const r=JSON.parse(process.argv[1]).repos[0];process.exit(r.tasks===0&&r.fixBriefs===0?0:1)' "$ojs" \
  && pass "a fix brief whose task brief predates --since counts for neither side" || fail "a fix brief whose task brief predates --since counts for neither side"
omd="$(bash "$GT" --since 2025-01-01 --until 2026-01-01 "$orepo")"
grep -q 'Fix-cycle rate: 1/0' < <(printf '%s\n' "$omd") && fail "no fix-cycle rate is reported over an empty cohort" || pass "no fix-cycle rate is reported over an empty cohort"
onj="$(bash "$GT" "$orepo" --json)"
node -e 'const r=JSON.parse(process.argv[1]).repos[0];process.exit(r.tasks===1&&r.fixBriefs===1?0:1)' "$onj" \
  && pass "the same cache is unchanged without --since/--until (1/1)" || fail "the same cache is unchanged without --since/--until (1/1)"

# A task brief inside the window whose fix brief lands after --until counts the
# task but not the fix cycle.
lagrepo="$work/lagrepo"; mkdir -p "$lagrepo"; git -C "$lagrepo" init -q
git -C "$lagrepo" -c user.email=t@t -c user.name=t commit -q --allow-empty -m init
key8="$(printf '%s' "$(git -C "$lagrepo" rev-parse --absolute-git-dir)" | git -C "$lagrepo" hash-object --stdin)"
sddg="$XDG_CACHE_HOME/hyperpowers/sdd/$key8/plans/2026-09-05-lag-c3d4e5f6"; mkdir -p "$sddg"
echo brief > "$sddg/task-2-brief.md"
echo fix > "$sddg/task-2-codex-fix-brief.md"
touch -t 202506010000 "$sddg/task-2-brief.md"
touch -t 202701010000 "$sddg/task-2-codex-fix-brief.md"
gjs="$(bash "$GT" --since 2025-01-01 --until 2026-01-01 "$lagrepo" --json)"
node -e 'const r=JSON.parse(process.argv[1]).repos[0];process.exit(r.tasks===1&&r.fixBriefs===0?0:1)' "$gjs" \
  && pass "a fix brief after --until leaves its in-cohort task counted alone (0/1)" || fail "a fix brief after --until leaves its in-cohort task counted alone (0/1)"

# --- A cross-repo plan's pointer: rows follow it, the fleet total counts once ---
# sdd-dir keeps a cross-repo plan's one workspace under the plan repository's
# key and leaves a symlink under the executing repository's key. That row
# counts the tasks behind the pointer; under --all the workspace sits in both
# rows and once in the fleet total.
pre_all="$(bash "$GT" --all --json)"
node -e 'const a=JSON.parse(process.argv[1]).aggregate;process.exit(a.sharedWorkspaces===0?0:1)' "$pre_all" \
  && pass "a cache with no pointers reports sharedWorkspaces 0" || fail "a cache with no pointers reports sharedWorkspaces 0"
pre_md="$(bash "$GT" --all)"
if grep -Fq 'Shared workspaces' < <(printf '%s\n' "$pre_md"); then
  fail "no shared-workspace line without pointers"
else
  pass "no shared-workspace line without pointers"
fi
xrepo="$work/xrepo"; mkdir -p "$xrepo"; git -C "$xrepo" init -q
git -C "$xrepo" -c user.email=t@t -c user.name=t commit -q --allow-empty -m init
key9="$(printf '%s' "$(git -C "$xrepo" rev-parse --absolute-git-dir)" | git -C "$xrepo" hash-object --stdin)"
xplans="$XDG_CACHE_HOME/hyperpowers/sdd/$key9/plans"; mkdir -p "$xplans"
# A shared workspace with no task brief yet still counts as shared: the spec
# counts workspaces reached from more than one key.
wsE="$sddp/plans/2026-09-05-empty-f6a7b8c9"; mkdir -p "$wsE"
ln -s "$wsA" "$xplans/2026-09-05-alpha-a1b2c3d4+${key5:0:8}"
ln -s "$wsE" "$xplans/2026-09-05-empty-f6a7b8c9+${key5:0:8}"
ln -s "$work/no-such-workspace" "$xplans/2026-09-05-gone-e5f6a7b8+${key5:0:8}"
if xjs="$(bash "$GT" "$xrepo" --json)"; then
  pass "a dangling pointer does not fail the report"
else
  fail "a dangling pointer does not fail the report"
fi
node -e 'const r=JSON.parse(process.argv[1]).repos[0];process.exit(r.tasks===4&&r.fixBriefs===3?0:1)' "$xjs" \
  && pass "a pointer-only key reports the tasks of the workspace it points to (3/4)" || fail "a pointer-only key reports the tasks of the workspace it points to (3/4)"
xall="$(bash "$GT" --all --json)"
node -e 'const j=JSON.parse(process.argv[1]);const t=(k)=>(j.repos.find((r)=>r.key===k)||{tasks:-1}).tasks;const sum=j.repos.reduce((a,r)=>a+r.tasks,0);process.exit(t(process.argv[2])===6&&t(process.argv[3])===4&&j.aggregate.tasks===sum-4&&j.aggregate.sharedWorkspaces===2?0:1)' "$xall" "$key5" "$key9" \
  && pass "--all lists the shared workspaces in both rows, counts their tasks once, and counts the empty one as shared" || fail "--all lists the shared workspaces in both rows, counts their tasks once, and counts the empty one as shared"
node -e 'const j=JSON.parse(process.argv[1]);const fsum=j.repos.reduce((a,r)=>a+r.fixBriefs,0);process.exit(j.aggregate.fixBriefs===fsum-3?0:1)' "$xall" \
  && pass "--all counts a shared workspace fix briefs once" || fail "--all counts a shared workspace fix briefs once"
xmd="$(bash "$GT" --all)"
if grep -Fq 'Shared workspaces: 2 (counted once in the aggregate)' < <(printf '%s\n' "$xmd"); then
  pass "the fleet section names the shared workspaces"
else
  fail "the fleet section names the shared workspaces"
fi

# A row counts distinct task identities, not brief files. sdd-dir names one
# pointer per plan and key, so it never writes this second alias; the case pins
# the invariant for whatever puts two links to one workspace under one key.
ln -s "$wsA" "$xplans/2026-09-05-alpha-a1b2c3d4+dupalias"
xjs2="$(bash "$GT" "$xrepo" --json)"
node -e 'const r=JSON.parse(process.argv[1]).repos[0];process.exit(r.tasks===4&&r.fixBriefs===3?0:1)' "$xjs2" \
  && pass "two links to one workspace under one key count its tasks once (3/4)" || fail "two links to one workspace under one key count its tasks once (3/4)"
xall2="$(bash "$GT" --all --json)"
node -e 'const a=JSON.parse(process.argv[1]).aggregate,b=JSON.parse(process.argv[2]).aggregate;process.exit(a.tasks===b.tasks&&a.fixBriefs===b.fixBriefs&&a.sharedWorkspaces===b.sharedWorkspaces?0:1)' "$xall" "$xall2" \
  && pass "a duplicate alias leaves the fleet tasks, fix briefs, and shared workspaces unchanged" || fail "a duplicate alias leaves the fleet tasks, fix briefs, and shared workspaces unchanged"
# --- the one root: sdd/<key>/plans, and the retired state/ tree ignored ---
LIB="$REPO_ROOT/skills/subagent-driven-development/scripts/sdd-common.sh"
srepo="$work/state-repo"; git init -q "$srepo"; git -C "$srepo" -c user.email=t@t -c user.name=t commit -q --allow-empty -m one
# shellcheck source=../../skills/subagent-driven-development/scripts/sdd-common.sh
skey="$( ( . "$LIB"; hp_key "$srepo" ) )"
sw="$XDG_CACHE_HOME/hyperpowers/sdd/$skey/plans/plan-00000001"; mkdir -p "$sw"
echo brief > "$sw/task-1-brief.md"; echo brief > "$sw/task-2-brief.md"; echo fix > "$sw/task-2-codex-fix-brief.md"
mkdir -p "$XDG_CACHE_HOME/hyperpowers/sdd/$skey.lock"; : > "$XDG_CACHE_HOME/hyperpowers/sdd/$skey.lock-history"
# A state/ tree left by an older release: the same key with more briefs, and
# a key no other root has. Neither is read.
st="$XDG_CACHE_HOME/hyperpowers/state/$skey/plans/plan-00000002"; mkdir -p "$st"
echo brief > "$st/task-1-brief.md"; echo fix > "$st/task-1-codex-fix-brief.md"
okey=0123456789abcdef0123456789abcdef01234567
ost="$XDG_CACHE_HOME/hyperpowers/state/$okey/plans/plan-00000003"; mkdir -p "$ost"
echo brief > "$ost/task-1-brief.md"
smd="$( (cd "$srepo" && bash "$GT") )"
expect "$smd" "Fix-cycle rate: 1/2 tasks" "plan workspaces under sdd/<key>/plans are counted and the state/ tree is not"
sall="$(bash "$GT" --all --json)"
node -e 'const j=JSON.parse(process.argv[1]);process.exit(j.repos.every(r=>/^[0-9a-f]+$/.test(r.key))?0:1)' "$sall" \
  && pass "the fleet view skips the lock files beside a key" || fail "the fleet view skips the lock files beside a key"
node -e 'const j=JSON.parse(process.argv[1]);process.exit(j.repos.some(r=>r.key===process.argv[2])?1:0)' "$sall" "$okey" \
  && pass "--all ignores a key found only under the retired state/ tree" || fail "--all ignores a key found only under the retired state/ tree"
# A pre-6.17 worktree event swept under the clone's key is closed in both views.
lw="$work/legacy-wt"; git -C "$srepo" worktree add -q "$lw" -b lw >/dev/null 2>&1
# shellcheck source=../../skills/subagent-driven-development/scripts/sdd-common.sh
lkey="$( ( . "$LIB"; hp_legacy_key "$lw" ) )"
mkdir -p "$XDG_CACHE_HOME/hyperpowers/ungated/$lkey"
printf '{"v":1,"id":"legacy-wt-1","event":"ungated","class":"degraded-gate","gate":"task","ts":"2026-10-01T00:00:00Z","repo":"/tmp/r","base":"a","head":"b","status":"stale-broker","sweepable":true,"gateDir":null,"note":"legacy pending"}\n' > "$XDG_CACHE_HOME/hyperpowers/ungated/$lkey/ledger.jsonl"
rj="$( (cd "$lw" && bash "$GT" --json) )"
node -e 'const j=JSON.parse(process.argv[1]);process.exit(j.repos[0].pending===1?0:1)' "$rj" && pass "repository telemetry from a worktree counts its legacy ledger's event" || fail "repository telemetry from a worktree counts its legacy ledger's event ($rj)"
fj="$(bash "$GT" --all --json)"
node -e 'const j=JSON.parse(process.argv[1]);const row=j.repos.find(r=>r.key===process.argv[2]);process.exit(row&&row.pending===1?0:1)' "$fj" "$lkey" && pass "the fleet view lists the legacy row pending before the sweep" || fail "the fleet view lists the legacy row pending before the sweep"
( cd "$lw" && bash "$UL" mark-swept --ref legacy-wt-1 --verdict approved --note migrated "$lw" >/dev/null )
rj="$( (cd "$lw" && bash "$GT" --json) )"
node -e 'const j=JSON.parse(process.argv[1]);const r=j.repos[0];process.exit(r.pending===0&&(r.swept.approved||0)>=1&&(r.degrades["stale-broker"]||0)===1?0:1)' "$rj" && pass "a legacy event swept under the clone key is closed in repository telemetry" || fail "a legacy event swept under the clone key is closed in repository telemetry ($rj)"
fj="$(bash "$GT" --all --json)"
node -e 'const j=JSON.parse(process.argv[1]);const row=j.repos.find(r=>r.key===process.argv[2]);const c=j.repos.find(r=>r.key===process.argv[3]);process.exit(row&&row.pending===0&&c&&(c.swept.approved||0)>=1?0:1)' "$fj" "$lkey" "$skey" && pass "after the sweep the fleet view shows the legacy row closed and the clone row carrying the sweep" || fail "after the sweep the fleet view shows the legacy row closed and the clone row carrying the sweep"
# An unreadable ledger under a foreign key must not abort another repository's report.
mkdir -p "$XDG_CACHE_HOME/hyperpowers/ungated/stray/ledger.jsonl"
rj="$( (cd "$lw" && bash "$GT" --json) 2>/dev/null )"; rrc=$?
node -e 'const j=JSON.parse(process.argv[1]);process.exit(j.repos[0].pending===0?0:1)' "$rj" 2>/dev/null && [ "$rrc" -eq 0 ] && pass "a ledger path this pass cannot read is skipped, and the report still exits 0" || fail "a ledger path this pass cannot read is skipped, and the report still exits 0 (rc $rrc: $rj)"
# --all over a cache root with no key directory: an empty report, never an
# unbound-variable abort (bash 3.2 expands an empty array that way).
empty_cache="$work/empty-cache"; mkdir -p "$empty_cache/hyperpowers"
ej="$(XDG_CACHE_HOME="$empty_cache" bash "$GT" --all --json 2>&1)"; erc=$?
node -e 'const j=JSON.parse(process.argv[1]);process.exit(Array.isArray(j.repos)&&j.repos.length===0?0:1)' "$ej" 2>/dev/null && [ "$erc" -eq 0 ] && pass "--all over a cache root with no keys is an empty report, not an abort" || fail "--all over a cache root with no keys is an empty report, not an abort (rc $erc: $ej)"
# A ledger path under a key of the fleet that cannot be read is skipped, and
# every other key is still reported.
mkdir -p "$XDG_CACHE_HOME/hyperpowers/ungated/abcdef0123456789/ledger.jsonl"
fj="$(bash "$GT" --all --json 2>/dev/null)"; frc=$?
node -e 'const j=JSON.parse(process.argv[1]);process.exit(j.repos.find(r=>r.key===process.argv[2])?0:1)' "$fj" "$key" 2>/dev/null && [ "$frc" -eq 0 ] && pass "an unreadable ledger under a fleet key is skipped and the other keys still report" || fail "an unreadable ledger under a fleet key is skipped and the other keys still report (rc $frc: $fj)"

echo
[ "$FAILURES" -eq 0 ] && { echo "ALL PASS"; exit 0; } || { echo "$FAILURES FAILURES"; exit 1; }
