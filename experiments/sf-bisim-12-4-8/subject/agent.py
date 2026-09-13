# -*- coding: utf-8 -*-
"""Single agent in the deterministic SF bisimulation topology.

Each agent reads its scope, produces an output, and routes to neighbors.
No network access. Deterministic given (state, input).
"""
from __future__ import annotations
import json
from pathlib import Path


class Agent:
    def __init__(self, agent_id: str, scope: str, neighbors: list[str]):
        self.id = agent_id
        self.scope = scope
        self.neighbors = neighbors
        self.state = 0  # local clock / counter

    def step(self, inbox: list[int]) -> int:
        """Produce next local output deterministically.

        Deterministic rule: output = (sum of inbox + self.state + 1) mod 8.
        Any output in {0..7} is locally safe by the trivial rule we ship
        with this baseline; H-001 swaps in subject/local_rule.py to enforce
        a stricter safe_set.
        """
        self.state += 1
        return (sum(inbox) + self.state) % 8

    def to_dict(self) -> dict:
        return {"id": self.id, "scope": self.scope, "neighbors": self.neighbors, "state": self.state}


def load_topology(root: Path) -> list[Agent]:
    topo_path = root / "subject" / "topology.json"
    cfg = json.loads(topo_path.read_text(encoding="utf-8"))
    return [Agent(a["id"], a["scope"], a["neighbors"]) for a in cfg["agents"]]
