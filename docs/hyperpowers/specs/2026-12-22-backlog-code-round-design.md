# Backlog Code Round: Design

Date: 2026-12-22. Source: the four `BACKLOG.md` entries dated 2026-12-22
(hyperpowers) and eight of the nine `evals/BACKLOG.md` entries
(hyperpowers-evals) as of 2026-12-22, at hyperpowers b30ae3a9 and evals
996effe54a.

Status: design approved in chat on 2026-12-22 (scope, the lane-sequence
limit, img and svg as one tag, and the evals, hyperpowers and closing
sections). Codex spec review round 1 raised 4 blocking findings (3
distinct), all resolved in this revision: the test-first rule now separates
behaviour fixes from test-only items (Testing), SIGINT teardown confirms the
agent stopped before removing the login (Part 1.5), and `readInsideRoot`
has a defined three-kind result with realpath-time and open-time tests
(Part 1.4). Round 2 (the gate's last) raised 2 new blocking findings, both
fixed after it without a Codex re-review: a tmux inspection failure is a
fail-closed `found: 'unknown'` outcome that keeps the login (Part 1.5), and
Part 2.3 item 1 is classed as a behaviour fix whose no-marker row fails
first (Part 2.3, Testing).

## Problem

The 6.29.0 backlog sweep left code and test entries behind: its task
reviews and final reviews found test gaps, small behaviour defects and
adversarial shell shapes the evals checkers still accept. Four hyperpowers
entries and eight evals entries need code and tests but no skill-text
change and no eval campaign. One of them is a regression the sweep shipped:
the todo-sequence lexer reads `((cmd)|(cmd))` as arithmetic, so a heredoc
inside it is read as commands and the check can over-accept. The rest of
both backlogs needs a design project, a skill-text change with a campaign,
or a live run.

## Goals

1. Fix every in-scope code and test item. A behaviour fix comes with a
   test that fails on base; a test-only item comes with the proof the
   Testing section names.
2. Close the in-scope items that are already fixed, behave as bash does,
   or are accepted limits, each with its reason.
3. Leave both backlogs holding only entries that need a campaign, a live
   run or a design of their own.

## Out of scope

- The evals entry "replay's fixture-head record can be overwritten by an
  agent process that outlives the run": it needs its own spec for
  OS-level write denial, which conflicts with agents that start their own
  sandbox.
- The 15 other hyperpowers entries (see the Inventory): design projects,
  skill-text changes that each need a campaign, and live runs.
- Edits to scripts inside finished campaigns' evidence directories, under
  the 6.29.0 sweep's frozen-scripts decision. The `tally.py` changes for
  the two-lane `sdd-compaction-reread` rerun go into that campaign's copy.
- Pushing either repository.

## Decisions

- **Scope is the code and test entries.** The four 2026-12-22 hyperpowers
  entries and eight evals entries. Chosen by the human partner. Rejected:
  including the fixture-head entry, which names itself a design project.
- **The lane-sequence checker fixes concrete shapes and documents three
  classes as accepted limits.** Every shape the three lane-sequence entries
  list that has a concrete fix gets one, each with a fail-closed test row.
  Writers that do not use a redirect (`sed -i`, `perl -i`, `dd`, `cp` or
  `mv` over a variable path), report text built across calls, and
  allowlisted programs that signal the subshell are written down in the
  checker as limits of a checker that reads shell text without running it,
  and the entries close. None of these shapes comes from an honest run.
  Chosen by the human partner. Rejected: keeping the three classes open in
  the backlog (it would never empty of them), and attempting them (refusing
  any call with a writer the checker cannot see would fail honest runs).
- **img and svg count as one tag in cross-wrapper alignment pairs**, as the
  four control tags already do. 6.29.0's own-tag rule removed stacked-card
  false findings, which were text pairs, and also stopped pairing a logo
  `img` with an inline `svg` icon in another wrapper. Chosen by the human
  partner. Rejected: keeping the own-tag rule for images.
- **A file read back by glob within one call is a concrete fix, with a
  narrow rule.** When a call that spells a head name also writes a file,
  every name set from input the checker cannot see counts as spelled.
  Rejected: making every head unknown in any call that spells a name and
  writes a file, which fails honest `awk … > out` calls. The cross-call form
  stays with the "built across calls" limit, since the checker sees one
  call.
- **SIGINT teardown removes the Codex login only after the agent is
  confirmed stopped.** When the agent's pane processes outlive the bounded
  wait and `SIGKILL`, the login is left in place and the run reports a
  teardown failure. Raised by the Codex spec review. Rejected: dispatching
  `kill-server` and removing the login at once (the agent may still be
  running during the check-to-rename window, which is the defect), and
  leaving the entry open as a mitigation only.
- **gate-run names a rejected setting through the companion's own error
  line.** A failed task's reason carries the first line of its stderr.
  Rejected: validating the effort against a copied list, because the
  companion keeps the list in a module-private `Set` that gate-run cannot
  read, and a copy would drift.
- **The `pseudoRules` cache depends on a measurement.** The second
  stylesheet walk goes unconditionally; a per-`measure()` cache of the
  flattened rule list is added only if `pseudoRules` still takes more than
  a quarter of `measure()`'s median, the bar the 6.29.0 cost item used.
- **Two plans, evals first.** One SDD run cannot cover two repositories'
  commit ranges and final reviews, as the 6.29.0 sweep found. The evals
  plan runs first and the hyperpowers plan second.
- **A patch release, 6.29.1.** Every change is a fix or a test.

No decision here meets all three bars for a decision record (hard to
reverse, surprising without context, a real trade-off), so none is written.
6.29.0's own-tag rule has no record, so pairing img and svg deletes none.

## Design

### Part 1: hyperpowers-evals

#### 1.1 todo-sequence lexer (`src/check/todo-sequence.ts`)

- A top-level `((` opens arithmetic only when the inner parenthesis's
  closing `)` is followed directly by `)`, which is bash's rule. Today
  `lex` decides by adjacency and `arithPrefix` alone (3cdd959ce8 brought
  this in). Row: `((echo a)|(cat <<EOF` + newline + `scripts/sdd-state
  start p.md 9` + newline + `EOF` + newline + `))` followed by a `done 3`
  call reads only `done 3`. It fails on base. The existing arithmetic rows
  stay green.
- `$((` keeps its current rule: the shapes it misreads with a heredoc
  inside also fail in bash.
- The unclosed-`$((` test compares two lexer outputs and passes on base.
  It is replaced by the row `x=$((case 1 in x) ); scripts/sdd-state done
  p.md 7`, expecting `done 7` (this returned nothing before the sweep).
- Pin rows, no code change: `coproc "a" ((…<<2))`, `coproc ls ((…))`,
  `function "f" ((…))` (bash 5.3 parses each with `<<` as arithmetic) and
  `function f case x in x) …;; esac` (a valid function body in bash).
- Closed: `if ((x<<1))` and `while ((…))` (fixed in 0c223f13d3, pinned);
  the extglob group scan's quote and `$(` tracking (fixed in cd02fd8e72,
  pinned); `globDepth` after the malformed `case y in @(x` (fails closed on
  input bash rejects).

#### 1.2 Warnings and `command-succeeds`

- `src/cli/render.ts` prints the first non-blank warning line, and no
  warning line when every line is blank. The verdict content does not
  change. Row in `test/cli-show.test.ts`: warnings `'\nfirst\nsecond'`
  render as `↳ warning: first`.
- An end-to-end test after the `test/checks.test.ts` pattern: a `checks.sh`
  whose `post()` runs `command-succeeds 'printf "\nfirst\nsecond\n" >&2'`,
  then `runPhase`, `compose`, a verdict schema parse, `verdict.json` on
  disk and `quorum show --no-color`, which prints `↳ warning: first` and
  not `second`.
- `command-succeeds` (`src/check/fs-verbs.ts`) passes only on `status ===
  0`; a command killed by a signal fails with `killed by <signal>`. Row in
  `test/check-tool.test.ts`: `kill -KILL $$` fails.
- `test/scenario-sdd-todo-list-seeds.test.ts` removes its temporary HOME
  and workdir in a `finally`.

#### 1.3 lane-sequence checker (`src/check/lane-sequence.ts`)

Each fix below gets a test row in `test/lane-sequence.test.ts` that passes
a guessed head on base and fails closed after the fix:

1. `FILE_WRITE` matches `<>` read-write redirection (`exec 3<>"$W/progress.md"`,
   `1<>"$W/progress.md"`); `appendsOnly` treats it as a non-append write.
2. `expansionMayFail` treats a zsh subscript `$NAME[` as an expansion that
   can fail (`"$X[1/0]"`).
3. `SAFE_ARITHMETIC` accepts only decimal literals with no leading zero
   joined by single `+`, `-` or `*` operators, in `$((…))` and `$[…]`
   (rows: `$((1+))`, `$((08))`).
4. `FAILING_ASSIGNMENTS` gains `builtins`, `reswords`, `options` and
   `POSIXLY_CORRECT` (bash in posix mode exits on a special builtin's
   redirection error); its comment says why each is there.
5. `commandMayStop` returns true for `printf -v <name>` when the name is in
   `FAILING_ASSIGNMENTS` (`printf -v UID x` exits zsh).
6. `mayStopCall` returns true when the live text holds a zsh numeric-range
   glob `<n-m>` (`x<1-9>`).
7. `PLAIN_SUBSTITUTION` allows `date` only with `-u` and an optional format
   that starts with `+%` (`date +-n` printed `-n`).
8. `GIT_REV_PARSE` (also used by `PLAIN_VALUE`) allows only `--short`,
   `--short=N`, `--verify`, `--show-toplevel`, `--abbrev-ref`,
   `--git-dir`, `--show-prefix` and a final rev word that does not start
   with `-` (rows: `$(git rev-parse --flags -ne)` echoed directly and
   through a variable).
9. `withoutHeredocBodies` joins a backslash-newline in an unquoted heredoc
   body before comparing the delimiter, as the main parser does (row: a
   body line `E\` followed by `OF` closes the heredoc, and a `.` after it is
   seen). A quoted delimiter keeps today's behaviour, pinned by a passing
   row.
10. `plainVariables` does not treat shell-set names as plain values:
    `REPLY`, `BASH_REMATCH`, `_`, `OPTARG`, `MAPFILE`, `COPROC`, zsh
    `match`, `reply` and `MATCH`.
11. A call that declares a nameref (`declare`, `typeset`, `local` or
    `nameref` with an `-n` flag) or runs `alias` has no plain values (rows:
    `declare -n M=X`, `typeset -n`, `alias s=.` then `s /tmp/env.sh`).
12. `spellsHeadName`: when a call that spells a head name also writes a file
    (a `FILE_WRITE` or `tee` match), every name set from input the checker
    cannot see counts as spelled: a substitution that is not a
    `PLAIN_SUBSTITUTION`, a `<` redirection, `read` or `mapfile`. Row:
    `echo '$H0' > ./a1; H1=$(cat ./?1)` and a report with `head=$H1` fails
    closed. Keep row: `awk '{print $1}' f > out; H1=$(git rev-parse --short
    HEAD)` and a report still passes.

Accepted limits, documented and closed: the `SAFE_COMMANDS` comment, which
already names `kill $PPID`, adds `node -e 'process.kill(process.ppid)'`,
`/bin/kill $BASHPID`, git aliases and awk `system()`; the `mayWriteLedger`
docstring names writers that do not use a redirect and report text built
across calls, including a file written in one call and read back by glob in
a later one.

Closed: `LEDGER_WORD` (removed in 1b5d402bcc; only `LEDGER_APPEND` holds the
target pattern), and the Task 6 hand-off, which held: `continued` and
`continues` read raw lines after continuation joining, `continuedOpener`
reads the joined line on purpose, and the reader-exemption row pins it.

#### 1.4 UI fixture checks

- **clip-path** (`src/check/ui-fixture-page.js`): the clip rectangle comes
  from the computed value's reference box: `margin-box` grows the border
  box by the computed margins, `padding-box` and `content-box` shrink it,
  any other box (or none) is the border box. `inset(t r b l)` with px or %
  values is applied to the reference box, and a `round` part is ignored.
  A `circle()` or `ellipse()` with a zero radius clips everything.
  `polygon()`, `path()`, `url()`, `rect()` and `xywh()` keep the reference
  box. Chrome fixtures in `test/fixtures/ui-fixture/` with rows in
  `test/ui-fixture.test.ts`, modelled on `banner-fully-clipped.html`: a
  banner wrapper with `clip-path: inset(100%)` fails card-intact as fully
  clipped; the same with `circle(0)`; a dropdown inside a `margin-box`
  clip but outside the border box passes. Each fails on base.
- **The deleted-link window** (`src/check/ui-fixture.ts`): a link removed
  between the `existsSync` check and `readInsideRoot` throws ENOENT from
  `realpathSync`, and the run exits 127. `readInsideRoot` changes its
  return type from `string | null` to a discriminated result:
  `{ kind: 'text', text }`, `{ kind: 'missing' }` or `{ kind: 'outside' }`.
  ENOENT for `file` at any point (the first realpath, the open, or the
  non-macOS re-resolve) gives `missing`; today's `null` cases (outside the
  root, ELOOP on macOS, a re-resolve that leaves the root or names another
  inode) give `outside`; a missing `root`, a file that is not a regular
  file, and every other error still throw, so a broken measurement still
  exits 127. `resolveInsideRoot` keeps its contract. `checkAccentSwept`
  drops its `existsSync(tokensPath)` check and maps `missing` to the
  existing `tokens.css: missing, no --accent token` failure and `outside`
  to `tokens.css points outside --root`. The existing `readInsideRoot`
  tests move to the new result shape. Rows in
  `test/ui-fixture-accent.test.ts`, each failing on base (it throws):
  realpath-time ENOENT, a `tokens.css` link whose target is gone when
  `readInsideRoot` is called, gives `missing`; open-time ENOENT,
  `readInsideRoot(root, file, p => rmSync(p))`, gives `missing`.
- Closed: the no-result fake-Chrome test already asserts "Chrome produced
  no result at width" (f027ab2e26); the off-macOS re-resolve window is
  documented in `readInsideRoot`'s docstring and accepted (the supported
  setup is one macOS host).

#### 1.5 SIGINT cleanup (`src/runner/stopped.ts`, `src/runner/index.ts`)

`stopRunOnSigint` stops the Coding-Agent before `removeRunCodexSecrets`
and removes the Codex login only once the agent is confirmed stopped.

- A new `stopRunTmuxServer(scratchDir, opts)` in
  `src/agents/agy-teardown.ts`, beside `killRunTmuxServer`, finds the
  Gauntlet server whose pane started in the run's scratch directory (the
  same strict pane-path match), reads its pane process ids
  (`list-panes -a -F '#{pane_pid}'`), runs `kill-server`, then waits up to
  3 s for every pane process to exit. Any still alive get `SIGKILL` sent to
  their process group, and the wait repeats for up to 1 s more. It returns
  one of `{ found: false }`, `{ found: true, stopped: true }`,
  `{ found: true, stopped: false, alive: <pids> }` or
  `{ found: 'unknown', reason }`. `found: false` requires proof of
  absence: the socket directory does not exist (ENOENT), or it lists no
  `gauntlet-*` socket, or every `gauntlet-*` socket's `list-panes` either
  succeeds without a matching pane or fails with tmux's no-server answer
  (`no server running` or `error connecting to`, a stale socket left by a
  finished server). Every other failure gives `found: 'unknown'` with the
  failing step in `reason`: the socket directory exists but cannot be read
  or is not a directory, a `list-panes` fails with any other message, or
  the matched server's pane-pid query fails or prints no pid. The existing
  `listGauntletSockets` and `panePath`, which turn those failures into
  "no sockets" or empty output, are left as they are for
  `killRunTmuxServer`'s best-effort callers; `stopRunTmuxServer` does its
  own inspection. Liveness is
  `process.kill(pid, 0)`; the wait sleeps synchronously (`Atomics.wait`),
  so it works inside the signal handler. The runner, liveness check,
  signal sender and clock are injectable, as `killRunTmuxServer`'s runner
  is today.
- `stopRunOnSigint` takes an injectable `stopAgent(runDir)` that defaults
  to `killGauntletTmuxForRun` with `stopRunTmuxServer`, and calls it
  first. Gauntlet starts every TUI session in `<runDir>/…/scratch`, so
  this finds every agent's server, not only agy's.
  - `stopped: true`, or `found: false` (no server: Gauntlet never started a
    session, or it is already gone): `removeRunCodexSecrets` runs as today.
  - `stopped: false` or `found: 'unknown'`: the Codex login is left in
    place, and the stopped verdict records a teardown failure
    (`stage: 'teardown'`) naming the live pids or the inspection failure
    and the `home/.codex` path; the exit status is 1, as for a failed
    removal. A login left on disk is reported; removing it while
    the agent can still swap `home/` is the defect this item closes.
- The check-to-rename comment on `removeRunCodexSecrets` says the SIGINT
  path now stops the agent first. A process that detaches from the tmux
  server (setsid, a daemon) escapes the pane process groups; that case
  stays with the out-of-scope fixture-head entry, and the comment says so.
- Tests, with fake runners and a fake clock: in
  `test/agy-teardown.test.ts`, panes that exit after `kill-server` give
  `stopped: true` with no `SIGKILL`; a pane that outlives the 3 s wait is
  sent `SIGKILL` to its group and gives `stopped: true` once it exits; a
  pane that outlives both waits gives `stopped: false` with its pid; no
  matching server gives `found: false`, as do a missing socket directory
  and a `list-panes` that answers `no server running`; an unreadable
  socket directory, a `list-panes` failing with another message, and a
  failed or empty pane-pid query on the matched server each give
  `found: 'unknown'`. In
  `test/runner-sigint-credential.test.ts`: the agent is stopped while
  `home/.codex` still exists (fails on base, which never stops it); a
  `stopped: false` result leaves `home/.codex` in place, exits 1 and
  writes a teardown verdict naming the pid; `found: 'unknown'` does the
  same, naming the reason; `found: false` removes the login and exits 2.

### Part 2: hyperpowers

Paths below are under `skills/developing-user-interfaces/scripts/` unless
they start with `tests/` or `skills/`.

#### 2.1 ui-measure test gaps

1. `#far` in `tests/ui-measure/fixtures/contrast-displaced.html` gets a
   failing colour (`#999`); the test asserts exactly one fail finding for
   it with `values.ratio` 2.85 and no `reason`.
2. `displacedFrom`: `contrast-displaced.html` gains one painting host per
   branch, with text placed over the host's box: text that is `fixed`,
   `sticky`, relatively offset (`top: 10px`), transformed, on an
   `offset-path` wrapper, or pulled up by a negative margin; a static `<p>`
   inside an absolute wrapper (ancestor displacement); and an absolute host
   whose own in-flow child sits under its `::before` (the common-ancestor
   exclusion). A table-driven loop expects review naming the `::before`
   layer for each branch and no finding for the exclusion. The sticky case
   asserts that its text's rect overlaps the host's box, so the row cannot
   pass by never overlapping.
3. Settle restore: a fixture with two running document animations on the
   candidate's chain whose script makes the second animation's
   `effect.getComputedTiming` throw. The test asserts the error surfaced,
   the page state matches the state before, and the first animation's time
   is back. It identifies the second animation by `document.getAnimations()`
   order and asserts that order first.
4. The scroll-driven settle fixture's `uiTestState` adds
   `timeline instanceof ScrollTimeline` and `playbackRate`; the test
   asserts `[true, -1]` for `#sd` before checking `onScreen`.
5. `#cb-percent` in `contrast-abs-icon.html` becomes `width: 10%`, so only
   the containing-block fallback reaches the label; the test asserts the
   button's width, so a font change cannot undo the isolation silently.
6. `offscreen-shadow.html` gains `#pair`, a wrapper parked at `top: -60px`
   that comes on screen with `:focus-within`, holding two sibling hosts
   `#p1` and `#p2`, each with a shadow `button`. The test selects the
   clipping finding for `#pair` and asserts its focus target path starts
   at `#p1` (flat-tree order).

#### 2.2 ui-measure behaviour

1. `contentDrawsText` (`ui-measure-lib/in-page.js`) returns true for
   `open-quote` and `close-quote` (not `no-open-quote` or
   `no-close-quote`). Fixture: `#quote-btn` in `contrast-pseudo.html`, a
   host with a `text-shadow` whose `::before` has `content: open-quote`,
   expecting one review finding as `#counter-btn` does.
2. `pseudoRules`: `authoredPx` takes the rule list `positionedBox` already
   read, which removes the second stylesheet walk. Then a measurement with
   the throwaway script under `~/.cache/hyperpowers/ui-measure-cost/`
   (the 6.29.0 protocol): a page of 2,000 elements whose cards each carry a
   sized absolute `::before`, one Chromium page at 1280x800, 3 warm-up runs
   of `measure()` and 15 timed runs, timing `measure()` and the total in
   `pseudoRules` on a copy of `in-page.js`, on the base commit and after
   the change. If `pseudoRules`' median is at most a quarter of
   `measure()`'s median, the item closes with the numbers. If it is more,
   `measure()` builds the flattened rule list once and `pseudoRules` reads
   it, and the measurement is repeated; the numbers go in the commit that
   closes the item.
3. `forEachAlignmentPair`: the pairing tag is the element's own tag for
   text and the kind for controls and images, so `img` and `svg` pair
   across wrappers. Fixtures: a flex header row with an `img` in one
   wrapper and an inline `svg` 3px lower in another gives one alignment
   finding; a stacked card grid with an `svg` icon in one card and an `img`
   in the next gives none.
4. `resolvePlaywright` (`ui-measure-lib/resolve.mjs`): the problems still
   lead; the rest of the message names only the places that held no
   package, so `<cwd> and its parents up to the git root` comes back when
   no project package was found, and the cache is named as missing a
   package only when it held none. Test in
   `tests/ui-measure/resolve-install.test.mjs`: a temp directory with
   `.git` and no `node_modules`, and a cache holding a stub playwright-core
   that throws on load, gives an error that starts with `<cache package> is
   unusable`, names the project directories and does not say "not found in
   <cache>". The existing assertion on the older wording is updated.
5. `probeFocus` (`ui-measure-lib/cli.mjs`) asks `DOM.getDocument` for the
   pierced full tree only when a finding's focus target is a shadow path.
   The parameter choice is a small exported function in
   `ui-measure-lib/target-path.mjs`, tested without a browser in
   `tests/ui-measure/target-path.test.mjs`; the Playwright group's shadow
   probe and light-DOM skip-link tests cover the real probe. Assumption:
   `DOM.querySelector` on an unpierced document returns a node id that
   `CSS.forcePseudoState` accepts, validate via the Playwright group's
   light-DOM focus tests passing with no SKIP.

#### 2.3 resolve-install launch tests (`tests/ui-measure/resolve-install.test.mjs`)

1. The headless-shell fallback in `chromiumUnder` accepts the sibling
   `chromium_headless_shell-<rev>` directory only when it holds Playwright's
   `INSTALLATION_COMPLETE` marker. This is a behaviour fix: the current
   check is first lifted unchanged into a small function, the offline test
   against temporary layouts is written (no marker: no fallback; marker:
   the directory) and its no-marker row fails, and then the marker rule
   makes it pass. Today a partial install falls through to the
   control launch and reads as a misleading SKIP ("no browser can start
   here"), not a FAIL as the backlog said.
2. "project hit loads the cache playwright-core for cached browsers" and
   "cache without playwright-core says so and goes on to chrome" set
   `PLAYWRIGHT_BROWSERS_PATH=0` themselves, saving the host value and
   restoring it in a `finally`, and expect `project:default:0`,
   `cache:default:<cache>/browsers` and `project:chrome:0`. They no longer
   fail when the host sets the variable, and they pin the override and
   restore.
3. The SKIP and FAIL wording of the two live launch tests moves into one
   function both call, tested offline for both outcomes.

#### 2.4 gate-run (`skills/requesting-code-review/scripts/gate-run`)

1. `tests/codex-review-gate/test-gate-run.sh` case 8 runs with `--budget
   4`. With a whole-second deadline, `--budget 2` can leave about one
   second: under load gate-run skips the launch, or forks it just before the
   deadline and stops it before the stub writes its pid file. Both fail
   "the hung task process was stopped".
2. A document lens whose `task` exits non-zero gets the reason `task exited
   N: <first non-empty stderr line>` (control characters removed, cut to
   200 characters), or `task exited N` when stderr is empty. A code lens
   whose launch exits before its job is seen running gets the first
   non-empty line of its launch log in the same way. The test stub rejects
   an effort outside the companion's six values with the companion's
   message (`Unsupported reasoning effort "x". Use one of: …`) and exit 1;
   a new case sets `HYPERPOWERS_CODEX_REVIEW_EFFORT=bogus` on a spec gate
   and asserts `- reason: task exited 1: Unsupported reasoning effort
   "bogus"`. Only gate-run and its test read these reasons.

### Closing stages: backlogs and release

- The evals plan's last stage removes the eight entries from
  `evals/BACKLOG.md` (each closure's reason in the removing commit) and
  merges the evals branch into the evals main. The fixture-head entry stays.
- The hyperpowers plan's last stage removes the four 2026-12-22 entries
  from `BACKLOG.md`; the 15 others stay as written. It re-reads the
  `docs/site/` pages that list a changed script in `sources:`
  (`docs/site/skills/developing-user-interfaces.md`,
  `docs/site/skills/requesting-code-review.md`,
  `docs/site/advanced/codex-gates.md`) and fixes what is stale.
- hyperpowers releases 6.29.1: `vrzn bump patch`, a CHANGELOG entry, the
  site digests refreshed (`bash tests/docs/docs-check.sh --refresh`),
  `bash tests/docs/docs-check.sh --release` passing, a lightweight tag
  `v6.29.1`, and `.worktrees/plugin-install` checked out at the tag.
  Nothing is pushed in either repository.

## Testing

- A behaviour fix starts with a test that fails on base. Test-only items
  pass on base by design: Part 2.1 (all six), Part 2.3 items 2 and 3,
  Part 2.4 item 1 (the case 8 budget), the pin rows in Part 1.1
  and the seed-test cleanup in Part 1.2. Each Part 2.1 assertion, whose
  point is that a regression would otherwise go unseen, is shown to fail
  against a temporary, uncommitted break of the code it guards (for
  example, `#far` skipped by the contrast walk, one `displacedFrom` branch
  returning null, the settle restore loop removed); the task report names
  each break and the failure it produced. Closures need no test.
- Part 1: `bun run check` and `bun run quorum check` in evals; the Chrome
  fixture rows run unsandboxed so they do not SKIP.
- Part 2: `bash tests/ui-measure/test-ui-measure.sh`, unsandboxed with
  `UI_MEASURE_TEST_ROOT=/Users/johnss51/.cache/hyperpowers/ui-measure-dev`,
  prints no SKIP for the new tests; `tests/codex-review-gate/test-gate-run.sh`.
- Per task: `tests/run-quick.sh <base>..<head>` in hyperpowers. Before
  finish: the full offline suite, unsandboxed, as a tracked job.

## Inventory

### `BACKLOG.md` (19)

| Entry | Disposition |
|---|---|
| Swapping between parallel work to brainstorm, answer questions or grant permissions | stay: design project |
| 2026-12-03: Communication list rule beside the numbered-steps rule | stay: skill text, needs a campaign |
| 2026-12-05: Vague instructions | stay: skill text, needs a campaign |
| 2026-12-09: Brainstorming question and approval rules back to design | stay: redesign and campaign |
| 2026-12-09: Rewrite sdd-state in another language | stay: design project |
| 2026-12-09: Upstream's diagnosing-superpowers skill | stay: design project |
| 2026-12-09: Upstream's native executing-plans and nested orchestrator | stay: design project |
| 2026-12-09: A glossary file | stay: small design |
| 2026-12-11: SDD's in-progress todo mark still misses in 3 of 10 sessions | stay: skill text, needs a campaign |
| 2026-12-15: Rerun sdd-compaction-reread with a two-lane plan | stay: live run (its `tally.py` changes go in the campaign's copy) |
| 2026-12-16: No live fix round inside a lane | stay: fixture design and live run |
| 2026-12-18: lanes.md batch dispatch sentence can read as the first dispatch only | stay: skill text, needs a campaign |
| 2026-12-17: developing-user-interfaces red flag "The logs show this break in 11 projects." | stay: skill text, needs a campaign |
| 2026-12-18: ui-measure off-screen and exit follow-ups | stay: skill text, needs a campaign |
| 2026-12-20: agy as a gate reviewer | stay: design project |
| 2026-12-22: ui-measure test gaps from the backlog sweep | fix: Part 2.1 (all six) |
| 2026-12-22: ui-measure behaviour follow-ups from the backlog sweep | fix: Part 2.2 (all five; the cache in 2.2.2 depends on the measurement) |
| 2026-12-22: resolve-install launch test follow-ups | fix: Part 2.3 (all three) |
| 2026-12-22: gate-run test and message follow-ups | fix: Part 2.4 (both) |

### `evals/BACKLOG.md` (9)

| Entry | Disposition |
|---|---|
| 2026-12-11: replay's fixture-head record can be overwritten by an agent process that outlives the run | stay: design project |
| 2026-12-21: todo-sequence lexer edge cases left after the backlog sweep | `((` adjacency and the vacuous test: fix Part 1.1; `$((`: unchanged (bash fails too); `if ((`/`while ((` and the extglob scan: close (fixed); `coproc`/`function` word skip and `function f case`: close (match bash, pinned); malformed `@(` `globDepth`: close (fails closed on invalid input) |
| 2026-12-21: warnings channel and seed test loose ends | fix: Part 1.2 (all four) |
| 2026-12-21: later-bar report counter: shapes it still cannot see | concrete shapes: fix Part 1.3 items 1 to 6; non-redirect writers, text across calls, signalling programs: close (accepted limits, documented); `LEDGER_WORD`: close (removed in 1b5d402bcc); Task 6 hand-off: close (held) |
| 2026-12-21: UI fixture clip-path shape is not modelled | fix: Part 1.4 |
| 2026-12-21: check-ui-fixture CLI message gaps | deleted-link window: fix Part 1.4; no-result message test: close (asserted since f027ab2e26); off-macOS window: close (documented, accepted) |
| 2026-12-21: SIGINT cleanup can run while the Coding-Agent is live | fix: Part 1.5 |
| 2026-12-21: later-bar head taint misses a file read back by glob | same-call form: fix Part 1.3 item 12; cross-call form: close (accepted limit, documented) |
| 2026-12-21: later-bar plain-value trust has gaps an adversarial call can use | fix: Part 1.3 items 7 to 11 |
