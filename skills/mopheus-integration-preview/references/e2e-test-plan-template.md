# E2E Test Plan — `<branch-slug>`

- **Branch**: `<git-branch>`
- **Base Commit / Diff Scope**: `<base-ref>..HEAD`
- **Ticket / PR (optional)**: `<ticket-url-or-number>`
- **Preview Endpoints**: Web `http://localhost:3230` | API `http://localhost:8230` | Workspace `dev-space` (`bb08a9c4-9f3f-414d-8632-d23909bada79`)
- **Evidence Directory**: `<evidence-dir>` (`screenshots/`, `cdp/`)

> Status legend: `[ ]` pending | `[x]` verified with evidence | `[!]` failed (requires fix & re-verify) | `[-]` N/A (must state reason)

---

## Scope & Non-Goals

- **Touched Surfaces** (from `git diff --name-only <base>..HEAD`): `<e.g., Web UI, Backend API, CLI>`
- **In-Scope (Direct + 1-Hop Hits)**:
  - `<Module / endpoint / UI surface directly changed>`
  - `<1-hop caller hit via rg, e.g., Inbox card / ChangeOwner / cache invalidation / CLI schema>`
- **Explicitly Out-of-Scope (Skipped & Why)**:
  - `<e.g., DB migrations — no files under server/migrations/ changed>`
  - `<e.g., Unrelated domains (tickets/chat) — untouched in diff and 1-hop audit>`

---

## 0. Environment & Automated Test Baseline

| Case ID | Check | Command / Steps | Pass Criteria | Evidence | Status |
| --- | --- | --- | --- | --- | :---: |
| `T0-1` | Preview sync & health | `start_preview.sh` + `doctor.sh` | `:8230/api/v1/health` & `:3230/login` HTTP 200; auth OK | terminal log | [ ] |
| `T0-2` | Targeted backend / CLI tests | `cd server && go test -race ...` | 100% pass, 0 race | terminal log | [ ] |
| `T0-3` | Targeted frontend tests | `pnpm --filter @mopheus/... test -- ...` | 100% pass | terminal log | [ ] |
| `T0-4` | Relevant Playwright E2E specs | `E2E_SKIP_SETUP=1 ... playwright test ...` | 100% pass (or mark `[-]` if no spec covers this surface) | test report | [ ] |

---

## 1. Core Positive Scenarios (Changed User Journeys)

| Case ID | Scenario | Concrete Steps | Observable Pass Criteria | Evidence | Status |
| --- | --- | --- | --- | --- | :---: |
| `T1-1` | `<Primary happy path>` | `<Step-by-step UI / API / CLI actions>` | `<DOM, API JSON, DB row, and 0 CDP errors>` | `<screenshot.png + .cdp.json>` | [ ] |

---

## 2. Negative Validation, Edge Cases & RBAC / Permissions

| Case ID | Scenario | Concrete Steps | Observable Pass Criteria | Evidence | Status |
| --- | --- | --- | --- | --- | :---: |
| `T2-1` | `<Validation / error handling>` | `<Invalid input / boundary state>` | `<Expected error code/message, no orphan data>` | `<log / screenshot>` | [ ] |
| `T2-2` | `<Permission / RBAC boundary>` | `<Test with read-only / non-owner account>` | `<Write/delete actions hidden or disabled; API rejects>` | `<screenshot.png + .cdp.json>` | [ ] |

---

## 3. CLI / API / Schema / Agent-Facing Contract (If Touched)

| Case ID | Scenario | Concrete Steps | Observable Pass Criteria | Evidence | Status |
| --- | --- | --- | --- | --- | :---: |
| `T3-1` | `<CLI help, JSON/table output, backward compat>` | `<Run preview binary commands>` | `<No flag/help/schema drift; legacy compat intact>` | terminal log | [ ] |

---

## 4. Adjacent & Regression Checks

| Case ID | Adjacent Module | Verification Steps | Pass Criteria | Evidence | Status |
| --- | --- | --- | --- | --- | :---: |
| `T4-1` | `<Deep links / cache invalidation / WS sync>` | `<Refresh, external mutation, or legacy URL>` | `<State stays consistent; 0 stale render>` | `<log / screenshot>` | [ ] |
| `T4-2` | `<i18n (en / zh-Hans / ja) & responsive layout>` | `<Switch locale & check tablet 716px / desktop>` | `<0 raw i18n keys; no dialog/table overflow>` | `<screenshot.png + .cdp.json>` | [ ] |

---

## Sign-off Gate

- [ ] Every applicable case above is marked `[x]` with concrete evidence (no unexplained `[ ]` or `[!]`).
- [ ] All captured screenshots reviewed visually via `read_file` (kept strictly local; zero external image uploads).
- [ ] All `.cdp.json` logs report **0 `console.error`**, **0 `pageerror`**, and **0 unexpected 4xx/5xx network failures**.
