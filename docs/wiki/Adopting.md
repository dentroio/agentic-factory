---
title: "Adopting the factory"
description: "Two-repo model: engine vs product, template vs BYO, what to copy and what not to"
last_verified: 2026-12-31
covers_wos:
  - WO-1008
  - WO-1052
  - WO-1091
  - WO-1092
  - WO-1103
doc_owner: factory-team
---

# Adopting the factory

**agentic-factory** is an **engine**: dashboard, orchestrator, agent runner, and GitHub Actions that keep *the engine* healthy.

Your **product** is a separate GitHub repository. The engine already supports any repo via `GITHUB_REPO`. You do not need access to Dentro's (or anyone else's) private application.

## Mental model

```text
┌─────────────────────────────┐     GITHUB_REPO=you/app
│  agentic-factory (engine)   │ ──────────────────────────►  you/app (product)
│  localhost:8099 dashboard   │     reads WO specs           Work Orders, code, PRs
│  localhost:8100 API         │     LOCAL_REPO_PATH          factory.yaml, CI
│  launchd agent-runner       │ ──────────────────────────►  local clone of you/app
└─────────────────────────────┘
```

| Repo | What it is | What you do |
|------|------------|-------------|
| `agentic-factory` (engine) | Dashboard, orchestrator, agent runner, launchd/CI plumbing. Kept generic and product-agnostic. | Clone once. Point it at your product via `GITHUB_REPO` / `LOCAL_REPO_PATH`. Rarely edited after setup. |
| `you/app` (product) | Your actual application: source code, tests, CI, a root `factory.yaml` (or `docs/factory/profile.yaml`), a `docs/project_management/work_orders/` directory of WO specs, and `docs/factory/patterns.md` for house style/patterns the agents should follow. | Author Work Orders here, run `make doctor` / `make init` from the engine against this path, let agents open PRs against it. |

The default profile ships with **no product baked in** — a stranger clone of `agentic-factory` has no Clarion (or any other product) references in its agent-facing prompts, patterns, or README. A legacy `clarion_patterns.md` loader still exists for Dentro's own running instance, gated behind `FACTORY_LEGACY_PRODUCT`; it is never loaded unless that env var matches the configured `GITHUB_REPO`.

## Fastest path: UI-first onboarding

Settings → **Authentication** has a product section that does the wiring for you:

1. Enter (or browse to) the local checkout path for your product repo.
2. Use **Clone** if you don't have a local checkout yet — the host clones `GITHUB_REPO` for you.
3. Use **Prepare files** to scaffold the product-side files (`factory.yaml`, WO specs dir, `docs/factory/patterns.md`, `AGENT_PROCESS.md`) without leaving the dashboard.
4. Save — `GITHUB_REPO` updates live on the orchestrator. If the local path changed, a **Remount Docker** action appears alongside the usual `make restart` hint — it re-runs compose (`up -d --force-recreate`, no image rebuild) so the containers pick up the new mount without a full rebuild.

If your product isn't ready yet, the Overview page shows a setup CTA linking straight to this flow instead of a confusing empty queue.

Each coding agent's local draft server now binds its own port (Cursor 8101, Claude 8102, Codex 8103, Gemini 8104), so running multiple agents against the same engine checkout no longer causes `/api/product` (or any draft-server route) to go dark with a stray `{"detail":"Not Found"}` from a different agent's process holding the port.

## `factory doctor` and `factory init` (CLI alternative)

Prefer the terminal? Two Makefile targets cover the same ground:

- **`make doctor`** (`scripts/factory_doctor.py`) — checks that everything is wired correctly:
  - `GITHUB_REPO` is shaped like `owner/name`
  - `LOCAL_REPO_PATH` exists and is a git checkout whose remote matches `GITHUB_REPO` (hard fail on mismatch)
  - product `factory.yaml` (or `docs/factory/profile.yaml`) loads
  - the `verify` command's first token is runnable, or a matching Makefile target exists
  - the WO specs directory is present
  - optional `gh` reachability for product labels / WO path
  - warns (does not fail) when `FACTORY_LEGACY_PRODUCT` is set for a non-matching repo
  - pass `--product PATH` to doctor a product tree directly, without relying on saved prefs (handy for CI or before you've pointed the engine anywhere)

- **`make init`** (`scripts/factory_init.py`) — scaffolds a brand-new product repo: `docs/project_management/work_orders/`, `docs/factory/runs/`, `docs/factory/patterns.md`, a root `factory.yaml`, and `AGENT_PROCESS.md` (copied from the adopter kit). Takes a path argument (defaults to the current directory), plus non-interactive flags (`--name`, `--verify`, `--ui-url`, `--force`); add `--sample-wo` to also drop a minimal `WO-001-hello.md`. Refuses to overwrite existing files unless `--force` is passed, and prints next steps (creating labels, pointing engine prefs at the new repo, running `make doctor`).

Run `make init` first on a fresh product repo, then `make doctor` to confirm the engine is wired to it correctly.

## Only product Work Orders are queued

Once the engine is pointed at your product, the orchestrator only accepts Work Orders that actually belong to that product:

- `POST /api/queue` rejects (400) a WO number that has no matching spec file under your product's WO path.
- `POST /api/claim` rejects (404) the same way.
- `GET /api/next` never hands a runner a WO that isn't product-eligible.
- Any queue row that loses its product spec (or was queued against the wrong repo) is auto-purged on the next poll, with the purge logged.

This keeps engine-only Work Orders (specs that live in `agentic-factory` itself) from ever showing up as Open/Running/Stalled on your product's board, and stops a runner from re-claiming engine work against your product's local checkout.