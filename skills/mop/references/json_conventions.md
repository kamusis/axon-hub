<!-- Generated from server/pkg/prompt/command_references/json_conventions.md via `make sync-cli-docs`. Do not edit directly. -->

# Mopheus CLI JSON Output Conventions

Cross-command rules for parsing `--output json` payloads reliably. For single-command field details and exact flag contracts, run `mop <command> <subcommand> --help`.

## Errors and exit status

Check the exit status before parsing stdout. On failure, the CLI exits 1 and reports an error on stderr. With `--output json` or the Browser command’s `--json` flag, the error record has `success: false`, `data: null`, `code`, and `error`. Use `code` to handle a known failure. A batch command can report completed items on stdout before returning a failure for other items.

When a batch has multiple failures, the JSON error record also includes an `errors` array. Read each item's `code` and `error` for its cause and context. The top-level `code` is shared when all failures have the same code.

## 1. Top-Level Envelopes & Pagination

List commands use four distinct JSON envelope patterns. Check the pattern before writing parsers or `jq` expressions:

| Envelope Pattern | Top-Level JSON Shape | Commands & Array Key |
| :--- | :--- | :--- |
| **Raw JSON array** | `[ ... ]` | `project list`, `runtime list`, `ticket runs`, `ticket run-messages`, `channel bindings`, `usage daily`, `usage agent`, `usage top-tasks` |
| **Page-numbered object** | `{ "<key>": [...], "page": 1, "perPage": 20, "total": N, "totalPages": P, "hasMore": bool }` | `ticket list` (`tickets`), `agent-task list` (`tasks`), `skill list` (`skills`), `asset list` (`assets`), `attachment list` (`attachments`), `repo list` (`repos`), `job runs` (`runs`), `ssh list` (`hosts`), `inbox list` (`items`) |
| **Cursor-paginated object** | `{ "<key>": [...], "nextBefore": { "before": "<RFC3339Nano>", "beforeId": "<uuid>" }, "hasMore": bool }` | `ticket comment list` (`comments`), `chat message` (`messages`). Empty results return `[]`, never `null`. Pass `nextBefore.before` + `nextBefore.beforeId` to `--before` + `--before-id` when `hasMore` is `true`. |
| **Interval aggregate object** | `{ "workspaceId": "<uuid>", "from": "<RFC3339>", "to": "<RFC3339>", "data": { ... } }` | `usage ticket`, `usage chat`, `usage job`, `usage agent-task` |

## 2. `--compact` Null/Empty Stripping

- Passing `--output json --compact` strips `null` values, empty strings, and empty arrays/objects from the output.
- Missing keys under `--compact` mean "unset / empty", not an API failure or schema mismatch.

## 3. Enums & Companion `*Name` Fields

- Prefer `*Name` companion fields (`statusName`, `priorityName`, `assigneeTypeName`, `typeName`) over hand-decoding integer enum codes.
- See `enums.md` for all authoritative integer-to-name tables (including `priority` starting at `-1=low`, `assigneeType` skipping `2`, non-contiguous `agent_task.status`, and `job_run.status` `0..3`).

## 4. Usage Token & Time-Range Semantics

- **Total tokens formula**: `totalInputTokens + totalOutputTokens + totalCacheReadTokens + totalCacheWriteTokens` (cache read/write tokens are additive buckets, not subsets of `totalInputTokens`).
- **Cache hit ratio formula**: `totalCacheReadTokens / totalTokens` (when `totalTokens > 0`).
- **Nested model bucket naming**: `usage summary` uses `totalInputTokens` / `totalOutputTokens` at top level, while entries inside `byModel[*]` use `input` / `output` alongside `cacheReadTokens` / `cacheWriteTokens`.
- **Runtime daily task counts**: In `RuntimeUsageDailyResponse`, do NOT sum per-model `rows[].agentTaskCount` to get daily tasks; look up `dailyTaskCounts["YYYY-MM-DD"]`.
- **Time-range boundary differences**:
  - `usage ticket` / `chat` / `job` / `agent-task`: half-open `[from, to)` (start inclusive, end exclusive; date-only `YYYY-MM-DD` anchors at midnight UTC+08:00).
  - `usage summary` / `daily` / `agent` / `model` / `runtime` / `user` / `user-model` / `skill` / `top-tasks` / `insights` and `ticket list --from --to`: both bounds inclusive.
- **Agent-task source precedence**: In `usage agent-task`, `data.bySource` assigns each task to the first matching source in order `job` (including manual runs) > `chat` > `ticket` > `other`.

## 5. Ownership & Assignment Roles

- `ownerId`: human workspace member UUID only (agents and teams are forbidden as owners).
- `assigneeId` + `assigneeType` (`assigneeTypeName`): polymorphic (`0=member`, `1=agent`, `3=team`).
- `creatorId` + `creatorType` (`creatorTypeName`): creator (`0=member`, `1=agent`, `2=system`).
