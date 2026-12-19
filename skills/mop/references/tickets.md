# Tickets, Projects & Repositories

## Querying Tickets

- Given a ticket UUID: `mop ticket get "$ticket_id" --output json --compact`.
- Given only a ticket number: run `mop search "$ticket_number" --type ticket --output json --compact`, then confirm the workspace and ticket number from the result.
- Filter list queries with `mop ticket list --output json --compact`, supporting `--search`, `--status` (comma-separated), `--priority`, `--assignee-id`, `--owner-id`, `--project`, `--page`, and `--limit`.
- For "assigned to me", "owned by me", or "created by me", resolve the current user UUID via `mop user profile get --output json --compact`:
  - Assigned to me: `--assignee-id "$user_id"`
  - Owned by me (human responsible member): `--owner-id "$user_id"`
  - Created by me: filter returned items where `creatorId == "$user_id"`

Example—list active uncompleted tickets assigned to the current user:

```bash
mop --workspace-id "$workspace_id" ticket list \
  --assignee-id "$user_id" \
  --status backlog,todo,in_progress,in_review,blocked \
  --output json --compact
```

For mention syntax and ticket short identifiers, see [Mentions and resource links](mentions.md).

## Creating & Updating Tickets

Use native `--*-file` or `--*-stdin` flags for multi-line descriptions and comments.

| Action | Command |
| --- | --- |
| Create ticket | `mop ticket create --title "$title" --description-file "$desc_file" --output json --compact` |
| Change status | `mop ticket status "$ticket_id" "$status"` (add `--cascade-subtickets` when cascading terminal status) |
| Assign member / agent / team | `mop ticket assign "$ticket_id" --user-id "$member_id"` (use `--agent-id`, `--team-id`, or `--clear-assignee`) |
| Update fields / owner / labels | `mop ticket update "$ticket_id" [--priority "$p"] [--label "$l"] [--owner-id "$member_id" \| --clear-owner]` |
| Bulk update tickets | `mop ticket batch-update --ids "$id1,$id2" [--owner-id "$member_id"] [--clear-owner] [--clear-assignee]` |
| List recent comments | `mop ticket comment list "$ticket_id" --recent 10 --output json --compact` |
| Add comment | `mop ticket comment add "$ticket_id" --content-file "$comment_file" --output json --compact` |
| Re-run a task / grill / export transcript | `mop ticket rerun "$agent_task_id"` / `mop ticket grill "$ticket_id"` / `mop ticket transcript "$ticket_id" --output-dir "$dir"` |

Key rules:
- **Owner vs Assignee**: `--owner-id` accepts only human workspace members; agents and teams are rejected. Assigning a ticket to an agent or team may enqueue an execution task.
- **Timeout Idempotency**: If `ticket comment add` times out or disconnects, inspect `mop ticket comment list "$ticket_id" --recent 10 --output json --compact` (or `--since "$rfc3339_ts"`) and check author, body, and timestamp before retrying.
- **Interactive Decision Widgets**: Before embedding a ` ```widget ` block via `--content-stdin` or `--description-stdin`, verify `mop feature check widget` and follow [`ticket_widgets.md`](ticket_widgets.md).
- **Status/Priority Enums & Runs**: See [`enums.md`](enums.md) for integer mappings (`priority` starts at `-1=low`) and [`agents.md#locating-execution-runs`](agents.md#locating-execution-runs) for task diagnostics.

## Projects & Repositories

```bash
mop project list --output json --compact
mop project get "$project_id" --output json --compact
mop repo list --output json --compact
mop repo links --ticket "$ticket_id" --output json --compact
```

For repository checkouts, worktrees, and GitHub/GitLab issue or PR syncing, verify flags with `mop repo checkout --help`, `mop repo worktree --help`, `mop repo issue sync --help`, and `mop repo pr sync --help`.

## Shared CLI Reference

### Tickets

<!-- cli-ref:begin:tickets -->
- `mop ticket get <id> --output json` — Get full ticket details (`ownerId` is human member only; `assigneeId` pairs with `assigneeType`/`assigneeTypeName`; check `dependencyBlocked`).
- `mop ticket list [--search <query>] [--status <csv>] [--from <start> --to <end>] [--undistilled] --output json` — List/filter tickets (`--from`/`--to` bounds are inclusive; returns `{ tickets, page, perPage, total, totalPages, hasMore }`). For all filters, run `mop ticket list --help`.
- `mop ticket runs <ticket-id> --output json` — List agent task runs for a ticket (raw JSON array; see `enums.md` for `agent_task.status`).
- `mop ticket run-messages <agent-task-id> --output json` — List execution messages for one run (raw JSON array).
- `mop ticket create --title "..." --description-stdin` — Create a ticket. For scheduled activation, add `--status backlog`, Agent/Team assignee, and `--activate-at <RFC3339>` (>= 1m future). Run `mop ticket create --help` for full flags.
- `mop ticket update <id> [--title X] [--description-stdin] [--status X] [--cascade-subtickets]` — Update fields; run `--help` for owner, assignee, project, due date, parent, or attachments.
- `mop ticket status <id> <status> [--cascade-subtickets]` — Set status: `backlog`, `todo`, `in_progress`, `in_review`, `done`, `blocked`, `cancelled`, `archived`.
- `mop ticket assign <id> [--agent-id <uuid> | --user-id <uuid> | --team-id <uuid> | --clear-assignee]` — Assign a ticket or clear its assignee.
- `mop ticket delete <id> [--yes]` — Delete a ticket permanently.
- *JSON & enums*: Ticket `priority` starts at `-1=low` (`0=normal, 1=high, 2=urgent`); prefer `*Name` companion fields. See `enums.md` and `json_conventions.md`.
<!-- cli-ref:end:tickets -->

### Comments & Metadata

<!-- cli-ref:begin:comments -->
- `mop ticket comment list <id> [--recent N | --thread <comment-id> --tail N] --output json` — List comments. Returns `{ comments, nextBefore: { before, beforeId }, hasMore }` (`comments` is `[]` when empty); page older items with `--before` and `--before-id`.
- `mop ticket comment add <id> [--parent <comment-id>] [--attachment <path>...] --content-stdin` — Post a comment (repeat `--attachment` for files). Run `mop ticket comment add --help` for full options.
- `mop ticket comment retract <comment-id>` — Retract own comments from historical tasks; originals remain for audit, hidden from Agent context.
<!-- cli-ref:end:comments -->

<!-- cli-ref:begin:metadata -->
- `mop ticket metadata list <ticket-id> --output json` — List every metadata key pinned to a ticket. Empty `{}` is normal.
- `mop ticket metadata set <ticket-id> --key <k> --value <v> [--type string|number|bool]` — Pin (or overwrite) a single metadata key.
- `mop ticket metadata delete <ticket-id> --key <k>` — Remove a metadata key.
<!-- cli-ref:end:metadata -->

### Projects & Repositories

<!-- cli-ref:begin:projects -->
- `mop project list --output json` — List projects in the workspace (raw JSON array).
- `mop project create <name> [--description <desc>] [--repo-ids <uuid1,uuid2>] --output json` — Create a new project with optional repository associations.
- `mop project transfer-owner --ids <id1,id2> --to <user-id> --output json` — Transfer ownership of selected projects to a workspace member.
<!-- cli-ref:end:projects -->

<!-- cli-ref:begin:repositories -->
- `mop repo list --output json` — List registered repos in this workspace (`{ repos, page, perPage, total, totalPages, hasMore }`).
- `mop repo checkout <url> [--ref <branch|tag|commit>] [--branch <name>] [--force] --output json` — Create or refresh a task-local worktree from a registered repo. Use this instead of hard-coded local paths or `git worktree add`. Existing worktrees with local changes or unpushed commits are protected; use `--force` only to discard them. `--branch` overrides the auto-generated branch name. JSON output includes `path` and `branchName`.
- `mop repo add <url> [url...] [--project-id <uuid> ...] [--workspace-visible] [--token <read-only-pat>] --output json` — Register git repositories with project relations and optional workspace-wide visibility.
- `mop repo remove <url> [url...] [--output json]` — Remove registered repositories. JSON stdout lists completed removals as objects with a `url` field.
- `mop repo pr list --repo <url> --output json` / `pr sync --repo <url> --number <n> [--state open|closed] [--ticket <id>]` — List or sync pull requests.
- `mop repo issue list --repo <url> --output json` / `issue sync --repo <url> --number <n> [--state open|closed] [--ticket <id>]` — List or sync issues.
- `mop repo link --ticket <ticket-id> --entity-type <git_pull_request|git_issue> --entity <entity-uuid>` / `unlink` — Link or unlink a synced PR/Issue entity UUID to a ticket.
- `mop repo links --ticket <ticket-id> --output json` — List linked entities (PR/Issue) for a ticket.
<!-- cli-ref:end:repositories -->
