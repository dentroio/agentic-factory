"""Install docs name Make targets that must exist.

A stranger following CLAUDE.md, AGENT_PROCESS.md, or the wiki used to hit
"No rule to make target" for `install`, `sync`, and `agent-run`. Keep those
targets present so Getting Started stays honest.
"""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MAKEFILE = ROOT / "Makefile"

REQUIRED_TARGETS = (
    "install",
    "sync",
    "agent-setup",
    "agent-install",
    "agent-start",
    "agent-run",
    "agent-status",
    "up",
    "doctor",
    "ci-local",
)


def _make_targets() -> set[str]:
    return set(re.findall(r"^([a-zA-Z][\w-]*):", MAKEFILE.read_text(), re.MULTILINE))


def test_documented_install_targets_exist():
    missing = [name for name in REQUIRED_TARGETS if name not in _make_targets()]
    assert missing == [], f"Makefile missing documented targets: {missing}"
