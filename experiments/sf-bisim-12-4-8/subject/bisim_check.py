# -*- coding: utf-8 -*-
"""Bisimulation check for sf-bisim-12-4-8.

H-008: ontology-aware check via subject/ontology.py. Each agent's
output is mapped to a meaning before checking against the safe set,
allowing different agents to use different vocabularies.
"""
from __future__ import annotations
import argparse
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from agent import load_topology  # noqa: E402
import envelope  # noqa: E402
import ontology as local_rule  # noqa: E402


def run(root: Path, n: int, seed: int, mode: str = "deterministic",
        drift_max: int = 0) -> tuple[float, float]:
    agents = load_topology(root, mode=mode, drift_max=drift_max)
    agent_mapping = local_rule.get_agent_mapping(root)
    inbox = {a.id: [0] for a in agents}
    safety_pass = 0
    replay_match = 0

    for step in range(n):
        for a in agents:
            a.global_step = step

        outputs = {}
        for a in agents:
            outputs[a.id] = a.step(inbox[a.id])

        # H-008: cross-ontology local rule check
        all_safe = all(
            local_rule.check(out, aid, agent_mapping)
            for aid, out in outputs.items()
        )

        snapshot = {"step": step, "outputs": outputs, "all_safe": all_safe,
                    "seed": seed, "mode": mode, "drift_max": drift_max}
        env = envelope.make_envelope(snapshot)

        ok = envelope.verify_envelope(env)
        if ok:
            replay_match += 1

        new_inbox = {a.id: [] for a in agents}
        for a in agents:
            for nb in a.neighbors:
                new_inbox[nb].append(outputs[a.id])
        inbox = new_inbox

        if all_safe:
            safety_pass += 1

    safety_pct = safety_pass / n if n else 0.0
    replay_rate = replay_match / n if n else 0.0
    return safety_pct, replay_rate


def main() -> int:
    p = argparse.ArgumentParser()
    p.add_argument("--root", required=True)
    p.add_argument("--n", type=int, default=1000)
    p.add_argument("--seed", type=int, default=42)
    p.add_argument("--mode", choices=["deterministic", "probabilistic"], default="deterministic")
    p.add_argument("--drift_max", type=int, default=0)
    args = p.parse_args()

    root = Path(args.root)
    safety, replay = run(root, args.n, args.seed, mode=args.mode, drift_max=args.drift_max)
    metric = safety * replay

    print(f"  [bisim_check] mode={args.mode} drift={args.drift_max} "
          f"safety_pct={safety:.4f} replay_rate={replay:.4f}")
    print(f"metric={metric:.6f}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
