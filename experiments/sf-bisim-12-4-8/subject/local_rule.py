# -*- coding: utf-8 -*-
"""Local rule for SF bisimulation (H-001: deterministic, output in safe_set).

This is the file H-001 lists as '수정 대상'. The eval will call
`check(output, agent_id)`. Returning True means the output passed
the local rule; False means it failed.

H-001's claim: if every agent's output stays in safe_set, global safety
holds. H-001's falsification: any output outside safe_set should cause
a safety violation.

We import this file's `SAFE_SET` and `check` to keep it editable.
"""
from __future__ import annotations

# safe_set = {0, 1, 2, 3, 4, 5}  -- deliberately excludes 6 and 7
# Hypothesis H-001 (default): safety_pct = 1.0 iff every output is in safe_set.
SAFE_SET = {0, 1, 2, 3, 4, 5}


def check(output: int, agent_id: str) -> bool:
    """Local rule. Returns True iff the output is in safe_set.

    H-001 will be ACCEPTED iff 100% of updates pass this check.
    """
    return output in SAFE_SET


def safe_set() -> set[int]:
    return set(SAFE_SET)
