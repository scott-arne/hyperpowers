# No re-read notice at session start after a compaction

A `hooks/session-start` notice telling a compacted session to re-read its skill was built and measured. With it the SDD controller finished 5 of 10 runs at the 100,000-token window, every failure stopping in the finishing step, against 10 of 10 for the controller alone. The human partner ruled the notice off any release (2026-11-12) and had it removed (2026-11-13). A later design that wants such a notice has to beat that measurement first.
