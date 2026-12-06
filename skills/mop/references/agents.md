# Agents, Teams & Skills

## Locating Execution Runs

1. **From a ticket**: Resolve the ticket UUID via [`tickets.md#querying-tickets`](tickets.md#querying-tickets), then list runs with `mop ticket runs "$ticket_id" --output json --compact`.
2. **From an agent name**: Resolve the agent UUID via `mop agent list --output json --compact`, then run `mop agent-task list --agent-id "$agent_id" --output json --compact` (supports `--page` and `--per-page`).
3. **Select the right run**: For "latest run", pick the most recent timestamp first and report its actual state (even if completed or still running). For "latest failure", filter failed runs first. Inspect the chosen task UUID:

```bash
mop agent-task get "$agent_task_id" --output json --compact
mop agent-task messages "$agent_task_id" --output json --compact
```

For full ticket-level transcript export to local files, run `mop ticket transcript "$ticket_id" --output-dir "$dir"`.

Report status, timestamps, and direct error evidence. Clearly distinguish observed error text from hypotheses. Only run `mop agent-task retry "$agent_task_id"` or `mop agent-task cancel "$agent_task_id"` when explicitly requested; check `mop agent-task retry --help` for `--resume`, `--fresh`, and `--prompt`.

## Managing Agents, Teams, Skills & Shortcuts

| Goal | Command |
| --- | --- |
| Inspect / create / update agent | `mop agent get "$agent_id" --output json --compact` / `mop agent create --instructions-file "$file"` / `mop agent update "$agent_id" --instructions-file "$file"` |
| Manage agent env vars | `mop agent env get "$agent_id" --output json --compact` / `mop agent env set "$agent_id" --env-file "$file"` (`set` replaces all existing vars; also supports `--env` / `--env-stdin`; remove a var by re-setting the full JSON map) |
| List / bind / unbind agent skills | `mop agent skills list "$agent_id"` / `mop agent skills add "$agent_id" --skill-id "$skill_id"` / `mop agent skills remove "$agent_id" "$skill_id"` |
| List / inspect / update teams | `mop team list --output json --compact` / `mop team get "$team_id"` / `mop team update "$team_id" --instructions-file "$file"` |
| Manage team members | `mop team member list "$team_id" --output json --compact` / `add` / `remove` / `promote` |
| List / inspect / export skills | `mop skill list --output json --compact` / `mop skill get "$skill_id"` / `mop skill export --all --output-dir "$dir"` |
| Import local skill directory | `mop skill import --path "$skill_dir"` (pass `--update` only when explicitly overwriting an existing skill) |
| List / run ticket shortcuts | `mop shortcut list --output json --compact` / `mop shortcut run "$shortcut" -t "$ticket_id"` |

Notes:
- For "my agents" or "my teams", resolve the current user UUID via `mop user profile get --output json --compact` and filter returned items by `ownerId == "$user_id"`.
- Before `mop skill import`, confirm the target workspace and verify `SKILL.md` in the source directory.
- See [`enums.md`](enums.md) for `agent_task` status codes (`1=deferred`, `10=queued`, `20=dispatched`, `30=running`, `40=completed`, `50=failed`, `60=cancelled`).
