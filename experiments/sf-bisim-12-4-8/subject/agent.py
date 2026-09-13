# -*- coding: utf-8 -*-
"""Single agent in the deterministic SF bisimulation topology.

Each agent reads its scope, produces an output, and routes to neighbors.
No network access. Deterministic given (state, input, seed).

H-004: failure_case=agent_crash. Crashed agent returns None.
H-005: mode="probabilistic" adds stochastic action: a fraction
       (stochastic_prob) of steps, the agent samples output uniformly
       from {0..7} instead of the deterministic formula.
H-007: clock drift simulation. Each agent has self.drift_offset (random
       0..drift_max) which causes its step() to be SKIPPED on certain
       global steps (so the agent appears to have a slower clock than
       its neighbors). Skipped steps emit None as output.
"""
from __future__ import annotations
import json
import random
from pathlib import Path


class Agent:
    def __init__(self, agent_id: str, scope: str, neighbors: list[str],
                 crashed: bool = False, crash_prob: float = 0.0,
                 crash_rng: random.Random | None = None,
                 mode: str = "deterministic",
                 stochastic_prob: float = 0.5,
                 step_rng: random.Random | None = None,
                 drift_max: int = 0,
                 global_step: int = 0):
        self.id = agent_id
        self.scope = scope
        self.neighbors = neighbors
        self.state = 0
        self.crashed = crashed
        self.crash_prob = crash_prob
        self.crash_rng = crash_rng or random.Random()
        self.mode = mode
        self.stochastic_prob = stochastic_prob
        self.step_rng = step_rng or random.Random()
        self.drift_max = drift_max
        self.global_step = global_step
        # Random drift phase per agent (0..drift_max-1)
        self.drift_offset = self.step_rng.randrange(max(1, drift_max + 1)) if drift_max > 0 else 0

    def step(self, inbox: list[int | None]) -> int | None:
        """Produce next local output.

        - H-007: if drift_max > 0 and (global_step % drift_max == drift_offset),
          return None (this step is skipped due to clock drift).
        - If crashed and crash_rng draw < crash_prob: return None.
        - If mode="probabilistic" and step_rng draw < stochastic_prob:
          sample uniformly from {0..7}.
        - Otherwise: deterministic formula output = (sum(inbox) + state + 1) mod 8.
        - None in inbox is treated as 0.
        """
        self.state += 1
        # H-007: clock drift — this agent "misses" steps whose phase equals
        # its random drift_offset. Emulates real distributed clock skew.
        if self.drift_max > 0 and (self.global_step % (self.drift_max + 1)) == self.drift_offset:
            return None
        if self.crashed and self.crash_rng.random() < self.crash_prob:
            return None
        if self.mode == "probabilistic" and self.step_rng.random() < self.stochastic_prob:
            return self.step_rng.randrange(8)
        safe_inbox = [(x if x is not None else 0) for x in inbox]
        return (sum(safe_inbox) + self.state) % 8

    def to_dict(self) -> dict:
        return {"id": self.id, "scope": self.scope, "neighbors": self.neighbors,
                "state": self.state, "crashed": self.crashed, "mode": self.mode,
                "drift_offset": self.drift_offset}


def load_topology(root: Path, mode: str = "deterministic", drift_max: int = 0) -> list[Agent]:
    topo_path = root / "subject" / "topology.json"
    cfg = json.loads(topo_path.read_text(encoding="utf-8"))
    crashed_id = cfg.get("crashed_agent") if cfg.get("failure_case") == "agent_crash" else None
    crash_prob = float(cfg.get("crash_probability", 0.0))
    crash_rng = random.Random(int(cfg.get("crash_seed", 0)))
    stochastic_prob = float(cfg.get("stochastic_probability", 0.5))
    return [
        Agent(
            a["id"], a["scope"], a["neighbors"],
            crashed=(a["id"] == crashed_id),
            crash_prob=crash_prob,
            crash_rng=crash_rng,
            mode=mode,
            stochastic_prob=stochastic_prob,
            step_rng=random.Random(int(cfg.get("step_seed_base", 0)) + i),
            drift_max=drift_max,
        )
        for i, a in enumerate(cfg["agents"])
    ]
