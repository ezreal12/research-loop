# -*- coding: utf-8 -*-
"""Signed audit envelope (minimal deterministic stand-in).

Real implementation will use RFC8785 + Ed25519 (per the manifest_template).
This baseline uses sha256 over a canonical JSON string for reproducibility.
H-001's claim: witness_replay_rate = 1.0 iff every envelope hash matches
on replay.
"""
from __future__ import annotations
import hashlib
import json
from typing import Any


def canonical(obj: Any) -> str:
    """RFC8785-like canonicalization (deterministic key order, no spaces).

    This is a minimal stand-in. Real RFC8785 is more elaborate; for H-001's
    baseline deterministic mode, ordering by sorted keys is sufficient.
    """
    return json.dumps(obj, sort_keys=True, separators=(",", ":"))


def make_envelope(payload: Any) -> dict:
    """Build a signed envelope. The signature is sha256(canonical(payload))."""
    body = canonical(payload)
    sig = hashlib.sha256(body.encode("utf-8")).hexdigest()
    return {"payload": payload, "signature": sig}


def verify_envelope(env: dict) -> bool:
    """Recompute the signature and compare. Deterministic given payload."""
    body = canonical(env["payload"])
    expected = hashlib.sha256(body.encode("utf-8")).hexdigest()
    return env.get("signature") == expected


def replay_match(env_a: dict, env_b: dict) -> bool:
    """Two envelopes are replay-equivalent iff signatures match."""
    return env_a.get("signature") == env_b.get("signature")
