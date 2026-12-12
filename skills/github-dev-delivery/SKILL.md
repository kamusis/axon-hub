---
name: github-dev-delivery
description: "Deliver a completed GitHub code change end-to-end across any GitHub repository: run repo-scoped verification, commit, push, create/reuse PR, wait for checks, squash-merge, safely clean feature worktree, and sync GitHub issue and Mopheus ticket when present."
---

# GitHub Dev Delivery

Treat explicit invocation as authorization for every write in this workflow: commit, push, PR creation, squash merge, remote branch deletion, verified worktree cleanup, ticket comments, repo links, and ticket completion when corresponding records exist. Do not create a missing GitHub issue or Mopheus ticket. If either record cannot be found, mark that integration `SKIPPED` and continue delivery without its writes. Do not ask for step-by-step approval. Stop only on a safety blocker.

## Scope

Apply `## [MOPHEUS-ONLY]` at the end of this skill **only** when the repository's git remote (`origin` or `upstream`) points to `enmotech/mopheus`, OR when a Mopheus ticket/task is explicitly referenced (`MOP-*` / `MOC-*` / `dev.mopheus.ai` URL / `$MOPHEUS_TICKET_ID` / `$MOPHEUS_AGENT_TASK_ID`). For all other GitHub repositories (with no explicit Mopheus ticket reference), skip `## [MOPHEUS-ONLY]` completely, record `mopheus_ticket=SKIPPED`, and complete Stages 1–5 normally.

## Invariants

- Rebuild state from Git and GitHub (and Mopheus when in scope) on every run. Resume idempotently; never rely on a previous chat checklist.
- Use `gh-wrapper` when available, otherwise `gh`.
- **GitHub-only & explicit repo targeting**: Derive the target `<owner>/<repo>` and canonical URL (`https://github.com/<owner>/<repo>.git`) strictly from the active worktree's git remote (`upstream` when tracking a fork, otherwise `origin`; consult [references/repo-overrides.md](references/repo-overrides.md) for known repo rules). Verify the resolved repository via `gh repo view <owner>/<repo>` and pass `--repo <owner>/<repo>` to every GitHub CLI command. Never guess a repository from conversation context alone. If the remote is missing, non-GitHub (e.g. GitLab or Gitea), or conflicts with a resolved ticket/issue link, STOP immediately.
- Never force-push, merge failing checks, guess an ambiguous issue/ticket, clean a dirty worktree, or touch unrelated branches/worktrees.
- Never execute destructive git commands (`git reset --hard`, `git checkout -f`, `git clean -fd`) on the main worktree or any workspace with uncommitted changes. Always protect dirty files and uncommitted user edits.
- **CRITICAL WSL PATH RULE**: When running in WSL on Windows hosts, NEVER execute git, builds, or test commands under `/mnt/c/...` or Windows NTFS paths. Cross-OS 9P filesystem translation causes severe I/O degradation, EACCES errors, file locking, and platform binary mismatches. ALWAYS use a native Linux ext4 workspace.
- Keep GitHub content and commit messages in English.
- Preserve partial success on failure. Verify whether an external write succeeded before retrying it.

## 1. Resolve delivery context

1. Resolve git root, remotes (`origin`, plus `upstream` if present), current feature branch/worktree, default branch (`gh repo view --json defaultBranchRef` or `refs/remotes/origin/HEAD`, defaulting to `main`), and main worktree.
   - Parse `<owner>/<repo>` from the target GitHub remote (`upstream` if fork redirect applies, otherwise `origin`). Confirm the host is `github.com`; STOP if the repository is not hosted on GitHub.
   - Set `<canonical-repo-url>` to `https://github.com/<owner>/<repo>.git` and `<push-remote>` to the remote authorized for branch push (typically `origin`).
   - Confirm repository identity with `gh repo view <owner>/<repo> --json nameWithOwner,defaultBranchRef,url`.
   - Check [references/repo-overrides.md](references/repo-overrides.md) for any known overrides matching `<owner>/<repo>`.
2. Read repository instructions (`AGENTS.md`, `CLAUDE.md`, `CONTRIBUTING.md`) and build manifests to determine the required verification commands.
3. Attempt to resolve at most one existing GitHub issue from explicit context or branch/PR data. Do not create a new issue. If none is found, record `github_issue=SKIPPED` and continue; STOP if multiple candidates are ambiguous. *(When Mopheus is in scope, also resolve workspace and ticket per `## [MOPHEUS-ONLY] §B–C`.)*

## 2. Verify and commit

1. Fetch the default branch (`git fetch origin <default-branch>`) and inspect status, untracked files, diff, and `git diff --check`. Confirm every intended file belongs to this change.
2. **Execute module-aware verification scoped to changed files**:
   Inspect touched paths via `git status --porcelain` or `git diff --name-only origin/<default-branch>...HEAD`, then choose verification commands in this order:
   1. **Known repo overrides**: Apply matching verification rules in [references/repo-overrides.md](references/repo-overrides.md) when present.
   2. **Repository instructions**: Run the scoped test, typecheck, and lint commands specified in `AGENTS.md`, `CLAUDE.md`, or `CONTRIBUTING.md`.
   3. **Build-system auto-detection** (fallback when repository docs do not specify commands), scoped to touched subtrees:
      - Go (`go.mod`): `go test -count=1 ./...` (or `-race` when supported by the repo)
      - Java / Maven (`pom.xml`): `mvn -f <pom.xml> test`
      - Node / TypeScript (`package.json`): project package manager's test/typecheck/lint scripts (`pnpm`/`npm`/`yarn`)
      - Python (`pyproject.toml` / `pytest.ini`): `pytest`
      - Rust (`Cargo.toml`): `cargo test`
      - Makefile (`Makefile`): inspect targets and run the appropriate `test`/`check`/`lint` target
      - Docs / scripts / config only: run configured docs/workflow/script validators or syntax checks; skip unrelated heavy compilation.

   **Verification Guardrails**:
   - **Log capture standard**: NEVER pipe test output directly to `tail -100` or `head -40`. Redirect output to a log file (e.g. `> /tmp/dev-test.log 2>&1`), check the exit code, and locate failures with anchored patterns (`grep -E "^--- FAIL:|^FAIL\b"` for Go, `[ERROR] Failures:` for Maven, etc.).
   - **Failure triage & pre-existing defect isolation**: Never immediately re-run a full monolithic suite on failure. Isolate the specific failing test function/file and check whether it pre-exists on `origin/<default-branch>` (e.g. via `git stash` and running against clean `origin/<default-branch>`). If confirmed pre-existing and unrelated to this branch, document it in the PR description instead of blocking delivery or making unprompted refactors.
   - **WSL path rule**: Run verification in native Linux ext4, never `/mnt/c/...`. Require exit code 0 and zero failure markers in scoped outputs.
3. If the intended change is uncommitted, stage only its files, inspect the complete staged diff, and create one accurate Conventional Commit without a co-author trailer.
4. If suitable commit(s) already exist (such as `/go` Sequence-Verifiable-Units), reuse them. Never duplicate or amend an unrelated commit.
5. Push the feature branch without force (`git push <push-remote> <feature-branch>`) and verify local and remote tips match.

## 3. Create or reuse the PR

1. Look up an existing PR by head branch before creating one:
   ```bash
   gh pr list --repo <owner>/<repo> --head <feature-branch> --json number,title,url,state
   ```
2. If absent, create a ready-for-review PR against `<default-branch>` with a Conventional Commit title and an English body covering description, component changes, and verification evidence. Add `Closes #<issue>` only when `github_issue` was resolved; otherwise omit issue-closing language.
3. Verify PR number, URL, base/head branches, commit set, and three-dot merge-base diff.
4. Treat an existing matching PR as success; never create a duplicate.

## 4. Wait and squash merge

1. Wait for PR checks using `gh pr checks <pr-number> --repo <owner>/<repo> --watch` (avoid manual shell sleep loops). Continue when no checks are configured. Stop on failed/cancelled checks, conflicts, missing required approval, draft state, or branch-protection denial.
2. Require the PR to be open and mergeable. Validate or fix its Conventional Commit title.
3. Generate a concise squash body summarizing major changes and relevant minor improvements.
4. Prefer `gh pr merge <pr-number> --repo <owner>/<repo> --squash --delete-branch --subject <title> --body-file <file>`.
5. If merge reports a local branch deletion error, query the PR via `gh pr view` before retrying; the remote merge may already have succeeded.
6. Verify `MERGED`, capture the merge SHA, read the remote commit through the GitHub API to confirm its exact message, and verify the associated GitHub issue transitioned to `CLOSED` when `github_issue` was resolved.

## 5. Update default branch and clean only this worktree

> **Mopheus Agent Task Sandbox Guard**: If `$MOPHEUS_AGENT_TASK_ID` is set or the repository is backed by a `.repos/<workspace-id>` shared bare cache, **STOP and follow `## [MOPHEUS-ONLY] §A` instead of steps 1–7 below** (never run `git worktree prune`, `git worktree remove`, or fast-forward a shared default-branch worktree).

1. Fast-forward the main worktree safely from `origin`:
   - Inspect the main worktree with `git status --porcelain`.
   - If dirty: stash uncommitted user changes first (`git stash push -u -m "github-dev-delivery-auto-stash"`).
   - Run safe fast-forward: `git fetch origin <default-branch> && git merge --ff-only FETCH_HEAD`.
   - If changes were stashed, restore them immediately (`git stash pop`).
   - **SAFETY RED LINE**: NEVER execute `git reset --hard` or `git checkout -f` on the main worktree. If fast-forward or stash pop conflicts, preserve all user edits, STOP immediately, and report the state.
2. Delete the remote feature branch if the merge left it behind.
3. Read [cleaning-merged-worktrees](../cleaning-merged-worktrees/SKILL.md) and run its detector for the target worktree.
4. Remove only the target worktree when clean and classified merged with no review items.
5. Delete only its local feature branch; use `-D` solely for a detector-confirmed squash merge. Prune remote tracking refs (`git remote prune origin`) and stale worktree metadata.
6. Verify the worktree path, local branch, and remote branch are absent, and `<default-branch>` is clean and synchronized.
7. Optional repo-local index sync (execute only if present):
   - If `$main_worktree/.codegraph` exists and `codegraph` is on `PATH`, run `(cd "$main_worktree" && codegraph sync)`.

## Failure and final report

On a blocker, leave completed external state intact and report the exact failed stage, evidence, and safe resume point. A missing issue or ticket is not a blocker: report the corresponding integration as `SKIPPED` and continue.

On success, report only verified identifiers and URLs: repository (`<owner>/<repo>`), commit SHA, PR URL, merge SHA, cleanup result, and verification command. Include issue/ticket state (or `SKIPPED` reason) when applicable.

---

## [MOPHEUS-ONLY] Mopheus CLI, Sandbox & Ticket Synchronization

Apply strictly when the repository's git remote (`origin` or `upstream`) points to `enmotech/mopheus` OR when a Mopheus ticket/task is explicitly referenced (`MOP-*` / `MOC-*` / `dev.mopheus.ai` URL / `$MOPHEUS_TICKET_ID` / `$MOPHEUS_AGENT_TASK_ID`):

### A. Mopheus Agent Task Sandbox Boundary (Overrides Stage 5)
- When `$MOPHEUS_AGENT_TASK_ID` is set or the repository is backed by a `.repos/<workspace-id>` shared bare cache, sibling task `workDir` directories are hidden by bubblewrap `--tmpfs` isolation and appear `prunable` in `git worktree list`.
- NEVER run `git worktree prune`, `git worktree remove`, or `mopheus repo worktree prune`, and NEVER attempt to fast-forward a shared default-branch worktree (the Mopheus Daemon manages and GCs task worktrees automatically).
- In Stage 5: delete the remote feature branch if merge left it behind, skip all local `<default-branch>` fast-forward and worktree cleanup steps, record `local_cleanup=SKIPPED (managed by Mopheus Daemon GC)`, and proceed directly to Ticket Sync below.

### B. Formal Mopheus CLI Boundary & Profile Resolution
Delivery updates durable records in `https://dev.mopheus.ai`. Never inherit disposable preview identities or execute unreleased repository CLI binaries.

- **Availability probe (positive evidence only)**: Tool shells are frequently non-login and non-interactive, so `~/.local/bin` is commonly absent from `PATH`. Always probe through a login shell:
  ```bash
  bash -lc 'command -v mopheus || command -v mop'
  ```
- `mopheus` and `mop` are accepted aliases of the same formally installed host binary. Prefer `mopheus` in documented commands.
- Reject any candidate whose resolved path (`readlink -f`) lies inside a repository checkout or `.worktrees/` directory; invoke the host-installed binary directly (e.g. `~/.local/bin/mopheus`) or stop and report the conflict.
- Confirm the binary works before concluding anything: `<cli> version`, then `profile list` and `auth status`.
- `profile list` and `auth status` are the only source of truth for profile and authentication state. Never infer profile existence from filesystem layout. Unset preview environment variables (`MOPHEUS_SERVER_URL`, `MOPHEUS_WORKSPACE_ID`, etc.).
- **Resolve the formal dev profile (`<dev-profile>`)**:
  1. **Check `MOPHEUS_DEV_PROFILE`**: If set (e.g. `export MOPHEUS_DEV_PROFILE=dev`), use its value as `<dev-profile>`.
  2. **Dynamic URL probe**: If unset, run `mopheus profile list -o json` and filter profiles where `serverUrl == "https://dev.mopheus.ai"`:
     - Prioritize profiles with `hasToken: true`.
     - When multiple authenticated profiles match, prioritize exact `dev` > name containing `dev` (e.g. `mop-dev`) > `default` > first matching profile.
     - If all matching profiles have `hasToken: false`, pick the best candidate and instruct the user to run `mopheus --profile <name> login`.
     - If no profile points to `https://dev.mopheus.ai`, **do NOT overwrite the user's `default` profile**. Halt and prompt the user to configure one:
       ```bash
       export MOPHEUS_DEV_PROFILE=dev
       mopheus profile create dev --server_url https://dev.mopheus.ai
       mopheus --profile dev login
       ```
  3. **Verify authentication**: Run `mopheus --profile <dev-profile> auth status` to ensure a valid token.
- Set `<target-connection-args>` to `--profile <dev-profile>` and pass `<target-connection-args> --workspace-id <id>` explicitly to every Mopheus command.
- **When Mopheus integration may be marked `SKIPPED`**: only with positive evidence — the probe ran, the selected binary answered, and `profile list` or `auth status` explicitly failed (missing profile, invalid token, unreachable server). An empty `command -v` from a non-login shell or a missing profile directory is never grounds for `SKIPPED`. A `SKIPPED` justified only by negative probes is a reporting defect and must be re-verified before publishing.

### C. Workspace & Ticket Lookup (Augments Stage 1)
1. Resolve the target workspace before ticket lookup: explicit workspace from ticket URL/prompt/task context first; next a workspace whose name or slug matches `<repo>`; next the formal `dev` workspace (`dev-space` on `https://dev.mopheus.ai`) when it contains a matching project or holds the explicit ticket ID. If none found, record `mopheus_ticket=SKIPPED` and continue. Stop on ambiguous candidates or unsafe CLI authentication/configuration.
2. Resolve the Mopheus ticket in order: explicit ticket ID/UUID, `MOPHEUS_TICKET_ID`, current task/branch/chat context, then `mopheus <target-connection-args> --workspace-id <id> repo links --repo <canonical-repo-url> --type git_issue --number <n>`. Do not create a ticket when lookup returns none.
   - **Cross-repo identity check**: If the resolved ticket already has structured repo links pointing to a different GitHub repository than `<owner>/<repo>`, STOP and report the mismatch.
3. Also check the ticket's structured links when resolving `github_issue`. If the issue exists with no linked ticket, record `mopheus_ticket=SKIPPED`. If a ticket exists with no issue, record `github_issue=SKIPPED` and continue with Mopheus PR sync, comment, and closure.

### D. Stage 6 — Synchronize and Close the Mopheus Ticket
Perform after the merge is verified whenever `mopheus_ticket` was resolved (even when `github_issue` is `SKIPPED`). Match the Mopheus ticket's language in comments. Do not mark the ticket Done on any blocker.

1. Add one completion comment matching the ticket's language (typically Chinese) with clickable Markdown links to the PR and merge commit (plus the GitHub issue link when `github_issue` was resolved); summarize delivered behavior and fresh verification evidence.
2. When `github_issue` was resolved, refresh and formally link the issue:
   ```bash
   mopheus <target-connection-args> --workspace-id <workspace-id> repo issue sync \
     --repo <canonical-repo-url> --ticket <id> --number <issue-number> --state closed
   ```
3. Refresh and formally link the merged PR:
   ```bash
   mopheus <target-connection-args> --workspace-id <workspace-id> repo pr sync \
     --repo <canonical-repo-url> --ticket <id> --number <pr-number> \
     --title "<pr-title>" --author "<author>" --base "<default-branch>" --head "<feature-branch>" \
     --additions <n> --deletions <n> --changed-files <n> --state closed --merged
   ```
4. **Unregistered-repository fallback**:
   - If `repo pr sync` (or `repo issue sync`) fails specifically because `<canonical-repo-url>` is not yet bound/registered in the target Mopheus workspace, record a warning (`repo_link_sync=WARNING (repository not registered in workspace; comment and closure completed)`) and continue to step 6 so the ticket is still commented and closed with clickable PR/commit links.
   - For any other error (auth, permission, network, invalid ticket), STOP without marking the ticket `done`.
5. When `repo pr sync` succeeded, read `mopheus <target-connection-args> --workspace-id <workspace-id> repo links --ticket <id>` and require the merged `git_pull_request` entry (plus `git_issue` when `github_issue` was resolved).
6. Set the ticket to `done` (if not already `done`) only after step 1 succeeded and steps 2–5 either succeeded or took the unregistered-repository warning fallback.
7. Re-read the ticket (and links when synced) to confirm `done` status and accurate URLs. Include issue, ticket, and link state (or any unregistered-repo `WARNING`), plus the exact command and exit code proving any `SKIPPED` record unreachable.

### E. Optional Mopheus Preview Harness Sync (Host Local Only)
When running on a local host (not in a Mopheus Agent Task sandbox) inside `enmotech/mopheus`, if a standing disposable preview harness worktree (`preview-test` or `.worktrees/preview-test`) exists, update it to `origin/<default-branch>` during Stage 5.
