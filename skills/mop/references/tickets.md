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
