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
