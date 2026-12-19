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
- See [`enums.md`](enums.md) for `agent_task` status codes (`1=deferred`, `10=queued`, `20=dispatched`, `30=running`, `40=completed`, `50=failed`, `60=cancelled`) and [`json_conventions.md`](json_conventions.md) for pagination envelopes.

## Shared CLI Reference

### Agents, Tasks & Channels

<!-- cli-ref:begin:agents -->
- `mop agent list --output json` — List agents in the workspace.
- `mop agent transfer-owner --ids <id1,id2> --to <user-id> --output json` — Transfer ownership of selected agents to a workspace member.
- `mop agent set-runtime --ids <id1,id2> --runtime-id <runtime-id> --output json` — Bind selected agents to a target runtime.
- `mop agent update <id> --runtime-tag KEY=VALUE --fallback-on-failure=true|false --output json` — Configure declarative fallback tag selectors and zero-side-effect provider failure failover (returns `fallbackOnFailure` in JSON).
- When binding a managed model on `mop agent create` or `update`, use `--thinking-level <level>` for a specific level or `--thinking-level model-default` for the model's configured default. Omit the flag when setting the binding to let the CLI decide.
- `mop agent-task list --agent-id <agent-id> --output json` — List tasks for an agent (`{ tasks, page, perPage, total, totalPages, hasMore }`; see `enums.md` for non-contiguous `status` `1..60`).
- `mop agent-task retry <id> [--fresh] [--prompt X]` — An authorized human member can retry a failed or cancelled task (resumes previous session by default). `mop ticket rerun <agent-task-id>` uses a task ID from `ticket runs --full-id`.
- `mop agent-task note <id> [--note "..."] [--allow-retry true|false] [--clear]` — Set, update, or clear a resolution note on an agent task and optionally control manual retry (`--allow-retry false` disables retry).
- `mop channel bindings <installation-id> --output json` — Returns a raw JSON array with each bound user in `mopheusUserId`; pass that same ID to `channel send --user`.
- `mop channel send --session <id> --content-file <path>` / `mop channel send --installation <id> --user <mopheusUserId> --content-file <path>` — Submit an agent message for asynchronous delivery. Confirm receipt separately. JSON `message` may be `null` for a private send without a chat message record (normal async acceptance); `channelIngested` identifies inbound channel messages.
<!-- cli-ref:end:agents -->

### Teams

<!-- cli-ref:begin:teams -->
- `mop team list --output json` — List teams in the workspace.
- `mop team transfer-owner --ids <id1,id2> --to <user-id> --output json` — Transfer ownership of selected teams to a workspace member.
- `mop team get <id> --output json` — Get team details.
- `mop team create --name "DBA Team" --leader <agent-name-or-id> --output json` — Create a team. The leader is required and must be an agent.
- `mop team avatar <team-id> --file <path> [--output json]` — Upload an avatar image (JPEG, PNG, WebP, up to 5 MB) for a team.
- `mop team member list <team-id> --output json` — List team members.
- `mop team member add <team-id> --member-id <agent-or-member-id> --member-type 1 --output json` — Add an agent member. Use `--member-type 0` for a human workspace member.
  Team description/instructions do not add members. After creating a team, use `mop team member add` for every required member and verify with `mop team member list`.
<!-- cli-ref:end:teams -->

### Skills

<!-- cli-ref:begin:skills -->
- `mop skill list --output json` — List workspace skills (`{ skills, page, perPage, total, totalPages, hasMore }`).
- `mop skill get <skill-id> --output json` — Get a skill and its labels.
- `mop skill label list <skill-id> --output json` — List labels attached to a skill.
- `mop skill label add <skill-id> <label>` — Add a skill label by name or UUID.
- `mop skill label remove <skill-id> <label>` — Remove a skill label by name or UUID.
- `mop label list --target-type skill --output json` — List skill labels; use `--target-type ticket` for ticket labels. Skill and ticket labels use separate label types.
- `mop skill create --name <name> --content <text> [--description <text>] [--label <name>] [--config <json>]` — Create a skill; `--content` is required and `--label` can be repeated.
- `mop skill update <skill-id> [--name <name>] [--description <text>] [--content <text>] [--config <json>]` — Update a skill; `--config` replaces the full config object rather than merging it.
- `mop skill delete <skill-id> --yes` — Delete a skill.
- `mop skill import --url <url>` / `mop skill import --path <directory> [--update]` — Import skill packages; a local package contains `SKILL.md` with a `name:` frontmatter field (recursive scan up to 4 levels).
  With `--update`, a complete package replaces supporting files and removes paths absent from the source. A standalone `SKILL.md` preserves them.
  Local import checks for an exact skill name before writing. A failed lookup reports the API error for that skill.
- `mop skill export <skill-id>... --output-dir <dir>` / `mop skill export --all --output-dir <dir>` — Export workspace copy of selected or all skills, including `SKILL.md` and attached files.
- `mop skill files list <skill-id> --output json` — List stored files (JSON includes paths and contents).
- `mop skill files upsert <skill-id> --path <relative-path> --content-stdin` — Create or replace a workspace skill file at its relative path.
- `mop skill files delete <skill-id> <file-id> --yes` — Delete an attached file.

Imported packages may include up to 128 attached files, each at most 1 MB and 8 MB total. Assign skills to agents with `mop agent skills`; see the `mopheus-workspace-ops` skill for assignment details.
<!-- cli-ref:end:skills -->
