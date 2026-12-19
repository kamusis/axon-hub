# Runtimes & Workspace Operations

| User Goal | Command Entry |
| --- | --- |
| Check workspace feature flags | `mop feature list --output json --compact` / `mop feature check "$feature_key"` |
| Inspect registered agent runtimes | `mop runtime list --output json --compact` |
| Check or manage local daemon | `mop daemon status` (`start` / `stop` / `restart` / `logs` / `disk-usage`) |
| Inspect or register providers | `mop provider list` / `mop provider register "$alias" "$type"` / `mop provider remove "$alias"` |
| Query workspace token usage | `mop usage summary --output json --compact` (`daily` / `agent` / `top-tasks` / `insights`) |
| Search, list, or store memories | `mop memory retrieve "$query" --output json --compact` / `mop memory list` / `mop memory store --type "$type" --content-file "$file"` |
| Manage IT assets & topology | `mop asset list --output json --compact` / `inspect` / `resolve` / `topology "$asset_id"` / `path` / `apply -f "$file"` / `export` / `diagram` |
| Run commands or upload over SSH | `mop ssh list` / `config` / `exec "$host" -- <cmd...>` / `exec "$host" --script "$file"` / `exec "$host" --script-stdin` / `upload "$host" "$local_file" "$remote_path"` |
| Run asset-backed DB / infra tools | `mop tool --help` (`jumpserver` / `mongosh` / `redis-cli`) |
| Manage workspace labels | `mop label list --output json --compact` / `get` / `create` / `update` / `delete` |
| Manage personal config files & env | `mop user config-file list` (`templates` / `upload` / `render` / `generate-ssh-key`) / `mop user env list` (`set` / `delete`) |
| Inspect resource revision history | `mop revision --help` (`list` / `get` / `diff` / `rollback` / `prune`) |
| List paired user browsers | `mop browser browsers` |

## Operational Guardrails

- **Daemon vs Runtime**: Distinguish the local machine's daemon process (`mop daemon ...`) from remote runtime records on the server (`mop runtime list`). Confirm the exact profile and host before running `daemon start`, `stop`, or `restart`.
- **Disabled Features & Permissions**: When a feature flag is disabled or the caller lacks permission, report the specific workspace and feature/permission clearly instead of retrying blindly.
- **External Side Effects**: Confirm the target asset, host, profile, and explicit user authorization before executing remote SSH commands, uploading files, running database tools (`mop tool`), operating paired browsers (`mop browser`), or overwriting configuration files.

## Shared CLI Reference

### Workspace Members & Transfer

<!-- cli-ref:begin:workspace_members -->
- `mop workspace member list [--include-departed] --output json` — List workspace members (active by default; pass `--include-departed` to include former members).
- `mop workspace member handover-summary <user-id> --output json` — Inspect transferable resources, 1v1 direct chats, and risk alerts for an active or departed workspace member.
- `mop workspace member handover <from-user-id> [--to <to-user-id>] [--scope <name>...] [--yes] --output json` — Atomically hand over a member's resources across scopes (omit `--to` only when `--scope` is strictly `direct_chat`; run `--help` for full filter flags).
<!-- cli-ref:end:workspace_members -->

<!-- cli-ref:begin:workspace_transfer -->
- `mop workspace update <id> [--name <str>] [--description <str>] [--context <str> | --context-file <path> | --context-stdin]` — Update workspace metadata or workspace instructions (pass `--context ""` to clear).
- `mop workspace export <path>` / `mop workspace import <path>` — Export or import workspace instructions (context), skills, agents, jobs, teams, and skill labels using a `.zip` archive (interoperable with Web UI) or a directory.
<!-- cli-ref:end:workspace_transfer -->

### Runtimes & Diagnostics

<!-- cli-ref:begin:runtimes -->
- `mop runtime list [--mine] [--device <name>] [--daemon-id <id>] [--provider <name>] [--tag KEY=VALUE] --output json` — List agent runtimes (raw JSON array with `tags` and `customTags`; see `enums.md` for `status` `0=offline..3=error`).
- `mop runtime get <id> --output json` — Get details for a single runtime (includes effective `tags` and `customTags`).
- `mop runtime update [<id>...] [--filter-tag KEY=VALUE] [--visibility <workspace|private>] [--enabled[=true|=false]] [--tag KEY=VALUE | --clear-tags]` — Update runtime visibility, activation state, or controlled custom tags (`--filter-tag` selects targets; `--tag` replaces `customTags`; workspace runtime tags require workspace Admin).
- `mop tag list --resource-type runtime --output json` / `mop tag get <id-or-key> --resource-type runtime --output json` — Inspect workspace controlled key-value tag definitions (writes via `mop tag create|update|delete` require a human workspace Owner/Admin; non-interactive `mop tag delete <id-or-key> --resource-type runtime --yes --output json` requires `--yes` or exits non-zero with `CONFIRMATION_REQUIRED`).
- `mop runtime access get <runtime-id> --output json` — Inspect runtime visibility, owner, and member/role access grants.
- `mop runtime access grant <runtime-id> --type <member|role> --grantee-id <uuid>` — Grant a member or role access to a private runtime.
- `mop runtime access revoke <runtime-id> <grant-id>` — Revoke a runtime access grant.
- `mop diag snapshot --output json` — Inspect your own sanitized task diagnostic summary, sandbox/cgroup status, and local daemon health over the control socket (do not read `~/.mopheus/`).
- `mop diag logs [--lines <N>] [--since <duration>] [--level <debug|info|warn|error>] --output json` — Read sanitized `daemon.log` lines strictly scoped to your current agent task (`--source systemd` and `mop diag bundle` are host-only and forbidden in tasks).
<!-- cli-ref:end:runtimes -->

### Usage Reports

<!-- cli-ref:begin:usage -->
Use `mop usage` for workspace reports. Pass `--output json` for exact counts and full IDs. The default table can abbreviate token counts and task IDs.

Run `mop schema usage` to list subcommands. Run `mop schema usage daily` to inspect flags under `inputSchema` and response fields under `outputSchema`. The response schema describes `--output json` without compact output.

## Choose a command

| Question | Command |
| --- | --- |
| How many tokens did the workspace use in the period? | `mop usage summary` |
| Which day used the most tokens or had the most failed tasks? | `mop usage daily` |
| Which individual tasks used the most tokens? | `mop usage top-tasks` |
| Which Agent, model, Runtime, or member accounted for the usage? | `mop usage agent`, `mop usage model`, `mop usage runtime`, or `mop usage user` |
| Which Agent and model combinations handled work for a given user? | `mop usage user-model` |
| How often were Skills invoked? | `mop usage skill` |
| Which Agents saw token surges or changes in efficiency? | `mop usage insights` |
| How many tickets, messages, Job triggers, or finished tasks were recorded? | `mop usage ticket`, `mop usage chat`, `mop usage job`, or `mop usage agent-task` |
| What are the current workspace totals? | `mop usage dashboard` |

## Set the date range

You can put `--from` and `--to` before or after the subcommand.

| Query | Date format and boundaries | December 1 through 7 |
| --- | --- | --- |
| Token and Skill reports | Use `YYYY-MM-DD`. Both dates are included. Pass both dates for a defined reporting period. `model`, `runtime`, `user`, `user-model`, and `skill` require both. | `--from 2026-12-01 --to 2026-12-07` |
| Activity counts | Pass both bounds as RFC3339 timestamps or `YYYY-MM-DD` dates. Date-only bounds mean midnight at UTC+08:00. The interval includes the start and excludes the end. | `--from 2026-12-01 --to 2026-12-08` |
| Current dashboard | Omit both date flags. | `mop usage dashboard --output json` |

## Token and task reports

For rows with the standard token fields, total tokens are `inputTokens + outputTokens + cacheReadTokens + cacheWriteTokens`. Durations are in milliseconds. See [JSON conventions](json_conventions.md) for the cache hit ratio formula.

### Workspace totals with `summary`

Use `mop usage summary --from 2026-12-01 --to 2026-12-07 --output json` for one object covering the period. Read `totalAgentTasks`, `completedAgentTasks`, `failedAgentTasks`, and `totalDurationMs` for task metrics. Sum `totalInputTokens`, `totalOutputTokens`, `totalCacheReadTokens`, and `totalCacheWriteTokens` for the workspace token total. Inside `byModel[]`, the input and output fields are `input` and `output`.

### Daily trend with `daily`

`mop usage daily` returns a raw array sorted by `date`. Days with no recorded usage can be absent. Each row has the four token fields plus `agentTaskCount`, `completedAgentTasks`, `failedAgentTasks`, and `totalDurationMs`. Compute the total for each row from the four token fields.

Show the daily total alongside cache reads and writes.

```sh
mop usage daily --from 2026-12-01 --to 2026-12-07 --output json |
	jq 'map({
	  date, agentTaskCount, cacheReadTokens, cacheWriteTokens,
	  totalTokens: (.inputTokens + .outputTokens + .cacheReadTokens + .cacheWriteTokens)
	})'
```

### Highest-consumption tasks with `top-tasks`

`mop usage top-tasks` returns a raw array sorted by `totalTokens` in descending order. Use `--limit` for 1 to 50 results, with 10 as the default. Add `--agent-id <uuid>` to rank tasks for one Agent. Omit it for a workspace-wide ranking.

Use `agentTaskId` as the task identifier. Each row includes `agentId`, `agentName`, `model`, the four token fields, `totalTokens`, `durationMs`, `status`, and `createdAt`. A row can also include `ticketId`, `ticketTitle`, and `originUserId`. The date range filters recorded usage. `createdAt` is the task creation time. The ranking measures token volume.

Show the ten highest-consumption tasks for one Agent. Set `AGENT_ID` to the Agent UUID. Inside an Agent task, use the value of `MOPHEUS_AGENT_ID` for the current Agent.

```sh
mop usage top-tasks --from 2026-12-01 --to 2026-12-07 \
	--agent-id "$AGENT_ID" --limit 10 --output json |
	jq 'map({agentTaskId, model, totalTokens, cacheReadTokens, cacheWriteTokens})'
```

### Other breakdowns

| Command | Filters and JSON result |
| --- | --- |
| `mop usage agent` | Array grouped by `agentId`. Read `agentName`, `agentTaskCount`, and the four token fields. |
| `mop usage model` | Object keyed by model name. Each model has `input`, `output`, cache token fields, and a `runtimes[]` breakdown. |
| `mop usage runtime` | Array grouped by `runtimeId` with `totalAgentTasks` and token totals. For the separate Runtime daily usage response, use `dailyTaskCounts[date]` to count tasks once across models. |
| `mop usage user` | Array grouped by originating `userId` with `agentTaskCount` and token totals. |
| `mop usage user-model` | Array grouped by `agentId` and `model` with `agentTaskCount` and `totalTokens`. Optionally pass `--user-id <uuid>` for the triggering user. |
| `mop usage skill` | Array of `{skillId, skillName, invocationCount}`. With `--daily`, returns workspace-wide `{date, invocationCount}` rows. |
| `mop usage insights` | Object with `surge` and `efficiency`. Either field can be null. Read `surge.totalTokens` for period consumption and `efficiency.currAvgTokens` and `efficiency.prevAvgTokens` for the per-task comparison. |

## Activity counts

These commands return `{workspaceId, from, to, data}`. Read the aggregates under `.data`.

| Command | Counts and filters |
| --- | --- |
| `mop usage ticket` | Counts tickets created in the interval by current status. Read `data.total` and `data.byStatus`. Optionally pass `--project-id <uuid>` and repeat `--assignee-type <member\|agent\|team>` for multiple types. |
| `mop usage chat` | Counts messages sent by workspace members in visible conversations. Read `data.byUser[]`, with `userId`, `userName`, and `messagesSent`. Sum `messagesSent` for the total. |
| `mop usage job` | Counts scheduled Job triggers. Read `data.byJob[]`, with `jobId`, `jobName`, and `triggerCount`. Sum `triggerCount` for the total. |
| `mop usage agent-task` | Counts completed and failed tasks by end time. Read `data.total`, `data.completed`, `data.failed`, and `data.bySource`. Each task counts under the first matching source in this order, starting with `job` (including manual runs), followed by `chat`, `ticket`, and `other`. The `agent_task` alias is also accepted. |

Count completed and failed tasks by source for December 1 through 7.

```sh
mop usage agent-task --from 2026-12-01 --to 2026-12-08 --output json |
	jq '.data | {completed, failed, bySource}'
```
<!-- cli-ref:end:usage -->

### Memory

<!-- cli-ref:begin:memory -->
- `mop ticket distill <ticket-uuid> --agent-id <agent-uuid> [--mode auto|general-only|specialty] [--specialty-skill-id <uuid>] [--force] --output json` — Dispatch a dedicated memory distillation task for a ticket (injects `mopheus-memory-distillation-core`, `mopheus-memory-distillation-general`, and mode-scoped specialty skills). When asked in a chat, ticket comment, or job to distill memories from ticket(s), always dispatch one task per ticket with this command using the ticket UUID and `--agent-id <agent-uuid>` by default (if unset or another agent is requested, resolve the UUID via `mop agent list --output json`) instead of distilling inline.
- `mop memory distillation-claim <ticket-id> [--force] [--mode auto|general_only|specialty]` — Dedicated distillation tasks only (`mopheus-memory-distillation-core` active): claim each target ticket before distilling it; `alreadyOwned` is safe to continue, `alreadyRunning` means skip, `alreadyCompleted` means this task already completed it.
- `mop memory store --type <type> --content "..." [--title "..."] [--context-tags JSON] [--asset-id X] [--profile-id X] [--project-id X] [--db-type X] [--ticket-id <id>]` — Store or reuse a durable memory (title <= 100 chars; use `--content-file <path>` for Markdown). Similar content can return an existing memory ID and original body, including with `--supersedes <id>`. Inspect JSON `storeOutcome` (`created`, `reused`, `supersession_not_applied`, `unknown`); use `memory update <id>` to edit in place.
- `mop memory mark-distilled <ticket-id> --yes` — Dedicated distillation tasks only: complete one claimed ticket's distillation result, remove its marked old source edges when forced, and release its claim. Stored memories remain if the task later fails.
  Allowed types:
  - `risk` (failure_scenario): bugs, tool incompatibilities, unexpected pitfalls (NEVER use 'fact' for these)
  - `resolution` (error_resolution): error messages and how to diagnose/fix them
  - `procedure` (success_playbook): verified multi-step operational steps/SOPs
  - `fact` (environment_fact): STRICTLY for long-lived static host/DB/infra specs (OS/DB version, mounts, hardware) of target managed assets. NEVER record incidents, bugs, external software release news, article topics, or deliverables as fact.
  - `correction` (human_correction): human feedback or overrides
  - `preference`: team/project conventions and architecture rules
  - `reference` (reference_doc): architecture references and official documentation
  - Prohibited: Task deliverables (articles, blogs, copy, summary/delivery reports, handoff docs) and external news must NEVER be stored as memory; distill only from execution steps and raw root-cause evidence.
- `mop memory retrieve <query> [--context-tags JSON] [--asset-id X] [--profile-id X] [--project-id X] [--db-type X] [--top-k N] --output json` — Ranked recall by 2–4 technical keywords or exact error codes with scope weighting. Global and exact results can have `similarity: 0`; inspect `matchType` and full content rather than filtering out zero similarity.
- `mop memory list [--type X] [--search X] [--context-tags JSON] [--page N] [--per-page N] --output json` — Browse paginated memories; use `retrieve` for ranked recall.
- `mop memory get <id> --output json` — Read the complete record (`--save[=PATH]` writes an OKF card).
- `mop memory update <id> [--title X] [--content "..."] [--content-file <path>] [--type X] [--context-tags JSON] [--enabled true|false]` — Edit in place while retaining its ID (`--content-file` replaces the full body).
- `mop memory export --dir <directory>` — Export OKF cards and a `MEMORY.md` index into a fresh directory.
- `mop memory delete <id> --yes` — Delete a memory.
<!-- cli-ref:end:memory -->

### IT Assets, SSH & Tools

<!-- cli-ref:begin:assets -->
- `mop asset list [--concept <name>] [--env <env>] [--status <status>] --output json` — List IT assets (`{ assets, page, perPage, total, totalPages, hasMore }`).
- `mop asset access [asset-id] [--query <asset-name>] [--operation-kind <N>] [--source <N>] [--page <N>] [--per-page <N>] --output json` lists asset usage under a workspace member session. Direct member CLI reports are unverified. A task appears once per asset.
- `mop asset inspect <id> --output json` — View asset details, attributes, and labels.
- `mop asset resolve <name-or-alias> --output json` — Resolve an asset by ID, exact name, or alias. Use an identifier without `/`. Use `:` as the separator in namespaced IDs.
- `mop asset topology <id> [--depth <N>] [--direction downstream|upstream|both] --output json` — Explore asset dependency graph.
- `mop asset diagram [--app <id>] [--env <env>] [--concept <name>] [-o json] [--render]` — Generate architecture diagram.
- `mop asset path --from <src> --to <target> [--max-depth <N>] --output json` — Trace shortest causal path between assets.
- `mop asset apply -f <file> [--credentials-file <file>]` — Apply assets and optional restricted-permission SSH credentials.
- `mop asset transfer-owner --ids <id1,id2> --to <user-id> --output json` — Transfer ownership of selected assets and credentials added by their previous owner.
- `mop asset credential add|update <asset-id> -f <file>` — Add or replace an SSH account from a protected credential file (external host credentials require a complete `ssh://user@host[:port]?key=<name>` reference matching the username).
- `mop asset credential list <asset-id> --output json` — List configured SSH account metadata including credential UUIDs (never prints decrypted secrets).
- `mop asset credential delete <credential-id>` — Preview the credential and its direct jump dependents for permanent deletion; after approval, repeat with `--yes` and every `--expected-dependent-id` printed in the preview.
- `mop asset credential import -f <file>` / `inventory` — Import multiple SSH accounts or inspect legacy SSH URI metadata without exposing passwords.
<!-- cli-ref:end:assets -->

<!-- cli-ref:begin:ssh -->
- `mop ssh list [--search <pattern>] [--user <user>] [--page <N>] [--per-page <N>] --output json` — List authorized SSH hosts from IT assets (`{ hosts, page, perPage, total, totalPages, hasMore }`; 100 per page by default).
- `mop ssh credential get <asset-id> --user <user> --output json` — Show non-sensitive SSH credential metadata only.
- `mop ssh policy show` / `mop ssh policy group list` — Inspect workspace SSH command policy and rule groups.
- `mop ssh policy group rule list <group>` / `add <group> --definition <file>` / `update|disable|delete --id <rule-id>` — Inspect or manage user SSH policy rules when explicitly authorized.
- `mop ssh policy test --include-workspace --command <text>` — Evaluate workspace rules locally without connecting to SSH (also accepts `--file`, `--script`, or `--source-file`).
- `mop ssh policy group add --name <name> --source <file>` — Import a rule group.
- `mop ssh exec <host-or-asset> [--user <user>] [--dry-run] [--script <local-file> | --script-stdin] [--stdin] [--remote-path <abs-dir>] [-- <cmd...>]` — Execute remote command or script (in Agent Tasks, `--stdin` / `--script-stdin` capped at 4 MiB; script files uploaded to `/tmp` by default, executed, then removed).
- `mop ssh upload <host-or-asset> <local-path> <remote-path> [--user <user>]` — Upload a file to an asset via SFTP.
- In Agent Tasks, `mop ssh exec --strict-host-key-checking=no` may continue with public-key authentication when the final target's SSH host key changed. Report the warning. Password accounts and changed jump host keys still stop execution. Use only when the user requests it; overrides `MOPHEUS_SSH_STRICT_HOST_KEY_CHECKING`.
- SSH exec, upload, and database tools run over SSH accept `--ssh-startup-timeout`, `--ssh-keepalive-interval`, and `--ssh-keepalive-count-max` (startup timeout starts after SSH authentication).
<!-- cli-ref:end:ssh -->

<!-- cli-ref:begin:tools -->
- `mop tool jumpserver list` / `get <asset-id> --user <user>` — Discover authorized SSH assets through the Daemon using the task initiator's JumpServer app. If a page exceeds the response limit, reduce `--per-page` or narrow the search.
- `mop tool jumpserver config show` — Read the effective app settings without Access Keys. Signed-in members can use `config set` with JSON on stdin to save settings to Mopheus.
- `mop tool jumpserver export --asset <uuid> --user <user> --group jumpserver --file assets.yaml` — Export an external authentication reference for `mop asset apply --file assets.yaml`; never stores Access Keys.
- Redis: pass a command or `--scan` after `--`, for example `mop tool redis-cli <asset-id> -- PING`.
- MongoDB: run a one-shot command, for example `mop tool mongosh <asset-id> -- --eval 'db.adminCommand({ping: 1})'`, or use `--file` after `--`. For SSH execution the script file must be on the execution host.
- Both tools use the configured database route. If supplied, `--execute-on` and `--ssh-user` must match that route. Both accept Database and DatabaseInstance targets, preserve configured Database entries, and use instance endpoints with own-or-parent credentials. See the asset skill reference for resolution rules.
- SwissQL: run `mop tool swissql exec <asset-id> 'SELECT 1'` or pass `--file <path>`. Pass the resolved `Database` or `DatabaseInstance` asset ID directly. A `Database` with its own credentials/bindings uses them directly; when it has none, Mopheus Server automatically routes to its sole `contains` child `DatabaseInstance` (recording that instance ID in audit) or returns candidate `DatabaseInstance` IDs when multiple exist so you can select one explicitly. The CLI checks access and resolves the connection through Mopheus Server, then routes SQL execution through the authenticated local Daemon proxy to SwissQL Core. The Daemon records asset-bound execution attempts. Omit `--server` in agent tasks. If the profile is missing, the local Daemon creates it from a saved password account when authorized. Managed profiles keep their ID when updated. Use `--profile-id` to select a binding when the asset has more than one.
- SwissQL backend settings are scoped to the active Mopheus profile. Run `mop tool swissql config show` to inspect the endpoint. Use `--loglevel debug` or `--logfile` for diagnostics. Operators set it with `mop tool swissql config set --server <url>`.
- Manage SwissQL-backed credentials in Mopheus Assets. The `connections` command group provides `get`, `list`, `test`, and `test-draft` via the local Daemon proxy. Configuration write commands (`drivers add/upload/reload`, `rules add/remove/enable/disable/reload`, `setup`, `config set`) are restricted to human operators.
<!-- cli-ref:end:tools -->

### Revisions & Browser

<!-- cli-ref:begin:revisions -->
- `mop revision list --type <agent|team|job|skill|project> --id <uuid> --output json` — List historical definition revisions.
- `mop revision get --type <type> --id <uuid> --version <v> --output json` — Get revision snapshot details.
- `mop revision diff --type <type> --id <uuid> --v1 <v1> --v2 <v2>` — Compare differences between two revisions.
- `mop revision rollback --type <type> --id <uuid> --version <v>` — Rollback asset definition to a historical revision.
- `mop revision prune [--type <type>] [--id <uuid>] [--keep <n>] [--keep-days <days>] [--dry-run]` — Prune historical revisions respecting the monotonic ratchet safety floor.
<!-- cli-ref:end:revisions -->

<!-- cli-ref:begin:browser -->
- `mop browser open <url> [--browser <id-or-label>]` — Open a URL in the requesting user's paired browser. Human CLI users can inspect connected devices with `mop browser browsers`; Agent Tasks must try `open` directly and ask the user for an exact ID or label only if the server reports that browser selection is required. Returns JSON with `sessionId`, `browserId`, `sessionStart`, and the BrowserSkill `navigation` result.
- `mop browser close <session-id>` — Close that session; always returns JSON.
- `mop browser session keep <session-id>` — Transfer an Agent Task session to its user so terminal cleanup leaves the page open. Use only when the user explicitly asks to keep the page; the user can then manage it from their own CLI, and other Agent Tasks cannot take it over.
- Browser operations use one command per RPC name with positional arguments and BrowserSkill flags, for example `mop browser click @e3 --session <session-id>` or `mop browser tab list --session <session-id>`. State-changing page actions automatically sync immediately before execution, attach the fresh context and observation, then sync afterward; inspect `cooperationSyncBefore` and `cooperationSync` in the JSON result. Screenshot and recording output paths are local to the CLI host. Remote browser upload/download are unsupported and fail locally without forwarding file paths.
Requires the user's BrowserSkill extension online. Report errors; do not retry or switch browsers. The connection is shared across that user's workspaces.

Use `--output-dir <dir>` with `browser record start` or `browser record stop` to select the local trace directory. Use `browser debug export --out <file>` to save the debug artifact. The `--json` flag selects structured command output and error records on commands that support it.
<!-- cli-ref:end:browser -->
