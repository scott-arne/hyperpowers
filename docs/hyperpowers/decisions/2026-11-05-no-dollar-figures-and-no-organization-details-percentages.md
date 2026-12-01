# No dollar figures and no organization details in committed files

Committed files and commit messages carry no dollar amounts and no details of the human partner's organization; percentages are allowed. The human partner set the rule on 2026-11-05. It is enforced by the docs check over `docs/site/`, by a dollar-amount scan of every staged diff and commit message, and by a final review of every changed file and commit message for organization details. A figure that reaches a pushed commit can only be removed by rewriting history, so cost findings are reported as percentages.
