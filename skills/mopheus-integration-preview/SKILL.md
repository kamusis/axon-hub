---
name: mopheus-integration-preview
description: Synchronize feature code into local Mopheus preview worktree (wt-preview-test), cleanly start backend/frontend, run database migrations/seeds, and capture visual verification screenshots locally without external uploads. Use whenever asked to start, prepare, test, or verify changes in the Mopheus preview environment.
compatibility: Linux (Ubuntu/Debian) or macOS.
---

# Mopheus Integration Preview

Synchronize latest code from a feature worktree into the reusable local preview environment (`wt-preview-test`), launch backend and frontend cleanly, and capture local verification screenshots for chat review.

## Fixed Endpoints & Credentials

All preview operations run against deterministic local endpoints:
- **CLI Profile**: `wt-preview-test`
- **Backend**: `http://localhost:8230`
- **Frontend**: `http://localhost:3230`
- **Database**: `mopheus_wt_preview_test` on `localhost:5432` (`mopheus-postgres-1`)
- **Fixed Daemon ID**: `5864c916-5e33-4137-8244-d435fd451561`
- **Test Accounts**:
  - `alice@mopheus.dev` (Dev Space Owner, regular testing & daemon runner; password resolved from `.env.worktree` / `ADMIN_PASSWORD`)
  - `admin@mopheus.dev` (System Admin; password resolved from `.env.worktree` / `ADMIN_PASSWORD`)
- **Default Workspace**: `dev-space` (`bb08a9c4-9f3f-414d-8632-d23909bada79`)

---

## Standard Workflow

### Step 1: Start or Refresh Preview Environment
Run the launcher script from this skill's directory with the current workspace or source worktree:

```bash
bash scripts/start_preview.sh ["<source-worktree-or-repo-dir>"]
```

**What it automatically guarantees**:
1. **Strict Worktree Isolation**: Always runs inside `.worktrees/preview-test` (auto-provisions it as a detached git worktree if missing; never falls back to polluting your source worktree or primary repo) and rsyncs feature code into it, auto-installing `pnpm` dependencies when `node_modules` is missing or `pnpm-lock.yaml` changes.
2. **Clean Process Lifecycle**: Invokes `scripts/stop_preview.sh` first to cleanly stop any stale preview backend (`:8230`), frontend (`:3230`), and `wt-preview-test` daemon.
3. **Profile-Scoped Daemon Isolation**: Runs the preview daemon with `MOPHEUS_DAEMON_PROFILE_SCOPED=true` so `daemon.key`, `rotate.token`, `daemon.pid`, and logs stay strictly under `~/.mopheus/profiles/wt-preview-test/` and never overwrite `~/.mopheus/rotate.token` or touch the `default` profile.
4. **Database Migrations & Feature Flags**: Executes `go run ./cmd/migrate up` so new migrations and schema changes are immediately applied; syncs `workspace_feature` so newly added features are enabled in `dev-space`.
5. **Backend Build**: Incremental compile of `server/bin/mopheusd` and `server/bin/mopheus`.
6. **Clean Frontend State**: Purges `apps/web/.next` compile cache before starting Next.js on `:3230` to prevent Turbopack CSS/chunk reuse.

### Step 1b (Optional): Single Service Restart
When only frontend or backend needs restarting without running the full pipeline:

```bash
# Restart frontend only (cleans .next, inherits .env.worktree, awaits :3230)
bash scripts/restart_service.sh frontend

# Rebuild and restart backend only (awaits :8230)
bash scripts/restart_service.sh backend

# Restart daemon only
bash scripts/restart_service.sh daemon

# Clean teardown: stop backend (:8230), frontend (:3230), and wt-preview-test daemon together
bash scripts/stop_preview.sh
```

---

### Step 2: Load or Author Branch-Scoped E2E Test Plan (Mandatory Plan-First Gate)

Before seeding data, clicking through flows, or capturing screenshots, ensure a concrete branch-scoped E2E test plan (`e2e-test-plan-<branch-slug>.md`) is in place.

#### Reuse-Before-Write Rule
1. **Check for an existing plan first**: look in `/tmp/mopheus-preview/<branch-slug>/e2e-test-plan-<branch-slug>.md`, `<artifact-dir>/e2e-test-plan-<branch-slug>.md`, or any pre-authored plan path referenced in the conversation or ticket.
2. **If an existing plan is found**: read it and quickly verify it against the current branch's `git diff` and acceptance criteria.
   - If it is accurate and complete, **reuse it directly and execute item by item — do NOT rewrite it from scratch**.
   - If the implementation added/changed behavior not reflected in the plan, **patch only the delta items** instead of regenerating the whole file.
3. **Only when no plan exists yet**: author one from scratch based on `git diff`, linked ticket/PR acceptance criteria, and touched surfaces, following [`references/e2e-test-plan-template.md`](./references/e2e-test-plan-template.md).

#### Branch Slug & Storage Directory (Never Inside the Git Repo)
Always derive `<branch-slug>` from the **sanitized git branch name** — **never** use a ticket number alone, because one ticket may span multiple phased PR branches:

```bash
RAW_BRANCH="$(git -C "$SOURCE_DIR" rev-parse --abbrev-ref HEAD 2>/dev/null || echo detached)"
BRANCH_SLUG="$(printf '%s' "$RAW_BRANCH" | tr '/_' '-' | tr -cd 'a-zA-Z0-9.-')"
if [ -z "$BRANCH_SLUG" ] || [ "$BRANCH_SLUG" = "HEAD" ] || [ "$BRANCH_SLUG" = "main" ] || [ "$BRANCH_SLUG" = "master" ]; then
  BRANCH_SLUG="${BRANCH_SLUG:-preview}-$(date +%Y%m%d-%H%M)"
fi
```

Store the plan and all verification evidence outside the repository (to avoid `git status` pollution or `start_preview.sh` rsync overwrites):
- **Universal Default (Claude Code, Codex, Qoder, Pi, scripts)**: `/tmp/mopheus-preview/<branch-slug>/`
  - Plan: `/tmp/mopheus-preview/<branch-slug>/e2e-test-plan-<branch-slug>.md`
  - Screenshots: `/tmp/mopheus-preview/<branch-slug>/screenshots/<case>.png`
  - CDP logs: `/tmp/mopheus-preview/<branch-slug>/cdp/<case>.cdp.json`
- **Antigravity Session**: Save the plan as a user-facing Artifact `<artifact-dir>/e2e-test-plan-<branch-slug>.md`, and store screenshots/CDP logs in `<artifact-dir>/preview-<branch-slug>/` (or `/tmp/mopheus-preview/<branch-slug>/` when driven by shell scripts).

#### Execution & Update Discipline
- **Derive scope deterministically (neither under-test nor over-test)**:
  1. **Diff → Surface Matrix**: Run `git -C "$SOURCE_DIR" diff --name-only <base>..HEAD` and enable ONLY touched surfaces:
     - `packages/views/**`, `apps/web/**`, `packages/core/**` (UI/Query/Schema) → browser interaction + screenshots + `--strict-cdp` + matching vitest & domain Playwright specs (**skip unrelated domain specs**).
     - `server/cmd/mopheus/**`, `server/pkg/prompt/**`, `builtin_skills/**` → preview binary CLI checks (`--help`, happy/negative paths, legacy flag compat, JSON/table output, `mop schema`); **never launch browser/CDP for pure CLI changes**.
     - `server/internal/{http,service,repo}/**`, `server/models/**`, `server/migrations/**` → `go test -race` + live API `curl` + `psql` row assertions when relevant; **never launch browser/CDP for pure backend changes with no UI consumer delta**.
     - `packages/views/locales/**` → spot-check `en / zh-Hans / ja` for raw keys only when i18n keys were added/changed; skip otherwise.
  2. **1-Hop Blast-Radius Audit (anti-omission)**: For any modified shared model, API field, shared UI component, auth guard, or WS event, run a fast `rg` across 1-hop callers and add cases **only when hit**:
     - Sibling read/write paths on the same entity (e.g., `Update`, `ChangeOwner`, `Import/Export`, `Revision Rollback`);
     - Frontend cache & real-time sync (`invalidateQueries` after multi-step mutations or WS events);
     - Cross-page consumers (Inbox notification cards, Dojo/Dashboard boards, legacy URL deep links);
     - Permission & boundary states (read-only RBAC, `AlertDialog` confirmations, empty/hidden states, tablet `716px` overflow);
     - Agent-facing drift closure (`--help`, error messages, `schema_responses_gen.json`, `prompt/command_references`, `builtin_skills`, trilingual docs).
  3. **Explicit `Scope & Non-Goals`**: Every plan must declare both **In-Scope** (traced to diff + 1-hop hits) and **Explicitly Out-of-Scope** (untouched areas skipped and why).
  4. **Proportional Coverage (No Artificial Quotas)**: Size the plan strictly to real risk — cover every changed flow, negative/RBAC edge, and confirmed 1-hop hit without padding filler cases for small fixes or dropping real checks to fit an arbitrary count.
- **Execute against the plan item by item**: as each case passes, update `[ ]` → `[x]` and record the concrete evidence filename/output inside the plan file. Mark failures `[!]`, fix, re-verify, and update to `[x]`.

---

### Step 3: Seed Scenario Data & Execute Plan Items
Use the freshly built preview binary to seed and drive test scenarios under `alice@mopheus.dev`:

```bash
"$PREVIEW_DIR/server/bin/mopheus" --profile wt-preview-test --server_url http://localhost:8230 ticket create --title "..."
```

---

### Step 4: Capture Verification Screenshots & CDP Audit Evidence
Use the built-in, authenticated headless screenshot tool with `--strict-cdp` for every UI case in the plan:

```bash
node scripts/preview_screenshot.js \
    --url "/dev-space/tickets/<ticket-id>" \
    --output "<evidence-dir>/screenshots/<case>.png" \
    --cdp-log "<evidence-dir>/cdp/<case>.cdp.json" \
    --strict-cdp \
    [--selector "<css-selector>"] \
    [--hover "<css-selector>"] \
    [--wait 1000]
```

- **Authentication**: Automatically authenticates via backend API as `alice@mopheus.dev`, injecting both the `mopheus_auth` cookie and `localStorage` auth state.
- **Headless Browser**: Automatically locates Playwright Chromium / headless-shell binaries.
- **Selective Capture**: Pass `--selector` to capture a specific component (e.g. `[data-ticket-description]` or `table`) or omit for full viewport.
- **Hover Interactions**: Pass `--hover` to trigger HoverCards, dropdowns, or tooltips before capturing.

---

### Step 5: Visual Review & Plan Sign-off (Zero External Upload)

> [!IMPORTANT]
> **切勿调用 see-uploader 或任何第三方图床！**
> 截图为本地临时验证凭据，严禁浪费图床配额。
> 直接通过 `read_file` 工具查看每张截图并在对话中汇报结果。

Before claiming verification complete:
1. Inspect every captured screenshot via `read_file` and confirm every `.cdp.json` reports 0 console/page/network errors.
2. Confirm the branch E2E test plan (`e2e-test-plan-<branch-slug>.md`) has every applicable item marked `[x]` with evidence and zero unexplained `[ ]` or `[!]` items.

### Step 6: Clean Teardown (Prevent Orphan Preview Daemon)
When verification is finished, stop the entire preview stack (backend `:8230`, frontend `:3230`, systemd preview units, and `wt-preview-test` daemon) in one command instead of only killing HTTP ports:

```bash
bash scripts/stop_preview.sh ["<repo-or-worktree-dir>"]
```

This leaves your host `default` CLI/daemon, selfhost containers, and shared `mopheus-postgres-1` container untouched.
