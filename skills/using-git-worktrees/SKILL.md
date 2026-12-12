---
name: using-git-worktrees
description: Create and switch to an isolated git worktree for feature development. Syncs local main with origin/main when a remote exists (or branches directly from local main in local-only repos), auto-defaults to .worktrees/ without prompting, verifies .gitignore isolation, and enforces no unprompted push/PR/merge.
---

# Using Git Worktrees

## Overview

Git worktrees create isolated workspaces sharing the same repository, allowing work on multiple branches simultaneously without switching.

**Core principle:** Synced `main` baseline + systematic directory selection + safety verification = reliable isolation.

## Scope

Apply `## [MOPHEUS-ONLY]` below **only** when running inside a Mopheus Agent Task (`$MOPHEUS_AGENT_TASK_ID` is set). For all host/local repositories, skip `## [MOPHEUS-ONLY]` completely.

## Directory Selection Process

Follow this priority order:

### 1. Check Existing Directories

```bash
# Check in priority order
ls -d .worktrees 2>/dev/null     # Preferred (hidden)
ls -d worktrees 2>/dev/null      # Alternative
```

**If found:** Use that directory. If both exist, `.worktrees` wins.

### 2. Check CLAUDE.md / AGENTS.md

```bash
grep -i "worktree.*director" CLAUDE.md AGENTS.md 2>/dev/null
```

**If preference specified:** Use it without asking.

### 3. Default Directly to `.worktrees/` (Non-Interactive)

If neither directory exists and neither `CLAUDE.md` nor `AGENTS.md` specifies a custom location:
- **Do NOT pause or prompt the user.**
- Default directly to project-local `.worktrees/` (aligned with `/go` unattended workflows), run the `.gitignore` safety verification below (adding and committing `.worktrees/` to `.gitignore` if missing), and proceed immediately.

## Safety Verification

### For Project-Local Directories (.worktrees or worktrees)

**MUST verify directory is ignored before creating worktree:**

```bash
# Check if directory is ignored (respects local, global, and system gitignore)
git check-ignore -q .worktrees 2>/dev/null || git check-ignore -q worktrees 2>/dev/null
```

**If NOT ignored:**

1. Add the worktree directory (`.worktrees/` or `worktrees/`) to `.gitignore`.
2. Commit the `.gitignore` update immediately.
3. Proceed with worktree creation.

**Why critical:** Prevents accidentally committing worktree contents to repository.

### For Global Directory (~/.config/superpowers/worktrees)

No .gitignore verification needed - outside project entirely.

## Creation Steps

### 1. Detect Project Name

```bash
project=$(basename "$(git rev-parse --show-toplevel)")
```

### 2. Sync Local `main` Branch (When `origin` Remote Exists)

**MUST keep `main` as the canonical base branch.** If an `origin` remote is configured, sync local `main` with `origin/main` (fast-forward only) before creating the worktree; if this is a **local-only repository with no `origin` remote**, skip the fetch cleanly without blocking and branch directly from local `main`:

```bash
# Sync local main with origin/main if origin remote exists; pass through for local-only repos
if git remote get-url origin >/dev/null 2>&1; then
  current_branch=$(git symbolic-ref --short -q HEAD)
  if [ "$current_branch" = "main" ]; then
    git fetch origin main
    git merge --ff-only origin/main
  else
    # Fast-forward local main ref directly without switching current checkout
    git fetch origin main:main
  fi
fi
```

**If `origin` exists and fast-forward fails** (e.g., local `main` has unpushed or diverged commits):
- **STOP** and report the divergence to the user before creating the worktree.

### 3. Create Worktree from `main`

```bash
# Determine full path
case $LOCATION in
  .worktrees|worktrees)
    path="$LOCATION/$BRANCH_NAME"
    ;;
  ~/.config/superpowers/worktrees/*)
    path="~/.config/superpowers/worktrees/$project/$BRANCH_NAME"
    ;;
esac

# Create worktree with new branch explicitly starting from synced local main
git worktree add "$path" -b "$BRANCH_NAME" main
cd "$path"
```

### 4. Link CodeGraph Index from Main (If Synced)

If the main worktree has an initialized and synced CodeGraph index, link its database into the new worktree:

```bash
main_worktree=$(git worktree list | head -n 1 | awk '{print $1}')
if [ -s "$main_worktree/.codegraph/codegraph.db" ]; then
  mkdir -p "$path/.codegraph"
  ln -sf "$main_worktree/.codegraph/codegraph.db" "$path/.codegraph/codegraph.db"
fi
```

**Why link the DB file instead of the folder:**
- Git tracks `.codegraph/.gitignore` in the repository, so `git worktree add` already checks out a `.codegraph/` directory.
- Running `ln -s` on an existing directory would either nest it (`.codegraph/.codegraph`) or deleting it would mark `.codegraph/.gitignore` as deleted in Git (`D .codegraph/.gitignore`), dirtying `git status`.
- Linking `codegraph.db` directly inside `.codegraph/` leaves Git status 100% clean and gives instant AST intelligence without slow re-indexing or duplicating ~300MB disk usage.

### 5. Stop at Git Isolation

Creating a worktree ends after `git worktree add`, linking pre-existing index files (`.codegraph`), and changing into the new directory. Do not automatically install dependencies, build code, run tests, create environment files, start containers or services, create databases, or run migrations.

Treat every environment preparation or verification command as a separate task action. Run it only when the user's request requires it, after inspecting what the command does and confirming that its mutations stay within the authorized scope.

### 6. Report Location

```
Worktree ready at <full-path>
Branch: <branch-name> (based on main @ <short-sha>)
CodeGraph: linked from main (.codegraph ready) / not initialized
```

### 7. Delivery Boundaries (No Unauthorized Push / PR / Merge)

Developing code in a dedicated worktree typically indicates non-trivial or substantial feature work. Never push to remote, create a pull request, or merge a pull request automatically upon finishing code implementation.

When working inside a worktree:
- **Local commits inside the isolated feature worktree ARE permitted** when driven by development workflows such as `/go` and `tdd` (e.g., Sequence-Verifiable-Units: `Commit RED` then `Commit GREEN` for bug fixes, or clean atomic feature commits on the feature branch).
- Completing code implementation, local feature-branch commits, and automated tests only marks development completion inside the isolated workspace.
- **STOP and report to the user** for manual verification, UX review, and testing in the preview environment.
- Do NOT perform `git push`, PR creation, or PR merge unless the user explicitly requests or authorizes it.

## Quick Reference

| Situation | Action |
|-----------|--------|
| `.worktrees/` exists | Use it (verify ignored) |
| `worktrees/` exists | Use it (verify ignored) |
| Both exist | Use `.worktrees/` |
| Neither exists | Check CLAUDE.md/AGENTS.md → default directly to `.worktrees/` (no prompt) |
| Directory not ignored | Add to .gitignore + commit |
| Before `git worktree add` | If `origin` exists, sync local `main` with `origin/main` (fast-forward only); if local-only repo without `origin`, skip fetch and use local `main` |
| Creating worktree | Always branch explicitly from `main`: `git worktree add "$path" -b "$BRANCH_NAME" main` |
| Main .codegraph synced | Link codegraph.db into new worktree: `mkdir -p "$path/.codegraph" && ln -sf "$main_worktree/.codegraph/codegraph.db" "$path/.codegraph/codegraph.db"` |
| Worktree created | Report path, branch, base commit, and CodeGraph status; stop |

## Common Mistakes

### Branching from stale `main` or arbitrary `HEAD`

- **Problem:** Omitting `<start-point>` in `git worktree add "$path" -b "$BRANCH_NAME"` branches from the current checkout's `HEAD` (which may be an unmerged feature branch or an outdated `main`), causing unintended commits or merge conflicts.
- **Fix:** Always sync local `main` with `origin/main` (when `origin` exists) first and pass `main` explicitly as the start point.

### Skipping ignore verification

- **Problem:** Worktree contents get tracked, pollute git status
- **Fix:** Always use `git check-ignore` before creating project-local worktree

### Pausing interactively when `.worktrees/` is absent

- **Problem:** Blocking an unattended workflow (`/go`) by asking where to place the worktree when no custom preference is configured
- **Fix:** Follow priority: existing > CLAUDE.md/AGENTS.md > default directly to `.worktrees/` (auto-adding to `.gitignore` if needed)

### Expanding into environment setup

- **Problem:** Worktree creation unexpectedly installs dependencies or mutates services and databases
- **Fix:** Stop after Git isolation; inspect and authorize setup commands separately

## Example Workflow

```
You: I'm using the using-git-worktrees skill to set up an isolated workspace.

[Check .worktrees/ - exists]
[Verify ignored - git check-ignore confirms .worktrees/ is ignored]
[Sync main - git fetch origin main && fast-forward local main (skipped if no origin remote)]
[Create worktree: git worktree add .worktrees/auth -b feature/auth main]

Worktree ready at /Users/jesse/myproject/.worktrees/auth
Branch: feature/auth (based on main @ a1b2c3d)
```

## Red Flags

**Never:**
- Create a worktree without first syncing local `main` with `origin/main` when an `origin` remote is configured
- Run `git worktree add "$path" -b "$BRANCH_NAME"` without explicitly specifying `main` as the start point
- Create worktree without verifying it's ignored (project-local)
- Skip CLAUDE.md / AGENTS.md check
- Run dependency installation, builds, tests, containers, services, database operations, or migrations as part of worktree creation
- Push to remote, create a PR, or merge a PR automatically after code completion without explicit user instruction and manual verification approval (local feature-branch commits such as `/go` RED/GREEN commits inside the isolated worktree are allowed; pushing/PR/merging requires explicit authorization)

**Always:**
- Sync local `main` with `origin/main` (fast-forward only) when `origin` exists; allow local-only repositories without `origin` to branch directly from local `main`
- Explicitly branch the new worktree from `main` (`git worktree add "$path" -b "$BRANCH_NAME" main`)
- Probe main worktree for synced `.codegraph/codegraph.db` and link into the new worktree
- Follow directory priority: existing > CLAUDE.md/AGENTS.md > default directly to `.worktrees/` (non-interactive)
- Verify directory is ignored for project-local
- Stop after creating the worktree and report its path, branch, and base commit
- Evaluate any later setup or verification command as a separate, scoped action
- Require explicit user review and instruction before any `git push`, PR creation, or PR merge actions

## Integration

**Called by:**
- **brainstorming** (Phase 4) - REQUIRED when design is approved and implementation follows
- Any skill needing isolated workspace

**Pairs with:**
- **finishing-a-development-branch** - REQUIRED for cleanup after work complete
- **executing-plans** - Work happens in this worktree

---

## [MOPHEUS-ONLY] Mopheus Agent Task Sandbox Boundary

When running inside a Mopheus Agent Task (`$MOPHEUS_AGENT_TASK_ID` is set):
- **Prefer runtime-isolated checkout / `mopheus repo checkout`**: If the task runtime has already provisioned an isolated `workDir` or if the repository is registered in Mopheus, prefer using the current task `workDir` or `mopheus repo checkout --repo <repo-url>` (which creates a task-scoped worktree backed by the shared bare cache `~/.mopheus/workspace/.repos/<workspace-id>/<repo>.git`) instead of creating nested `.worktrees/` inside a task sandbox.
- **Strictly Forbidden in Task Sandboxes**: Because bubblewrap (`bwrap`) hides sibling task `workDir` directories via `--tmpfs`, `git worktree list` inside a task sandbox will falsely report active sibling worktrees as `prunable`. **NEVER** run `git worktree prune`, `git worktree remove`, or `mopheus repo worktree prune` against a shared `.repos/<workspace-id>` bare repository or another task's `workDir`. The Mopheus Daemon automatically manages and GCs task worktrees after tasks reach terminal states.
