---
title: "Troubleshooting"
description: "Diagnosing and resolving common factory issues: startup, agents, CI failures, and Docker"
last_verified: 2026-12-27
covers_wos: []
doc_owner: factory-team
---

# Troubleshooting

Engine vs product: [Adopting](Adopting). If Work Orders do not appear, confirm `GITHUB_REPO` is the **product** `owner/name` and that specs exist under `docs/project_management/work_orders/`.

## Dashboard shows WOs but agents never implement

**Symptom:** Plan/Overview lists Work Orders; runner is “online”; no branches or PRs appear on the product.

**Check `LOCAL_REPO_PATH`:**

```bash
grep LOCAL_REPO_PATH ~/.config/factory-agent/prefs
ls -la "$(grep LOCAL_REPO_PATH ~/.config/factory-agent/prefs | cut -d= -f2)"
```

The path must be an absolute clone of the **same** repo as `GITHUB_REPO`. Empty or pointing at the engine checkout is the usual mistake. Fix prefs, then `make agent-install` (or restart the runner).

**Check `factory.yaml`:** At the product root, confirm `verify:` is a command that works in that clone (`make ci-local`, `npm test`, …). Missing yaml → generic prompts and a fragile default gate. See [Product Profile](Product-Profile).

**Check GitHub identity:** Prefs `GITHUB_REPO=owner/name` must match the product where specs and PRs live — not `dentroio/agentic-factory` unless you are developing the engine.

## Agents mention the wrong product or UI URL

Prompts come from the product worktree’s [`factory.yaml`](Product-Profile). Commit a correct profile (and `patterns_file`) in the product, or temporarily set `FACTORY_PROFILE=/absolute/path/to/profile.yaml`. Do not put passwords in `ui_verify_hint`.

## Factory won't start

**Symptom:** `make up` fails or services do not come up.

**Check Docker first:**
```bash
docker info
```

If Docker is not running, start Docker Desktop and try again. The pre-push hook also blocks pushes when Docker is offline if backend files changed.

**Port conflict:** If port 8099 or 8100 is already in use:
```bash
lsof -i :8099
lsof -i :8100
```

Identify and stop whatever is using those ports, then `make up` again. Alternatively, change the port mapping in `docker-compose.status.yml`.

**Missing `.env.runtime`:** The `make up` target reads Keychain and writes `.env.runtime`. If Keychain entries are missing:
```bash
make agent-setup
```

Re-run setup to store credentials, then try `make up` again.

## Orchestrator shows "offline" in the dashboard

The Overview tab's agent-runner badge says "Offline" when no host draft server answers. The primary daemon defaults to `:8101`; per-backend runners use `:8102` (claude), `:8103` (cursor), `:8104` (codex), `:8105` (gemini). Offline means the agent-runner is not running.

```bash
make agent-status
make agent-start     # if the daemon is loaded but stopped
make agent-run       # foreground session
```

The orchestrator itself (port 8100) is a Docker service and should always be up when `make up` has been run. If the orchestrator container itself is down:
```bash
docker ps | grep orchestrator
docker logs agentic-factory-orchestrator-1
make restart
```

## Agent backend shows "unavailable" in the WO form

The New WO form grays out backends that the draft server cannot find. The draft server probes each CLI at startup.

**For subscription backends (claude, cursor):**
1. Confirm the agent-runner is running (`make agent-status`, then `make agent-start` or `make agent-run`).
2. Check that the CLI is installed and in PATH: `which claude`, `which cursor`.
3. Confirm you are logged in to the subscription service.

**For claude-api:**
The claude-api backend is available when `ANTHROPIC_API_KEY` is set in **Settings → Authentication**. If the badge shows "Not set," the backend will be unavailable.

## PM chat returns "No AI backend available"

The PM assistant uses the agent-runner's `ask()` function for subscription backends. If no backends are available, the orchestrator falls back to `claude-api`. If `ANTHROPIC_API_KEY` is also not set, the PM has nowhere to route the request.

Fix: set `ANTHROPIC_API_KEY` in **Settings → Authentication**, or start the agent-runner with at least one subscription CLI available.

## WO stuck after a CI failure or build crash

When the runner's container rebuild or CI gate fails mid-run, it automatically calls `POST /api/dispatch/{wo}/retry` to release the WO back into the queue. In most cases no intervention is needed — the WO will reappear as open on the next poll.

If the auto-release did not fire (e.g., the runner process was killed before it could call the endpoint) and the WO shows as `in_progress` with no active agent:

```bash
# Orchestrator routes on :8100 require Authorization: Bearer <API_SECRET>
# (Keychain service dentroio-factory after make agent-setup).
curl -X POST http://localhost:8100/api/dispatch/WO-NNN/retry \
  -H "Authorization: Bearer $API_SECRET"
```

The runner also posts a `ci_analysis` thread message before releasing, so the reason for the failure is stored in the WO thread. On the next attempt, `format_prior_context()` injects this analysis into the agent's prompt alongside any prior reviewer rejection reasons.

To inspect what failure context is queued for a WO's next attempt:
```bash
curl -s http://localhost:8100/api/thread/WO-NNN/messages \
  -H "Authorization: Bearer $API_SECRET" | python3 -m json.tool | grep -A5 '"type": "ci_analysis"'
curl -s http://localhost:8100/api/validations \
  -H "Authorization: Bearer $API_SECRET" | python3 -m json.tool | grep -A5 '"reject_reason"'
```

## WO stuck in "claimed" but agent isn't running

A WO in `claimed` or `in_progress` status with no recent heartbeat means the agent-runner crashed or was stopped while a WO was in flight.

**Check the last heartbeat:** The Overview tab shows when the last checkin was received. If it was more than a few minutes ago and the runner is not visibly running, the runner has stopped.

**Restart the runner:**
```bash
make agent-status
make agent-start
```

The runner will re-claim the WO. The claim file (`docs/factory/runs/WO-NNN.json`) acts as a mutex — if it already exists, the runner will detect it is still the owner and continue rather than starting fresh.

If you want to abandon the WO and start fresh:
1. Delete the claim file from the repository: `docs/factory/runs/WO-NNN.json`
2. Push the deletion to `main`
3. The runner will claim the WO as new on the next poll

## Dependabot PRs not getting bridge issues

The `dependabot-wo-bridge.yml` workflow fires when a Dependabot PR's CI fails. If bridge issues are not appearing:

1. Confirm the workflow file exists: `.github/workflows/dependabot-wo-bridge.yml`
2. Check the workflow run history in GitHub Actions — the trigger fires on `workflow_run` completion of the CI workflow.
3. Confirm the CI workflow's `name:` field matches what the bridge workflow is listening for.
4. Confirm `ANTHROPIC_API_KEY` is set in GitHub repo secrets — the workflow calls the planning agent.

## GitHub Actions failing with missing secrets

Most AI workflows require `ANTHROPIC_API_KEY`. If you see errors like `ANTHROPIC_API_KEY not set` or `AuthenticationError` in Actions logs:

1. Go to your GitHub repo **Settings → Secrets and variables → Actions**
2. Add a secret named `ANTHROPIC_API_KEY` with your key from [console.anthropic.com](https://console.anthropic.com)

The local factory runtime and the GitHub Actions runtime have separate secret stores. Setting the key in the dashboard **Settings → Authentication** covers the local runtime only.

## AI review blocking all PRs unexpectedly

If the `Claude Code Review` status check is failing on every PR:

1. Check the Actions run log — if the error is `ANTHROPIC_API_KEY not set`, see above.
2. If the review ran but produced a "Review required" verdict, read the review comment on the PR. The verdict is anchored to the `### Verdict` section — look there for the specific failing check.
3. If the diff is very large (4,000+ lines), the review may have been truncated. Split the PR.

To temporarily unblock a PR without fixing the underlying issue, a repo admin can override the required status check from the PR merge box. Use sparingly.

## Notifications not arriving

See the [Notifications troubleshooting section](Notifications.md) for step-by-step diagnosis of ntfy and Slack delivery issues.

## Intelligence loop not taking action

The intelligence loop runs every 10 minutes (configurable via `INTELLIGENCE_INTERVAL` env var) and handles three recurring problems autonomously:

- **Major-version Dependabot PRs** — comments `@dependabot ignore this major version` and closes the PR
- **PRs with merge conflicts (DIRTY state)** — creates a `WO-CONF-{N}` factory WO and comments on the PR
- **CI failing > 90 minutes** — calls Claude to diagnose; either creates a fix WO, re-triggers CI, or ignores a transient failure

Check the last pass result from the factory floor's **Intelligence Loop** panel, or directly:

```bash
curl -s http://localhost:8100/api/intelligence/status \
  -H "Authorization: Bearer $API_SECRET" | python3 -m json.tool
```

To trigger a manual pass immediately:

```bash
curl -s -X POST http://localhost:8100/api/intelligence/run \
  -H "Authorization: Bearer $API_SECRET"
```

**No Anthropic key set:** The CI diagnosis and conflict WO description calls require `ANTHROPIC_API_KEY`. Without it, CI failures are ignored and conflict WOs get a generic description. Major-version Dependabot suppression is purely rule-based and always works.

**Actions repeating:** Each action has a 24-hour in-memory dedup window. If the orchestrator restarted within 24 hours, the same action may fire again. This is by design — the actions are safe to repeat.

**WO stuck after max retries:** If an agent has failed 3 times on the same WO (default `MAX_RETRY_ATTEMPTS=3`), the claim endpoint returns HTTP 429. To force-clear the attempt counter:

```bash
curl -s -X POST http://localhost:8100/api/dispatch/WO-NNN/reset \
  -H "Authorization: Bearer $API_SECRET"
```

## Dashboard data looks stale

The dashboard auto-refreshes every 60 seconds. If data looks wrong after more than a minute:

1. Hard refresh the browser (Cmd+Shift+R).
2. Check that the orchestrator is running: `docker ps | grep orchestrator`.
3. The orchestrator polls GitHub every 5 minutes by default (configurable via `POLL_INTERVAL`). WOs that were just merged to main may not appear as done for up to 5 minutes.

If the orchestrator container is up but data is clearly wrong (e.g., a WO shows in-progress but the agent finished hours ago), check the orchestrator logs:
```bash
docker logs agentic-factory-orchestrator-1 --tail=100
```

Look for errors in the poll cycle or database write operations.
