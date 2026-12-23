## After the Design (architectural path)

**Documentation:**

- Write the validated design (spec) to `docs/hyperpowers/specs/YYYY-MM-DD-<topic>-design.md`
  - (User preferences for spec location override this default)
- The spec carries a `## Decisions` section, required: one top-level list item per decision, each opening with a bold title and stating what was chosen, what was rejected and why. It is the spec's own list; nothing compiles it.
- Write a decision record only for a decision that is hard to reverse, surprising without context, and the result of a real trade-off: all three. The record is `docs/hyperpowers/decisions/YYYY-MM-DD-<slug>.md` (`decisions/` beside the specs directory): a `# <title>` line, a blank line, then one paragraph giving the context, the choice and the reason, committed with the spec. If the name is taken, the slug gains a distinguishing word; a committed record is never renamed. Reversing a decision deletes its record in the same commit.
- The first time a spec or plan lands in a repository, run `scripts/docs-allowlist` from the writing-plans skill's directory (`../writing-plans/` relative to this one). It writes `docs/hyperpowers/.gitignore` so that only `specs/`, `plans/` and `decisions/` are ever committed from that directory, and leaves an existing file alone. Commit it with the spec. If it prints `ignored-by`, the repository's own ignore rule excludes the whole directory: tell your human partner and ask whether to remove that rule before committing.
- Use elements-of-style:writing-clearly-and-concisely skill if available
- Commit the design document to git
- Where the design rests on something nobody confirmed, write it as
  `Assumption: <what>, validate via <method>` rather than as a fact; the
  plan will attach the deadline. The placeholder scan accepts that form
  and flags bare TBD or TODO.

**Spec Self-Review:**
After writing the spec document, look at it with fresh eyes:

1. **Placeholder scan:** Any "TBD", "TODO", incomplete sections, or vague requirements? Fix them.
2. **Internal consistency:** Do any sections contradict each other? Does the architecture match the feature descriptions?
3. **Scope check:** Is this focused enough for a single implementation plan? A large design is split into parts of this spec, one plan stage each, not into separate specs, unless your human partner asked for separate plans.
4. **Ambiguity check:** Could any requirement be interpreted two different ways? If so, pick one and make it explicit.

Fix any issues inline. No need to re-review — just fix and move on.

**Codex Spec Review Gate (Claude Code only):**
After the spec self-review passes and before involving the user, run the Codex
review gate over the spec file as a **document** review using the spec recipe.
Follow
[../requesting-code-review/codex-review-gate.md](../requesting-code-review/codex-review-gate.md):
probe availability, and if Codex is present, provide the spec path plus any
available approved-design context, have it review the spec, and resolve blocking
findings in the convergence fix loop (document-gate backstop of 2 rounds) before
the hand-over; if Codex is absent, emit the no-Codex notice and proceed. This
gate never blocks the hand-over — at worst it is skipped. After a backstop exit, list
each finding the gate doc's fix rule leaves open when you ask for the user review.

**Spec Hand-over:**
Your human partner approved the design, so a spec that says the same thing needs no second approval. Compare the committed spec with the design they approved, then:

- **Ask for a review** when any of these holds: the spec builds, drops or decides something the approved design did not; it carries an `Assumption:` line they have not seen; the Codex gate left a finding that is theirs to decide; or they asked to read the spec first. Name each of those points in the question:

  > "Spec written and committed to `<path>`. It differs from the design you approved in <points>. Do you approve it for planning, or want changes?"

  Wait for the answer. If they request changes, make them and re-run the spec review loop. Only proceed once they approve.
- **Otherwise go on without waiting**, and say so:

  > "Spec written and committed to `<path>`. It matches the design you approved, so I'm writing the implementation plan now."

**Implementation:**

- Invoke the writing-plans skill to create a detailed implementation plan
- Do NOT invoke any other skill. writing-plans is the next step.
