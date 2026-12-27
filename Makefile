# Dentro AI Factory — Makefile

# Several factories on one machine: FACTORY_INSTANCE=<name> (see scripts/factory_instance.sh).
FACTORY_INSTANCE ?=
export FACTORY_INSTANCE
INSTANCE_SFX := $(if $(FACTORY_INSTANCE),-$(FACTORY_INSTANCE),)
KEYCHAIN_SERVICE ?= dentroio-factory$(INSTANCE_SFX)
FACTORY_PORT_OFFSET ?= 0
export FACTORY_PORT_OFFSET
PORT_STATUS := $(shell echo $$((8099 + $(FACTORY_PORT_OFFSET))))
PORT_ORCH := $(shell echo $$((8100 + $(FACTORY_PORT_OFFSET))))
VAULT_KEYS_VOLUME ?= $(shell basename "$(CURDIR)" | tr 'A-Z' 'a-z' | tr -c 'a-z0-9\n_-' '_')_vault-keys
LABEL := com.dentroio.factory-agent$(INSTANCE_SFX)
LOG_DIR := $(HOME)/Library/Logs/factory-agent$(INSTANCE_SFX)
PYTHON ?= python3

.PHONY: help \
        install sync agent-setup doctor init \
        test pre-pr-check secrets ci-local smoke \
        up down logs restart \
        agent-install agent-remove agent-start agent-stop agent-run agent-logs agent-status agent-once \
        docs-check docs-check-strict docs-gdrive \
        oryntra-open

help:  ## Show this help
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | \
	  awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-22s\033[0m %s\n", $$1, $$2}'

install:  ## Install local unit-test deps (same set CI installs)
	$(PYTHON) -m pip install pytest pytest-asyncio httpx PyYAML
	@echo "Optional: brew install gitleaks   # required for make secrets / make ci-local"

sync:  ## Fast-forward main from origin (does not rebuild Docker)
	@git checkout main
	@git pull --ff-only origin main
	@echo "Pulled origin/main. Rebuild the stack with: make restart"

agent-setup:  ## First-time setup — stores secrets in macOS Keychain
	@bash scripts/agent-setup.sh

doctor:  ## Validate engine prefs + product wiring (optional: DOCTOR_ARGS='--product /path')
	@$(PYTHON) scripts/factory_doctor.py $(DOCTOR_ARGS)

init:  ## Scaffold factory.yaml + WO dirs into a product repo (PRODUCT=/path/to/app)
	@test -n "$(PRODUCT)" || { \
	  echo "Usage: make init PRODUCT=/absolute/path/to/your-app [INIT_ARGS='--sample-wo']"; \
	  exit 2; }
	@$(PYTHON) scripts/factory_init.py --path "$(PRODUCT)" --non-interactive $(INIT_ARGS)

# ── CI gate ──────────────────────────────────────────────────────────────────
# `make ci-local` is documented across AGENT_PROCESS.md, README.md, CLAUDE.md,
# AGENTS.md and the Cursor rules as the contract every agent runs before a PR,
# and services/agent-runner/quality_gate.py executes it as a real subprocess.
# It existed only in Makefile.template, so for every agent that followed the
# instructions it failed with "No rule to make target".
#
# The template's version composes lint/test/check-migrations/build. This repo's
# CI enforces unit tests plus Gitleaks. Add a step here only when ci.yml grows
# one; tests/unit/test_ci_local_mirrors_ci.py fails if the two drift apart.

test:  ## Run unit tests — must stay identical to the Unit Tests job in ci.yml
	@$(PYTHON) -c "import pytest" 2>/dev/null || { \
	  echo "pytest is not installed for $(PYTHON)."; \
	  echo "Install the same set ci.yml does:  $(PYTHON) -m pip install pytest pytest-asyncio httpx PyYAML"; \
	  exit 1; }
	$(PYTHON) -m pytest tests/unit/ -v --tb=short
	test_files=$$(find tests/unit -name 'test_*.py' | wc -l); test "$$test_files" -ge 20

pre-pr-check:  ## Static pre-PR check — the patterns the AI reviewer flags, no API call
	$(PYTHON) scripts/pre_pr_check.py

secrets:  ## Scan committed git history for secrets — must stay identical to the Gitleaks job in ci.yml
	@command -v gitleaks >/dev/null || { \
	  echo "gitleaks is not installed for this machine."; \
	  echo "Install it the same way CI does conceptually:  brew install gitleaks"; \
	  exit 1; }
	gitleaks detect --source . --redact --exit-code 1

ci-local:  ## Full PR gate locally — run this before every PR
	$(MAKE) test
	$(MAKE) pre-pr-check
	$(MAKE) secrets

smoke:  ## Post-deploy health checks for status-site + orchestrator
	$(PYTHON) scripts/factory_smoke.py

# ── Docker Compose (dashboard + orchestrator + watchdog) ─────────────────────

up:  ## Start factory services (reads secrets from macOS Keychain if available)
	@bash scripts/compose-with-env.sh up -d
	@echo "Dashboard: http://localhost:$(PORT_STATUS)   Orchestrator: http://localhost:$(PORT_ORCH) (localhost only)"

vault-export-keys:  ## Save Vault unseal key to macOS Keychain (root token stays offline)
	@echo "Reading Vault unseal key from Docker volume..."
	@if docker run --rm -v $(VAULT_KEYS_VOLUME):/vault/keys:ro alpine \
		cat /vault/keys/unseal_key 2>/dev/null \
		| $(PYTHON) scripts/keychain_set.py $(KEYCHAIN_SERVICE) VAULT_UNSEAL_KEY; then \
		$(PYTHON) scripts/keychain_set.py --delete $(KEYCHAIN_SERVICE) VAULT_ROOT_TOKEN; \
		echo "  Unseal key saved to Keychain. Root token was not copied (AF-10)."; \
	else \
		echo "  ERROR: Could not read from vault-keys volume. Is the factory running? (make up)"; \
		exit 1; \
	fi

down:  ## Stop all factory services
	docker compose -f docker-compose.status.yml down

logs:  ## Tail logs for all factory services
	docker compose -f docker-compose.status.yml logs -f

restart:  ## Rebuild and restart all factory services
	docker compose -f docker-compose.status.yml build
	@bash scripts/compose-with-env.sh up -d --force-recreate

pin-base-images:  ## Pre-pull common Docker base images (optional; avoids pull timeouts)
	docker pull node:20-alpine
	docker pull nginx:alpine
	docker pull python:3.12-slim

# ── Agent runner daemon (runs Claude on your Mac, not in Docker) ──────────────

agent-install:  ## Install agent daemon + start it (run once after filling in .env)
	@bash scripts/agent-install.sh

agent-remove:  ## Stop and uninstall the agent daemon
	@bash scripts/agent-install.sh --uninstall

agent-start:  ## Start the agent daemon (must be installed first)
	launchctl kickstart -k "gui/$$(id -u)/$(LABEL)"

agent-stop:  ## Stop the agent daemon (restarts at next login — use agent-remove to uninstall)
	launchctl kill SIGTERM "gui/$$(id -u)/$(LABEL)" 2>/dev/null || true

agent-run:  ## Run the agent runner in the foreground (Ctrl-C to stop)
	@bash services/agent-runner/run-local.sh

agent-logs:  ## Tail live agent logs
	@mkdir -p $(LOG_DIR)
	@tail -f $(LOG_DIR)/out.log $(LOG_DIR)/err.log

agent-status:  ## Show whether the agent daemon is loaded and running
	@bash -c 'set -o pipefail; launchctl list | awk -v prefix="$(LABEL)" '\'' \
	  $$3 == prefix || index($$3, prefix "-") == 1 { \
	    found=1; \
	    if ($$1 == "-") { \
	      stopped=1; \
	      print $$3 " is loaded but not running — try: make agent-start"; \
	    } else print $$3 " is running (pid " $$1 ")"; \
	  } \
	  END { \
	    if (!found) { \
	      print prefix " is not loaded — run: make agent-install"; \
	      exit 1; \
	    } \
	    if (stopped) exit 1; \
	  }'\'''

agent-once:  ## Run the agent runner once (claims one WO then exits) — useful for testing
	@bash services/agent-runner/run-local.sh --once

# ── Documentation ────────────────────────────────────────────────────────────

docs-check:  ## Check factory wiki for stale pages (90-day threshold)
	python scripts/docs_stale_check.py --ignore-empty-wos

docs-check-strict:  ## Check factory wiki — flag stale AND empty covers_wos
	python scripts/docs_stale_check.py

docs-gdrive:  ## Sync factory docs to Google Drive (requires GDRIVE_* env vars)
	python scripts/publish_to_gdrive.py

docs-gdrive-dry:  ## Preview Google Drive sync without writing
	python scripts/publish_to_gdrive.py --dry-run

# ── Oryntra Chrome extension ──────────────────────────────────────────────────

oryntra-open:  ## Open Chrome extension manager so you can load Oryntra unpacked
	@echo "Load Oryntra unpacked:"
	@echo "  1. Open Chrome → chrome://extensions"
	@echo "  2. Enable Developer mode (top right toggle)"
	@echo "  3. Click 'Load unpacked' → select:"
	@echo "     $(shell cd ../sgerhart/Oryntra 2>/dev/null && pwd || echo '<path-to-Oryntra-repo>')"
	@open "chrome://extensions" 2>/dev/null || echo "  (couldn't auto-open Chrome)"
