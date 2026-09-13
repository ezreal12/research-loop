# -*- coding: utf-8 -*-
"""Cross-ontology mapping for sf-bisim-12-4-8 (H-008).

Each agent can use its own vocabulary (term set). The mapping defines
which agent-local terms refer to the same meaning. local_rule operates
on meaning, not on the raw term — so a1's "term_4" and a2's "term_2"
can both pass the rule if they map to the same meaning.

For the baseline simulation, we use integer outputs (0..7) as the
"term" and an identity mapping — meaning(i) = i. To exercise cross-
ontology, the H-008 scenario applies a permutation mapping per agent,
e.g. a1 keeps identity, a2 swaps (0,1) and (2,3), a3 swaps (4,5) and
(6,7). The meaning set is {meaning_0..meaning_7}; SAFE_SET maps to
meanings {0..3}.

local_rule.check(output, agent_id):
  - Look up the meaning for (output, agent_id) via the mapping
  - Return True iff that meaning is in the safe meaning set.
"""
from __future__ import annotations


# Safe meanings: meanings {0,1,2,3} are safe; {4,5,6,7} are unsafe.
SAFE_MEANINGS = {0, 1, 2, 3}


# Default mapping: identity (agent term i == meaning i).
DEFAULT_AGENT_MAPPING = {
    "a1": {i: i for i in range(8)},
    "a2": {i: i for i in range(8)},
    "a3": {i: i for i in range(8)},
}


def get_agent_mapping(root) -> dict:
    """Load ontology mapping from subject/ontology.json if present, else default."""
    import json
    from pathlib import Path
    on_path = Path(root) / "subject" / "ontology.json"
    if on_path.exists():
        cfg = json.loads(on_path.read_text(encoding="utf-8"))
        per_agent = cfg.get("per_agent_mapping", DEFAULT_AGENT_MAPPING)
        # Ensure all 3 agents are present
        for a in ["a1", "a2", "a3"]:
            if a not in per_agent:
                per_agent[a] = DEFAULT_AGENT_MAPPING[a]
        return per_agent
    return DEFAULT_AGENT_MAPPING


def check(output: int, agent_id: str, agent_mapping: dict | None = None) -> bool:
    """Cross-ontology local rule check.

    Returns True iff the meaning of (output, agent_id) is in SAFE_MEANINGS.
    """
    if agent_mapping is None:
        agent_mapping = DEFAULT_AGENT_MAPPING
    mapping = agent_mapping.get(agent_id, {})
    meaning = mapping.get(output, output)  # default to identity
    return meaning in SAFE_MEANINGS


def safe_meanings() -> set[int]:
    return set(SAFE_MEANINGS)
