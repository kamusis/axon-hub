# Mentions and resource links

Use complete Markdown mention links in ticket descriptions and comments. A bare `@Name` stays as plain text.

| Target | Markdown | Where to get the ID | Effect in a ticket comment |
| --- | --- | --- | --- |
| Workspace member | `[@Name](mention://member/<user-id>)` | `userId` from `mop workspace member list --output json --compact` | Can send an inbox notification to the member |
| Agent | `[@Name](mention://agent/<agent-id>)` | `id` from `mop agent list --output json --compact` | Can queue a run for the Agent |
| Team | `[@Name](mention://team/<team-id>)` | `id` from `mop team list --output json --compact` | Can queue a run for the team leader |
| Ticket | `[#<ticket-identifier>](mention://ticket/<ticket-uuid>)` | Ticket `id` or `MOPHEUS_TICKET_ID` for the current ticket | Links to the ticket |
| IT asset | `[#Name](mention://asset/<asset-id>)` | `id` from `mop asset list --output json --compact` | Links to the asset |

Copy the exact link when the Team Roster provides one. Otherwise, resolve the ID in the target workspace before posting. Member, Agent, team, and ticket IDs are UUIDs. For an asset, copy the ID returned by the CLI.

Use Agent and team mentions for explicit delegation. Use plain names when acknowledging or referring to previous work.

## Ticket links

Use the full mention syntax `[#<ticket-identifier>](mention://ticket/<ticket-uuid>)` in ticket descriptions and comments. `<ticket-identifier>` is the full short identifier in the form `<workspace-prefix>-<ticket-number>`. Keep `#` next to the identifier inside the brackets. A bare `#<number>` stays as plain text.

For the current ticket in an agent task, take `<ticket-uuid>` from `MOPHEUS_TICKET_ID`. Resolve the short identifier in this order.

1. Use `MOPHEUS_TICKET_SHORT_IDENTIFIER` if set.
2. If it is empty, join `MOPHEUS_TICKET_SHORT_IDENTIFIER_PREFIX` and `MOPHEUS_TICKET_NUMBER` with a hyphen.
3. If either component is missing, run `mop --workspace-id "$workspace_id" ticket get "$MOPHEUS_TICKET_ID" --output json --compact` and read `number` and `workspaceId`. Run `mop workspace get "$ticket_workspace_id" --output json --compact` with that `workspaceId` to get `identifierPrefix`. Join `identifierPrefix` and `number` with a hyphen.

For other tickets, use the lookup methods in [Querying Tickets](tickets.md#querying-tickets). Confirm the workspace and use the matching ticket's `id` as `<ticket-uuid>`. If the short identifier is unavailable, build it from the ticket's `number` and the workspace's `identifierPrefix` as in step 3.
