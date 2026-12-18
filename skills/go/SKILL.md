---
name: go
description: End-to-end development workflow from ticket or chat consensus to peer-reviewed code. Given a ticket URL/ID or an agreed plan in chat, automatically provisions an isolated git worktree via using-git-worktrees, guides code implementation and verification (enforcing Repro-First and Sequence-Verifiable-Units), and drives autonomous cross-agent peer review via `relay ask` (auto-selecting an available reviewer such as pi/qoder/claude/codex/agy) until approval.
---

# Go: End-to-End Development & Peer Review Workflow

## Scope

Apply `## [MOPHEUS-ONLY]` at the end of this skill selectively:
- **Phase 1 (Mopheus Ticket Ingestion)**: Applies whenever a Mopheus ticket is explicitly referenced (`MOP-*` / `MOC-*` / `dev.mopheus.ai` URL / `$MOPHEUS_TICKET_ID`), even in non-Mopheus repositories (e.g. `swissql-core`, `mopheus-support`).
- **All repo-specific overrides (Phase 3.3, 3.4, 4, 5)**: Apply **only** when the current repository's git remote (`origin` or `upstream`) points to `enmotech/mopheus`.
- For all other repositories with no Mopheus ticket reference, skip `## [MOPHEUS-ONLY]` completely.

This skill chains the full developer lifecycle from an incoming ticket or an in-flight conversation consensus to peer-reviewed, verified code:
1. **Requirement & Scope Ingestion**: Dual-mode ingestion — parse ticket URL/ID, or inherit an agreed solution plan directly from the current conversation without external API calls.
2. **Worktree Provisioning**: Create an isolated Git worktree branching from the repository's default branch (`<default-branch>`, typically `main` or `master`, synced with `origin/<default-branch>` when remote exists, or local `<default-branch>` in local-only repos) via `using-git-worktrees`.
3. **Goal-Driven Implementation**: Surgical coding, mandatory Repro-First check, Sequence-Verifiable-Units (2-commit rule for bug fixes: Red then Green), diff-scoped unit verification, and mandatory local feature E2E / runtime test pass with physical evidence.
4. **Autonomous Peer Review**: Auto-select an independent local reviewer (`pi` / `qoder` / `claude` / `codex` / `agy`), orchestrate code review via `relay ask -t review`, and loop fixes with `-t followup` until `Verdict: APPROVED`.
5. **Readiness Report & Handoff**: Deliver verified summary and await user instruction (strictly honoring the git safety boundary: local worktree commits from Phase 3 are expected, but no unauthorized pushes/PRs/merges).

---

## Quick Reference Pipeline

```
[User: /go <ticket-url> OR /go [action-hint]]
          │
          ▼
[Phase 1: Ingestion (Dual-Mode)]
  ├── Mode A (Ticket-Driven): Resolve GitHub issue (`gh issue view`) (or Mopheus ticket when explicitly referenced)
  └── Mode B (Context-Ready): Zero external calls; inherit in-flight chat consensus plan, derive branch & AC
          │
          ▼
[Phase 2: Provision Worktree (using-git-worktrees)]
  - Resolve `<default-branch>` (`origin/HEAD` -> `main` -> `master` -> current branch)
  - If `origin` exists: sync local `<default-branch>` with `origin/<default-branch>` (fast-forward only); if local-only repo without `origin`: pass through using local `<default-branch>`
  - Verify `.worktrees/` is in `.gitignore` (auto-create `.worktrees/` without prompting)
  - Create isolated branch & worktree: `git worktree add .worktrees/<branch> -b <branch> <default-branch>`
  - Link synced `.codegraph` from main worktree into new worktree (if present)
  - Switch to worktree directory
          │
          ▼
[Phase 3: Implement & Verify Scoped Changes]
  - Explore symbols and callers via `codegraph` CLI instead of bare grep
  - Surgical edits matching project guidelines (Simplicity First, TDD)
  - Bug Fixes: Mandatory Repro-First (failing check) -> Commit RED -> Fix -> Commit GREEN
  - Run diff-scoped verification (backend/frontend/docs tests)
  - Mandatory Surface-Matched Runtime Verification Gate: run targeted repo-native API/CLI/UI/E2E checks and capture physical evidence before review
          │
          ▼
[Phase 4: Autonomous Peer Review (`relay ask`)]
  - Anti-Self-Review Invariant (highest priority — non-interactive, overrides `$RELAY_REVIEWER`):
    * If `$RELAY_REVIEWER` == current orchestrator -> log WARNING for user to update `$RELAY_REVIEWER` and autonomously override it (do NOT pause for interactive input)
    * Prefer a different installed harness (`pi` > `qoder` > `claude` > `codex` > `agy`, excluding current)
    * Single-harness host fallback -> autonomously pick a DIFFERENT model (`$RELAY_REVIEWER_MODEL` != current model, else auto-select different provider/model from CLI model list) and pass `--model <other-model>`; never same-harness + same-model
  - Round 1: `relay ask <reviewer> --new [--model <model>] -w "$(pwd)" --timeout 15m -t review -m "..."` (reply on stdout, `session=<reviewer>:<id>` on stderr)
  - If blocking items: fix in worktree → re-verify → `relay ask <reviewer>:<session_id> [--model <model>] --timeout 15m -t followup -m "..."` until APPROVED
          │
          ▼
[Phase 5: Completion Report & User Handoff]
  - Present worktree path, branch, diff summary, verification evidence, and peer-review verdict
  - STOP and await user instruction (no unprompted push/PR/merge)
```

---

## Phase 1: Requirement & Scope Ingestion (Dual-Mode)

Ensure `~/.local/bin` is in `PATH`:
```bash
export PATH=$PATH:$HOME/.local/bin
```

Support two parallel ingestion modes based on user invocation:

### Mode A: Ticket-Driven Ingestion (Explicit Ticket URL / ID / Issue)
Triggered when the user invokes `/go <ticket-url>`, `/go <ticket-id>`, or `/go #<issue-num>`:
1. **Extract Issue / Ticket Identifier**:
   - **GitHub Issue URL** (e.g. `https://github.com/<owner>/<repo>/issues/<num>` or `#<num>`):
     - Query issue details using `gh`:
       ```bash
       gh issue view <num> --json title,body,labels
       ```
   - *(When a Mopheus Ticket URL or ID such as `MOP-*` / `MOC-*` / `dev.mopheus.ai` is provided, resolve it per `## [MOPHEUS-ONLY]` Phase 1 below — even in non-Mopheus repositories.)*
2. **Summarize Scope**:
   - State the target feature or bug fix.
   - Identify affected layers/components (e.g. backend Go, web Next.js, database migrations, documentation).
   - Define observable completion criteria.

### Mode B: Context-Ready Ingestion (Chat Consensus / In-Flight Plan)
Triggered when the user invokes `/go` with no arguments, or with an action hint like `/go 修复`, `/go 按上述方案实现`, `/go 开始开发`:
1. **Zero External API Calls**: Do not call `gh issue view` (or external ticket CLIs). Immediately inherit the solution plan, architecture consensus, or reproduction findings discussed and agreed upon in the current conversation.
2. **Synthesize In-Flight Specification**:
   - **Target & Scope**: Extract the core objective from recent consensus (e.g. "Modal sizing cleanup and scroll-chaining fix").
   - **Branch Name Derivation**:
     - If an issue or ticket ID was mentioned earlier in the session (e.g. `#1202` or `ISSUE-1202`), derive branch name: `fix/issue-1202-<slug>` or `feat/issue-1202-<slug>`.
     - Otherwise, derive a concise kebab-case branch name from the problem description: `fix/<short-slug>` or `feat/<short-slug>`.
   - **Acceptance Criteria (AC)**: Convert the agreed plan points directly into numbered observable acceptance criteria to guide Phase 3 implementation and Phase 4 review.
3. **Brief Echo & Proceed**: State the derived branch name, target scope, and AC in 1-2 lines and transition directly into Phase 2 without asking repetitive confirmation questions.

---

## Phase 2: Isolated Workspace Setup (`using-git-worktrees`)

Follow the rules of `using-git-worktrees` strictly:

1. **Detect Project Name & Root**:
   ```bash
   project=$(basename "$(git rev-parse --show-toplevel)")
   ```

2. **Resolve & Sync Local Default Branch (When `origin` Remote Exists)**:
   Resolve the repository's canonical default branch (`default_branch`, typically `main` or `master`). If an `origin` remote exists, ensure local `$default_branch` is strictly up to date with `origin/$default_branch` before branching; if this is a **local-only repository with no `origin` remote**, skip the fetch without blocking and branch directly from local `$default_branch`:
   ```bash
   default_branch=$(git symbolic-ref --short refs/remotes/origin/HEAD 2>/dev/null | sed 's|^origin/||')
   if [ -z "$default_branch" ]; then
     if git show-ref --verify --quiet refs/heads/main; then
       default_branch=main
     elif git show-ref --verify --quiet refs/heads/master; then
       default_branch=master
     else
       default_branch=$(git symbolic-ref --short -q HEAD)
     fi
   fi

   if git remote get-url origin >/dev/null 2>&1; then
     current_branch=$(git symbolic-ref --short -q HEAD)
     if [ "$current_branch" = "$default_branch" ]; then
       git fetch origin "$default_branch"
       git merge --ff-only "origin/$default_branch"
     else
       git fetch origin "$default_branch:$default_branch"
     fi
   fi
   ```
   *If `origin` exists and fast-forward fails (local `$default_branch` diverged or unpushed commits exist): **STOP** and report divergence to the user before proceeding.*

3. **Verify Worktree Directory & `.gitignore`**:
   - Preferred directory: `.worktrees/`.
   - Ensure it is ignored:
     ```bash
     git check-ignore -q .worktrees 2>/dev/null
     ```
   - If not ignored, add `.worktrees/` to `.gitignore`, commit immediately, and continue.

4. **Derive Branch Name & Create Worktree**:
   - Format: `feat/<ticket-id-or-slug>` or `fix/<ticket-id-or-slug>` (e.g. `feat/issue-56-auth` or `fix/login-timeout`).
   - Create worktree branching explicitly from `$default_branch`:
     ```bash
     git worktree add ".worktrees/<branch-name>" -b "<branch-name>" "$default_branch"
     cd ".worktrees/<branch-name>"
     ```

5. **Link Synced CodeGraph Index from Main Worktree**:
   Probe the main worktree for an existing, synced `.codegraph` database:
   ```bash
   main_worktree=$(git worktree list | head -n 1 | awk '{print $1}')
   if [ -s "$main_worktree/.codegraph/codegraph.db" ]; then
     mkdir -p .codegraph
     ln -sf "$main_worktree/.codegraph/codegraph.db" .codegraph/codegraph.db
   fi
   ```
   *Benefit*: Equips the isolated worktree with instant semantic code intelligence for Phase 3 without slow re-indexing or duplicating database disk consumption (~300MB). Preserves git cleanliness for `.codegraph/.gitignore`.

6. **Stop at Git Isolation**:
   - Do NOT run heavy monolithic builds, dependency reinstalls, or container migrations during worktree creation.
   - Only execute targeted setup/verification commands when needed during development.

---

## Phase 3: Goal-Driven Coding & Diff-Scoped Verification

1. **Code Intelligence & Architecture Exploration (`codegraph` CLI)**:
   Before modifying or writing code, explore existing architecture, symbol definitions, and caller impact using `codegraph` CLI instead of blindly guessing or relying solely on plain text `grep`:
   - **Symbol Lookup**: `codegraph query <symbol>` (semantic AST resolution, bypassing comments/fixtures).
   - **Area Context**: `codegraph explore <query>` (captures relevant symbols and call paths in one shot).
   - **Caller Blast Radius**: `codegraph callers <symbol>` (traces external call sites of modified functions).
   - **Callee Dependencies**: `codegraph callees <symbol>` (inspects downstream dependencies).
   - **Impact Analysis**: `codegraph impact <symbol>` (evaluates blast radius before changing public signatures).
   - **Affected Tests**: `codegraph affected <file...>` (identifies test suites covering changed files).
   *Fallback rule: Only use `grep` / `rg` for non-code files (markdown, YAML, config) or when the project has not initialized a CodeGraph index.*

2. **Coding Discipline & Repro-First Pipeline**:
   - **Think Before Coding**: Surface assumptions, verify existing architectural patterns, and evaluate contracts.
   - **Web UI Pre-Coding Guidance (Conditional)**: When adding or refactoring layouts, CSS/animations, forms, or interactive UI controls (skip for copy-only, i18n, or pure state/schema tweaks), consult local `modern-web-guidance` guides before writing custom JS/CSS workarounds. Honor the repository's existing component primitives (e.g., shadcn/Radix) rather than replacing them with raw native elements.
   - **Simplicity First**: Minimum code that solves the problem. No speculative abstractions or unasked flexibility.
   - **Surgical Changes**: Touch only necessary lines. Match existing codebase style.
   - **Bug Fix Workflow (Mandatory Repro-First & Sequence-Verifiable-Units)**:
     - *Hard Prohibition*: Strictly forbid editing production/business code until the defect is reproduced as an executable check.
     - *Step A (Reproduction Check)*: Write the narrowest executable check (package/unit test such as Go test, JUnit/Maven, Vitest, pytest, CLI invocation, or preview test). Run it and capture the failing output matching the reported defect.
     - *Step B (Commit RED)*: In the feature worktree, commit the failing test/reproduction first:
       ```bash
       git add <test-files> && git commit -m "test: add failing reproduction for <ticket-id>"
       ```
     - *Step C (Fix Implementation)*: Implement the minimal production change that resolves the failure without touching adjacent logic.
     - *Step D (Verify GREEN)*: Rerun the check and confirm it passes cleanly.
     - *Step E (Commit GREEN)*: Commit the fix on top:
       ```bash
       git add <source-files> && git commit -m "fix: <concise summary>"
       ```
     - *Evidence Trail*: Retain both the failing-before log and passing-after log for the Phase 4 review handoff.
   - **New Feature Workflow (Sequence-Verifiable-Units)**:
     - Deliver in clean, compilable, verifiable units per `tdd` Story Orders.
     - Either commit atomic units (`feat: add <feature> and tests`) or layered dependency order (`models/migrations` -> `service` -> `web/E2E`).
     - Never create artificial failing commits that break compilation.
   - **Refactoring & Optimization Workflow**:
     - *Refactoring*: Subtraction before reshape (first commit cleans dead code/callers, second commit restructures).
     - *Optimization*: Baseline capture before treatment (first commit records baseline metrics, second commit applies algorithmic improvement).
   - **Anti-Mock Hell ("Prefer No Test Over a Bad Test")**:
     - Do not write mock-heavy unit tests that mock owned internal collaborators or state.
     - If unit testing requires excessive mocks of internal code, skip the bad unit test and rely on the closest real-surface executable check: integration tests with real DB, CLI invocations, or repo-native preview/E2E driving.

3. **Execute Diff-Scoped Verification**:
   Analyze changed files (`git status --porcelain` or `git diff --name-only origin/<default-branch>...HEAD`, or `git diff --name-only <default-branch>...HEAD` in local-only repos) and execute the repository's native scoped test / typecheck / lint command as specified in `AGENTS.md` (or `pom.xml`, `build.gradle`, `go.mod`, `package.json`, `pyproject.toml`, `Cargo.toml`, `Makefile`). For example:
   - Java / Maven: `mvn -f <pom.xml> test -Dtest=<TestClass>#<method>` (then full scoped module test)
   - Java / Gradle: `./gradlew test --tests <TestClass>`
   - Go: `go test -count=1 ./...` (or `go test -race <package_path>`)

4. **Surface-Aware Verification Gate (Mandatory Gate Before Peer Review)**:
   Before submitting code for peer review, **execute physical verification strictly matching the touched interaction surface and current repository**, ensuring real behavior is proven with concrete evidence. Never run browser verification for non-browser changes:
   - **Case A: Web UI Surface (frontend/UI files touched, e.g. `apps/web/**`, `packages/views/**`, `packages/ui/**`, `frontend/**`, `src/components/**`)**:
     - **Web Interface Guidelines Diff Audit (Conditional)**: When the diff adds or reshapes user-facing layouts, forms, navigation, or interactive controls, review the changed UI lines against the local `web-design-guidelines` skill (`references/command.md`) — checking semantic `<Link>`/`<button>`, `:focus-visible` rings, `aria-label`/`aria-hidden`, scroll containment (`overscroll-contain`, sticky `scroll-margin-top`), `prefers-reduced-motion`, `tabular-nums`, and truncation (`min-w-0`).
     - Run the repository's local typecheck/build, UI tests, and browser/E2E verification if configured; capture console-clean runtime proof for changed views.
   - **Case B: CLI Surface (CLI entrypoints touched, e.g. `cmd/**`, `*/cmd/**`, `cli/**`, `bin/**`)**:
     - **Terminal Subshell Assertion**: Build/run the CLI binary with real arguments, capture actual stdout/stderr, test invalid flags (asserting Usage and non-zero exit code), and validate successful command execution with exit code 0.
     - *Hard Rule*: Browser CDP is strictly NOT invoked for CLI-only changes.
   - **Case C: Backend / Service / DB Surface (backend code or migrations touched, e.g. `server/internal/**`, `src/main/**`, `*-backend/**`, `migrations/**`)**:
     - **API & Persistence Assertion**: Run scoped package/module tests (`mvn test`, `./gradlew test`, `go test -race`, `pytest`, etc.) and verify real HTTP/RPC behavior (via `curl` against local service or real integration test without mocking owned internals) plus persisted DB/storage state when mutations are involved.
     - *Hard Rule*: Browser CDP is strictly NOT invoked for backend-only changes.
   - **Case D: Documentation / CI (`docs/**`, `packages/docs-content/**`, `.github/**` touched)**:
     - Run configured repository-native docs/workflow validators.
   - **Hard Gate**: Require exit code 0, zero test failures, and non-empty physical evidence matching the affected surface. If verification fails, fix locally until clean before dispatching to Phase 4.

5. **Verification Guardrail**:
   - Require exit code 0 and confirm zero failure markers in unit tests, typecheck, and the targeted feature E2E / runtime output.
   - Inspect `git diff` line-by-line to ensure no accidental changes, leftover debugging statements, or commented-out code.

---

## Phase 4: Autonomous Peer Review via Relay (`relay ask`)

Once local changes, diff-scoped checks, and the feature's targeted surface verification pass, automatically invoke the peer-review gate via `relay ask`. Do not ask the user for permission to start the review — this is an integral part of `/go`.

1. **Resolve Independent Reviewer (`<reviewer>` and optional `<reviewer_model>`) — Fully Non-Interactive**:
   **Hard Invariant (Highest Priority — Never Self-Review)**: Independence **always overrides `$RELAY_REVIEWER` and `$RELAY_REVIEWER_MODEL`**. Never allow the same harness + same model to review its own code, and **never pause for interactive user prompts** (this workflow runs autonomously, including unattended runs).

   - **Step A — Guard `$RELAY_REVIEWER` Against Self-Review (Non-Blocking)**:
     - Check whether `$RELAY_REVIEWER` (or an explicit reviewer hint in the initial prompt) equals the current orchestrator harness (`$CURRENT_AGENT`):
       - **If `$RELAY_REVIEWER == $CURRENT_AGENT`**:
         1. Record a prominent **WARNING** (emit immediately and repeat in the Phase 5 report): `$RELAY_REVIEWER` (`$RELAY_REVIEWER`) matches the current `/go` orchestrator (`$CURRENT_AGENT`); advise the user to update or unset `$RELAY_REVIEWER`.
         2. **Autonomously override `$RELAY_REVIEWER`** and proceed directly to Step B (cross-harness) or Step C (single-harness cross-model) without waiting for user input.
       - **If `$RELAY_REVIEWER` (or explicit prompt hint) is set, `!= $CURRENT_AGENT`, and installed**: use it directly as `REVIEWER`.

   - **Step B — Cross-Harness Auto-Detection (Preferred)**:
     Probe installed headless CLIs in order, **strictly excluding `$CURRENT_AGENT`**:
     ```bash
     # Order: pi -> qoder (qodercli) -> claude -> codex -> agy
     for pair in "pi:pi" "qoder:qodercli" "claude:claude" "codex:codex" "agy:agy"; do
       target="${pair%%:*}"; bin="${pair#*:}"
       [ "$target" = "$CURRENT_AGENT" ] && continue
       if command -v "$bin" >/dev/null 2>&1; then
         REVIEWER="$target"; break
       fi
     done
     ```
     - On hosts with `pi` installed (and orchestrator != `pi`), this selects `pi`; otherwise falls back to `qoder` (`qodercli`), `claude`, `codex`, or `agy`.
     - On hosts with `agy` + `pi`, running `/go` inside `agy` selects `pi`, and inside `pi` selects `agy`.

   - **Step C — Single-Harness Fallback (Autonomous Cross-Model Review, Zero Interactive Prompts)**:
     If **no other** headless harness CLI is installed on the host (only `$CURRENT_AGENT` exists, e.g. a host with only `pi`):
     1. Identify the **current session's model** (and provider, when applicable) and list available models non-interactively (e.g. `pi --list-models`, `agy models`).
     2. **Resolve `REVIEWER_MODEL` autonomously (must differ from current session's model)**:
        - **First**: Use an explicit model from the initial prompt or `$RELAY_REVIEWER_MODEL` if set AND different from the current session's model. (If `$RELAY_REVIEWER_MODEL` equals the current model, log a **WARNING** advising the user to update `$RELAY_REVIEWER_MODEL` and fall through to auto-selection below.)
        - **Otherwise (Auto-Select)**: Automatically pick a different available model without pausing:
          - Prefer a model from a **different provider** first (e.g., in `pi`, if current session uses `minimax-cn/*`, pick `vllm/qwen3.8-27b-fp8`; if current uses `vllm/*`, pick the strongest `minimax-cn/*` model such as `minimax-cn/MiniMax-M4`).
          - If only one provider is configured, pick a **different model family/ID** (e.g., in `agy`, if current is `Gemini 4 Neon`, pick `Claude Opus 5.5` or `Gemini 4 Carbon`).
     3. Set `REVIEWER="$CURRENT_AGENT"`, pass `--model "$REVIEWER_MODEL"` explicitly on **every** `relay ask` invocation, and note the selected model (plus `$RELAY_REVIEWER_MODEL` override hint) in the Phase 5 report.
     4. **Hard Fail-Closed Boundary**: Only fail and exit Phase 4 (non-interactively, reporting the exact gap in the final summary) if the host literally has **only 1 harness AND only 1 configured model**, making independent review impossible. Never run same-harness + same-model review.

2. **Dispatch Round 1 Review (`relay ask --new -t review`)**:
   Send the structured review prompt (including confirmed passing unit tests, surface-matched evidence, and physical proof) in one linkless command. `relay` defaults to a `600s` (10m) wall-clock limit plus a `5m` idle activity watchdog (`--idle-timeout`, which monitors the target session's transcript progress so active reviews are not killed prematurely while stalled runs fail fast). Set `--timeout` according to PR complexity (and ensure your outer shell tool timeout is >= `--timeout`):
   - **Standard PR** (focused or single-subsystem change): `--timeout 15m`
   - **Large / complex PR** (cross-module refactor, schema + backend + frontend, or heavy race/E2E verification): `--timeout 30m` (optionally `--idle-timeout 10m` if a single test command runs >5m without transcript writes)
   ```bash
   # Cross-harness (typical)
   relay ask "$REVIEWER" --new -w "$(pwd)" --timeout 15m -t review -m "任务/工单: <标题或ID>\nURL: <Issue/工单URL 或 N/A>\nWorktree: <worktree_path>\n分支: <branch_name>\n【重点关注与改动说明】\n<简述改动核心逻辑>\n【物理验证证据】\n- 单测/E2E 结果: <测试通过日志与退出码 0>\n- 复现时序证明 (Bug修复时必填): <红灯提交 SHA 与复现失败日志 -> 绿灯提交 SHA 与通过日志>\n- 交互表面证据:\n  * UI 改动: 构建/UI 测试与页面无报错运行证据\n  * CLI 改动: 终端调用完整 stdout/stderr 与 exit code 0\n  * 后端改动: API 响应 JSON + DB/存储落盘记录"

   # Single-harness cross-model fallback (pass --model explicitly!)
   relay ask "$REVIEWER" --new --model "$REVIEWER_MODEL" -w "$(pwd)" --timeout 15m -t review -m "..."
   ```
   - **Direct output & session ID**: The reviewer's full verdict is printed directly to `stdout` (no separate `link create` or `relay pull` needed). Capture the reviewer session ID from `stderr` (`[relay ask] session=<reviewer>:<session_id> tx=<tx_id>`) for Round 2+ follow-ups.
   - **Guardrail**: NEVER bypass `relay` by reading the reviewer's private JSONL or SQLite session files directly.
   - *(Fallback only: use `relay link` / `relay send` / `relay pull` only when `relay ask` is unavailable, such as asynchronously pushing into an open Antigravity IDE chat pane.)*

3. **Multi-Round Convergence Loop**:
   - Inspect the review verdict returned on `stdout`.
   - **Case A: `Verdict: APPROVED`**
     - Peer-review gate passed. Proceed to Phase 5.
   - **Case B: `Verdict: CHANGES REQUESTED (N blocking)`**
     - Review the blocking issues identified by `<reviewer>`.
     - Implement the fixes in the worktree.
     - Re-run local verification commands to confirm tests pass.
     - Dispatch followup review to the **exact reviewer session ID** from Round 1 using `-t followup` (match `--timeout` to PR complexity, e.g. `15m` standard / `30m` large; keep `--model "$REVIEWER_MODEL"` if in single-harness cross-model mode):
       ```bash
       relay ask "$REVIEWER:<session_id>" ${REVIEWER_MODEL:+--model "$REVIEWER_MODEL"} --timeout 15m -t followup -m "已针对上一轮意见整改：\n1. <修复点1>\n2. <修复点2>\n本地验证已通过，请复核终审裁决。"
       ```
     - Repeat until `Verdict: APPROVED`.

---

## Phase 5: Delivery Readiness Report & Boundaries

Present a clear, high-signal summary report:

1. **Delivery Summary**:
   - **Ticket**: `[<Ticket-ID>] <Title>` (<Ticket-URL>)
   - **Worktree**: `<full-worktree-path>`
   - **Branch**: `<branch-name>` (based on `<default-branch>` @ `<short-sha>`)
   - **Changes**: Bulleted summary of modified files and architectural impact
   - **Self-Verification**: Exact test/typecheck commands and feature E2E tests executed and confirmed passing
   - **Peer Review**: `<reviewer>` — `Verdict: APPROVED` (Session ID, Transmission ID, round count, key review highlights)

2. **Iron Boundary (Safety Rule)**:
   - **DO NOT push to remote, create a pull request, or merge automatically.**
   - All worktree local commits (Sequence-Verifiable-Units) should already be completed and verified by peer review.
   - Developing in a worktree represents substantial feature work.
   - **STOP here** and hand control back to the user with actionable next options:
     - Preview testing in local environment (e.g. `make start` or preview harness)
     - Complete delivery pipeline (`/github-dev-delivery` or `/git-commit-and-push`)
     - Manual inspection / diff check (`git log -p`)

---

## [MOPHEUS-ONLY] Mopheus Ticket Ingestion & `enmotech/mopheus` Overrides

### A. Mode A Mopheus Ticket Ingestion (Any Repo with Explicit Mopheus Ticket Reference)
Apply whenever a Mopheus Ticket URL or ID (`https://dev.mopheus.ai/w/<workspace>/tickets/<id>`, `MOP-*`, `MOC-*`, or `$MOPHEUS_TICKET_ID`) is explicitly referenced — including non-Mopheus repositories tracked in Mopheus (such as `swissql-core` or `mopheus-support`):
- Query ticket details using `mop` / `mopheus` CLI:
  ```bash
  mop ticket get <ticket-id> -o json
  ```
  Extract Title, Description, Acceptance Criteria, Priority, Labels, and Target Repository. (In Mode B, still do zero external API calls — do not call `mop ticket get`.)

### B. `enmotech/mopheus` Repository Overrides
Apply **only** when the current repository's git remote (`origin` or `upstream`) points to `enmotech/mopheus`:

- **Phase 3.3 (Mopheus Scoped Verification)**:
  - Backend Go (`server/**`, `cmd/**`): `cd server && go test -race <package_path>`
  - Frontend Web / Shared Views (`apps/web/**`, `packages/views/**`, `packages/ui/**`, `packages/core/**`, `apps/desktop/**`): `make check-web` *(or focused `cd apps/web && pnpm vitest run path/to/file.test.ts`)*
  - Documentation / CI (`packages/docs-content/**`, `docs/**`, `.github/**`): `make check-docs-nav` / `make check-workflows`
- **Phase 3.4 (Mopheus Surface-Matched Verification Hard Gates)**:
  - **Web UI (`apps/web/**`, `packages/views/**`, `packages/ui/**`) — CDP Runtime Sensor, Feature Map & E2E**:
    Drive the local preview instance via the `verify-mopheus` and `mopheus-integration-preview` skills (resolve each skill's directory via the harness's discovered skill path—global or project-local—never hardcoding a harness-specific root):
    ```bash
    node <mopheus-integration-preview-skill-dir>/scripts/preview_screenshot.js \
      --url "<feature-route>" \
      --output "/tmp/verify-<slug>.png" \
      --cdp-log "/tmp/verify-<slug>.cdp.json" \
      --strict-cdp
    ```
    *Hard Gate*: Requires exit code 0, 0 unhandled console errors/warnings, 0 page runtime exceptions, and verified PNG screenshot.
    - If introducing or modifying a user-facing workflow, synchronously update `features/<domain>.md` in the discovered `verify-mopheus` skill directory.
    - Run targeted Playwright spec:
      ```bash
      E2E_SKIP_SETUP=1 \
      E2E_FRONTEND_URL=http://localhost:3230 \
      E2E_BACKEND_URL=http://localhost:8230 \
      pnpm exec playwright test --config=playwright.full.config.ts --project=external-services tests/e2e/services/<domain>/<spec-file>.spec.ts
      ```
  - **Backend / DB (`server/internal/**`, `migrations/**`)**: Verify row mutations directly in the preview PostgreSQL container:
    ```bash
    docker exec mopheus-postgres-1 psql -U mopheus -d mopheus_wt_preview_test -c "SELECT ... FROM <table> WHERE ...;"
    ```
- **Phase 4 (Review Evidence)**: Include screenshot `/tmp/verify-<slug>.png`, CDP log `/tmp/verify-<slug>.cdp.json`, and synced `features/<domain>.md` path in the `relay ask` review message when UI changes are involved.
- **Phase 5 (Delivery Handoff Option)**: Also offer `/github-mopheus-dev-delivery` (when discovered by the harness for `enmotech/mopheus`) alongside `/github-dev-delivery` and `git-commit-and-push`.
