---
name: verify-mopheus
description: "Drive and verify Mopheus web UI, API, and agent behaviors against the deterministic local preview harness (ports 3230/8230). Use whenever asked to verify changes, capture proof screenshots, or validate end-to-end user journeys before completion."
compatibility: Linux (Ubuntu/Debian) or macOS.
---

# Verify Mopheus

Deterministic verification harness for the Mopheus codebase. Directly drives the local preview environment (`wt-preview-test`), validates runtime state, exercises user journeys, and captures physical verification evidence (screenshots, API responses, database assertions).

## 1. Fixed Harness Endpoints & Environment

All verification operations run against fixed local ports and database instances:
- **Backend API**: `http://localhost:8230`
- **Frontend Web**: `http://localhost:3230`
- **Database**: PostgreSQL `mopheus_wt_preview_test` on `localhost:5432` (`mopheus-postgres-1`)
- **Default Test Workspace**: `dev-space` (`bb08a9c4-9f3f-414d-8632-d23909bada79`)
- **Fixed Daemon ID**: `5864c916-5e33-4137-8244-d435fd451561`
- **Test Credentials**: `alice@mopheus.dev` (Password resolved automatically from `.env.worktree` / `ADMIN_PASSWORD` / `MOPHEUS_TEST_PASSWORD`)

---

## 2. Launch

To start or synchronize the preview environment from the current feature worktree, run `scripts/start_preview.sh` from the discovered `mopheus-integration-preview` skill directory:

```bash
bash <mopheus-integration-preview-skill-dir>/scripts/start_preview.sh ["<source-worktree-or-repo-dir>"]
```

### Readiness Verification
Launch is complete ONLY when `scripts/doctor.sh` (in this skill's directory) reports healthy (HTTP 200 on backend health and frontend login):

```bash
bash scripts/doctor.sh
```

### Individual Service Restarts
When only frontend or backend needs rebuilding without a full reset:
```bash
# Frontend only (clears .next cache, inherits .env.worktree, awaits :3230)
bash <mopheus-integration-preview-skill-dir>/scripts/restart_service.sh frontend

# Backend only (recompiles mopheusd and awaits :8230)
bash <mopheus-integration-preview-skill-dir>/scripts/restart_service.sh backend

# Daemon only (restarts background task runner)
bash <mopheus-integration-preview-skill-dir>/scripts/restart_service.sh daemon

# Clean teardown when done (stops backend :8230, frontend :3230, and wt-preview-test daemon)
bash <mopheus-integration-preview-skill-dir>/scripts/stop_preview.sh
```

---

## 3. Doctor

One fast, read-only health check that validates whether the preview instance is healthy and ready to drive:

```bash
bash scripts/doctor.sh
```

**What it checks**:
1. Backend API liveness (`http://localhost:8230/api/v1/health` == 200).
2. Frontend Web liveness (`http://localhost:3230/login` == 200).
3. Auth credentials (`alice@mopheus.dev` can obtain JWT access token).
4. Workspace scopes (resolves `dev-space` and confirms member permissions).
5. Headless browser driver presence (`preview_screenshot.js` and Node runtime).

*Rule*: If `doctor.sh` fails, fix the startup blocker or report it. Never drive an unhealthy instance.

---

## 4. Plan-First Gate & Drive

Before driving verification flows or capturing screenshots for a multi-item change, follow the branch-scoped **Plan-First Gate** in `mopheus-integration-preview`:
- Derive `<branch-slug>` from the sanitized git branch name (never from a ticket number alone, since one ticket can span multiple phased PR branches).
- **Reuse before writing**: first check whether `e2e-test-plan-<branch-slug>.md` already exists in `/tmp/mopheus-preview/<branch-slug>/` (or `<artifact-dir>/`, or a path referenced in the conversation/ticket). If it exists and matches the current `git diff`, read and execute it directly without rewriting (patch only deltas if needed); otherwise write it before running tests, then check off `[ ]` → `[x]` item by item with evidence paths.

### A. Web UI Driving & CDP Full-Spectrum Audit
Use the authenticated headless Chromium driver with native Chrome DevTools Protocol (CDP) sensors:

```bash
node <mopheus-integration-preview-skill-dir>/scripts/preview_screenshot.js \
  --url "/dev-space/tickets" \
  --output "/tmp/verify-<slug>.png" \
  --cdp-log "/tmp/verify-<slug>.cdp.json" \
  [--strict-cdp] \
  [--selector "<css-selector>"] \
  [--hover "<css-selector>"] \
  [--click "<css-selector>"] \
  [--wait 1000]
```

- **Authentication**: Injects `mopheus_auth` cookie and `localStorage` session as `alice@mopheus.dev`.
- **CDP Runtime Sensor**:
  - Automatically captures browser `console.error` and `console.warn` via CDP event streams.
  - Automatically monitors uncaught JS runtime errors and React component crashes (`pageerror`).
  - Automatically records failed network requests (`requestfailed`, CORS, 4xx/5xx).
  - `--strict-cdp`: Enabled by default; halts with exit code 1 if unhandled browser console/page errors occur.
  - `--cdp-log`: Writes machine-readable CDP audit evidence JSON (`/tmp/verify-<slug>.cdp.json`).
- **Target Selection**: Pass `--selector` to capture a specific component (e.g. `[data-ticket-description]` or `table`) or omit for full viewport.
- **Interactions**: Pass `--hover` to trigger tooltips or dropdowns before capturing; pass `--click` to trigger tabs or accordions.

### B. Direct API Driving
```bash
TOKEN=$(curl -s -X POST http://localhost:8230/api/v1/auth/login \
  -H "Content-Type: application/json" \
  -d "{\"email\":\"alice@mopheus.dev\",\"password\":\"${MOPHEUS_TEST_PASSWORD:-${ADMIN_PASSWORD}}\"}" | jq -r .data.accessToken)

curl -s -f http://localhost:8230/api/v1/workspaces/bb08a9c4-9f3f-414d-8632-d23909bada79/<endpoint> \
  -H "Authorization: Bearer ${TOKEN}"
```

### C. CLI Driving
```bash
mopheus --profile wt-preview-test --server_url http://localhost:8230 --workspace-id bb08a9c4-9f3f-414d-8632-d23909bada79 <command>
```

### D. Targeted Playwright E2E Driving
When a feature has an existing spec in `tests/e2e/services/<domain>/<spec>.spec.ts`:
```bash
E2E_SKIP_SETUP=1 \
E2E_FRONTEND_URL=http://localhost:3230 \
E2E_BACKEND_URL=http://localhost:8230 \
pnpm exec playwright test --config=playwright.full.config.ts --project=external-services tests/e2e/services/<domain>/<spec>.spec.ts
```

---

## 5. Evidence Standards (Surface-Aware Verification)

A task is verified ONLY when physical evidence matching the touched interaction surface is captured and preserved:

1. **Surface-Aware Physical Artifacts**:
   - **Web UI Surface (`apps/web/**`)**:
     - *Visual Evidence*: High-resolution PNG screenshot captured via `preview_screenshot.js` and verified with `read_file`.
     - *CDP Audit Evidence*: Structured `cdp_audit.json` proving 0 console errors, 0 runtime exceptions, and 0 network failures during user interaction.
   - **CLI Surface (`cmd/**`, `server/cmd/**`)**:
     - *Terminal Evidence*: Terminal execution transcript, exit code 0, and expected stdout/stderr. Do NOT run browser CDP for pure CLI changes.
   - **Backend / Database Surface (`server/internal/**`, `migrations/**`)**:
     - *API / DB Evidence*: `go test -race` pass log, API curl response JSON, and direct PostgreSQL query row assertions:
       ```bash
       docker exec mopheus-postgres-1 psql -U mopheus -d mopheus_wt_preview_test -c "SELECT ... FROM <table> WHERE ...;"
       ```
       Do NOT run browser CDP for pure backend changes.
2. **Zero External Upload Rule**:
   - Never upload temporary verification screenshots to external image hosts (e.g. `see-uploader`). Keep evidence local in `/tmp/` or the task artifact directory.
3. **Evidence Reporting**:
   - Paste command and output verbatim in the final summary.

---

## 6. Cleanup

When tearing down preview instances created for verification:
- Kill background services on `:8230` and `:3230` if they were exclusively started for this verification session:
  ```bash
  fuser -k 8230/tcp 2>/dev/null || true
  fuser -k 3230/tcp 2>/dev/null || true
  ```
- **Strict Evidence Retention**: Cleanup removes running processes and ephemeral sockets, **NEVER the evidence artifacts**. Verification screenshots and output logs must remain intact.

---

## 7. Feature Map Index

For exact driving recipes and observable proofs by domain, refer to [`features/README.md`](./features/README.md):
- [Ticket Lifecycle](./features/ticket-lifecycle.md)
- [Agent Tasks & Execution](./features/agent-tasks.md)
- [Workspace Navigation & Layout](./features/workspace-navigation.md)
