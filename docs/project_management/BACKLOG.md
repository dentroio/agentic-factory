# Factory Program Backlog — Operator & Engineering Todos

_Last updated: 2026-12-27_

Single checklist for closing the “UI-complete factory” loop. Check items off when
merged or verified. Detailed specs live in `docs/work_orders/`.

---

## Now (in flight)

_None — engineering queue clear._ WO-1107 remains a draft (product Work Order Protocol / non-numeric IDs). WO-1108 part 2 (per-instance launchd labels and draft ports) is still open.

---

## Next (operator optional)

| # | Item | Owner | Notes |
|---|------|-------|-------|
| 1 | Keep the `factory-deploy` runner online if CD is enabled | Operator | CD workflow is shipped (`FACTORY_CD_ENABLED`). Deploys queue while the self-hosted runner is offline |
| 2 | Optional weekly spend budget | Operator | Settings → Deploy & Harness → `USAGE_BUDGET_USD_WEEK` (currently `0` = off) |
| 3 | Set `METRICS_ENDPOINT` | Operator | Needs a **public** JSON health URL (not localhost) via Deploy & Harness → Observability |
| 4 | Clarion DOC_MAP `new_ui_page` → wiki/docs + inAppHelpMap | Product | ✅ Merged in dentroio/clarion#842 |
| 5 | Oryntra dogfood | Eng | ✅ Merged [dentroio/Oryntra#3](https://github.com/dentroio/Oryntra/pull/3) 2026-09-14 |
| 6 | Exact LLM billing (API paths) | Eng | ✅ WO-1105 records Anthropic SDK usage; subscription CLI coding runs remain estimates |

---

## Done recently

| WO | Title | Merged |
|----|-------|--------|
| WO-1108 | Instance namespace for secrets, prefs, logs, ports (part 1) | 2026-11-07 (#449) |
| — | Pip dependency floors (#471) | 2026-12-13 |
| WO-1094 | Factory engine CD (runner + enablement) | workflow 2026-09-11; operator enable 2026-09-15 |
| WO-1106 | Apply `agent-pr` on runner PRs and correct engine CI docs | 2026-09-21 |
| WO-1105 | JS security scan + API usage recording | 2026-09-14 (#351) |
| WO-1104 | Orphan closer must not close canonical implementation PRs | 2026-09-14 (#346) |
| WO-1103 | Refuse non-product WOs on the factory queue | 2026-09-13 (#342) |
| WO-1099 | Settings UI: METRICS_ENDPOINT (observability) | 2026-09-13 (#340) |
| WO-1098 | Multi-repo polling loop crash fix | 2026-09-12 (#336) |
| WO-1097 | Docs enforcement hardening | 2026-09-12 (#333) |
| WO-1095/1096 | Deploy & Harness + factory guide | 2026-09-11 (#327) |
| WO-1093 | LLM harness hardening | 2026-09-07 |

---

## How to use this list

1. Engineers: pick the top unchecked WO in **Now**, follow its `## Execution` section.
2. Operators: after merge, work the **Next** table top-down in the dashboard UI.
3. Update this file **at merge time** (same rule as PROGRESS.md).
4. New installers: [Getting Started](../wiki/Getting-Started.md) then `make doctor`.
