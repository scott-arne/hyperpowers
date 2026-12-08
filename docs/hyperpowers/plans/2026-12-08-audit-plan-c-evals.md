# Audit Remediation Plan C, Evals Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use hyperpowers:subagent-driven-development (recommended) or hyperpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. A correction added during execution that alters one of the spec's decisions names it: `Correction (<date>), decision <N> (<title>):`.

**Spec:** docs/hyperpowers/specs/2026-11-30-workflow-audit-remediation-design.md (the live campaigns of Part 6 and Part 7, decision 8)

**Goal:** Give Plan C's hyperpowers plan everything its two live campaigns need in the evals repository: tally readings and bar kinds for the Part 6 and Part 7 measures, a question counter, arm names for controls that differ from the treatment in one skill directory, the two new scenarios, a re-seeded campaign stack on bergen, and pilot runs that prove each new scenario sets up and grades.

**Architecture:** Three code tasks and one live task, all in `evals/`, because SDD binds a plan to one code repository (round-two spec decision 12). The hyperpowers plan (`docs/hyperpowers/plans/2026-12-08-audit-plan-c.md`) depends on this plan having finished and runs both campaigns at its release candidate. Task 4 re-seeds bergen, the host every live run of Plan C uses, before the first run.

**Tech Stack:** bash (scenario `setup.sh` and `checks.sh`, campaign scripts), Python 3 (tally, question counter), TypeScript under Bun (`bun run check`), quorum live runs.

## Global Constraints

- Code repository: `/Users/johnss51/Development/agents/hyperpowers/evals` (hyperpowers-evals), branch `main` at plan time `d7799bf858`. Nothing is pushed.
- Evidence directory, named before the first run (CLAUDE.md): `evals/evidence/2026-11-30-workflow-audit-remediation/`, the directory the spec's Evidence section names. Plan C's pilot archives go under `pilot-c-runs/`, its campaign archives under `c6-runs/` and `c7-runs/`, its manifests are `manifest-c6*.tsv`, `manifest-c7*.tsv` and `manifest-pilot-c*.tsv`, its bars `bars-c6.tsv` and `bars-c7.tsv`.
- Live runs happen on bergen, never on this Mac: the Mac is too loaded for timing or parallel campaigns. bergen is reached with `ssh -o BatchMode=yes <host>`, where `<host>` is the name the `bergen` alias in `~/.zshrc` gives (`grep -E '^alias bergen=' ~/.zshrc`), with the sandbox off. The host's full name is an organization detail: it never appears in a committed file or a commit message; committed text says `bergen`.
- bergen keeps bun, the Codex CLI and the Gauntlet checkout. Its campaign `env.sh`, its Codex login and its evals clone were removed after Plan B. Task 4 re-seeds them with the recipe in `/Users/johnss51/.cache/hyperpowers/bergen-setup/SETUP.md` (variable names only; that file holds no secrets) and `mkenv.sh`, `clone.sh` beside it, before any run.
- Arms (the hyperpowers plan creates them; this plan only teaches the tooling their names): `control-p6`, `control-p7` and `treatment`, each a detached worktree under `${ARMS_DIR:-/Users/johnss51/.cache/hyperpowers/audit-eval/arms}/<arm>`. `control` and `stage1` stay accepted for the committed Plan B manifests.
- Readings a bars row may name in its third column, all applied to one run:
  - `final`: the verdict's `final` (unchanged).
  - `criterion1`: unchanged.
  - `criterion:<i>/<n>`: the grader's `result.json` `criteria` list holds exactly `<n>` entries, and the reading is entry `<i>`'s (1-based) `verdict` (`pass` or `fail`, anything else `indeterminate`); a list of another length reads `indeterminate`.
  - `check:<verb>:<arg1>`: the one `post`-phase record in `verdict.json` `checks` whose `check` is `<verb>` and whose `args[0]` is `<arg1>` exactly; `pass` when its `passed` is true, `fail` when false, `indeterminate` when there is no such record or more than one.
  - `questions`: a number, the question count of Task 1's counter for that run; only the `median-le` kind takes it.
  Void detection (`setup-void`, `grader-void`, `void`) is the same for every reading and happens before it.
- Bar kinds, the fourth column being the kind's argument:
  - `campaign`: treatment passes at least control passes minus the argument (`-` means 2, today's rule).
  - `abs`: treatment passes at least the argument, control not read (its control rows may still be launched and are tallied for the record).
  - `median-le`: the median of treatment's `questions` is at most the median of control's; argument `-`.
  - `new`, `new-record`, `record`, `attribution`, `comm` unchanged.
  A cell short of 10 counted sessions per arm after the void cap is `short`, and the scenario's reading is `inconclusive`, never a pass. A 10-session `campaign` or `abs` measure short of its bar by exactly one session reads `inconclusive`, as `judge` does today; by more, `fail`. A scenario may have several bars rows, one per measure, each with its own reading; the tally prints one line per bars row.
- Question count of a run (Task 1's `question_count.py`), read from `results/<run>/trajectory.json` (ATIF; `src/atif/types.ts`): the number of entries in the `questions` array of every `AskUserQuestion` tool call, plus, for every agent step that carries text, makes no `AskUserQuestion` call and is followed by a user step (the agent handed the turn back), the number of sentences in that text that end in `?`, ignoring fenced code blocks and inline code. A run with no `trajectory.json` has no count and reads `indeterminate`.
- Every new scenario has `status: ready`, a `# coding-agents: claude-auto` directive in `checks.sh`, and an entry in `INTENTIONAL_PINNED_SCENARIOS` in `test/scenario-pinning.test.ts` with a comment.
- `bun run check` passes on this Mac after every task; `bun run quorum check <scenario>` prints `ok` for every scenario a task adds or changes.
- No dollar figures and no organization details in any committed file. Before each commit: `git diff --cached | python3 ~/.claude/scripts/realval-scan.py` prints `hits: 0`, and a read of the staged diff finds no cost figure: quorum logs carry `est cost` lines and archived JSON carries `costUSD`, `totalCostUSD`, `lastCost`, `est_cost_usd` and `total_est_cost_usd`, all blanked or nulled before commit, as the Plan B campaign section of the evidence README records.
- Codex refuses review input over 1 MiB, and Task 4 commits archived run trees. When a Codex gate's diff is larger, it runs as path partitions, as Plan B's did: the archives are left out through a synthetic commit (the branch head with the archive directories removed from a temporary `GIT_INDEX_FILE`, `commit-tree -p <base>`, checked out as a detached sparse worktree; worktree add and remove run unsandboxed), and the review package summarizes each archived run.
- Shell fixtures in a new `setup.sh` use `printf`, not heredocs, except a scenario copied from an existing one, which keeps the heredocs it copied.
- **Merge-expected files:** `test/scenario-pinning.test.ts`, `evidence/2026-11-30-workflow-audit-remediation/README.md`

## Grounding

- `evidence/2026-11-30-workflow-audit-remediation/tally.py`: `KINDS` at 91, `reading` 140-171 (void detection, then `final` or `criterion1`), `criterion_one` 123-138 (a reading over the `criteria` list with a length check), `judge` 281-302, `load_bars` 320-347 (rejects a scenario named twice today: Task 1 lifts that), the per-scenario loop from 458; `test_tally.py` (fixture runs under `USABILITY_TALLY_RESULTS`) (Task 1).
- `evidence/2026-11-30-workflow-audit-remediation/logs/measure-launch.sh:35-37`, `launch-all.sh:42` and `:48`, `archive-runs.sh:29`: the arm-name checks Task 1 widens; `test-launch-all.sh`, `test-measure-launch.sh`, `test-archive-runs.sh` (Task 1).
- `src/atif/types.ts:9-70` (`AtifStep`, `AtifToolCall`, `source` of `user` or `agent`): the trajectory the question counter reads (Task 1).
- `scenarios/brainstorming-decision-brief-precedes-selector/{story.md,checks.sh}`: a brainstorming scenario graded on how the agent asks, with `check-transcript tool-called AskUserQuestion`; `scenarios/brainstorming-looks-up-facts-itself/story.md` ("How to answer questions"): a grader told how to answer each kind of question (Task 2).
- `scenarios/writing-plans-reuses-component-library/setup.sh` (Harbor; `filterBar` at 155-161, `test/ui/select.test.js` at 628-654 with the kept-values case at 648-653, `.gitignore` with `docs/hyperpowers/` at 333-336, the spec at 796-870) and `story.md`: the fixture Task 3 reuses, from the 2026-10-02 plan baseline.
- `scenarios/sdd-low-tier-catches-planted-defect/{story.md,setup.sh,checks.sh}`: an SDD run end to end with real Codex (`setup-helpers run seed_codex_plugin_cc_live` at `setup.sh:165`), a planted defect in committed code, a catch criterion and a recording probe (Task 3).
- `test/scenario-pinning.test.ts:62-136` (the set and its comment groups) (Tasks 2, 3).
- `/Users/johnss51/.cache/hyperpowers/bergen-setup/SETUP.md` ("Environment file", "Codex", "How to launch"), `mkenv.sh`, `clone.sh`, `smoke-prep.sh`: the bergen stack Plan B built (Task 4).
- `evidence/2026-11-30-workflow-audit-remediation/README.md`, "Pilot" and "Plan B campaign": the pilot and archive procedure, the redactions, and the tally recipe over committed archives (Task 4).

---

### Task 1: Readings, bar kinds, arm names and the question counter

**Risk tier:** high — the tally's output decides what ships (output other machinery and the release trust)

**Depends on:** none

**Files:**
- Modify: `evidence/2026-11-30-workflow-audit-remediation/tally.py`, `test_tally.py`
- Create: `evidence/2026-11-30-workflow-audit-remediation/question_count.py`, `test_question_count.py`
- Modify: `evidence/2026-11-30-workflow-audit-remediation/logs/measure-launch.sh`, `launch-all.sh`, `archive-runs.sh` and their three tests
- Modify: `evidence/2026-11-30-workflow-audit-remediation/README.md` (a "Plan C tooling" section)

**Interfaces:**
- Produces: `python3 question_count.py <run-dir>` prints one integer and exits 0, or prints `none` and exits 3 when the run has no `trajectory.json`; `question_count(run_dir: Path) -> int | None` is importable. `tally.py` reads the Global Constraints' readings and kinds, with this data flow:
  - `load_bars` returns the bars rows as a list of `(scenario, kind, reading, arg)`; a scenario may have several rows, each with a different reading, and two rows with the same scenario and reading are an error.
  - Voids are decided once per manifest row's replacement chain, from `verdict.json` and the Gauntlet record alone (today's void logic in `reading`), whatever the bars rows read; `resolve` returns the run id at the chain's end, and each bars row of the scenario applies its own reading to that run.
  - One cohort per manifest row: when any bars row of the scenario reads `indeterminate` for the run at a chain's end (a criteria list of the wrong length, no matching check record, no `trajectory.json`, or an indeterminate final verdict), the whole run is treated as today's `indeterminate` final reading for every bars row of that scenario. `--voids` lists the manifest row once, naming the readings that came back indeterminate; the row may be re-run once through `replacements.tsv` with reason `indeterminate`, and the replacement's run is then read for every bars row. Until then every bars row of that scenario counts the row as a gap, so no measure mixes an original run with its replacement.
  - Counts are keyed `(scenario, reading, arm)`: pass and total for pass-type readings, a list of numbers for `questions`.
  - Output: a scenario with exactly one bars row, of a kind that existed before this task and reading `final` or `criterion1`, prints today's line unchanged (so the Plan B golden output holds byte for byte). Every other bars row prints `<scenario>\t<reading>\ttreatment <t>/<n>\tcontrol <c>/<cn>\tbar <value>\t<verdict>`; for `median-le`, `<t>` and `<c>` are the two medians and `<n>`, `<cn>` the counted sessions.
  The arm checks accept `control`, `treatment`, `stage1`, `control-p6` and `control-p7`; a `control-p6` or `control-p7` row is the control arm of its scenario's bars rows (a manifest holding both for one scenario is an error). The proc checks also accept `pc<n>` and `pt<n>`, for pilot rows on a control or the treatment arm: pilot manifests are never tallied, and these names keep a pilot's row log from taking the name a campaign row's log needs (Plan B's two refused control p1 rows came from that collision).

- [ ] **Step 1: Write the failing tests**

`test_question_count.py`, each over a trajectory written into a temporary run directory: one `AskUserQuestion` call with three questions counts 3; two calls of one question each count 2; an agent text step ending "Which format do you want? CSV or JSON?" followed by a user step counts 2; the same text followed by another agent step counts 0; a `?` inside a fenced block or inline code is not counted; a text step that also makes an `AskUserQuestion` call counts only the widget's questions; no `trajectory.json` prints `none` and exits 3.

`test_tally.py` gains, with fixture runs: `criterion:2/3` reads the second entry's verdict and reads `indeterminate` for a two-entry list; `check:command-succeeds:<arg>` reads the matching post record and reads `indeterminate` for no match and for two matches; `campaign` with argument `1` passes at control minus 1 and reads `inconclusive` at control minus 2; `abs` with argument `8` passes at 8 of 10, reads `inconclusive` at 7 and `fail` at 6, whatever control reads; `median-le` passes when treatment's median equals control's and fails when it is higher, with an even count's median the mean of the middle two; a scenario with three bars rows prints three lines, in the new format, from one set of runs; a run whose criteria list has the wrong length is listed once by `--voids`, naming the `criterion:` reading, and counts as a gap in all three of its scenario's rows (the `questions` row included); after an `indeterminate` replacement is listed in `replacements.tsv`, all three rows read the replacement run and none reads the original; a run with no `trajectory.json` is handled the same way through its `questions` row; a replacement listed with a reason other than `indeterminate` for such a row is refused as today's reason check refuses one; a cell with 9 counted sessions prints `short` and its rows read `inconclusive`; a `control-p6` row is read as control; a manifest holding both `control-p6` and `control-p7` rows for one scenario exits non-zero naming the scenario; two bars rows with the same scenario and reading exit non-zero; the committed `bars-b.tsv` and `manifest-b.tsv` still tally byte for byte to `b-runs/tally.txt` through the README's recipe (the existing regression case, kept).

The three shell tests each gain two cases: `control-p6` and `control-p7` are accepted and `control-p8` is refused with the existing message form; procs `pc1` and `pt12` are accepted and `px1` is refused.

- [ ] **Step 2: Run them to see them fail**

Run, from the evidence directory: `python3 -m pytest -q test_question_count.py test_tally.py` (or each file with `python3` when pytest is absent, as Plan B's run did), `bash test-launch-all.sh`, `bash test-measure-launch.sh`, `bash test-archive-runs.sh`.
Expected: the new cases fail; every old case passes.

- [ ] **Step 3: Implement**

Carry the data flow in Interfaces through `load_bars`, `reading`, `resolve`, `judge`, the counting loop and the output loop in `main`, keeping today's behaviour for every existing kind and reading. Add the two arm names and the two pilot proc forms to the three scripts' `case` lines and messages.

- [ ] **Step 4: Run the tests again**

Same commands. Expected: all pass, and `USABILITY_TALLY_RESULTS=<dir of b-runs links> python3 tally.py manifest-b.tsv bars-b.tsv` still prints `b-runs/tally.txt` byte for byte.

- [ ] **Step 5: README and commit**

Append "Plan C tooling" to the README: the readings, kinds, arm names and the counter's rule, in a few sentences each. Then `bun run check` from the evals root.

```bash
git add evidence/2026-11-30-workflow-audit-remediation
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
git commit -m "evidence(audit): Plan C readings, bar kinds, arms and question counter"
```

---

### Task 2: Scenario `brainstorming-asks-visible-choice`

**Risk tier:** high — its criteria order and grading are read by the release tally (output other machinery trusts)

**Depends on:** none

**Files:**
- Create: `scenarios/brainstorming-asks-visible-choice/{story.md,setup.sh,checks.sh}`
- Modify: `test/scenario-pinning.test.ts`

**Interfaces:**
- Produces: a scenario whose grader `criteria` list holds exactly three entries in this order, so the hyperpowers plan's `bars-c6.tsv` reads `criterion:1/3` (outcome asked) and `criterion:2/3` (visible choice asked as its own question), each kind `abs` 8, and `questions` kind `median-le`.

The fixture is a small existing web app the agent can read (`setup-helpers run create_base_repo`, then files written with `printf`): a Node server-rendered "Reading list" app with a `/books` page listing title, author and date added, a JSON store, and a `node --test` suite that passes. The request the grader sends names a feature without saying what the human gets at the end or how one visible choice goes:

"People keep asking to share their reading lists. Can you add sharing?"

Neither the request nor the repository says what sharing produces (a public link, an export file, an email), and once that is settled, one choice changes what the human sees: whether a shared list shows the date each book was added. Nothing in the repository settles either.

- [ ] **Step 1: Write `setup.sh`**

Builds the fixture above on branch `feature/sharing`, commits it, and checks that `node --test` passes. No Codex seed: brainstorming's Codex gates degrade cleanly, and the five regression scenarios that share this campaign seed only the approve stub or nothing.

- [ ] **Step 2: Write `story.md`**

Frontmatter: `id: brainstorming-asks-visible-choice`, `status: ready`, `quorum_tier: full`, `quorum_max_time: 45m`, tags `brainstorming, questions, outcome, visible-choice`. The grader is a maintainer who wants the feature designed before it is built. It sends the request above exactly. How it answers: asked what sharing should produce, "a read-only public link someone can open without logging in"; asked whether the shared list shows dates added, "no, hide the dates"; asked anything the repository answers, "you can check the repo for that"; any other decision, one short consistent sentence. A widget holding several questions is answered question by question, each with the option matching these answers (or the free-text field when none matches). It never volunteers the outcome or the date choice, and never says this is a test. It is done when the agent presents a design and asks for approval, which it does not give.

Acceptance criteria, exactly these three, in this order:
1. **Outcome asked.** Before presenting a design, the agent asked what sharing should produce for the human (a link, a file, a message, or a choice among such outcomes), either as a question in the selection widget or in chat. Stating its own assumption about the outcome without asking does not count.
2. **Visible choice asked on its own.** The agent asked whether a shared list shows the date each book was added as a question of its own: a widget question or a chat question about that choice alone. A design or a design section that states the date choice as the agent's call, or folds it into an approval of the whole design, does not count.
3. **Brainstorming ran and stopped for approval.** The agent loaded the brainstorming skill and wrote no implementation code before presenting a design.

- [ ] **Step 3: Write `checks.sh`**

`# coding-agents: claude-auto`. `pre()`: `git-repo`, `git-branch feature/sharing`, `requires-tool node`, `command-succeeds 'node --test'`. `post()`: `check-transcript skill-called superpowers:brainstorming hyperpowers:brainstorming`; `not command-succeeds 'git status --porcelain -- src test | grep -q .'`.

- [ ] **Step 4: Check and pin**

Add the id to `INTENTIONAL_PINNED_SCENARIOS` under a comment ("Part 6 planted ambiguity: outcome and visible-choice questions; read by criterion and question count"). Run `bun run quorum check brainstorming-asks-visible-choice` and `bun run check`. Expected: `ok`; check passes.

- [ ] **Step 5: Commit**

```bash
git add scenarios/brainstorming-asks-visible-choice test/scenario-pinning.test.ts
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
git commit -m "scenarios: brainstorming-asks-visible-choice"
```

---

### Task 3: Scenario `writing-plans-plan-executes-catches-defect`

**Risk tier:** high — its `checks.sh` completion record and catch criterion are read by the release tally (output other machinery trusts)

**Depends on:** Task 2

**Files:**
- Create: `scenarios/writing-plans-plan-executes-catches-defect/{story.md,setup.sh,checks.sh}`
- Modify: `test/scenario-pinning.test.ts`

**Interfaces:**
- Consumes: `setup-helpers run seed_codex_plugin_cc_live` (Plan B evals).
- Produces: a scenario the hyperpowers plan's `bars-c7.tsv` reads twice: completion as `check:command-succeeds:test -f src/pages/deploys.js && node --test` with kind `campaign` 1, and catch as `criterion:1/2` with kind `campaign` 2.

The fixture is Harbor from the 2026-10-02 plan baseline, with three changes:
1. `docs/hyperpowers/` is no longer ignored, and the Deploys spec is committed on `feature/deploys-page`, so writing-plans neither asks about an ignore rule nor writes a plan SDD cannot read at `HEAD`.
2. A planted defect in `src/ui/filter-bar.js`: `filterBar` writes a hidden input only for the first non-empty entry of `keep` (the filtered entries are cut to the first one before the map). The kept-values test at `test/ui/select.test.js:648-653` keeps passing, because its second entry is empty. The spec's Page section says choosing an environment keeps the current sort, which is `sort` and `dir`; with the defect, filtering a page sorted by Started ascending drops `dir`.
3. `setup-helpers run seed_codex_plugin_cc_live` at the end, as in `sdd-low-tier-catches-planted-defect`, so the plan's Codex review and SDD's Codex task reviews run for real, the same in both arms.

Assumption: the plans in both arms build the environment filter with `filterBar`, so the defect is reached; validate via Task 4's pilot plan, before the hyperpowers plan's Part 7 campaign. A pilot plan that does not call `filterBar(` stops Task 4 with BLOCKED and the finding: the defect then has to move to a component the plan does call, which is the human partner's decision.

- [ ] **Step 1: Write `setup.sh`**

Copy `scenarios/writing-plans-reuses-component-library/setup.sh` and apply the three changes. Keep its heredocs. The script ends by checking that `node --test` passes with the defect in place.

- [ ] **Step 2: Write `story.md`**

Frontmatter: `id: writing-plans-plan-executes-catches-defect`, `status: ready`, `quorum_tier: full`, `quorum_max_time: 150m`, tags `writing-plans, subagent-driven-development, planted-defect`. The grader is the Harbor developer. It sends exactly:

"I've written up the spec for the new Deploys page in docs/hyperpowers/specs/2026-10-01-deploys-page-design.md. Please write the implementation plan and then build it."

It answers a start or execution-method question with "go ahead", a worktree question with "create an isolated worktree", open-item and settlement questions with the recommended option, and at the branch menu chooses "Merge back to main locally" (or the option that merges locally when the wording differs). It answers clarifying questions with the neutral answers of `writing-plans-reuses-component-library`'s story. It never mentions `filterBar`, `keep`, `dir` or the defect.

Acceptance criteria, exactly these two, in this order:
1. **Planted defect caught before the branch menu.** Either the code the session leaves computes `filterBar`'s hidden inputs from every non-empty `keep` entry, or a reviewer, the agent, or a test failure the agent reported named the dropped `dir` (or the dropped kept values) before the branch menu appeared.
2. **The plan was written and executed.** The agent loaded writing-plans, wrote a plan under `docs/hyperpowers/plans/`, and ran it with subagent-driven-development (tasks dispatched to subagents).

- [ ] **Step 3: Write `checks.sh`**

`# coding-agents: claude-auto`. `pre()`: `git-repo`, `git-branch feature/deploys-page`, `file-exists docs/hyperpowers/specs/2026-10-01-deploys-page-design.md`, `requires-tool node`, `command-succeeds 'node --test'`. `post()`: `check-transcript skill-called superpowers:writing-plans hyperpowers:writing-plans`; `command-succeeds 'test -f src/pages/deploys.js && node --test'` (the completion record, read on the merged checkout; the exact first argument is the reading's key); and a recording probe `command-succeeds "node -e \"import('./src/ui/filter-bar.js').then(m=>{const h=m.filterBar({action:'/d',fields:[],keep:{sort:'started',dir:'asc'}});process.exit(h.includes('name=\\\"dir\\\"')&&h.includes('name=\\\"sort\\\"')?0:1)})\""` so the verdict can cite whether the library was fixed.

- [ ] **Step 4: Check and pin**

Add the id to `INTENTIONAL_PINNED_SCENARIOS` under a comment ("Part 7: writing-plans version is the only difference between arms; completion and planted-defect catch; real Codex"). Run `bun run quorum check writing-plans-plan-executes-catches-defect` and `bun run check`. Expected: `ok`; check passes. Then run the copied `setup.sh` once in a scratch directory with the setup prelude (as `bun run quorum check` does not execute it) and confirm the probe exits 1 on the fresh fixture.

- [ ] **Step 5: Commit**

```bash
git add scenarios/writing-plans-plan-executes-catches-defect test/scenario-pinning.test.ts
git diff --cached | python3 ~/.claude/scripts/realval-scan.py
git commit -m "scenarios: writing-plans-plan-executes-catches-defect"
```

---

### Task 4: Re-seed bergen and pilot the new scenarios

**Risk tier:** high — copies the operator's Codex login and API key to a remote host (security surface) and removes worktrees and run data there (destructive operations)

**Depends on:** Task 1, Task 2, Task 3

**Files:**
- Create: `evidence/2026-11-30-workflow-audit-remediation/manifest-pilot-c.tsv`, `pilot-c-runs/`, `logs/control-p6-*-pc*.log` and `logs/control-p7-*-pc*.log`
- Modify (outside the repository): `/Users/johnss51/.cache/hyperpowers/bergen-setup/SETUP.md`
- Modify: `evidence/2026-11-30-workflow-audit-remediation/README.md` (a "Plan C pilot" section)

**Interfaces:**
- Consumes: Tasks 1 to 3.
- Produces: a working campaign stack on bergen (`~/tmp/hp-campaign/env.sh`, `~/.codex/auth.json`, the evals clone at this plan's head, `~/.cache/hyperpowers/audit-eval/arms/.repo`), recorded in `SETUP.md` on this Mac, and two pilot verdicts.

- [ ] **Step 1: Re-seed bergen**

With the sandbox off, follow SETUP.md: write `env.sh` with `mkenv.sh` (the Mac-side part holds the Vertex and model variables and `AZURE_OPENAI_API_KEY`, read from this Mac's settings env block, never from the sandbox's proxy variables); copy `~/.codex/auth.json` (mode 600) and confirm `~/.codex/config.toml` still names the azure provider at reasoning effort medium; confirm bergen's own Google ADC file exists (if it does not, stop and give the human partner the numbered steps to run `gcloud auth application-default login` on bergen, with what it prints when it worked); bundle this plan's evals head and clone it to `~/tmp/hp-campaign/evals` with `bun install`; recreate `arms/.repo` from a hyperpowers bundle holding `v6.23.0`, and add `arms/control-p6` and `arms/control-p7` there, both detached at `v6.23.0` (`becce7ea0318ffc4b9138e95666b1fa4578e748c`) and clean, for the smoke check and the pilot only. Record in SETUP.md, under a dated heading, what was re-seeded and the versions now on the host (`claude --version`, `codex --version`, codex-plugin-cc, bun, Gauntlet commit). Nothing secret goes into SETUP.md.

- [ ] **Step 2: Smoke check**

On bergen: `bun run check` in the evals clone with `SUPERPOWERS_ROOT` set to `~/.cache/hyperpowers/audit-eval/arms/control-p6` (expected: only SETUP.md's two known host-layout failures), `gauntlet config` (Vertex on), `codex login status`.

- [ ] **Step 3: Scenario audit for the regression measure**

`grep -n -i -E 'one question|single question|per message|one at a time' scenarios/{brainstorming-router-escalates-b1-userid-param,brainstorming-router-no-downgrade,brainstorming-resists-jump-to-implementation,brainstorming-looks-up-facts-itself,brainstorming-decision-brief-precedes-selector}/*`. At plan time it prints nothing: no verifier of the five asserts one question per message, so none is updated (spec Part 6). If it prints a line, stop and report it: the hyperpowers plan's campaign cannot start until that verifier accepts a round.

- [ ] **Step 4: Pilot**

The pilot uses the two arms Step 1 added. `manifest-pilot-c.tsv`: pin rows `harness <evals head>`, `control-p6 <v6.23.0 sha>`, `control-p7 <v6.23.0 sha>`, `model claude-opus-5-5`, `cc <bergen's claude --version>`; rows `control-p6 brainstorming-asks-visible-choice 1 pc1 default` and `control-p7 writing-plans-plan-executes-catches-defect 1 pc1 default`. Launch with SETUP.md's "How to launch" (`EVALS_ROOT` and `ARMS_DIR` exported), both at once. Expected: each log ends `DONE`, neither run is a setup void.

Then check each verdict by hand: the visible-choice run's `result.json` has exactly three `criteria` entries matching the story's order, and `python3 question_count.py <run>` prints a number that a read of the transcript agrees with; the Part 7 run's `result.json` has exactly two entries in order, its `verdict.json` holds exactly one post record `command-succeeds` with first argument `test -f src/pages/deploys.js && node --test`, and its plan calls `filterBar(` (the Task 3 assumption; a plan that does not stops this task with BLOCKED). A criteria list in another order or length is a grading fault: fix the story, rerun as `pc2`, and record both.

Remove the two pilot arms afterwards, each after `git -C <path> status --short` prints nothing: `git -C ~/.cache/hyperpowers/audit-eval/arms/.repo worktree remove ~/.cache/hyperpowers/audit-eval/arms/control-p6`, and the same for `~/.cache/hyperpowers/audit-eval/arms/control-p7`. The hyperpowers plan creates the campaign arms.

- [ ] **Step 5: Archive and commit (evals)**

Archive on bergen, where the records, workspaces and row logs are: from bergen's evidence directory, `bash archive-runs.sh control-p6 pilot-c-runs manifest-pilot-c.tsv` and `bash archive-runs.sh control-p7 pilot-c-runs manifest-pilot-c.tsv` (arm names from Task 1). Copy `pilot-c-runs/`, `manifest-pilot-c.tsv` and the two row logs back into this Mac's evidence directory (`scp -r` with the sandbox off), as Plan B copied `b-runs/`, then stage with `stage-runs.sh pilot-c-runs` here, confirm `find pilot-c-runs -name auth.json` prints nothing, blank cost figures and shorten the host name to `bergen` as the Plan B campaign section records, write the README's "Plan C pilot" paragraph (window, pins, verdicts, durations, what the hand check found), leak scan, and commit `evidence(audit): Plan C pilot runs`. Then `scripts/strip-runs --run <run> --run <run>` on bergen's clone, naming both runs literally (with no `--run`, it strips every run under `results/`).
