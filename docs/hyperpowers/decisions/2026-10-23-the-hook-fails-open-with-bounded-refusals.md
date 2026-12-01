# The stop guard fails open with bounded refusals

The SDD stop guard refuses a turn end only when it reads the plan's state with confidence; anything it cannot read allows the stop and logs the reason, and after two consecutive refusals for a plan it allows the next stop, with any allow resetting the count. A fail-closed guard, which would need an explicit permit for every stop, was declined because a stale ledger or a bug in the hook would then trap the session.
