# Messaging, Inbox & Attachments

| User Goal | Command |
| --- | --- |
| List unread inbox notifications | `mop inbox list --unread --output json --compact` |
| List or bulk-manage filtered inbox notifications | `mop inbox list/read-all/archive-all/archive-all-read/unarchive-all/delete-all [--lifecycle inbox\|snoozed\|archived] [--category <cat>] [--exclude] [--read-state all\|read\|unread] [--actor <key>] [--received-after <rfc3339>]` |
| List chat sessions | `mop chat list --output json --compact` |
| Read messages in a chat session | `mop chat message "$session_id" --output json --compact` |
| List channel installations & sessions | `mop channel list --output json --compact` and `mop channel chat "$installation_id" --output json --compact` |
| List users bound to a channel installation | `mop channel bindings "$installation_id" --output json --compact` |
| List ticket attachments | `mop attachment list --ticket "$ticket_id" --output json --compact` |
| Inspect attachment metadata | `mop attachment get "$attachment_id" --output json --compact` |
| Inspect active references to an attachment | `mop attachment references "$attachment_id" --output json --compact` |
| Upload a workspace or standalone ticket attachment | `mop attachment upload "$file_path" [--ticket "$ticket_id"] [--output json]` |
| Detach a standalone sidebar attachment from a ticket | `mop ticket attachment remove "$ticket_id" "$attachment_id"` |
| Delete an attachment (fails on 409 if still referenced unless `--force`) | `mop attachment delete "$attachment_id" [--force] --yes` |
| Download an attachment | `mop attachment download "$attachment_id" --output-dir "$output_dir"` |

## Operational Guardrails

- **Attachments**: Inspect `mop attachment references "$attachment_id"` before deleting a file. Prefer `mop ticket attachment remove "$ticket_id" "$attachment_id"` when the user only wants to unlink a standalone attachment from a ticket sidebar without deleting the file; pass `--force` to `mop attachment delete` only when the user explicitly confirms breaking active references.

- **Inbox**: Listing notifications must not alter read state. Only run `mop inbox read "$notification_id"`, `mop inbox read-all`, or `mop inbox archive "$notification_id"` when explicitly requested.
- **External Channels**: Before sending outbound messages, verify the target installation, session, or bound user against live `channel list` / `channel chat` / `channel bindings` output.
  - `mop channel send`: pass `--session "$session_id"` for an existing chat session, or `--installation "$installation_id" --user "$user_id"` for a bound private recipient; use `--content-file` or `--content-stdin` for multi-line bodies.
  - Inside an agent task bound to an external channel, inspect `mop chat history --help`, `mop chat thread --help`, and `mop chat send-channel --help`.
- **SMTP Email**: Check `mop email config --help` and `mop email send --help`. Use `--body-file` for HTML or long bodies, and pass `--local` only when the user explicitly chooses local profile SMTP over workspace SMTP. Verify recipients, subject, body, and attachments before sending; if delivery status is ambiguous after a timeout, verify before retrying.

## Shared CLI Reference

### Attachments

<!-- cli-ref:begin:attachments -->
- `mop attachment list [--ticket <id>] [--task <id>] [--session <id>] [--source ticket|chat] [--type <ext|cat>] [--search <str>] --output json` — List attachments for the relevant ticket, task, or chat session (`{ attachments, page, perPage, total, totalPages, hasMore }`). Supply `--ticket`, `--task`, or `--session` with the exact ID. `--task` matches the task ID on attachment records.
- `mop attachment get <id> --output json` — Read a known attachment ID, including `filename`, `sizeBytes`, `markdownUrl`, and `canDelete`.
- `mop attachment references <id> --output json` — Inspect active ticket, comment, and chat references pointing to an attachment; `hiddenCount > 0` indicates active references invisible to the caller that still block deletion (409).
- `mop attachment upload <file> [--ticket <id>] [--output markdown|json]` — Upload a workspace attachment (max 100 MiB). Pass `--ticket` to register a standalone sidebar attachment reference on that ticket; prints a `file[name](url)` snippet by default.
- `mop ticket attachment remove <ticket-id> <attachment-id>` — Detach a standalone sidebar attachment reference from a ticket without deleting the file.
- `mop attachment delete <id> [--force] [--yes]` — Delete an attachment file. Active references block deletion with 409 conflict unless `--force` is passed.
- `mop attachment chat-upload <file>` — (Chat mode) Upload a file for the assistant reply (max 100 MiB). Paste the exact printed reference into your reply only when you want the uploaded file shown; the server binds the upload to your current task automatically. Ticket or comment scope is rejected; use `mop ticket ... --attachment` there.
<!-- cli-ref:end:attachments -->

### Chat History

<!-- cli-ref:begin:chat -->
- `mop chat message [--recent N] --output json` — Read persisted messages in the chat session (`{ messages, nextBefore: { before, beforeId }, hasMore }`; `messages` is `[]` when empty). In Agent Tasks, the session ID is loaded from the task environment; use this when the provider's local session cache is unavailable or incomplete, or when a fresh session needs prior Mopheus context.
<!-- cli-ref:end:chat -->
