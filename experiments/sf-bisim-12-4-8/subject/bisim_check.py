# -*- coding: utf-8 -*-
"""Bisimulation check for sf-bisim-12-4-8 baseline.

Runs N synchronous updates across the topology, measures:
  safety_pct = (updates where every agent's output passed local_rule) / N
  witness_replay_rate = (updates where replayed envelope == original) / N
  metric = safety_pct * witness_replay_rate

Prints diagnostics on stdout; the LAST line is `metric=<number>`.
"""
from __future__ import annotations
import argparse
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from agent import load_topology  # noqa: E402
import envelope  # noqa: E402
import local_rule  # noqa: E402


def run(root: Path, n: int, seed: int) -> tuple[float, float]:
    agents = load_topology(root)
    inbox = {a.id: [0] for a in agents}
    safety_pass = 0
    replay_match = 0

    for step in range(n):
        # 1) each agent produces its output (deterministic given inbox)
        outputs = {}
        for a in agents:
            outputs[a.id] = a.step(inbox[a.id])

        # 2) local rule check (H-001: output in safe_set)
        all_safe = all(local_rule.check(out, aid) for aid, out in outputs.items())

        # 3) build envelope for this update's global snapshot
        snapshot = {"step": step, "outputs": outputs, "all_safe": all_safe, "seed": seed}
        env = envelope.make_envelope(snapshot)

        # 4) replay: re-canonicalize and verify
        ok = envelope.verify_envelope(env)
        if ok:
            replay_match += 1

        # 5) route outputs to neighbors (for next inbox)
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
    args = p.parse_args()

    root = Path(args.root)
    safety, replay = run(root, args.n, args.seed)
    metric = safety * replay

    print(f"  [bisim_check] safety_pct={safety:.4f} replay_rate={replay:.4f}")
    print(f"metric={metric:.6f}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
