#!/usr/bin/env bash
# sdd-common.sh — shared derivations for the SDD workspaces. Sourced, never
# executed, by sdd-dir, sdd-state, tracked-job, codex-review-dir,
# gate-telemetry, ungated-ledger and, read-only, by hooks/session-start. It
# must stay free of side effects at source time (no set -e, no trap, no
# output) and bash 3.2 compatible.
# Supported setup: one host, one controller session per plan, and the human partner's own repositories.
#
# The key hashes the physical common git directory. Every linked worktree of
# a clone shares it, so every session on a host resolves to one plain root,
# $XDG_CACHE_HOME/hyperpowers/sdd/<key>, and one live ledger per plan; the
# pre-6.17 key hashed the per-worktree git directory and split a plan across
# worktrees.

# The prefix of every message this library prints: the tool that called it.
# sdd-dir and sdd-state set it before sourcing; any other sourcer prints
# under its own name.
HP_PROG=${HP_PROG:-${0##*/}}

# The lookup memo (below) lives for one process. A value inherited from the
# environment is not this process's and must never answer a lookup.
unset HP_MEMO HP_MEMO_VAL

hp_cache_root() { printf '%s\n' "${XDG_CACHE_HOME:-$HOME/.cache}/hyperpowers"; }

# Physical absolute path of a directory (symlinks resolved).
hp_physical_dir() { (cd "$1" 2>/dev/null && pwd -P); }

# --- lookup memo ------------------------------------------------------------
# One sdd-state or sdd-dir call asks the same questions about the plan's
# repository many times: its git and common directories, its top level and
# its state key. Each answer costs a git process,
# and most callers run in a $( ) subshell, so a cache filled there would be
# lost. hp_memo_prime asks once, in the calling shell, for one absolute
# directory, and records the answers in HP_MEMO, which subshells inherit.
# Only the prime writes the memo, and only for a directory its caller names.
# Only answers that cannot change while one call runs are kept. A prime that
# cannot read every answer cleanly records nothing, and each lookup asks git
# as before.
# Entries are "\n<field> <dir>\t<value>"; a directory holding a newline or a
# tab, or a value holding a newline, is never recorded.
hp_memo_get() { # <field> <dir>: 0 and HP_MEMO_VAL set when the memo holds it
  local nl=$'\n' tab=$'\t' p
  p="$nl$1 $2$tab"
  case "${HP_MEMO-}" in *"$p"*) ;; *) return 1 ;; esac
  HP_MEMO_VAL=${HP_MEMO#*"$p"}
  HP_MEMO_VAL=${HP_MEMO_VAL%%"$nl"*}
}
hp_memo_prime() { # <absolute directory>
  local d=$1 nl=$'\n' tab=$'\t' out gd top cdir common key
  case "$d" in /*) ;; *) return 0 ;; esac
  case "$d" in *"$nl"*|*"$tab"*) return 0 ;; esac
  hp_memo_get common "$d" && return 0
  out=$(git -C "$d" rev-parse --path-format=absolute --git-dir --show-toplevel --git-common-dir 2>/dev/null) || return 0
  # Exactly three lines. Git 2.23-2.30 echoes --path-format as a fourth.
  case "$out" in *"$nl"*"$nl"*"$nl"*) return 0 ;; *"$nl"*"$nl"*) ;; *) return 0 ;; esac
  gd=${out%%"$nl"*}; out=${out#*"$nl"}
  top=${out%%"$nl"*}; cdir=${out#*"$nl"}
  case "$gd" in /*) ;; *) return 0 ;; esac
  case "$top" in /*) ;; *) return 0 ;; esac
  case "$cdir" in /*) ;; *) return 0 ;; esac
  [ -d "$cdir" ] || return 0
  common=$(hp_physical_dir "$cdir") || return 0
  key=$(printf '%s' "$common" | git -C "$d" hash-object --stdin 2>/dev/null) || return 0
  [ -n "$key" ] || return 0
  case "$top$common$key" in *"$nl"*) return 0 ;; esac
  HP_MEMO="${HP_MEMO-}${nl}gitdir $d${tab}$gd${nl}toplevel $d${tab}$top${nl}common $d${tab}$common${nl}key $d${tab}$key"
  return 0
}
# <plan file>: prime the plan's physical directory, as hp_plan_dir derives it.
hp_memo_prime_plan() {
  local d
  [ -L "$1" ] && return 0
  [ -f "$1" ] || return 0
  d=$(cd "$(dirname "$1")" 2>/dev/null && pwd -P) || return 0
  hp_memo_prime "$d"
}
# <dir> -> its top level, as git -C <dir> rev-parse --show-toplevel prints it.
hp_git_toplevel() {
  if hp_memo_get toplevel "$1"; then printf '%s\n' "$HP_MEMO_VAL"; return 0; fi
  git -C "$1" rev-parse --show-toplevel
}

# <repo-dir> -> physical absolute common git directory.
hp_common_dir() {
  local d
  if hp_memo_get common "$1"; then printf '%s\n' "$HP_MEMO_VAL"; return 0; fi
  d=$(git -C "$1" rev-parse --path-format=absolute --git-common-dir 2>/dev/null) || d=""
  # Git 2.23-2.30 does not know --path-format: it echoes the flag as a second
  # line and exits 0, so only a single line naming a directory is trusted.
  case "$d" in *"
"*) d="" ;; esac
  if [ -z "$d" ] || [ ! -d "$d" ]; then
    d=$(git -C "$1" rev-parse --git-common-dir 2>/dev/null) || return 1
    case "$d" in /*) ;; *) d="$(hp_physical_dir "$1")/$d" ;; esac
  fi
  hp_physical_dir "$d"
}

# <repo-dir> -> the state key, hashed with the repository's own object format.
hp_key() {
  local d
  if hp_memo_get key "$1"; then printf '%s\n' "$HP_MEMO_VAL"; return 0; fi
  d=$(hp_common_dir "$1") || return 1
  printf '%s' "$d" | git -C "$1" hash-object --stdin
}

# <repo-dir> -> the pre-state key (hash of the absolute git directory), kept
# so readers still find workspaces an older plugin wrote.
hp_legacy_key() {
  printf '%s' "$(git -C "$1" rev-parse --absolute-git-dir)" | git -C "$1" hash-object --stdin
}

# <repo-dir> -> the plain root sdd/<key>, which holds plans/<ws>/ and sits
# beside the repository lock sdd/<key>.lock. It fails outside a repository
# rather than naming an unkeyed shared path.
hp_plain_root() { local k; k=$(hp_key "$1") || return 1; printf '%s/sdd/%s\n' "$(hp_cache_root)" "$k"; }

hp_session_id() { printf '%s\n' "${HYPERPOWERS_SESSION_ID:-${CLAUDE_CODE_SESSION_ID:-}}"; }
hp_utc_now() { date -u +%Y-%m-%dT%H:%M:%SZ; }
# Millisecond UTC for lines the stop guard compares against transcript
# timestamps; macOS date has no sub-second field, node is always present.
hp_utc_now_ms() { node -e 'process.stdout.write(new Date().toISOString())' 2>/dev/null || hp_utc_now; }

# hp_ledger_append LEDGER LINE: the one way a machine-written line reaches a
# ledger. The ledger is only ever appended to, never truncated or replaced:
# the controller appends prose to it without the lock, and any shrinking step
# could delete such an append. A failed write can leave an unterminated
# fragment. The next append saves it as one line in fragments.log beside the
# ledger, then ends it with a tab-"#fragment" marker line that the completion
# readers skip. A controller append that lands on an unended fragment glues to
# it, which is what an unlocked append always did and loses no data. Success
# means the tail really is LINE.
hp_ledger_append() { # <ledger> <line>
  local ledger=$1 line=$2 last cut
  if [ -s "$ledger" ]; then
    last=$(tail -c 1 "$ledger" | od -An -c | tr -d ' ')
    if [ "$last" != '\n' ]; then
      # One no-follow open: a symlink planted at fragments.log must not send
      # ledger text elsewhere, and a failure leaves the ledger untouched.
      node -e 'const fs=require("fs"),c=fs.constants;const b=fs.readFileSync(process.argv[1]);const f=b.subarray(b.lastIndexOf(10)+1).toString();const fd=fs.openSync(process.argv[2],c.O_WRONLY|c.O_APPEND|c.O_CREAT|c.O_NOFOLLOW,0o644);fs.writeSync(fd,process.argv[3]+" "+f+"\n");fs.closeSync(fd)' "$ledger" "$(dirname "$ledger")/fragments.log" "$(hp_utc_now)" 2>/dev/null || return 1
      printf '\t#fragment\n' >> "$ledger" || return 1
    fi
  fi
  if [ -n "${HYPERPOWERS_TEST_FAIL_APPEND:-}" ]; then
    # 1 cuts the last 15 bytes;
    # a larger number cuts that many (inside the sha).
    case "$HYPERPOWERS_TEST_FAIL_APPEND" in *[!0-9]*|1) cut=15 ;; *) cut=$HYPERPOWERS_TEST_FAIL_APPEND ;; esac
    cut=$(( ${#line} > cut ? ${#line} - cut : 0 ))
    printf '%s' "${line:0:$cut}" >> "$ledger"
  else
    printf '%s\n' "$line" >> "$ledger" || return 1
  fi
  last=$(tail -c 1 "$ledger" | od -An -c | tr -d ' ')
  [ "$last" = '\n' ] && [ "$(tail -n 1 "$ledger")" = "$line" ]
}

# hp_ledger_records LEDGER: the ledger's lines that are records. An
# unterminated last line and any line ending in tab-"#fragment" are remains
# of an interrupted write, never records, even when their prefix reads like
# one. Every reader of a ledger line goes through here: sdd-state's
# readers of start and completion lines, tracked-job's once-key check, and
# session-start's session-line check.
# 2 when unreadable. A NUL byte is dropped before the snapshot, as the
# substitution would drop it anyway, so bash prints no warning for it.
# The ledger is read once and every decision comes from that one snapshot:
# a second read could find a line appended in between, without its newline,
# at the end of the file and take it for a record.
hp_ledger_records() { # <ledger>
  local snap body tab
  tab=$(printf '\t')
  [ -r "$1" ] || return 2
  # The sentinel keeps the trailing newlines the substitution would strip.
  snap=$(LC_ALL=C tr -d '\000' < "$1" && printf x) || return 2
  snap=${snap%x}
  # Test seam: HYPERPOWERS_TEST_WRITER_AT=ledger-records-after-read:<text>
  # appends <text>, without a newline, to the ledger once the snapshot is
  # taken. The marker file named by HYPERPOWERS_TEST_SEAM_MARK is the
  # once-flag, since callers run this in substitutions that cannot clear
  # the variable.
  case "${HYPERPOWERS_TEST_WRITER_AT:-}" in
    ledger-records-after-read:*)
      if [ -n "${HYPERPOWERS_TEST_SEAM_MARK:-}" ] && [ ! -e "$HYPERPOWERS_TEST_SEAM_MARK" ]; then
        : > "$HYPERPOWERS_TEST_SEAM_MARK"
        printf '%s' "${HYPERPOWERS_TEST_WRITER_AT#*:}" >> "$1"
      fi ;;
  esac
  case "$snap" in
    *$'\n') body=$snap ;;
    *$'\n'*) body=${snap%"${snap##*$'\n'}"} ;;
    *) body= ;;
  esac
  printf '%s' "$body" | grep -v "${tab}#fragment\$"
  return 0
}

# hp_complete_ere N: prints the ERE a ledger record must match to mark task
# N complete: after optional leading whitespace, an optional "-" or "*" list
# marker with whitespace after it, and optional "**", "__", "*" or "_"
# emphasis, "Task N: complete", an optional closing "**", "__", "*" or "_",
# then the end of the line, whitespace, "(", "." or ",". The stop guard's
# completePattern (hooks/lib/stop-guard.mjs) is the same rule in JS, held
# equal by the parity table in tests/hooks/test-sdd-stop-guard.sh; callers
# grep with LC_ALL=C, so [[:space:]] is the ASCII set that JS class lists.
hp_complete_ere() { # <n>
  printf '^[[:space:]]*([-*][[:space:]]+)?(\\*\\*|__|\\*|_)?Task %s: complete(\\*\\*|__|\\*|_)?([[:space:](.,]|$)' "$1"
}

# <plan-file> -> physical directory of the plan. The plan must be an existing
# regular file inside a repository: a mistyped path never earns a workspace.
hp_plan_dir() {
  local d
  # The plan must be a regular file git can carry, not a link out of the repo.
  [ -L "$1" ] && return 1
  [ -f "$1" ] || return 1
  d=$(cd "$(dirname "$1")" 2>/dev/null && pwd -P) || return 1
  hp_memo_get gitdir "$d" || git -C "$d" rev-parse --git-dir >/dev/null 2>&1 || return 1
  printf '%s\n' "$d"
}
# <plan-file> -> repo-relative path of the plan.
hp_plan_rel() {
  local d top abs
  d=$(hp_plan_dir "$1") || return 1
  top=$(hp_physical_dir "$(hp_git_toplevel "$d")")
  abs="$d/$(basename "$1")"
  printf '%s\n' "${abs#"$top"/}"
}
# <plan-file> -> <slug>-<hash8>, the workspace name, identical on every host.
hp_plan_ws_name() {
  local d rel slug hash8
  d=$(hp_plan_dir "$1") || return 1
  rel=$(hp_plan_rel "$1")
  slug=$(basename "$rel"); slug=${slug%.*}
  # A workspace name never starts with a dot: a dotted entry under plans/
  # is a removal's tomb (.removing-<ws>-<pid>), and a plan file named like
  # one must not be taken for it.
  slug=${slug#"${slug%%[!.]*}"}; [ -n "$slug" ] || slug=plan
  hash8=$(printf '%s' "$rel" | git -C "$d" hash-object --stdin | cut -c1-8)
  printf '%s-%s\n' "$slug" "$hash8"
}

# --- plan graph -------------------------------------------------------------
# The awk rules that skip fenced blocks, shared by every reader of plan text
# so a heading or field line is hidden by exactly the same blocks wherever it
# is read. A fence closes only on a run of its own character at least as long
# as the opening one, as CommonMark reads it: a shorter run or the other
# character inside a block is content, and toggling on every fence line would
# invert the state for the rest of the plan. Splice it into an awk program
# before the rules that read lines; it uses the variables fence and run.
HP_AWK_FENCE='
    /^(```|~~~)/ { match($0, /^(`+|~+)/); run = substr($0, 1, RLENGTH); if (fence == "") fence = run; else if (substr(run, 1, 1) == substr(fence, 1, 1) && RLENGTH >= length(fence)) fence = ""; next }
    fence != "" { next }
'
# <plan text file> -> one "task=N depends=<list|none>" line per "### Task N:"
# heading, in heading order. The "**Depends on:**" line under a heading
# names the tasks whose completion lines must exist before the task may be
# started; a plan with no such line on any task predates the dependency
# design and is read as serial (each task depends on every earlier one), so
# existing plans behave as they always did. Everything that can make the
# graph lie is a parse error here rather than a surprise at start time.
# A fenced code block is text: an implementation plan embeds fixture plans in
# its steps, and their headings must not become tasks of the plan itself.
# "## Stage N: <name>" headings group tasks and are not an
# ordering: a task's order comes from its Depends on line alone. A task whose
# heading reads "### Task N: Checkpoint: <question>" carries "**Kind:**
# checkpoint", and the controller runs it itself (checkpoint.md). With
# --meta each line also carries kind=<task|checkpoint> and stage=<n|none>;
# without it the output is exactly the graph, which deps, start, done,
# status and next parse. With --titles each line ends with title=<text>, the
# heading after "### Task N: " minus trailing blanks, which todos prints.
hp_plan_graph() {
  local meta=0 titles=0 f errf out rc
  if [ "${1:-}" = --meta ]; then meta=1; shift; elif [ "${1:-}" = --titles ]; then titles=1; shift; fi
  f=$1
  errf=$(mktemp "${TMPDIR:-/tmp}/sdd-graph.XXXXXX") || return 2
  # One program both validates and emits: its END block prints task
  # lines only after every check passes, so stdout is empty on error,
  # and a second copy of the grammar could drift from the validator
  # and emit a graph it never checked.
  out=$(awk -v meta="$meta" -v titles="$titles" "$HP_AWK_FENCE"'
    # A heading that names a numbered stage must be "## Stage N: <name>"; a
    # stage heading resets the current task, so a line between it and the
    # next task heading belongs to no task. The stage number is "sn", not
    # "s": the END block already uses "s" as an array, and awk refuses a
    # name used both ways.
    /^#+[ \t]+Stage[ \t]+[0-9]/ && !/^## Stage [0-9]+: [^ \t]/ { printf "malformed stage heading: %s\n", $0 > "/dev/stderr"; bad = 1; exit 2 }
    /^## Stage [0-9]+: / { sn = $0; sub(/^## Stage /, "", sn); sub(/:.*$/, "", sn); if (sn in sseen) { printf "duplicate stage: %s\n", sn > "/dev/stderr"; bad = 1; exit 2 } sseen[sn] = 1; stage = sn; cur = ""; next }
    # A heading that starts like a task but is not "### Task N:" plus a space
    # or the line end would otherwise drop the task silently, or carry shell
    # text into the task id. That holds at every heading level and spacing too:
    # task-brief reads "## Task 1" as a task, and a plan of such headings read
    # here as having none would report itself complete.
    /^#+[ \t]+Task[ \t]+[0-9]/ && !/^### Task [0-9]/ { printf "malformed task heading: %s\n", $0 > "/dev/stderr"; bad = 1; exit 2 }
    # A level-3 heading that names its task with a word, a colon alone or
    # nothing would drop the task from the graph without a word: it is a
    # malformed heading too. A heading that only begins with the word, such
    # as "### Tasks overview" or "### Task-runner notes", is prose.
    /^### Task([ \t]*(:|$)|[ \t]+[^0-9 \t])/ { printf "malformed task heading: %s\n", $0 > "/dev/stderr"; bad = 1; exit 2 }
    /^### Task [0-9]/ { if ($0 !~ /^### Task [0-9]+:([ \t]|$)/) { printf "malformed task heading: %s\n", $0 > "/dev/stderr"; bad = 1; exit 2 }
      n = $0; sub(/^### Task /, "", n); sub(/:.*$/, "", n); if (n in seen) { printf "duplicate heading: task %s\n", n > "/dev/stderr"; bad = 1; exit 2 } seen[n] = 1; order[++k] = n; cur = n; tstage[n] = (stage == "" ? "none" : stage); cpt[n] = ($0 ~ /^### Task [0-9]+: Checkpoint:/)
      tt = $0; sub(/^### Task [0-9]+:[ \t]?/, "", tt); sub(/[ \t]+$/, "", tt); title[n] = tt; next }
    cur != "" && /^\*\*Kind:\*\*/ {
      kv = $0; sub(/^\*\*Kind:\*\*[ \t]*/, "", kv); gsub(/[ \t]+$/, "", kv)
      if (kv != "checkpoint" || (cur in kind)) { printf "malformed kind line: task %s: %s\n", cur, kv > "/dev/stderr"; bad = 1; exit 2 }
      kind[cur] = kv; next }
    cur != "" && /^\*\*Depends on:\*\*/ {
      line = $0; sub(/^\*\*Depends on:\*\*[ \t]*/, "", line); gsub(/[ \t]+$/, "", line)
      # Validate the raw text before normalizing it: a typo must be an error,
      # not a dropped prerequisite.
      ok = (line == "none")
      if (!ok && line != "") { ok = 1; m = split(line, parts, ","); delete rep
        for (p = 1; p <= m; p++) { it = parts[p]; gsub(/^[ \t]+|[ \t]+$/, "", it)
          if (it !~ /^Task[ \t]+[0-9]+$/) { ok = 0; break }
          sub(/^Task[ \t]+/, "", it); if (it in rep) { ok = 0; break } rep[it] = 1 } }
      if (!ok || has[cur]) { printf "malformed dependency line: task %s: %s\n", cur, line > "/dev/stderr"; bad = 1; exit 2 }
      has[cur] = 1
      if (line == "none") { dep[cur] = ""; next }
      gsub(/Task[ \t]*/, "", line); gsub(/[ \t]/, "", line); dep[cur] = line; next }
    END {
      if (bad) exit 2
      for (i = 1; i <= k; i++) { t = order[i]
        if (cpt[t] && !(t in kind)) { printf "checkpoint heading without a kind line: task %s\n", t > "/dev/stderr"; exit 2 }
        if ((t in kind) && !cpt[t]) { printf "kind checkpoint without a Checkpoint: heading: task %s\n", t > "/dev/stderr"; exit 2 } }
      annotated = 0; for (i = 1; i <= k; i++) if (has[order[i]]) annotated++
      if (annotated > 0 && annotated < k) {
        printf "mixed annotation: tasks without a Depends on line:" > "/dev/stderr"; sep = " "
        for (i = 1; i <= k; i++) if (!has[order[i]]) { printf "%s%s", sep, order[i] > "/dev/stderr"; sep = ", " }
        printf "\n" > "/dev/stderr"; exit 2 }
      if (annotated == 0) { for (i = 1; i <= k; i++) { d = ""; for (j = 1; j < i; j++) d = d (d == "" ? "" : ",") order[j]; dep[order[i]] = d } }
      for (i = 1; i <= k; i++) { t = order[i]; m = split(dep[t], parts, ",")
        for (p = 1; p <= m; p++) { if (parts[p] == "") continue
          if (!(parts[p] in seen)) { printf "unknown task: %s (from task %s)\n", parts[p], t > "/dev/stderr"; exit 2 }
          if (parts[p] == t) { printf "self-dependency: task %s\n", t > "/dev/stderr"; exit 2 } } }
      # Kahn: a cycle is whatever never reaches in-degree zero.
      for (i = 1; i <= k; i++) { t = order[i]; m = split(dep[t], parts, ","); indeg[t] = 0; for (p = 1; p <= m; p++) if (parts[p] != "") { indeg[t]++; succ[parts[p]] = succ[parts[p]] " " t } }
      done = 0; changed = 1
      while (changed) { changed = 0; for (i = 1; i <= k; i++) { t = order[i]; if (!(t in out) && indeg[t] == 0) { out[t] = 1; done++; changed = 1; m = split(succ[t], s, " "); for (p = 1; p <= m; p++) if (s[p] != "") indeg[s[p]]-- } } }
      if (done < k) { first = ""; for (i = 1; i <= k; i++) if (!(order[i] in out)) { first = order[i]; break }
        path = first; t = first; for (g = 0; g < k; g++) { m = split(dep[t], parts, ","); nxt = ""; for (p = 1; p <= m; p++) if (parts[p] != "" && !(parts[p] in out)) { nxt = parts[p]; break } if (nxt == "") break; path = path " -> " nxt; if (nxt == first) break; t = nxt }
        printf "cycle: %s\n", path > "/dev/stderr"; exit 2 }
      for (i = 1; i <= k; i++) { t = order[i]; d = (dep[t] == "" ? "none" : dep[t])
        if (meta) printf "task=%s depends=%s kind=%s stage=%s\n", t, d, ((t in kind) ? "checkpoint" : "task"), tstage[t]
        else if (titles) printf "task=%s depends=%s title=%s\n", t, d, title[t]
        else printf "task=%s depends=%s\n", t, d }
    }' "$f" 2>"$errf")
  rc=$?
  if [ "$rc" -ne 0 ] || [ -s "$errf" ]; then cat "$errf" >&2; rm -f "$errf"; return 2; fi
  rm -f "$errf"
  printf '%s\n' "$out"
}

# <plan text file> [<ledger file>] -> one "conflict ..." line
# per pair of tasks that share a Create, Modify or Test path, or an interface
# (a backticked name in one task's Produces and another's Consumes), without
# one depending on the other directly or through a chain; a consumer must
# follow its producer, so the reverse edge does not clear an interface pair.
# Only the first backticked span of a Files line is the path; later spans
# are annotations. Paths are printed with a percent as %25 and then a space
# as %20, enc_spec's order in sdd-state, the form the ledger carries.
# Escaping the percent first keeps the key reversible: src/a b and src/a%20b
# are two paths, and an acceptance of one must never cover the other.
# Paths under "**Merge-expected files:**" in Global Constraints never conflict.
# Accepted pairs are read from "scan: accepted-overlap" ledger lines. Exit 1
# when any line was printed.
hp_plan_overlaps() { # <plan text> [<ledger>]
  local f=$1 ledger=${2:-} graph accepted
  graph=$(hp_plan_graph "$f") || return 2
  accepted=""
  [ -n "$ledger" ] && [ -f "$ledger" ] && accepted=$(sed -n 's/^scan: accepted-overlap //p' "$ledger")
  # The graph and the accepted pairs are multi-line, which BSD awk refuses in
  # a -v assignment, so they travel through the environment.
  HP_GRAPH="$graph" HP_ACCEPTED="$accepted" awk '
    BEGIN {
      graph = ENVIRON["HP_GRAPH"]; accepted = ENVIRON["HP_ACCEPTED"]
      m = split(graph, g, "\n"); for (i = 1; i <= m; i++) { if (g[i] == "") continue; split(g[i], kv, " "); t = substr(kv[1], 6); d = substr(kv[2], 9); order[++k] = t; if (d != "none") { c = split(d, parts, ","); for (p = 1; p <= c; p++) direct[t, parts[p]] = 1 } }
      # transitive closure: after[a,b] means a depends on b through a chain
      for (i = 1; i <= k; i++) for (j = 1; j <= k; j++) if (direct[order[i], order[j]]) after[order[i], order[j]] = 1
      for (x = 1; x <= k; x++) for (i = 1; i <= k; i++) for (j = 1; j <= k; j++) if (after[order[i], order[x]] && after[order[x], order[j]]) after[order[i], order[j]] = 1
      n = split(accepted, acc, "\n"); for (i = 1; i <= n; i++) if (acc[i] != "") ok[acc[i]] = 1
    }'"$HP_AWK_FENCE"'
    /^## Global Constraints/ { gc = 1; next }
    /^## / { gc = 0 }
    gc && /Merge-expected files:/ { s = $0; while (match(s, /`[^`]+`/)) { me[substr(s, RSTART + 1, RLENGTH - 2)] = 1; s = substr(s, RSTART + RLENGTH) } }
    /^### Task [0-9]+:/ { cur = $3; sub(/:$/, "", cur); mode = ""; gc = 0; next }
    cur == "" { next }
    /^\*\*Files:\*\*/ { mode = "files"; next }
    /^\*\*Interfaces:\*\*/ { mode = "ifaces"; next }
    /^\*\*/ && !/^\*\*Files:\*\*/ && !/^\*\*Interfaces:\*\*/ { mode = "" }
    mode == "files" && /^- (Create|Modify|Test):/ { s = $0; if (match(s, /`[^`]+`/)) { p = substr(s, RSTART + 1, RLENGTH - 2); sub(/:[0-9-]+$/, "", p); if (!(p in me)) { gsub(/%/, "%25", p); gsub(/ /, "%20", p); paths[cur, p] = 1 } } next }
    mode == "ifaces" && /^- Produces:/ { s = $0; while (match(s, /`[^`]+`/)) { prod[cur, substr(s, RSTART + 1, RLENGTH - 2)] = 1; s = substr(s, RSTART + RLENGTH) } next }
    mode == "ifaces" && /^- Consumes:/ { s = $0; while (match(s, /`[^`]+`/)) { cons[cur, substr(s, RSTART + 1, RLENGTH - 2)] = 1; s = substr(s, RSTART + RLENGTH) } next }
    END {
      any = 0
      for (i = 1; i <= k; i++) for (j = i + 1; j <= k; j++) { a = order[i]; b = order[j]
        if (after[a, b] || after[b, a]) continue
        for (key in paths) { split(key, kp, SUBSEP); if (kp[1] != a) continue; if ((b, kp[2]) in paths) { line = "tasks=" a "," b " path=" kp[2]; if (!(line in ok)) { printf "conflict tasks=%s,%s shares=%s\n", a, b, kp[2]; any = 1 } } } }
      for (key in prod) { split(key, kp, SUBSEP); pr = kp[1]; name = kp[2]
        for (co = 1; co <= k; co++) { c = order[co]; if (c == pr || !((c, name) in cons)) continue
          if (after[c, pr]) continue
          lo = (pr + 0 < c + 0) ? pr : c; hi = (pr + 0 < c + 0) ? c : pr
          line = "tasks=" lo "," hi " interface=" name; if (!(line in ok)) { printf "conflict tasks=%s,%s interface=%s direction=consumer-first\n", lo, hi, name; any = 1 } } }
      exit any
    }' "$f"
}

# <ledger> -> the plan ref recorded by the plan line, or nothing.
plan_ref_of_ledger() { sed -n 's/^plan: integration .* plan-ref \([^ ]*\) .*/\1/p' "$1" 2>/dev/null | tail -n 1; }

# --- lock -------------------------------------------------------------------
# One lock per repository: `mkdir <plain root>.lock`, which is atomic; the
# holder's identity sits in `<lock>/owner`. Acquisition retries every 200 ms
# for 30 s, then gives up with the owner shown (exit 2). A lock older than
# ten minutes whose pid is dead, or cannot be checked, is taken over in
# place: the contender claims the generation it validated by creating
# `<lock>/taken-<generation>` (atomic, exactly one winner per generation),
# writes its identity there, and only then renames a copy over `owner`. The
# lock directory is never removed or renamed during a takeover, so a
# contender that paused after validating a stale lock cannot destroy the
# hold a faster contender established meanwhile: its claim names a
# generation that is already taken. A claimant that dies before the rename
# leaves its marker as the newest link of the takeover chain; readers follow
# the chain, so that dead claimant is the effective owner and the next
# contender takes over its generation. The guard directory
# `<lock>.takeover` serializes takeover attempts and is reclaimed when a
# contender died inside it; exclusion does not depend on it. Readers never
# take the lock.
# Sourcing the library twice must not forget a lock this shell already
# holds, so the default is conditional.
: "${HP_LOCK_DIR:=}"
hp_write_owner() { # <file>
  printf 'session=%s\npid=%s\nhost=%s\ntime=%s\n' "$(hp_session_id)" "$$" "$(hostname)" "$(hp_utc_now)" > "$1"
}
hp_lock_generation() { # <owner-text>
  printf '%s\n' "$1" | cksum | cut -d' ' -f1
}
# Print the content of the effective owner: the newest link of the chain of
# claimed generations. A missing file reads as empty text.
hp_lock_owner_text() { # <lock-dir>
  local text g n=0
  text=$(cat "$1/owner" 2>/dev/null)
  while [ "$n" -lt 64 ]; do
    g=$(hp_lock_generation "$text")
    [ -d "$1/taken-$g" ] || break
    text=$(cat "$1/taken-$g/owner" 2>/dev/null)
    n=$((n + 1))
  done
  printf '%s\n' "$text"
}
# Stale: older than ten minutes and the effective owner's pid is dead or
# unknown. The optional second argument is owner text already read, so the
# caller validates and claims the same bytes.
hp_lock_stale() { # <lock-dir> [owner-text]
  local pid text
  [ -n "$(find "$1" -maxdepth 0 -mmin +10 2>/dev/null)" ] || return 1
  text=${2-$(hp_lock_owner_text "$1")}
  pid=$(printf '%s\n' "$text" | sed -n 's/^pid=//p')
  [ -n "$pid" ] || return 0
  if kill -0 "$pid" 2>/dev/null; then return 1; fi
  return 0
}
# Claim <generation> of <lock-dir> for this pid. Succeeds only when this
# process created the marker and its identity is now the owner file.
hp_lock_claim() { # <lock-dir> <generation>
  local marker="$1/taken-$2" tmp="$1/owner.$$"
  mkdir "$marker" 2>/dev/null || return 1
  hp_write_owner "$marker/owner" 2>/dev/null || return 1
  { cp "$marker/owner" "$tmp" 2>/dev/null && mv -f "$tmp" "$1/owner" 2>/dev/null; } || { rm -f "$tmp"; return 1; }
  [ "$(sed -n 's/^pid=//p' "$1/owner" 2>/dev/null)" = "$$" ]
}
# <repo-dir>: take the repository lock, $XDG_CACHE_HOME/hyperpowers/sdd/<key>.lock.
hp_lock() { # <repo-dir>
  local lock guard waited=0 owner
  lock=$(hp_plain_root "$1") || return 2
  lock="$lock.lock"
  guard="$lock.takeover"
  mkdir -p "$(dirname "$lock")"
  while ! mkdir "$lock" 2>/dev/null; do
    # A contender that died inside the takeover leaves the guard behind.
    if [ -d "$guard" ] && [ -n "$(find "$guard" -maxdepth 0 -mmin +2 2>/dev/null)" ]; then
      rmdir "$guard" 2>/dev/null || rm -rf "$guard"
    fi
    if hp_lock_stale "$lock" && mkdir "$guard" 2>/dev/null; then
      # Re-check under the guard and claim the generation that was checked.
      owner=$(hp_lock_owner_text "$lock")
      if [ -d "$lock" ] && hp_lock_stale "$lock" "$owner" && hp_lock_claim "$lock" "$(hp_lock_generation "$owner")"; then
        printf 'takeover by pid %s at %s of: %s\n' "$$" "$(hp_utc_now)" "$(printf '%s' "$owner" | tr '\n' ' ')" >> "$lock-history"
        rmdir "$guard" 2>/dev/null
        break
      fi
      rmdir "$guard" 2>/dev/null
      waited=$((waited + 1))
      continue
    fi
    if [ "$waited" -ge "${HYPERPOWERS_LOCK_WAIT_STEPS:-150}" ]; then
      echo "$HP_PROG: lock held: $(hp_lock_owner_text "$lock" | tr '\n' ' ')" >&2
      return 2
    fi
    # Test seam: record that this call took a wait step,
    # so a test can tell a caller that blocked from one that
    # merely ran late. Unset, it does nothing.
    [ -z "${HYPERPOWERS_TEST_LOCK_WAITED:-}" ] || : > "$HYPERPOWERS_TEST_LOCK_WAITED"
    sleep 0.2
    waited=$((waited + 1))
  done
  # A fresh lock gets its owner here; a takeover already wrote it.
  if [ "$(sed -n 's/^pid=//p' "$lock/owner" 2>/dev/null)" != "$$" ]; then hp_write_owner "$lock/owner"; fi
  HP_LOCK_DIR=$lock
  # These traps replace the caller's: a script with its own EXIT handler
  # re-arms it after hp_lock and calls hp_unlock from it. A caller that must
  # not die under the lock sets HP_LOCK_KEEP_DISPOSITIONS=1 and keeps its own
  # INT and TERM dispositions, an ignore included — the SDD supervisor does,
  # because by the time it locks, its command has gone and the terminal
  # record has to land. The EXIT trap still releases the lock, and re-arming
  # the two here afterwards would leave the same gap this avoids.
  trap 'hp_unlock' EXIT
  if [ "${HP_LOCK_KEEP_DISPOSITIONS:-}" != 1 ]; then
    trap 'hp_unlock; exit 130' INT
    trap 'hp_unlock; exit 143' TERM
  fi
}
# Remove the lock only when this pid owns it: a stale takeover may have
# replaced it with another process's lock.
hp_unlock() {
  if [ -n "$HP_LOCK_DIR" ] && [ "$(sed -n 's/^pid=//p' "$HP_LOCK_DIR/owner" 2>/dev/null)" = "$$" ]; then rm -rf "$HP_LOCK_DIR"; fi
  HP_LOCK_DIR=""
}

# --- one rename(2) ----------------------------------------------------------
# <src> <dest> [<prefix> [codes]]: move src to dest with one rename(2),
# through node's renameSync. Where mv moves src inside a directory at dest,
# rename(2) refuses a non-empty directory, a file onto a directory and a
# directory onto a file or a link, so nothing nests; it replaces a file or a
# link with a file, and an empty directory with a directory. 0 when renamed;
# 4 when dest refused it that way (EISDIR, ENOTEMPTY, EEXIST, ENOTDIR); 2 on
# any other error. A 2 prints "<prefix>: <code>" on stderr when a prefix is
# given (the error's message when it carries no code); a 4 prints nothing,
# unless the fourth argument is codes, when it prints the same line.
hp_rename() { # <src> <dest> [<prefix> [codes]]
  node -e 'const fs=require("fs");try{fs.renameSync(process.argv[1],process.argv[2]);}catch(e){const p=process.argv[3];if(["EISDIR","ENOTEMPTY","EEXIST","ENOTDIR"].includes(e.code)){if(p&&process.argv[4]==="codes")process.stderr.write(p+": "+e.code+"\n");process.exit(4);}if(p)process.stderr.write(p+": "+(e.code||e.message)+"\n");process.exit(2);}' "$1" "$2" "${3:-}" "${4:-}"
}

# --- containment ------------------------------------------------------------
# <root> <relative path>: 0 when every component of the path, from <root>
# down, is a real entry rather than a symbolic link. sdd-dir, sdd-state and
# tracked-job check a workspace path with it before they write or signal
# through one: shell redirection (>>, dd, mkdir -p) follows a link out of the
# cache. The leaf is checked too and need not
# exist; -L is true for a dangling link, which a -f test would create
# through. The link that was found is named on stderr.
hp_contained() { # <root> <relative path>
  local cur=$1 rel=$2 part
  case "$rel" in /*|'') return 2 ;; esac
  while [ -n "$rel" ]; do
    part=${rel%%/*}
    if [ "$part" = "$rel" ]; then rel=""; else rel=${rel#*/}; fi
    case "$part" in ''|.|..) return 2 ;; esac
    cur="$cur/$part"
    if [ -L "$cur" ]; then
      echo "$HP_PROG: $cur is a symbolic link; refusing to write through it" >&2
      return 1
    fi
  done
  return 0
}
