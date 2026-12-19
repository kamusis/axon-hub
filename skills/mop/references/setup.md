# Setup, Auth & Workspaces

## Check Installation & Install CLI

Run `mop --version` (or `mopheus --version` if `mop` is unavailable). When neither binary is installed, confirm the target Mopheus `<server_url>` first, install the CLI using the priority order below, reopen the terminal if `PATH` was updated, and re-verify with `mop --version`.

### 1. Preferred: Install from the Target Private / Self-Hosted Instance

Always prefer installing directly from the target Mopheus instance so intranet/air-gapped hosts can reach the installer and the CLI version matches the server:

- **Linux & macOS** (always pass `--tools mopheus` to avoid installing extra tools by default; sets `server_url` on the default profile automatically):

```bash
curl -fsSL <server_url>/api/v1/install.sh | bash -s -- --tools mopheus
```

- **Windows PowerShell** (installs only `mopheus` by default; does **not** set `server_url` automatically—configure it before login below):

```powershell
irm <server_url>/api/v1/install.ps1 | iex
```

> **Private deployment note:** Do not set the server's `install_cli_online_url` system setting to a public OBS URL in private/intranet deployments; otherwise `/api/v1/install.sh` returns a `302` redirect to the public internet.

### 2. Fallback: Official Huawei Cloud OBS Online Installer

Use the public OBS installer only for official cloud deployments, or when the private instance does not serve `/api/v1/install.*` and public internet access is available:

- **Linux & macOS**:

```bash
curl -fsSL https://mopheus.obs.cn-north-4.myhuaweicloud.com/tools/install-cli-online.sh | bash -s -- --tools mopheus
```

- **Windows PowerShell**:

```powershell
irm https://mopheus.obs.cn-north-4.myhuaweicloud.com/tools/install-cli-online.ps1 | iex
```

## Upgrade CLI

When an installed CLI lacks a newer subcommand or flag, check `mop <cmd> --help` first and guide the user to upgrade:

```bash
mop upgrade                          # default: match configured profile server (/api/v1/tools/version.json), fallback to OBS
mop --profile <name> upgrade         # upgrade against a specific named profile server
mop upgrade --online                 # latest stable release directly from Huawei Cloud OBS
mop upgrade --dev                    # latest development build from Huawei Cloud OBS
mop upgrade --version <v>            # specific release version (e.g. v2.2.18)
mop upgrade --force                  # reinstall same version or allow downgrade
mop upgrade --manifest-url <url>     # custom version manifest URL
```

- With a configured profile server (or `--server-url`), `mop upgrade` checks `/api/v1/config` for the server version first (requires active authentication unless `--version <v>` is specified), prefers the matching asset from `<server_url>/api/v1/tools/`, and falls back to Huawei Cloud OBS only when unavailable.
- Equal or newer installed CLI versions are skipped unless `--force` is passed. `--online` and `--dev` are mutually exclusive.

## Select Profile, Configure Server URL & Authenticate

1. List configured profiles with `mop profile list --output json --compact` and inspect a specific profile with `mop profile show <name>`. Check `mop config show` and inspect whether `MOPHEUS_SERVER_URL` is overriding the server address. Read only needed fields and never echo full secrets or tokens.
2. If `MOPHEUS_PROFILE` is already set in the environment, honor it and omit `--profile`. If the effective server URL conflicts with the deployment requested by the user, report the conflict and ask the user to confirm the target profile. Never run `mop config set` or `mop login` without `--profile` when targeting a named environment—doing so corrupts the default profile.
3. **Configure server URL before first login** (required after Windows `install.ps1` installation, after public OBS installation without `--server-url`, or when setting up a named profile):

   ```bash
   mop config set server-url <server_url>                    # default profile
   mop --profile <name> config set server-url <server_url>   # named profile
   ```

   (`server_url` is also accepted as a compatible key alias.)

4. Verify the active connection with `mop auth status` (or `mop --profile <name> auth status`), adding `--output json` when a script or agent needs structured fields. From v2.2.21, the command writes status to stdout on exit 0. On failure it exits 1 and writes an error to stderr. With `--output json`, read the `code` and `error` fields from the stderr record.
5. **Authenticate** (agent tasks inside Mopheus runtimes use runtime-injected credentials; for personal CLI sessions, prefer RFC 8628 browser device authorization):
   - **Interactive browser device login (default, recommended)** — works with password/TOTP, email code, LDAP, and Feishu/Lark SSO without creating a PAT manually:

     ```bash
     mop login                          # default profile (opens browser on local desktop)
     mop --profile <name> login         # named profile
     mop login --no-browser             # print URL and code without auto-opening browser (SSH/CI auto-skips browser)
     ```

   - **Agent / headless two-step login** — use when running inside a short-lived tool call or remote session so the agent does not block waiting for browser approval (pass `--profile <name>` on both commands for named profiles):

     ```bash
     mop login --no-wait --output json  # returns userCode, verificationUri, verificationUriComplete, expiresAt
     # Present verificationUriComplete (and userCode) to the user; after browser approval:
     mop login --resume                 # completes polling and saves credentials to the same profile
     ```

   - **Fallback / compatibility login** — use if the server has not configured `app_url` for device authorization (server returns `503`) or when the user prefers manual credentials (add `--profile <name>` before `login` for named profiles; never echo raw tokens or passwords):

     ```bash
     mop login --token                  # interactive API token prompt (moc_...)
     mop login --email <email>          # email + password login (prompts for password/TOTP)
     ```

## Resolve Workspaces, Git Context & Resources

1. List accessible workspaces with `mop workspace list --output json --compact`. Match the user's target by name, slug, or UUID. If relying on the active workspace, verify it is still present in the accessible list.
2. When operating inside a Git repository without an explicit workspace argument, match the workspace (or project) against the repository name/slug. If missing or ambiguous, stop, show candidates (name + slug), and ask the user to select.
3. Pass `--workspace-id "$workspace_id"` explicitly on workspace commands (examples on other reference pages omit `--profile` and `--workspace-id` for brevity). Only run `mop workspace switch "$workspace_id"` when the user explicitly requests a persistent switch.
4. Useful identity and discovery commands:

```bash
mop --workspace-id "$workspace_id" workspace member list --output json --compact
mop user profile get --output json --compact
mop --workspace-id "$workspace_id" search "$query" --type ticket --output json --compact
```

`mop search --type` supports `ticket`, `agent_task`, `project`, and `memory`. When a resource lookup returns multiple candidates, present distinguishable identifiers; pass full UUIDs to downstream commands.
