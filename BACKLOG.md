# Backgrounding and TODO Lists (2026-10-13)

I use Zed as one of my primary editors and I see that often it appears that SDD within hyperpowers causes Zed to look like nothing is happening (i.e. there is no longer an indicator by the task). This can be confusing and the user will often ask to "resume" when the task is running. Please investigate and address this.

Status (2026-11-16): fixed across 6.17.0 to 6.18.1 (the SDD stop guard and the dispatch guard keep the turn open while work runs).

# Parallel development on the same machine

Do we specifically address ways to faciliate parallel development on the same machine? This falls into two categories:

1. Working on multiple tasks in parallel during SDD in the same slice if they do not block each other.
2. Working on two separate slices of the same plan if they do not block each other.

Let's also brainstorm how it would be possible to swap between parallel development tasks to brainstorm, ask/answwer questions or grant permissions.

Status (2026-11-16): item 2 (separate slices of one plan in parallel sessions) shipped in 6.18.0. Item 1 (parallel tasks under one controller) and the question relay are still deferred; see the parallel-development spec's deferred items.

# Stale brokers

I sometimes get asked to rename stale brokers. Can we allow this through permissions? Is there a risk to doing this that might be unacceptable?

e.g.
mv ~/.claude/plugins/data/codex-openai-codex/state/predict-before-structure-6ad0890d6c0327f3/broker.json ~/.claude/plugins/data/codex-openai-codex/state/predict-before-structure-6ad0890d6c0327f3/broker.json.stale-$(date +%s)

Status (2026-11-16): answered, do not allow the rename. Renaming a live broker record orphans its broker and its jobs. 1669b4a3 and the 6.19.0 companion-sandbox fix remove the cause: the prompt came from companion calls running inside the Bash sandbox, which misread a live broker as stale.

# User Questions (2026-11-12)

Now when the user is posed a question when using hyperpowers in Zed, it looks as if it is still busy. It should show a dot indicator to indicate there's a message for the user.

Status (2026-11-16): closed, not a hyperpowers problem. Investigated with Fable 5.2: Zed's dot does not signal a question to the user; it means something else. Next steps are outside this repo: update Zed, and file an issue with the Zed developers.

# Decision records say "by a subagent" (2026-11-19)

Every record that `decisions-compile` writes ends its Recorded line with "notes from the branch diff by a subagent at finish" (`skills/finishing-a-development-branch/scripts/decisions-compile`, line 424). I don't allow committed files to say or imply that AI wrote them, so on every finish I strip "by a subagent" from each record by hand before the records commit. Please change the phrase to something neutral, such as "notes from the branch diff at finish", or make the provenance phrase configurable so a project can leave it out. `tests/claude-code/test-decisions-compile.sh` checks the current wording and would change with it.

# 2026-11-24: Attribute the b1 router sentinel drop

The brainstorming-router-escalates-b1-userid-param sentinel read 3/20 against a control of 9/20 in the usability plan's Stage 3 (bar 9; Stage 1 had passed 8/10 against 7/10). Every failure took the bounded path after the grader picked the agent's recommended option, and the control is also below its record of 13/20. Run b1 on the Stage 1 treatment head (`62954a1b`) under Claude Code 2.1.331: near 3/20 points to the asking rules plus the CLI version, near 9/20 to the Stage 2 or Stage 3 text. Due before the next release.

Source: [docs/hyperpowers/specs/2026-11-19-usability-asking-showing-finishing-design.md](docs/hyperpowers/specs/2026-11-19-usability-asking-showing-finishing-design.md), docs/hyperpowers/plans/2026-11-19-usability-asking-showing-finishing.md (Task 14; evidence note, Stage 3)

# 2026-11-24: Settlement paths the design leaves open

Three paths in settle-open-items.md and finishing-a-development-branch have no rule. Discard deletes the branch that holds the committed BACKLOG.md deferrals while the hand-back still calls them deferred. A branch with no spec has no valid `Source:` form for a BACKLOG.md entry. An after-the-branch-action item that itself fails (a release, a live check) has no still-owed path. Each needs a design choice and its own eval.

Source: [docs/hyperpowers/specs/2026-11-19-usability-asking-showing-finishing-design.md](docs/hyperpowers/specs/2026-11-19-usability-asking-showing-finishing-design.md), docs/hyperpowers/plans/2026-11-19-usability-asking-showing-finishing.md (Task 11)

# 2026-11-24: Test coverage gaps from the usability plan

Six gaps, none a known bug: tests/communication/test-show-forge.sh has a narrow vacuous-pass window in its negative case and no liveness check after the visit loop's last sleep; tests/communication/test-show-diff.sh never exercises the `<A> <B>` two-revision form; tests/sdd/test-plan-stages.sh runs its malformed fixtures only with `--meta` and has no case of a Kind line between a stage heading and the next task heading; the checkpoint's stale retry and controller steps have no behavioral test.

Source: [docs/hyperpowers/specs/2026-11-19-usability-asking-showing-finishing-design.md](docs/hyperpowers/specs/2026-11-19-usability-asking-showing-finishing-design.md), docs/hyperpowers/plans/2026-11-19-usability-asking-showing-finishing.md (Tasks 6, 7, 10, 13)

# 2026-11-24: show and finishing edge cases needing a probe

With `diff.tool` set, `skills/communication/scripts/show` runs `git difftool --dir-diff` before its `plain_path` check, so a crafted tree with `..` paths reaches difftool; a probe hung in difftool for over five minutes and the case is unverified. In finishing-a-development-branch, the skip-records path runs the chosen branch option before the show-companion cleanup paragraph; the daily sweep removes the leftover screen.

Source: [docs/hyperpowers/specs/2026-11-19-usability-asking-showing-finishing-design.md](docs/hyperpowers/specs/2026-11-19-usability-asking-showing-finishing-design.md), docs/hyperpowers/plans/2026-11-19-usability-asking-showing-finishing.md (Tasks 7, 8)

# 2026-11-24: hyperpowers-evals cleanups from the usability campaign

Nine items in the evals repository: tally.py does not add a refused fourth grader-void row to its replacement set, so a later same-origin row escapes the repeated-origin check; a test_tally test name no longer matches its assertion; archive-runs.sh `shape()` knows three run shapes and refuses stopped, pre-check and runner-exception runs; `comm/todo-*.txt` scratch is committed; `check_reasons` accepts setup-void for a no-record launch; the usability evidence README omits the transcript-less control router p8; `task-5-runs/probe.md` names only the nohup decision, not the 250 ms polling one; a short reflowed comment line in finish-records-diff-viewer's checks.sh; `check-transcript skill-called` reads only its first argument.

Source: [docs/hyperpowers/specs/2026-11-19-usability-asking-showing-finishing-design.md](docs/hyperpowers/specs/2026-11-19-usability-asking-showing-finishing-design.md), hyperpowers-evals `evidence/2026-11-19-usability/` (Tasks 3, 4, 5, 9, 14)

# 2026-11-24: Re-measure the usability fix wave at the final head

The final review's fix wave (3203d902..9517c6ff) changed skill text after the last live campaign. Re-run sdd-final-settles-open-items, sdd-checkpoint-amends-and-continues, show-screenshot-companion and finish-records-diff-viewer at the final head, 10 treatment sessions each, against the bars of decision 11, before the next release, alongside the b1 attribution run above.

Source: [docs/hyperpowers/specs/2026-11-19-usability-asking-showing-finishing-design.md](docs/hyperpowers/specs/2026-11-19-usability-asking-showing-finishing-design.md), docs/hyperpowers/plans/2026-11-19-usability-asking-showing-finishing.md (final review, Codex final gate)
