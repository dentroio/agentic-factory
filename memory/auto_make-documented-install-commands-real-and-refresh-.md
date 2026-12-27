---
name: documented-make-targets-must-exist
description: Getting Started docs/wiki reference Make targets that are enforced by a test — keep them in sync
metadata:
  type: project
---

CLAUDE.md, AGENT_PROCESS.md, and the wiki document Make targets (`install`, `sync`, `agent-setup`, `agent-install`, `agent-start`, `agent-run`, `agent-status`, `up`, `doctor`, `ci-local`) as the onboarding path for a fresh human/agent. These used to drift from the actual Makefile (missing targets, stale ports/container names, wrong PM status), breaking Getting Started for newcomers.

**Why:** Docs and Makefile were maintained independently with no check tying them together, so it was easy for one to go stale while the other changed.

**How to apply:** `tests/unit/test_documented_make_targets.py` now asserts all docs-referenced targets exist in the Makefile. If you rename/remove a Make target or add a new one to onboarding docs, update both the Makefile and `REQUIRED_TARGET