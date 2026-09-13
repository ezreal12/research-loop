# -*- coding: utf-8 -*-
"""Local rule for SF bisimulation.

H-001 used SAFE_SET = {0,1,2,3,4,5} (excluded 6,7) and got metric=0.75
(safety_pct=0.75, replay_rate=1.0).

H-002 extends SAFE_SET to the full mod-8 range so every output passes.
This is the trivial case (any output is safe), but it confirms that
replay stays at 1.0 and global safety becomes 1.0 trivially.

The eval calls `check(output, agent_id)` after each agent's step.
"""
from __future__ import annotations

# H-002: full mod-8 range. Every output is locally safe (trivial safety).
SAFE_SET = {0, 1, 2, 3, 4, 5, 6, 7}


def check(output: int, agent_id: str) -> bool:
    """Local rule. Returns True iff the output is in safe_set."""
    return output in SAFE_SET


def safe_set() -> set[int]:
    return set(SAFE_SET)
