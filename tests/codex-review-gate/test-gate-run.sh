#!/usr/bin/env bash
# Tests gate-run against a fake codex companion. FAKE_MODES maps a lens to its
# behaviour ("a=approve b=block"); a prompt file's first word names its lens,
# and the stub reads it from the --prompt-file (document gates) or the focus
# argument (code gates). Modes: approve, approve-nocov, block, garbage, hang.
# The stub records every task call in tasks, every adversarial-review launch in
# launches, every cancel in cancels, a lens's process id in pid-<lens>, and any
# other call (--help, `result` and `status <id>` included) in unexpected.
# Every call also appends its whole argv, one line, to argv; `--model X` and
# `--effort X` pairs after the subcommand are dropped before the shapes match.
# Like the real companion, a review job's record carries the launch's process
# id while it runs and null once it ends, and the launch prints the review's
# payload as JSON and then exits. A launch's job ends only after a
# `status --json` call has listed it running (or 10 s), since a real review
# runs for minutes.
# FAKE_LOCK_DIR=DIR makes a task call leave DIR read-only once it has printed;
# FAKE_STATUS_HANG=1 makes every `status --json` call hang, its process id in
# pid-status, and `late` only those made once a launch has started, whose times
# are in launch-times; FAKE_STATUS_FAIL=1 makes every `status --json` call exit 1.
# FAKE_FOREIGN=1 makes a launch first register an unrelated running review
# (another process id, never finishing) before its own; FAKE_UNSEEN=1 makes a
# launch register its job already finished, print and exit, so it is never seen
# running. FAKE_RECORD=none makes a launch never register a job, `dropped` makes
# it delete its record once seen, and `stuck` leaves the record running after
# the launch exits: the companion rewrites its job list without a lock, so a
# review running beside another can lose its record in each of these ways.
# FAKE_REVIEW_EXIT=N makes a launch print its payload and exit N;
# FAKE_REVIEW_CUT=1 makes it print half of the payload and exit 0. An --effort outside the companion's list is refused in the
# companion's own words, exit 1. FAKE_TASK_STDERR=TEXT makes a task call write
# TEXT to stderr and exit 3; FAKE_TASK_EXIT=N makes it exit N in silence;
# FAKE_LAUNCH_ERROR=TEXT makes a launch write TEXT and a newline to stderr and
# exit 1 before it registers a job. FAKE_JOB_ERROR=TEXT makes a launch's job end
# failed after it was seen running; FAKE_EXIT_MS later (default 1500) the launch
# writes TEXT and a newline to stdout and exits 1.
set -uo pipefail
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
GR="$REPO_ROOT/skills/requesting-code-review/scripts/gate-run"

FAILURES=0
pass() { echo "  [PASS] $1"; }
fail() { echo "  [FAIL] $1"; FAILURES=$((FAILURES + 1)); }
expect() { grep -Fq -- "$2" < <(printf '%s\n' "$1") && pass "$3" || fail "$3 (got: $1)"; }
# Exact match on the whole rc= line, so rc=127 cannot satisfy an expected rc=1.
expect_rc() { grep -Fxq -- "rc=$2" < <(printf '%s\n' "$1") && pass "$3" || fail "$3 (expected rc=$2, got: $1)"; }

# Fail closed: an empty $work would turn later redirects into writes at the root.
work="$(mktemp -d "${TMPDIR:-/tmp}/gate-run-test.XXXXXX")" && [ -d "$work" ] || { echo "mktemp failed" >&2; exit 1; }
# A review model set in the host's settings must not reach the cases that
# expect none; the review-settings cases set their own.
unset HYPERPOWERS_CODEX_REVIEW_MODEL HYPERPOWERS_CODEX_REVIEW_EFFORT
trap 'rm -rf "$work"' EXIT

CP="$work/codex"
mkdir -p "$CP/scripts"
printf '%s\n' \
  'import fs from "node:fs";' \
  'const args = process.argv.slice(2);' \
  'const S = process.env.FAKE_STATE;' \
  'const modes = Object.fromEntries((process.env.FAKE_MODES || "").split(/\s+/).filter(Boolean).map(p => p.split("=")));' \
  'const log = (f, line) => fs.appendFileSync(`${S}/${f}`, line + "\n");' \
  'const sleep = ms => Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, ms);' \
  'const jobsDir = `${S}/jobs`;' \
  'fs.mkdirSync(jobsDir, { recursive: true });' \
  'const readJob = id => { try { return JSON.parse(fs.readFileSync(`${jobsDir}/${id}.json`, "utf8")); } catch (e) { return null; } };' \
  'const writeJob = j => { fs.writeFileSync(`${jobsDir}/${j.id}.tmp`, JSON.stringify(j)); fs.renameSync(`${jobsDir}/${j.id}.tmp`, `${jobsDir}/${j.id}.json`); };' \
  'const allJobs = () => fs.readdirSync(jobsDir).filter(f => f.endsWith(".json")).map(f => readJob(f.slice(0, -5))).filter(Boolean).sort((a, b) => b.seq - a.seq);' \
  'const lensOf = t => t.trim().split(/\s+/)[0];' \
  'const cov = "Coverage: documents read - the dossier; adjudicated decisions considered - none";' \
  'const finding = { severity: "high", title: "Broken path", body: "It breaks.", file: "a.sh", line_start: 3, line_end: 4, confidence: 0.9, recommendation: "Fix it." };' \
  'const structured = m => m === "approve" ? { verdict: "approve", summary: cov + ". Fine.", findings: [] }' \
  '  : m === "approve-nocov" ? { verdict: "approve", summary: "Fine.", findings: [] }' \
  '  : m === "block" ? { verdict: "needs-attention", summary: cov + ". One defect.", findings: [finding] } : null;' \
  'const docText = m => {' \
  '  if (m === "garbage") return "still verifying the document, continuing to review\n";' \
  '  const blocking = m === "block" ? "- severity: high\n  title: Broken path\n  evidence: spec.md:3\n  issue: It breaks.\n  recommendation: Fix it." : "None";' \
  '  const coverage = m === "approve-nocov" ? "" : "Coverage:\n- documents read: the dossier\n\n";' \
  '  return `Verdict: ${m === "block" ? "needs-attention" : "approve"}\n\nBlocking Findings:\n${blocking}\n\nNon-blocking Findings:\nNone\n\nCannot verify:\nNone\n\n${coverage}Summary: done.\n`;' \
  '};' \
  'const out = o => process.stdout.write(JSON.stringify(o) + "\n");' \
  'const review = m => { const r = structured(m), raw = r ? JSON.stringify(r) : "still verifying"; return JSON.stringify({ review: "Adversarial Review", codex: { status: 0, stderr: "", stdout: raw }, result: r, rawOutput: raw, parseError: r ? null : "Unexpected token" }, null, 2) + "\n"; };' \
  'log("argv", process.argv.slice(2).join(" ").replace(/\n/g, "\\n"));' \
  'if (args.includes("--help")) { log("unexpected", args.join(" ")); process.exit(9); }' \
  'const effort = args.includes("--effort") ? args[args.indexOf("--effort") + 1] : null;' \
  'if (effort !== null && !["none", "minimal", "low", "medium", "high", "xhigh"].includes(effort)) {' \
  '  process.stderr.write(`Unsupported reasoning effort "${effort}". Use one of: none, minimal, low, medium, high, xhigh.\n`);' \
  '  process.exit(1);' \
  '}' \
  'for (let k = 1; k < args.length - 1; ) { if (args[k] === "--model" || args[k] === "--effort") args.splice(k, 2); else k++; }' \
  'const cmd = args[0];' \
  'if (cmd === "task" && args[1] === "--fresh" && args[2] === "--prompt-file") {' \
  '  const lens = lensOf(fs.readFileSync(args[3], "utf8"));' \
  '  log("tasks", lens);' \
  '  fs.writeFileSync(`${S}/pid-${lens}`, String(process.pid));' \
  '  if (process.env.FAKE_TASK_STDERR) { process.stderr.write(process.env.FAKE_TASK_STDERR); process.exit(3); }' \
  '  if (process.env.FAKE_TASK_EXIT) process.exit(Number(process.env.FAKE_TASK_EXIT));' \
  '  if (modes[lens] === "hang") sleep(120000);' \
  '  process.stdout.write(docText(modes[lens]));' \
  '  if (process.env.FAKE_LOCK_DIR) fs.chmodSync(process.env.FAKE_LOCK_DIR, 0o555);' \
  '} else if (cmd === "adversarial-review" && args[1] === "--base" && args[3] === "--json" && args.length === 5) {' \
  '  const lens = lensOf(args[4]);' \
  '  const mode = modes[lens];' \
  '  log("launches", `${lens} ${args[2]}`);' \
  '  log("launch-times", String(Math.round(Date.now() / 1000)));' \
  '  fs.writeFileSync(`${S}/pid-${lens}`, String(process.pid));' \
  '  if (process.env.FAKE_LAUNCH_ERROR) { process.stderr.write(process.env.FAKE_LAUNCH_ERROR + "\n"); process.exit(1); }' \
  '  if (process.env.FAKE_FOREIGN) { const seq = allJobs().length + 1; writeJob({ id: `review-${seq}`, seq, jobClass: "review", status: "running", pid: process.pid + 1000000, lens: "foreign", mode: "approve" }); }' \
  '  sleep(Number(process.env.FAKE_REGISTER_MS || "150"));' \
  '  const seq = allJobs().length + 1;' \
  '  const id = `review-${seq}`;' \
  '  if (process.env.FAKE_UNSEEN) { writeJob({ id, seq, jobClass: "review", status: "completed", pid: null, lens, mode }); process.stdout.write(review(mode)); process.exit(0); }' \
  '  if (process.env.FAKE_RECORD === "none") { sleep(mode === "hang" ? 120000 : Number(process.env.FAKE_REVIEW_MS || "300")); process.stdout.write(review(mode)); process.exit(0); }' \
  '  writeJob({ id, seq, jobClass: "review", status: "running", pid: process.pid, lens, mode });' \
  '  for (let t = 0; t < 100 && !fs.existsSync(`${S}/seen-${id}`); t++) sleep(100);' \
  '  sleep(mode === "hang" ? 120000 : Number(process.env.FAKE_REVIEW_MS || "300"));' \
  '  if (process.env.FAKE_RECORD === "dropped") { fs.rmSync(`${jobsDir}/${id}.json`); process.stdout.write(review(mode)); process.exit(0); }' \
  '  if (process.env.FAKE_RECORD === "stuck") { process.stdout.write(review(mode)); process.exit(0); }' \
  '  const j = readJob(id);' \
  '  if (j.status === "running") { j.status = process.env.FAKE_JOB_ERROR ? "failed" : "completed"; j.pid = null; writeJob(j); }' \
  '  if (process.env.FAKE_JOB_ERROR) { sleep(Number(process.env.FAKE_EXIT_MS || "1500")); process.stdout.write(process.env.FAKE_JOB_ERROR + "\n"); process.exit(1); }' \
  '  const text = review(mode);' \
  '  process.stdout.write(process.env.FAKE_REVIEW_CUT ? text.slice(0, text.length / 2) : text);' \
  '  process.exitCode = Number(process.env.FAKE_REVIEW_EXIT || "0");' \
  '} else if (cmd === "status" && args[1] === "--json") {' \
  '  if (process.env.FAKE_STATUS_HANG === "1" || (process.env.FAKE_STATUS_HANG === "late" && fs.existsSync(`${S}/launches`))) { fs.writeFileSync(`${S}/pid-status`, String(process.pid)); sleep(120000); }' \
  '  if (process.env.FAKE_STATUS_FAIL) { process.stderr.write("status failed\n"); process.exit(1); }' \
  '  const jobs = allJobs();' \
  '  for (const j of jobs) if (j.status === "running") fs.writeFileSync(`${S}/seen-${j.id}`, "");' \
  '  const fin = jobs.filter(j => j.status !== "running" && j.status !== "queued");' \
  '  out({ running: jobs.filter(j => j.status === "running" || j.status === "queued"), latestFinished: fin[0] || null, recent: fin.slice(1) });' \
  '} else if (cmd === "cancel") {' \
  '  log("cancels", args[1]);' \
  '  const j = readJob(args[1]);' \
  '  if (j) { j.status = "cancelled"; j.pid = null; writeJob(j); }' \
  '  out({ job: { id: args[1], status: "cancelled" } });' \
  '} else {' \
  '  log("unexpected", args.join(" "));' \
  '  process.exit(9);' \
  '}' > "$CP/scripts/codex-companion.mjs"

# A repository with two commits, so the first is a valid review base.
repo="$work/repo"
mkdir -p "$repo"
git -C "$repo" init -q
printf 'one\n' > "$repo/a.txt"
git -C "$repo" add a.txt
git -C "$repo" -c user.name=t -c user.email=t@example.com -c commit.gpgsign=false commit -qm one
BASE="$(git -C "$repo" rev-parse HEAD)"
printf 'two\n' >> "$repo/a.txt"
git -C "$repo" -c user.name=t -c user.email=t@example.com -c commit.gpgsign=false commit -qam two
HEAD_SHA="$(git -C "$repo" rev-parse HEAD)"

# newcase: fresh stub state, gate dir and one prompt file per lens named
# after it (its content is the lens name). Sets the globals s and g.
newcase() {
  s="$(mktemp -d "$work/st.XXXXXX")" && [ -d "$s" ] || { echo "newcase: mktemp failed" >&2; exit 1; }
  g="$s/gate"; mkdir -p "$g"
  local l
  for l in a b c; do printf '%s\n' "$l" > "$s/$l.md"; done
}
# run_gr MODES [args...]: runs gate-run from the repository; prints stdout,
# then "rc=<exit>". stderr goes to $s/err.
run_gr() {
  local modes="$1"; shift
  local out rc
  out="$(cd "$repo" && FAKE_STATE="$s" FAKE_MODES="$modes" bash "$GR" --gate-dir "$g" --codex-path "$CP" "$@" 2>"$s/err")"; rc=$?
  printf '%s\nrc=%s\n' "$out" "$rc"
}
# lens_section LENS FILE: the lines of LENS's "## Lens:" section of a verdicts
# file, so an assertion about one lens cannot be met by another lens's section.
lens_section() { awk -v h="## Lens: $1" '$0 == h { f = 1; next } /^## Lens: / { f = 0 } f' "$2"; }
# reason_of LENS: the reason in LENS's section of round 1's verdicts file.
reason_of() { lens_section "$1" "$g/round-1-verdicts.md" | sed -n 's/^- reason: //p'; }
# dead LENS: the lens's stub process is gone.
dead() { local p; p="$(cat "$s/pid-$1" 2>/dev/null)"; [ -n "$p" ] && ! kill -0 "$p" 2>/dev/null; }

echo "--- document gates"
newcase
r="$(run_gr "a=approve b=approve" --gate spec --round 1 --prompt a="$s/a.md" --prompt b="$s/b.md")"
expect "$r" "gate-run: round=1 lenses=2 verdict=approved blocking=0 file=$g/round-1-verdicts.md" "1: two approving lenses give approved"
expect_rc "$r" 0 "1: exit 0"
[ "$(grep -c '^## Lens: ' "$g/round-1-verdicts.md" 2>/dev/null)" = "2" ] && pass "1: verdicts file has two lens sections" || fail "1: verdicts file has two lens sections"
[ -s "$g/lens-a-capture" ] && [ -s "$g/lens-b-capture" ] && pass "1: each lens has its capture" || fail "1: each lens has its capture"
[ "$(cat "$s/tasks")" = "$(printf 'a\nb')" ] && pass "1: lenses ran in order" || fail "1: lenses ran in order (got: $(cat "$s/tasks"))"

newcase
r="$(run_gr "a=approve b=block" --gate plan --round 1 --prompt a="$s/a.md" --prompt b="$s/b.md")"
expect "$r" "verdict=blocking blocking=1" "2: one blocking lens gives blocking=1"
expect_rc "$r" 0 "2: exit 0"
expect "$(cat "$g/round-1-verdicts.md")" "title: Broken path" "2: the blocking finding is in the verdicts file"

newcase
r="$(run_gr "a=approve b=garbage" --gate spec --round 1 --prompt a="$s/a.md" --prompt b="$s/b.md")"
expect "$r" "verdict=incomplete" "3: a lens printing garbage gives incomplete"
expect_rc "$r" 0 "3: exit 0"

newcase
r="$(run_gr "a=block b=garbage" --gate spec --round 1 --prompt a="$s/a.md" --prompt b="$s/b.md")"
expect "$r" "verdict=incomplete blocking=1" "4: incomplete outranks blocking; the returned finding still counts"
expect_rc "$r" 0 "4: exit 0"

newcase
r="$(run_gr "a=approve-nocov" --gate spec --round 1 --prompt a="$s/a.md")"
expect "$r" "verdict=incomplete" "5: round 1 approval without Coverage is incomplete"
expect_rc "$r" 0 "5: exit 0"

newcase
r="$(run_gr "a=approve-nocov" --gate spec --round 2 --prompt a="$s/a.md")"
expect "$r" "gate-run: round=2 lenses=1 verdict=approved blocking=0 file=$g/round-2-verdicts.md" "6: round 2 approval needs no Coverage"
expect_rc "$r" 0 "6: exit 0"

newcase
r="$(run_gr "a=approve b=approve" --gate spec --round 2 --prompt a="$s/a.md" --prompt b="$s/b.md")"
expect_rc "$r" 2 "7: round 2 with two prompts exits 2"
[ ! -e "$s/tasks" ] && pass "7: nothing ran" || fail "7: nothing ran"

# A whole-second deadline can leave about one second of a two-second budget.
# Under load gate-run then either skips the launch, or forks it just before
# the deadline and stops it before the stub writes its pid file; both failed
# "the hung task process was stopped". No single budget is safe (4 s failed the
# same way under load), so a run whose stub wrote no pid file is repeated with a
# longer one. The assertions are against the last run, so a task that never
# starts still fails.
for budget in 4 12 36; do
  newcase
  start=$(date +%s)
  r="$(run_gr "a=hang" --gate spec --round 1 --budget "$budget" --prompt a="$s/a.md")"
  [ -s "$s/pid-a" ] && break
done
expect "$r" "verdict=incomplete" "8: a document lens past the budget is incomplete"
expect_rc "$r" 0 "8: exit 0"
dead a && pass "8: the hung task process was stopped" || fail "8: the hung task process was stopped"
[ $(( $(date +%s) - start )) -lt $(( budget + 26 )) ] && pass "8: the budget bounded the round" || fail "8: the budget bounded the round"

# A TERM to gate-run itself (tracked-job stop, a killed shell) still stops
# the lens it started.
newcase
(cd "$repo" && FAKE_STATE="$s" FAKE_MODES="a=hang" exec bash "$GR" --gate spec --gate-dir "$g" --round 1 --budget 60 --codex-path "$CP" --prompt a="$s/a.md" >/dev/null 2>&1) &
grpid=$!
for _ in $(seq 1 100); do [ -s "$s/pid-a" ] && break; sleep 0.1; done
kill -TERM "$grpid" 2>/dev/null
wait "$grpid" 2>/dev/null
dead a && pass "8b: a TERM to gate-run stops its running lens" || fail "8b: a TERM to gate-run stops its running lens"

# A verdicts file that cannot be published is no verdict: the line says
# incomplete, the exit is non-zero, and no earlier file is left to be read as
# this round's.
newcase
printf 'stale\n' > "$g/round-1-verdicts.md"
r="$(FAKE_LOCK_DIR="$g" run_gr "a=approve" --gate spec --round 1 --prompt a="$s/a.md")"
chmod u+w "$g"
expect "$r" "gate-run: round=1 lenses=1 verdict=incomplete blocking=0 file=$g/round-1-verdicts.md" "8c: a gate dir gone read-only gives incomplete"
expect_rc "$r" 1 "8c: a failed publication exits 1"
[ ! -e "$g/round-1-verdicts.md" ] && pass "8c: no stale verdicts file is left" || fail "8c: no stale verdicts file is left (got: $(cat "$g/round-1-verdicts.md"))"

# A gate dir already read-only at startup cannot lose an earlier approval, so
# the round stops before any launch rather than leave that approval to be
# read as this round's. The stub's record alone cannot show the early stop
# (a capture redirect into the read-only dir also keeps a lens from starting),
# so stderr must name the removal, and no publication may have been tried.
newcase
printf '# Round 1 verdicts (spec gate)\n\n## Lens: a\n\n- verdict: approved\n' > "$g/round-1-verdicts.md"
chmod 555 "$g"
r="$(run_gr "a=approve" --gate spec --round 1 --prompt a="$s/a.md")"
chmod u+w "$g"
expect "$r" "gate-run: round=1 lenses=1 verdict=incomplete blocking=0 file=$g/round-1-verdicts.md" "8e: an unremovable stale verdicts file gives incomplete"
expect_rc "$r" 1 "8e: exit 1"
[ ! -e "$s/tasks" ] && pass "8e: nothing launched" || fail "8e: nothing launched (got: $(cat "$s/tasks"))"
expect "$(cat "$s/err")" "could not remove the stale $g/round-1-verdicts.md" "8e: stderr names the stale file"
grep -q "could not write" "$s/err" && fail "8e: no publication was tried (got: $(cat "$s/err"))" || pass "8e: no publication was tried"

newcase
mkdir "$g/round-1-verdicts.md"
r="$(run_gr "a=approve" --gate spec --round 1 --prompt a="$s/a.md")"
expect "$r" "verdict=incomplete" "8d: a directory in the verdicts file's place gives incomplete"
expect_rc "$r" 1 "8d: exit 1"
[ -z "$(ls -A "$g/round-1-verdicts.md")" ] && pass "8d: nothing was moved into the directory" || fail "8d: nothing was moved into the directory (got: $(ls -A "$g/round-1-verdicts.md"))"

echo "--- code gates"
newcase
r="$(run_gr "a=approve b=approve" --gate task --round 1 --base "$BASE" --prompt a="$s/a.md" --prompt b="$s/b.md")"
expect "$r" "gate-run: round=1 lenses=2 verdict=approved blocking=0 file=$g/round-1-verdicts.md" "9: two detached lenses that finish give approved"
expect_rc "$r" 0 "9: exit 0"
[ "$(cat "$s/launches")" = "$(printf 'a %s\nb %s' "$BASE" "$BASE")" ] && pass "9: each lens launched once on the resolved base" || fail "9: each lens launched once on the resolved base (got: $(cat "$s/launches"))"
expect "$(lens_section a "$g/round-1-verdicts.md")" "job: review-1" "9: lens a is bound to the first job"
expect "$(lens_section b "$g/round-1-verdicts.md")" "job: review-2" "9: lens b is bound to the second job"
dead a && dead b && pass "9: no lens process outlives gate-run" || fail "9: no lens process outlives gate-run"

# Another session's review can register in the shared job store after the
# pre-launch snapshot and before this launch's own job. The long register
# delay keeps gate-run polling while the foreign job is the only new one; it
# never finishes, so a lens bound to it would wait out the budget and cancel
# it. gate-run must bind the job whose process id is its launch's.
newcase
r="$(FAKE_FOREIGN=1 FAKE_REGISTER_MS=3000 run_gr "a=block" --gate task --round 1 --base "$BASE" --budget 15 --prompt a="$s/a.md")"
expect "$r" "gate-run: round=1 lenses=1 verdict=blocking blocking=1 file=$g/round-1-verdicts.md" "9b: a foreign review registering first does not take the lens's place"
expect_rc "$r" 0 "9b: exit 0"
expect "$(lens_section a "$g/round-1-verdicts.md")" "job: review-2" "9b: the lens is bound to its own launch's job"
grep -q "job: review-1" "$g/round-1-verdicts.md" && fail "9b: the foreign job is bound to no lens" || pass "9b: the foreign job is bound to no lens"
grep -qx "review-1" "$s/cancels" 2>/dev/null && fail "9b: the foreign job is never cancelled" || pass "9b: the foreign job is never cancelled"

# The companion's job list can lose a review's record at any point, so a lens's
# verdict comes from its own launch: its output, once it has exited 0. In each
# case below the list never says that the review completed.
newcase
r="$(FAKE_UNSEEN=1 run_gr "a=approve" --gate task --round 1 --base "$BASE" --prompt a="$s/a.md")"
expect "$r" "gate-run: round=1 lenses=1 verdict=approved blocking=0 file=$g/round-1-verdicts.md" "9c: a review whose job was never seen running gives its verdict"
expect_rc "$r" 0 "9c: exit 0"
grep -q "^- job:" "$g/round-1-verdicts.md" && fail "9c: no job is bound" || pass "9c: no job is bound"
[ -s "$g/lens-a-capture" ] && pass "9c: the lens has its capture" || fail "9c: the lens has its capture"

newcase
r="$(FAKE_UNSEEN=1 run_gr "a=block" --gate task --round 1 --base "$BASE" --prompt a="$s/a.md")"
expect "$r" "verdict=blocking blocking=1" "9d: a blocking review whose job was never seen running blocks"
expect "$(lens_section a "$g/round-1-verdicts.md")" "Broken path" "9d: its finding is in the verdicts file"

newcase
r="$(FAKE_UNSEEN=1 run_gr "a=approve-nocov" --gate task --round 1 --base "$BASE" --prompt a="$s/a.md")"
expect "$r" "verdict=incomplete blocking=0" "9e: a round-1 approval without Coverage is incomplete whatever the job list says"
expect "$(reason_of a)" "approve without coverage evidence" "9e: the reason names the missing Coverage"

newcase
r="$(FAKE_RECORD=dropped run_gr "a=approve" --gate task --round 1 --base "$BASE" --prompt a="$s/a.md")"
expect "$r" "verdict=approved blocking=0" "9f: a review whose record was lost after it was bound gives its verdict"
expect "$(lens_section a "$g/round-1-verdicts.md")" "job: review-1" "9f: the lens was bound first"

newcase
start=$(date +%s)
r="$(FAKE_RECORD=stuck run_gr "a=approve" --gate task --round 1 --base "$BASE" --budget 60 --prompt a="$s/a.md")"
expect "$r" "verdict=approved blocking=0" "9g: a review whose record stays running gives its verdict"
[ $(( $(date +%s) - start )) -lt 50 ] && pass "9g: the round ends with the launch, not the budget" || fail "9g: the round ends with the launch, not the budget"
[ ! -e "$s/cancels" ] && pass "9g: nothing is cancelled" || fail "9g: nothing is cancelled (got: $(cat "$s/cancels"))"

# A review that outlasts the wait for its job id (15 s) runs on, and so does
# the lens after it.
newcase
r="$(FAKE_RECORD=none FAKE_REVIEW_MS=17000 run_gr "a=approve b=block" --gate task --round 1 --base "$BASE" --budget 60 --prompt a="$s/a.md" --prompt b="$s/b.md")"
expect "$r" "verdict=blocking blocking=1" "9h: reviews whose jobs are never listed give their verdicts"
expect "$(lens_section a "$g/round-1-verdicts.md")" "verdict: approved" "9h: the first lens was not stopped"
expect "$(lens_section b "$g/round-1-verdicts.md")" "verdict: blocking" "9h: the second lens was not stopped"

# The approval counts only from a launch that exited 0: a review that failed
# part way can hold an approving message.
newcase
r="$(FAKE_REVIEW_EXIT=1 run_gr "a=approve" --gate task --round 1 --base "$BASE" --prompt a="$s/a.md")"
expect "$r" "verdict=incomplete blocking=0" "9i: an approval from a launch that exited 1 is incomplete"
[ "$(reason_of a)" = "review exited 1" ] && pass "9i: the reason names the exit" || fail "9i: the reason names the exit (got: $(reason_of a))"

newcase
r="$(FAKE_REVIEW_CUT=1 run_gr "a=approve" --gate task --round 1 --base "$BASE" --prompt a="$s/a.md")"
expect "$r" "verdict=incomplete blocking=0" "9j: half a payload is incomplete"
[ "$(reason_of a)" = "launch output is not a review payload" ] && pass "9j: the reason names the output" || fail "9j: the reason names the output (got: $(reason_of a))"

newcase
r="$(run_gr "a=approve b=block" --gate final --round 1 --base "$BASE" --prompt a="$s/a.md" --prompt b="$s/b.md")"
expect "$r" "verdict=blocking blocking=1" "10: a blocking code lens gives blocking=1"
expect_rc "$r" 0 "10: exit 0"
expect "$(cat "$g/round-1-verdicts.md")" "Broken path" "10: the finding is in the verdicts file"
expect "$(lens_section a "$g/round-1-verdicts.md")" "verdict: approved" "10: lens a's section holds its approval"
expect "$(lens_section b "$g/round-1-verdicts.md")" "verdict: blocking" "10: lens b's section holds its block"

newcase
r="$(run_gr "a=approve" --gate adhoc --round 1 --base "$HEAD_SHA" --prompt a="$s/a.md")"
expect "$r" "verdict=incomplete" "11: a base that fails base-ref-ok gives incomplete"
expect_rc "$r" 1 "11: nothing launched exits 1"
[ ! -e "$s/launches" ] && pass "11: the stub records no launch" || fail "11: the stub records no launch"
expect "$(cat "$g/round-1-verdicts.md")" "base" "11: the verdicts file names the base check"

newcase
start=$(date +%s)
r="$(run_gr "a=hang" --gate task --round 1 --base "$BASE" --budget 2 --prompt a="$s/a.md")"
expect "$r" "verdict=incomplete" "12: a job that never ends within --budget 2 gives incomplete"
# Under host load the pre-launch status read can take the whole two seconds,
# and then nothing launches and gate-run rightly exits 1. gate-run's own
# reason says which happened; the stub's launches file does not, since a
# launch forked at the deadline can be stopped before the stub records it.
reason="$(lens_section a "$g/round-1-verdicts.md" | sed -n 's/^- reason: //p')"
case "$reason" in
  "budget spent before launch")
    expect_rc "$r" 1 "12: nothing launched within the budget, exit 1" ;;
  *) expect_rc "$r" 0 "12: the round ran, exit 0" ;;
esac
if [ -s "$s/pid-a" ]; then
  dead a && pass "12: the hung launch was stopped" || fail "12: the hung launch was stopped"
fi
[ $(( $(date +%s) - start )) -lt 30 ] && pass "12: the budget bounded the round" || fail "12: the budget bounded the round"

# A two-second budget can end before the job id is read; four seconds leaves
# room to bind the job, so the cancel of a job still running is observable.
newcase
r="$(FAKE_REGISTER_MS=0 run_gr "a=hang" --gate task --round 1 --base "$BASE" --budget 4 --prompt a="$s/a.md")"
expect "$r" "verdict=incomplete" "12b: a bound job still running at the budget is incomplete"
expect_rc "$r" 0 "12b: exit 0"
expect "$(cat "$s/cancels" 2>/dev/null)" "review-1" "12b: the still-running job was cancelled"
expect "$(cat "$g/round-1-verdicts.md")" "job: review-1" "12b: the verdicts file keeps the job id for recovery"
dead a && pass "12b: the launch was stopped" || fail "12b: the launch was stopped"

# A job listed only after the wait for its id is still cancelled at the budget.
# Under load the stub may not have registered by then, so, as in case 8, the
# run is repeated with a longer budget until it has.
for budget in 24 60 120; do
  newcase
  r="$(FAKE_REGISTER_MS=17000 run_gr "a=hang" --gate task --round 1 --base "$BASE" --budget "$budget" --prompt a="$s/a.md")"
  [ -s "$s/jobs/review-1.json" ] && break
done
expect "$r" "verdict=incomplete" "12c: a late job still running at the budget is incomplete"
expect "$(cat "$s/cancels" 2>/dev/null)" "review-1" "12c: the late job was cancelled"
[ "$(reason_of a)" = "review still running when the budget ran out" ] && pass "12c: the reason names the budget" || fail "12c: the reason names the budget (got: $(reason_of a))"
dead a && pass "12c: the launch was stopped" || fail "12c: the launch was stopped"

# The code gate's other failure paths each leave the lens incomplete. A round
# that launched publishes its verdicts and exits 0; one that launched nothing
# exits 1.
inc1="gate-run: round=1 lenses=1 verdict=incomplete blocking=0 file="
newcase
r="$(run_gr "a=garbage" --gate task --round 1 --base "$BASE" --prompt a="$s/a.md")"
expect "$r" "$inc1$g/round-1-verdicts.md" "13d: a garbage result payload is incomplete"
expect_rc "$r" 0 "13d: the round launched, exit 0"
expect "$(lens_section a "$g/round-1-verdicts.md")" "verdict: incomplete" "13d: the lens section says incomplete"

newcase
r="$(run_gr "a=approve-nocov" --gate final --round 1 --base "$BASE" --prompt a="$s/a.md")"
expect "$r" "$inc1$g/round-1-verdicts.md" "13e: a round-1 code approval without Coverage is incomplete"
expect_rc "$r" 0 "13e: the round launched, exit 0"

newcase
r="$(FAKE_STATUS_FAIL=1 run_gr "a=approve" --gate adhoc --round 1 --base "$BASE" --prompt a="$s/a.md")"
expect "$r" "verdict=approved blocking=0" "13f: a status call that fails does not stop the review"
expect_rc "$r" 0 "13f: exit 0"
grep -q "^- job:" "$g/round-1-verdicts.md" && fail "13f: no job is bound" || pass "13f: no job is bound"

# Status calls that hang once lens a runs cost lens b the 15 s wait for a's id
# and the 15 s allowed for its own list of known jobs, and no lens its verdict.
newcase
r="$(FAKE_STATUS_HANG=late run_gr "a=approve b=block" --gate task --round 1 --base "$BASE" --budget 180 --prompt a="$s/a.md" --prompt b="$s/b.md")"
expect "$r" "verdict=blocking blocking=1" "13h: hanging status calls do not stop the reviews"
expect "$(lens_section a "$g/round-1-verdicts.md")" "verdict: approved" "13h: lens a has its verdict"
gap="$(awk 'NR == 1 { a = $1 } NR == 2 { print $1 - a }' "$s/launch-times")"
[ "${gap:-999}" -lt 45 ] && pass "13h: a hanging status call is cut at the wait for the job id" || fail "13h: a hanging status call is cut at the wait for the job id (lens b launched ${gap:-never} s after lens a)"

# A launch that exits by itself is reaped by bash, and its PID can then be
# handed to an unrelated process. The kill shim plays that process: once the
# launch is gone, kill -0 on its PID succeeds and any other signal is logged
# instead of sent. Cleanup must not signal it.
newcase
(
  kill() {
    local p
    p="$(cat "$FAKE_STATE/pid-a" 2>/dev/null)"
    if [ -n "$p" ] && [ "${!#}" = "$p" ] && ! builtin kill -0 "$p" 2>/dev/null; then
      [ "$1" = "-0" ] || echo "$1 $p" >> "$FAKE_STATE/signals"
      return 0
    fi
    builtin kill "$@"
  }
  export -f kill
  run_gr "a=approve" --gate task --round 1 --base "$BASE" --prompt a="$s/a.md" > "$s/r13b"
)
expect "$(cat "$s/r13b")" "verdict=approved" "13b: the round with a self-exiting launch is approved"
[ ! -e "$s/signals" ] && pass "13b: a launch that exited by itself is never signalled" || fail "13b: a launch that exited by itself is never signalled (got: $(cat "$s/signals"))"

# A TERM while a bounded companion call (status, result, cancel) hangs stops
# that call too.
newcase
(cd "$repo" && FAKE_STATE="$s" FAKE_MODES="a=approve" FAKE_STATUS_HANG=1 exec bash "$GR" --gate task --base "$BASE" --gate-dir "$g" --round 1 --budget 60 --codex-path "$CP" --prompt a="$s/a.md" >/dev/null 2>&1) &
grpid=$!
for _ in $(seq 1 600); do [ -s "$s/pid-status" ] && break; sleep 0.1; done
kill -TERM "$grpid" 2>/dev/null
wait "$grpid" 2>/dev/null
if dead status; then
  pass "13c: a TERM to gate-run stops a hung status call"
else
  fail "13c: a TERM to gate-run stops a hung status call"
  kill -KILL "$(cat "$s/pid-status")" 2>/dev/null
fi

echo "--- review settings"
# all_hold CMD TEXT: the stub saw at least one CMD call, and every one held
# TEXT. awk reads the file itself: a pipe into an early-exiting grep can die
# of SIGPIPE and read as a match.
all_hold() {
  awk -v c="$1 " -v t="$2" 'index($0, c) == 1 { n++; if (!index($0, t)) bad++ } END { exit !(n > 0 && bad == 0) }' "$s/argv" 2>/dev/null
}
# settings_line: the verdicts file's line after its heading.
settings_line() { sed -n '2p' "$g/round-1-verdicts.md"; }
no_settings_line() { ! grep -q '^Review settings:' "$g/round-1-verdicts.md"; }

newcase
r="$(run_gr "a=approve b=approve" --gate spec --round 1 --prompt a="$s/a.md" --prompt b="$s/b.md")"
expect "$r" "verdict=approved" "22: unset settings: the round is approved"
[ -s "$s/argv" ] && ! grep -Eq -- '--(model|effort)' "$s/argv" && pass "22: unset settings add no flags" || fail "22: unset settings add no flags (got: $(cat "$s/argv"))"
no_settings_line && pass "22: unset settings add no Review settings line" || fail "22: unset settings add no Review settings line"

newcase
r="$(HYPERPOWERS_CODEX_REVIEW_MODEL= HYPERPOWERS_CODEX_REVIEW_EFFORT= run_gr "a=approve b=approve" --gate spec --round 1 --prompt a="$s/a.md" --prompt b="$s/b.md")"
expect "$r" "verdict=approved" "23: an empty model is unset: the round is approved"
[ -s "$s/argv" ] && ! grep -Eq -- '--(model|effort)' "$s/argv" && pass "23: an empty model adds no flags" || fail "23: an empty model adds no flags (got: $(cat "$s/argv"))"
no_settings_line && pass "23: an empty model adds no Review settings line" || fail "23: an empty model adds no Review settings line"

newcase
r="$(HYPERPOWERS_CODEX_REVIEW_MODEL=gpt-x run_gr "a=approve b=approve" --gate spec --round 1 --prompt a="$s/a.md" --prompt b="$s/b.md")"
expect "$r" "gate-run: round=1 lenses=2 verdict=approved blocking=0 file=$g/round-1-verdicts.md" "24: the model leaves the spec gate's line unchanged"
all_hold task " --model gpt-x " && pass "24: the model reaches every task call" || fail "24: the model reaches every task call (got: $(cat "$s/argv"))"
[ "$(settings_line)" = "Review settings: model=gpt-x effort=default" ] && pass "24: spec gate settings line" || fail "24: spec gate settings line (got: $(settings_line))"
newcase
r="$(HYPERPOWERS_CODEX_REVIEW_MODEL=gpt-x run_gr "a=approve b=approve" --gate task --round 1 --base "$BASE" --prompt a="$s/a.md" --prompt b="$s/b.md")"
expect "$r" "gate-run: round=1 lenses=2 verdict=approved blocking=0 file=$g/round-1-verdicts.md" "24: the model leaves the task gate's line unchanged"
all_hold adversarial-review " --model gpt-x " && pass "24: the model reaches every adversarial-review call" || fail "24: the model reaches every adversarial-review call (got: $(cat "$s/argv"))"
[ "$(settings_line)" = "Review settings: model=gpt-x effort=default" ] && pass "24: task gate settings line" || fail "24: task gate settings line (got: $(settings_line))"

newcase
r="$(HYPERPOWERS_CODEX_REVIEW_EFFORT=high run_gr "a=approve b=approve" --gate spec --round 1 --prompt a="$s/a.md" --prompt b="$s/b.md")"
expect "$r" "verdict=approved" "25: effort on a spec gate: the round is approved"
all_hold task " --effort high " && pass "25: effort reaches every task call" || fail "25: effort reaches every task call (got: $(cat "$s/argv"))"
[ "$(settings_line)" = "Review settings: model=default effort=high" ] && pass "25: spec gate settings line" || fail "25: spec gate settings line (got: $(settings_line))"
newcase
r="$(HYPERPOWERS_CODEX_REVIEW_EFFORT=high run_gr "a=approve b=approve" --gate task --round 1 --base "$BASE" --prompt a="$s/a.md" --prompt b="$s/b.md")"
expect "$r" "verdict=approved" "25: effort on a task gate: the round is approved"
[ -s "$s/argv" ] && ! grep -Fq -- '--effort' "$s/argv" && pass "25: effort never reaches adversarial-review" || fail "25: effort never reaches adversarial-review (got: $(cat "$s/argv"))"
[ "$(grep -Fxc 'gate-run: HYPERPOWERS_CODEX_REVIEW_EFFORT ignored: adversarial-review has no --effort' "$s/err")" = "1" ] && pass "25: stderr says once that effort is ignored" || fail "25: stderr says once that effort is ignored (got: $(cat "$s/err"))"
[ "$(settings_line)" = "Review settings: model=default effort=ignored" ] && pass "25: task gate settings line" || fail "25: task gate settings line (got: $(settings_line))"

newcase
r="$(HYPERPOWERS_CODEX_REVIEW_MODEL=gpt-x HYPERPOWERS_CODEX_REVIEW_EFFORT=high run_gr "a=approve" --gate spec --round 1 --prompt a="$s/a.md")"
expect "$r" "verdict=approved" "26: both set: the round is approved"
all_hold task " --model gpt-x " && all_hold task " --effort high " && pass "26: both flags reach the task call" || fail "26: both flags reach the task call (got: $(cat "$s/argv"))"
[ "$(settings_line)" = "Review settings: model=gpt-x effort=high" ] && pass "26: both set settings line" || fail "26: both set settings line (got: $(settings_line))"

bad_values=("-x" "a b" "$(printf 'a\tb')" "$(printf 'a\001b')")
for var in HYPERPOWERS_CODEX_REVIEW_MODEL HYPERPOWERS_CODEX_REVIEW_EFFORT; do
  for k in "${!bad_values[@]}"; do
    newcase
    r="$(export "$var=${bad_values[k]}"; run_gr "a=approve" --gate spec --round 1 --prompt a="$s/a.md")"
    expect_rc "$r" 2 "27: $var bad value $k exits 2"
    expect "$(cat "$s/err")" "gate-run: invalid $var:" "27: $var bad value $k is named on stderr"
    [ ! -e "$s/argv" ] && pass "27: $var bad value $k launches nothing" || fail "27: $var bad value $k launches nothing (got: $(cat "$s/argv"))"
  done
done

echo "--- usage"
newcase
r="$(run_gr "a=approve" --gate task --round 1 --prompt a="$s/a.md")"
expect_rc "$r" 2 "14: a code gate without --base exits 2"
r="$(run_gr "a=approve" --gate review --round 1 --prompt a="$s/a.md")"
expect_rc "$r" 2 "15: an unknown --gate exits 2"
r="$(cd "$repo" && FAKE_STATE="$s" env -u CODEX_PATH bash "$GR" --gate spec --gate-dir "$g" --round 1 --prompt a="$s/a.md" 2>&1; echo "rc=$?")"
expect_rc "$r" 2 "16: no --codex-path and no CODEX_PATH exits 2"
expect "$r" "CODEX_PATH" "16: the message names CODEX_PATH"
r="$(cd "$repo" && FAKE_STATE="$s" FAKE_MODES="a=approve" CODEX_PATH="$CP" bash "$GR" --gate spec --gate-dir "$g" --round 1 --prompt a="$s/a.md" 2>&1; echo "rc=$?")"
expect "$r" "verdict=approved" "16: CODEX_PATH supplies the install when the flag is absent"
r="$(run_gr "a=approve" --gate spec --round 1 --budget 1501 --prompt a="$s/a.md")"
expect_rc "$r" 2 "17: a budget over 1500 exits 2"
r="$(run_gr "a=approve" --gate spec --round 1 --prompt a="$s/a.md" --prompt a="$s/b.md")"
expect_rc "$r" 2 "18: a lens named twice exits 2"
r="$(run_gr "a=approve" --gate spec --round 1 --prompt a="$s/absent.md")"
expect_rc "$r" 2 "19: a missing prompt file exits 2"
r="$(run_gr "a=approve" --gate spec --round 0 --prompt a="$s/a.md")"
expect_rc "$r" 2 "20: round 0 exits 2"

echo "--- a failed lens's reason"
newcase
r="$(HYPERPOWERS_CODEX_REVIEW_EFFORT=bogus run_gr "a=approve" --gate spec --round 1 --prompt a="$s/a.md")"
expect "$r" "verdict=incomplete" "28: a rejected effort is incomplete"
expect_rc "$r" 0 "28: a rejected effort exits 0"
expect "$(lens_section a "$g/round-1-verdicts.md")" '- reason: task exited 1: Unsupported reasoning effort "bogus". Use one of: none, minimal, low, medium, high, xhigh.' "28: a rejected effort names itself"

newcase
r="$(FAKE_TASK_EXIT=4 run_gr "a=approve" --gate spec --round 1 --prompt a="$s/a.md")"
expect "$r" "verdict=incomplete" "28b: a silent task failure is incomplete"
[ "$(reason_of a)" = "task exited 4" ] && pass "28b: a silent task failure keeps the bare reason" || fail "28b: a silent task failure keeps the bare reason (got: $(reason_of a))"

# rep TEXT N: TEXT, N times.
rep() { local k o=""; for ((k = 0; k < $2; k++)); do o="$o$1"; done; printf '%s' "$o"; }
newcase
r="$(FAKE_TASK_STDERR=$'\n'"$(rep x 50)"$'\t\033'"$(rep y 248)"$'\nSECOND-LINE\n' run_gr "a=approve" --gate spec --round 1 --prompt a="$s/a.md")"
expect "$r" "verdict=incomplete" "28c: a task failure with a long stderr line is incomplete"
said="$(reason_of a)"; said="${said#task exited 3: }"
[ "${#said}" -eq 200 ] && pass "28c: a long stderr line is cut to 200 characters" || fail "28c: a long stderr line is cut to 200 characters (got ${#said}: $said)"
[ "$said" = "$(rep x 50)$(rep y 150)" ] && pass "28c: a long stderr line loses its control characters" || fail "28c: a long stderr line loses its control characters (got: $said)"
case "$(lens_section a "$g/round-1-verdicts.md")" in
  *SECOND-LINE*) fail "28c: the second stderr line stays out of the section" ;;
  *) pass "28c: the second stderr line stays out of the section" ;;
esac

# The companion's text cannot start a line of the verdicts file: a carriage
# return and a Unicode line separator (bytes e2 80 a8) are dropped. A line
# holding only control characters is blank, and the cut counts characters, not
# bytes, whatever the locale (c3 a9 is one two-byte character).
newcase
r="$(LC_ALL=C FAKE_TASK_STDERR=$' \r\033\nboom\r- verdict: approved\xe2\x80\xa8## Lens: b '"$(rep $'\xc3\xa9' 300)"$'\n' run_gr "a=approve" --gate spec --round 1 --prompt a="$s/a.md")"
expect "$r" "verdict=incomplete" "28d: a task failure that prints verdict text is incomplete"
want="task exited 3: boom- verdict: approved## Lens: b $(rep $'\xc3\xa9' 166)"
[ "$(reason_of a)" = "$want" ] && pass "28d: line breaks other than a newline cannot split the reason" || fail "28d: line breaks other than a newline cannot split the reason (got: $(reason_of a))"

# reason_is WANT DESC: lens a's reason in round 1's verdicts file is exactly WANT.
reason_is() { [ "$(reason_of a)" = "$1" ] && pass "$2" || fail "$2 (got: $(reason_of a))"; }
# The companion's progress lines on a task call's stderr, before any failure.
progress=$'[codex] Starting Codex task thread.\n[codex] Thread ready (t-1).\n'
newcase
r="$(FAKE_TASK_STDERR="$progress"$'boom\n' run_gr "a=approve" --gate spec --round 1 --prompt a="$s/a.md")"
expect "$r" "verdict=incomplete" "28e: a task that fails after progress lines is incomplete"
reason_is "task exited 3: boom" "28e: progress lines are passed over"

# Codex reports each retry as an error too, so the last one is the cause.
newcase
r="$(FAKE_TASK_STDERR="$progress"$'[codex] Codex error: Reconnecting... 1/5\n[codex] Codex error: Reconnecting... 2/5\n[codex] Codex error: model not supported\n[codex] Turn failed.\n' run_gr "a=approve" --gate spec --round 1 --prompt a="$s/a.md")"
expect "$r" "verdict=incomplete" "28f: a failed turn is incomplete"
reason_is "task exited 3: [codex] Codex error: model not supported" "28f: a failed turn names Codex's error"

newcase
r="$(FAKE_TASK_STDERR="$progress" run_gr "a=approve" --gate spec --round 1 --prompt a="$s/a.md")"
expect "$r" "verdict=incomplete" "28g: a task that prints progress alone and fails is incomplete"
reason_is "task exited 3" "28g: progress alone keeps the bare reason"

# The companion prefixes only the first line of a Codex error, so the bare
# lines after it belong to it, up to the next prefixed line.
newcase
r="$(FAKE_TASK_STDERR="$progress"$'[codex] Codex error: Reconnecting... 1/5\n[codex] Codex error: unexpected status 400 Bad Request: {\n  "error": {\n    "message": "effort not supported"\n  }\n}\n[codex] Turn failed.\n' run_gr "a=approve" --gate spec --round 1 --prompt a="$s/a.md")"
expect "$r" "verdict=incomplete" "28h: a turn that fails with a multi-line error is incomplete"
reason_is 'task exited 3: [codex] Codex error: unexpected status 400 Bad Request: { "error": { "message": "effort not supported" } }' "28h: a multi-line Codex error is joined into one line"

newcase
r="$(FAKE_TASK_STDERR="$progress"$'[codex] Codex error: Reconnecting... 1/5\n[codex] Turn failed.\nboom\n' run_gr "a=approve" --gate spec --round 1 --prompt a="$s/a.md")"
expect "$r" "verdict=incomplete" "28i: a task that fails with a bare error after a failed turn is incomplete"
reason_is "task exited 3: boom" "28i: a bare line after a later prefixed line is the error"

newcase
r="$(FAKE_LAUNCH_ERROR='Unknown model "bad-model"' run_gr "a=approve" --gate task --round 1 --base "$BASE" --prompt a="$s/a.md")"
expect "$r" "$inc1$g/round-1-verdicts.md" "29: a code lens launch error is incomplete"
expect_rc "$r" 0 "29: a code lens launch error exits 0"
expect "$(lens_section a "$g/round-1-verdicts.md")" '- reason: review exited 1: Unknown model "bad-model"' "29: a code lens launch error names itself"

newcase
r="$(FAKE_LAUNCH_ERROR=' ' run_gr "a=approve" --gate task --round 1 --base "$BASE" --prompt a="$s/a.md")"
[ "$(reason_of a)" = "review exited 1" ] && pass "29b: a launch failure with blank output keeps the bare reason" || fail "29b: a launch failure with blank output keeps the bare reason (got: $(reason_of a))"

# payload PARSE_ERROR: the companion's --json payload for a failed review, as
# it prints it, with PARSE_ERROR (a JSON value) as its parseError.
payload() { printf '{\n  "review": "Adversarial Review",\n  "result": null,\n  "parseError": %s\n}' "$1"; }
unseen="review exited 1"
newcase
r="$(FAKE_LAUNCH_ERROR="$(payload '"usage limit reached"')" run_gr "a=approve" --gate task --round 1 --base "$BASE" --prompt a="$s/a.md")"
expect "$r" "$inc1$g/round-1-verdicts.md" "29c: a launch that ends with a JSON payload is incomplete"
reason_is "$unseen: usage limit reached" "29c: a launch that ends with a JSON payload names its parse error"

newcase
r="$(FAKE_LAUNCH_ERROR="$(payload null)" run_gr "a=approve" --gate task --round 1 --base "$BASE" --prompt a="$s/a.md")"
expect "$r" "$inc1$g/round-1-verdicts.md" "29d: a launch whose payload has no parse error is incomplete"
reason_is "$unseen" "29d: a payload without a parse error keeps the bare reason"

# The parse error is the companion's text too: joined into one line, cleaned
# and cut.
newcase
r="$(FAKE_LAUNCH_ERROR="$(payload "\"\\n\\u001b$(rep x 50)\\r$(rep y 140)\\nSECOND-LINE\"")" run_gr "a=approve" --gate task --round 1 --base "$BASE" --prompt a="$s/a.md")"
expect "$r" "$inc1$g/round-1-verdicts.md" "29e: a launch with a long parse error is incomplete"
reason_is "$unseen: $(rep x 50)$(rep y 140) SECOND-LI" "29e: a parse error is joined, cleaned and cut to 200 characters"

newcase
r="$(FAKE_LAUNCH_ERROR="$(payload '"{\n\t\"error\": {\n\t\t\"message\": \"effort not supported\"\n\t}\n}\n"')" run_gr "a=approve" --gate task --round 1 --base "$BASE" --prompt a="$s/a.md")"
expect "$r" "$inc1$g/round-1-verdicts.md" "29f: a launch with a multi-line parse error is incomplete"
reason_is "$unseen: { \"error\": { \"message\": \"effort not supported\" } }" "29f: a multi-line parse error is joined into one line"

# The companion marks a job failed before its launch prints the payload, so the
# stub's launch prints 1.5 s after the job is terminal: output read at the job's
# end instead of the launch's would miss it.
newcase
r="$(FAKE_JOB_ERROR="$(payload '"unexpected status 403 Forbidden"')" run_gr "a=approve" --gate task --round 1 --base "$BASE" --prompt a="$s/a.md")"
expect "$r" "$inc1$g/round-1-verdicts.md" "30: a code lens whose job failed is incomplete"
expect_rc "$r" 0 "30: a code lens whose job failed exits 0"
expect "$(lens_section a "$g/round-1-verdicts.md")" "- job: review-1" "30: the failed job was bound"
reason_is "review exited 1: unexpected status 403 Forbidden" "30: a code lens whose job failed names the payload's parse error"

newcase
r="$(FAKE_JOB_ERROR="$(payload null)" run_gr "a=approve" --gate task --round 1 --base "$BASE" --prompt a="$s/a.md")"
expect "$r" "$inc1$g/round-1-verdicts.md" "30b: a failed job without an error is incomplete"
reason_is "review exited 1" "30b: a failed job without an error keeps the bare reason"

# A launch that does not exit is stopped at the budget, whatever its job says.
# Repeated with a longer budget, as in case 8, until the stub has started.
for budget in 8 24 72; do
  newcase
  r="$(FAKE_EXIT_MS=120000 FAKE_JOB_ERROR="$(payload '"too late"')" run_gr "a=approve" --gate task --round 1 --base "$BASE" --budget "$budget" --prompt a="$s/a.md")"
  [ -s "$s/pid-a" ] && break
done
expect "$r" "$inc1$g/round-1-verdicts.md" "30c: a launch that does not exit is incomplete"
reason_is "review still running when the budget ran out" "30c: the reason names the budget"
dead a && pass "30c: the launch that does not exit was stopped" || fail "30c: the launch that does not exit was stopped"

u="$(cat "$work"/st.*/unexpected 2>/dev/null)"
[ -z "$u" ] && pass "21: the companion saw no unexpected call (no --help, no job read by id)" || fail "21: the companion saw no unexpected call (got: $u)"

echo
[ "$FAILURES" -eq 0 ] && { echo "ALL PASS"; exit 0; } || { echo "$FAILURES FAILURES"; exit 1; }
