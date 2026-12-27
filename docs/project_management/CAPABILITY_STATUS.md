# Dentro AI Factory — Capability Status

_Last updated: 2026-12-27_

A living registry of what the system can do, at what fidelity, and what's still open.

---

## How to read this doc

| Symbol | Meaning |
|--------|---------|
| ✅ | Production-ready — tested, deployed, verified |
| 🟡 | Partial — works but has known gaps listed |
| 🔵 | Planned — scoped, not yet built |
| ❌ | Removed / descoped |

---

## Dimension 1: Live Dashboard (factory-status, port 8099)

| Capability | Status | Notes | WO |
|------------|--------|-------|----|
| Overview tab — branch/PR/WO cards | ✅ | Dark glassmorphism design | WO-1002 |
| PM View — velocity bar chart, active agents, program roll-up | ✅ | 8-week velocity history | WO-1002 |
| Engineering tab — CI health, run history, pass rate | ✅ | | WO-1002 |
| Plan tab — milestone cards, phase progress, priority queue | ✅ | Phase-filterable queue | WO-1004 |
| WO detail page (`/wo/<n>`) | ✅ | Structured spec view + thread panel | WO-1002, WO-1009 |
| Velocity projection + milestone on-track/at-risk badges | ✅ | Avg of last 4 weeks | WO-1006 |
| Dark / light mode toggle | ✅ | Persisted in localStorage | WO-1002 |
| Auto-refresh (configurable interval) | ✅ | Default 60 s | WO-1002 |
| Settings UI — multi-repo project management | ✅ | Named Docker volume backed | WO-1004 |
| Tab badge showing pending validation count | ✅ | `(N) AI Factory` in title | WO-1009 |
| Plan Authoring UI (`/settings/plan`) | ✅ | Create WOs, phases, milestones → GitHub PR | WO-1014 |
| WO creation form with auto-numbered WO | ✅ | Dynamic acceptance criteria list | WO-1014 |
| Oryntra annotation image rendering in thread | ✅ | Inline with click-to-zoom, source URL | WO-1011 |
| CORS proxy for browser extension posting | ✅ | `/api/proxy/thread/{wo}/messages` | WO-1011 |
| Work order specs sourced from the GitHub default branch | ✅ | Local mount demoted to a blob-SHA-verified cache; warns in-page when it can't be trusted | fix/dashboard-wo-source-of-truth |
| Single definition of "Running" across Overview, PM and Factory | ✅ | Dispatch `claimed`/`in_progress` via `wo_reconcile.dispatch_status_counts()`; clients read `/api/factory/counts` | fix/dashboard-wo-source-of-truth |
| Stalled board column | ✅ | Retry-queued or stale claims, and pushed branches with no dispatch entry | fix/dashboard-wo-source-of-truth |
| Velocity measured in work orders, not pull requests | ✅ | `wo_reconcile.wo_completion_times()`; each WO counted once, in the week of its first merge; PR rate shown beside it under its own label | fix/dashboard-wo-source-of-truth |
| Merged-PR window reports its own completeness | ✅ | Search API `merged:>=` paged against `total_count`; short or failed fetches render as "no data", not as zero, and are excluded from the average | fix/dashboard-wo-source-of-truth |
| Open/Done/Deferred matches shipped work | ✅ | `classify_wo_status` strips leading emoji; `wos_completed_by_merged_pr` ignores spec-filing titles; untrusted dispatch complete stubs cannot hide a still-Open spec | fix/wo-status-board-truth |

## Dimension 2: PR Watchdog (pr-watchdog)

| Capability | Status | Notes | WO |
|------------|--------|-------|----|
| Stale PR detection (configurable age threshold) | ✅ | Default 7 days warn / 14 ancient | WO-1001 |
| CI failure / stuck run alerts | ✅ | Threshold-based | WO-1001 |
| Review-requested stale detection | ✅ | | WO-1001 |
| Queue depth warning | ✅ | Configurable threshold | WO-1001 |
| Blocked items panel in PM View | ✅ | Links to GitHub PRs | WO-1001 |
| Auto-comment on blocked PRs | 🟡 | Disabled by default (`POST_COMMENTS=false`) | WO-1001 |

## Dimension 3: Orchestrator + Agent Dispatch (orchestrator, port 8100)

| Capability | Status | Notes | WO |
|------------|--------|-------|----|
| PLAN.json ingestion + priority queue computation | ✅ | Reads from GitHub repo | WO-1004 |
| Phase / milestone stats (`milestone_stats`, `phase_stats`) | ✅ | | WO-1004 |
| Next WO selection (respects pins, status, dependencies) | ✅ | | WO-1004 |
| REST API — `/api/next`, `/api/claim`, `/api/checkin`, `/api/validate` | ✅ | FastAPI + APScheduler | WO-1005 |
| Agent claim / check-in / release lifecycle | ✅ | JSON state on `/data` volume | WO-1005 |
| Human validation queue (`/api/validate`) with quality gate enforcement | ✅ | Returns 422 if ci_passed=false or security_passed=false | WO-1012 |
| WO thread storage (`/api/thread/{wo}/messages`) | ✅ | Per-WO JSON files on `/data/threads/` | WO-1009 |
| SSE stream endpoint (`/api/thread/{wo}/stream`) | ✅ | 2 s poll + keepalive | WO-1009 |
| Thread summary endpoint (`/api/threads`) | ✅ | | WO-1009 |
| System messages auto-posted on state transitions | ✅ | claim, validate, approve, reject, complete | WO-1009 |
| Image message storage and serving | ✅ | Saves base64 to `/data/threads/images/`; serves via `/api/thread/{wo}/images/{filename}` | WO-1011 |
| Codex GitHub Actions dispatch (`/api/dispatch-codex`) | ✅ | Pre-claim + rollback on 502 | WO-1008 |
| ntfy.sh + Slack push notifications | ✅ | 5 events: WO review needed, WO complete, agent error, Dependabot merged, Dependabot conflict. Topic auto-generated by setup; managed via Settings → Authentication. `POST /api/notifications/test` to verify. | WO-1007 |
| Daily summary posting to GitHub issue | 🟡 | Optional; needs `SUMMARY_ISSUE_NUMBER` env var | WO-1003 |
| Factory pause (`/api/factory/pause`) | ✅ | `/api/next` and `/api/claim` refuse work while paused; health agent will not revive runners or re-dispatch | WO-1054 |
| Claim lease (fencing token) | ✅ | Issued on claim; checkin/validate/complete/heartbeat 409 on mismatch; token never returned from GET /api/dispatch | WO-1054 |
| PM privileged-action gating | ✅ | Free-text `[PR:merge:]`/`[DISPATCH:]`/`[RESET:]` do not execute; `merge_pr` is P2/P3 only | WO-1054 |
| Conflict advisor for dispatch order | ✅ | Service and file overlap detection + cycle-free `depends_on` edge generation | WO-1086 |
| Durable execution history & audit trail | ✅ | Persists completed/failed/released runs, cycle times, failure categories, and metrics in SQLite (`/data/factory.db`) | WO-1088 |
| Multi-repo autonomous orchestration | ✅ | Ingests projects from `factory-config.json` / `SECONDARY_REPOS`, parallel polling, repo-scoped conflict isolation, targeted dispatch; polling loop crash fixed | WO-1089, WO-1098 |
| Product-spec queue gate | ✅ | Refuse enqueue/claim for WOs without a product (`GITHUB_REPO`) spec; purge orphans on poll | WO-1103 |

## Dimension 4: Agent Runner (agent-runner, native launchd service — not Docker)

| Capability | Status | Notes | WO |
|------------|--------|-------|----|
| Multi-backend autonomous WO execution | ✅ | Claude / Cursor / Codex CLI backends | WO-365 |
| Claim → checkin → validate → complete lifecycle | ✅ | Polls orchestrator every 60 s | WO-365 |
| GitHub WO spec fetch for prompt building | ✅ | `fetch_wo_markdown()` reads from GitHub API | WO-365 |
| Configurable worktree path per WO | ✅ | `WORKTREE_BASE` env var | WO-365 |
| Quality gate: `make ci-local` + bandit + semgrep | ✅ | Runs in parallel; blocking on failure | WO-1012 |
| Quality gate: JS/TS security scan | ✅ | npx pins eslint@8 + eslint-plugin-security; JSX/TSX; regex fallback expanded | WO-1105 |
| Semgrep threshold: ERROR only (not WARNING) | ✅ | Prevents false-positive blocks | fix/factory-quality-alignment |
| Multi-agent peer review chain | ✅ | 4 reviewers (security, architecture, correctness, performance) for all non-P3 WOs | WO-1013 |
| Documentation completeness enforcement | ✅ | `docs_required` parse skips None/N/A; coding **DOCUMENTATION MANDATE**; 5th reviewer when non-empty; Doc Writer empty-response resilient | WO-1023, WO-1097 |
| Priority-tiered review chain | ✅ | P3=none, P2/P1/P0=all 4 reviewers | WO-1013, fix/ |
| Reviewer backends: OpenAI API for Codex `ask()` | ✅ | No longer calls `codex exec` during review | fix/factory-quality-alignment |
| Reviewer backends: fallback chain for Cursor `ask()` | ✅ | OpenAI API → Claude CLI; never calls Cursor CLI | fix/factory-quality-alignment |
| Thread monitor during agent run | ✅ | Polls every 15 s; Q&A non-blocking | WO-1010 |
| Thread Q&A while awaiting approval | ✅ | Questions answered via `backend.ask()` | WO-1010 |
| Mid-task directive injection | ✅ | Directives queued via `backend.inject()` | WO-1010 |
| Agent mandate: PERFORMANCE section | ✅ | No blocking I/O, no unbounded queries, no N+1 | fix/factory-quality-alignment |
| Agent mandate: CODE QUALITY section | ✅ | Error paths, function focus, pattern adherence | fix/factory-quality-alignment |
| Auto-recovery on build/CI failure | ✅ | Runner calls `POST /api/dispatch/{wo}/retry` on failure; WO released for re-pickup without manual intervention | fix/factory-resilience |
| Gate-failure intelligence & auto-fix pass | ✅ | Classifies failure causes (lock timeout, node_modules, timeouts, code); automatic infra gate retry & 1 code-fix pass | WO-1087 |
| Retry context injection | ✅ | Prior rejection reasons + CI failure analysis injected into next attempt's prompt via `format_prior_context()`; agent gets targeted fix instructions instead of starting from scratch | fix/factory-resilience |
| Validation `reject_reason` storage | ✅ | `ValidationDecision` stores explicit `reject_reason` (accepts both `reason` and `notes` fields); filters rejections without actionable feedback from retry context | fix/factory-resilience |
| Central tool policy (`tool_policy.py`) | ✅ | Claude allowlist + permission mode; Gemini YOLO / Cursor trust env knobs; logged per run | WO-1093 |
| Repo `memory/` bridged into coding prompts | ✅ | `MEMORY.md` + recent `auto_*.md` capped into Factory Memory (AF-38) | WO-1093 |
| Usage token/cost + weekly budget hold | ✅ | Prefer Anthropic SDK `input_tokens`/`output_tokens` (`usage_source=api`); else `len/4` estimates; `USAGE_BUDGET_USD_WEEK` blocks claims when over | WO-1093, WO-1105 |
| Review-chain untrusted diff/notes framing | ✅ | `build_reviewer_prompt` uses `wrap_untrusted` | WO-1093 |
| Factory status site — live feed timestamps | ✅ | Local browser HH:MM:SS prefix on each live feed line | fix/factory-resilience |
| Factory status site — WO last-seen relative time | ✅ | WO cards show `HH:MM UTC · Xs/Xm/Xh ago` from `last_seen` field | fix/factory-resilience |
| Dispatch management endpoints | ✅ | `DELETE /api/dispatch/{wo}`, `POST /api/dispatch/{wo}/retry`, `DELETE /api/dispatch` for manual and automatic ghost-lock resolution | fix/factory-resilience |
| Agent runner authentication & zero-trust identity binding | ✅ | Scoped runner tokens (`rn_...`), SHA-256 token hashing, identity verification on claim/checkin/complete | WO-1090 |

## Dimension 5: CI/CD + Agent Infrastructure

| Capability | Status | Notes | WO |
|------------|--------|-------|----|
| GitHub Actions CI pipeline (engine: tests + Gitleaks) | ✅ | Blocks merge on failure; product repos keep their own CI | WO-1106 |
| AI code review (Claude) | ✅ | Blocks merge on "Review required" or a missing verdict | WO-1106 |
| Secret detection (Gitleaks) | ✅ | Blocks on detected secrets; required check | WO-1072, WO-1085 |
| Risk Tier Approval Gate | ✅ | P0/P1 need Approve or `risk-tier-approved`; required check | — |
| Merge advisor (synthesized recommendation) | ✅ | ✅/⚠️/❌ in PR comments; never a gate | — |
| Self-healing CI (auto-fix + auto-update behind-main) | ✅ | Auto-fix/review-applier require the `agent-pr` label on the PR | WO-1106 |
| `.agents/` entry point for Google Antigravity / Gemini | ✅ | Skills + workflows subdirs | — |
| Docker Compose single-command deploy | ✅ | `docker compose -f docker-compose.status.yml up -d` | — |
| Codex workflow dispatch (`.github/workflows/codex-dispatch.yml`) | ✅ | Triggered via `/api/dispatch-codex` | WO-1008 |
| Factory doctor (`make doctor`) | ✅ | Prefs + product profile + remote match; UI-first hints | WO-1091 |
| Factory init (`make init PRODUCT=…`) | ✅ | BYO scaffold for factory.yaml / WO dirs / PROCESS | WO-1091 |
| UI product onboarding (Auth path/clone/scaffold + Get Started) | ✅ | Host prefs via agent-runner `/api/product` | WO-1091 |
| Stranger-clone / no-Clarion default-path regression | ✅ | Unit tests gate default profile + public surfaces | WO-1091 |
| Unique per-backend draft ports | ✅ | Align AGENT_META with health_agent; bind failure hints | WO-1092 |
| One-click Docker remount after LOCAL_REPO_PATH change | ✅ | Host `/api/product/remount` + Get Started / Auth button | WO-1092 |
| Engine CD workflow (`deploy.yml`) | ✅ | Self-hosted `factory-deploy`; `FACTORY_CD_ENABLED=true`; env-file + keychain notes in CD plan | WO-1094 |
| Factory smoke (`make smoke`) | ✅ | status-site 200 + orchestrator up (200/401) | WO-1094 |
| Settings → Deploy & Harness UI | ✅ | Toggle CD + harness prefs + METRICS_ENDPOINT without file edits | WO-1095, WO-1099 |
| Multi-instance namespace (`FACTORY_INSTANCE`) | 🟡 | Part 1: Keychain, prefs, logs, compose ports. Part 2 (per-instance launchd labels / draft ports) still open | WO-1108 |
| Program BACKLOG checklist | ✅ | `docs/project_management/BACKLOG.md` ordered todos | WO-1095 |
| In-app factory guide + refreshed `?` help | ✅ | Overview panel, `/guide`, HELP map for all major routes | WO-1096 |

## Dimension 6: Oryntra Chrome Extension (dentroio/Oryntra)

Enterprise Oryntra on `main` is the supported client (Review Studio side panel →
local backend `:4317` → factory HTTP). The WO-1011 annotation client is archived
as tag `legacy-annotation-extension` — do not load it.

| Capability | Status | Notes | Source |
|------------|--------|--------|--------|
| Spatial capture from a real browser tab | ✅ | Side panel + `captureVisibleTab` | Oryntra `main` / PR #3 |
| Evidence relay to factory WO thread | ✅ | Backend posts via status-site proxy | WO-1047 |
| Bind session ↔ factory WO | ✅ | Live work picker + thread memory | WO-1047 |
| Export approved artifact as factory WO | ✅ | Send to Factory; auth required | WO-1048 |
| Validation queue (Approve WO / Reject) | ✅ | `awaiting_human` in Studio + side panel | WO-1049 |
| Factory as execution target | ✅ | IDE chip when dispatch is reachable | WO-1050 |
| Live dispatch progress (queued → PR) | ✅ | Bound bar + FactoryPanel | WO-1050 |
| WO-1011 image storage / proxy / thread render | ✅ | Factory plumbing kept; client changed | WO-1011 |

---

## Open Gaps

1. **Operator: `METRICS_ENDPOINT`** — UI shipped (WO-1099); set a public JSON health URL under Settings → Deploy & Harness → Observability (localhost is not reachable from Actions).
2. **Operator: weekly spend budget** — optional `USAGE_BUDGET_USD_WEEK` on the same page (currently off).
3. **Subscription CLI billing** — coding runs via Claude/Cursor/Codex/Gemini CLIs still estimate tokens (providers do not always expose usage). API review harness records real tokens (WO-1105).

---

## Recently Completed

| Date | Capability | WO / Fix |
|------|------------|----|
| 2026-12-13 | Pip dependency floors raised to current minor/patch | #471 |
| 2026-11-07 | Instance namespace part 1 — secrets, prefs, logs, ports | WO-1108 (#449) |
| 2026-09-20 | Runner applies `agent-pr`; engine CI docs match the live four required checks | WO-1106 |
| 2026-09-15 | Engine CD enabled — `factory-deploy-Mac` runner + `FACTORY_CD_ENABLED=true` + successful Deploy | WO-1094 |
| 2026-09-14 | JS/TS security scan: npx-pinned eslint-plugin-security + API usage recording | WO-1105 |
| 2026-09-14 | Oryntra dogfood — enterprise cockpit on `main` ([PR #3](https://github.com/dentroio/Oryntra/pull/3)) | WO-1047–1051 |
| 2026-09-14 | Orphan closer protects canonical implementation PRs | WO-1104 |
| 2026-09-13 | Product-spec queue gate (refuse non-product WOs) | WO-1103 |
| 2026-09-13 | Enterprise Oryntra is the review cockpit; legacy annotation client archived | WO-1051 |
| 2026-09-12 | Deploy & Harness: METRICS_ENDPOINT observability settings | WO-1099 |
| 2026-09-12 | Multi-repo polling loop crash fix | WO-1098 |
| 2026-09-11 | Docs enforcement: mandate in coding prompt, None/N/A parse skip, Doc Writer empty-response harden | WO-1097 |
| 2026-09-11 | Factory engine CD + Deploy & Harness UI + factory guide | WO-1094, WO-1095, WO-1096 |
| 2026-09-07 | LLM harness: tool policy, memory bridge, cost estimates, review untrusted framing | WO-1093 |
| 2026-09-06 | Unique draft ports + one-click product remount | WO-1092 |
| 2026-08-30 | Multi-repo autonomous orchestrator dispatch | WO-1089 |
| 2026-08-30 | Durable execution history & audit trail | WO-1088 |
| 2026-08-21 | WO detail retry UI wired to PM board & detail view | fix/factory-wo-retry-ui (#274) |
| 2026-08-20 | Conflict advisor for dispatch order | WO-1086 (#271) |
| 2026-08-20 | Gate-failure intelligence & auto-fix pass | WO-1087 (#271) |
| 2026-08-20 | Dispatch stall alert for held queue | fix/factory-stall-alert (#270) |
| 2026-08-20 | Watchdog PR approval wait detection | feat/watchdog (#267) |
| 2026-08-16 | Gitleaks required check documentation & CI integration | WO-1085 |
| 2026-08-16 | Factory security hardening suite (AF-01 to AF-31) | WO-1054–WO-1084 |
| 2026-08-05 | Dashboard data integrity — one WO source of truth, one "Running" definition, Stalled column, shared agents-in-flight list | fix/dashboard-wo-source-of-truth |
| 2026-07-14 | Auto-recovery on failure (release_dispatch), retry context injection, reject_reason storage, dispatch management endpoints, status site timestamps | fix/factory-resilience |
| 2026-07-04 | Agent quality+security+optimization alignment (semgrep threshold, JS scan, performance mandate, backend ask() fixes) | fix/factory-quality-alignment |
| 2026-07-04 | Oryntra Chrome extension + orchestrator image storage/serving + status site CORS proxy | WO-1011 |
| 2026-07-04 | Multi-agent peer review chain (4 reviewers, env-configurable backends) | WO-1013 |
| 2026-07-04 | Plan Authoring UI — create WOs/phases/milestones → GitHub PR | WO-1014 |
| 2026-07-04 | Agent thread awareness — mid-task Q&A + directive injection | WO-1010 |
| 2026-07-04 | WO Thread — per-WO conversation, SSE stream, system messages | WO-1009 |
| 2026-07-04 | Codex GitHub Actions dispatch path | WO-1008 |
| 2026-07-07 | ntfy: full event coverage (WO complete, error, Dependabot), Settings UI, auto-generated topic, URL-encoded headers | WO-1007 |
| 2026-07-04 | ntfy.sh + Slack notifications on human review request (initial) | WO-1007 |
| 2026-07-03 | Quality gate — CI + bandit + semgrep; `/api/validate` returns 422 on failure | WO-1012 |
| 2026-06-27 | Agent runner — multi-backend autonomous WO execution | WO-365 |
| 2026-07-02 | Velocity projection + milestone on-track badges | WO-1006 |
| 2026-07-02 | Orchestrator REST API (claim/checkin/validate) | WO-1005 |
| 2026-07-02 | PLAN.json plan store + priority queue | WO-1004 |
| 2026-07-01 | Orchestrator polling loop + daily summary | WO-1003 |
| 2026-06-30 | Status site v2 — dark design system, all views | WO-1002 |
| 2026-06-30 | PR Watchdog service | WO-1001 |
