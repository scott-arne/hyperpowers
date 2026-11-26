# Evidence is the offline suites, with no live campaign

- Status: accepted
- Spec: docs/hyperpowers/specs/2026-11-25-diff-reporting-design.md (decision 5)
- Recorded: 2026-11-25; notes from the branch diff by a subagent at finish

## Decision

**Evidence is the offline suites, with no live campaign.** The change
removes a behavior rather than tuning one, and the contract needles in
`tests/communication/test-communication-contract.sh` hold the prose that
the eval would re-measure. `tests/communication/test-show-diff.sh` is
rewritten around the new contract, `test-render-screen.sh` loses its diff
cases, and `tests/packaging/test-package-skill.sh` follows the bundle
router's text. The `finish-records-diff-viewer` scenario in the evals
repository describes the viewer contract and needs rewriting before it is
run again. Rejected: a live before-and-after campaign, because it would
mostly re-measure the behavior being removed. Decided by the human
partner, 2026-11-25.

## What implementation changed

`tests/communication/test-show-diff.sh` is rewritten around the new contract, `test-render-screen.sh` loses its diff cases, and the needles in `tests/communication/test-communication-contract.sh` and `tests/packaging/test-package-skill.sh` follow the new text. `docs/testing.md` is updated, and no live campaign was run. The `finish-records-diff-viewer` scenario in the evals repository was not touched.
