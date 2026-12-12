<!-- Generated from server/pkg/prompt/command_references/enums.md via `make sync-cli-docs`. Do not edit directly. -->

# Mopheus Enums & Model Attributes Reference

Authoritative mapping of integer enums, string values, companion `*Name` fields, and CLI representations across Mopheus entities.

In Mopheus, database entities store status and type attributes as compact integer values (`INT`). API responses, WebSockets, and event trigger payloads enrich enum fields with self-describing companion `*Name` fields (`statusName`, `priorityName`, `assigneeTypeName`, `typeName`, etc.). Prefer reading `*Name` fields when available rather than hand-decoding integers.

---

## 1. Tickets

### Ticket Status (`ticket.status` / `statusName`)

CLI commands accept lowercase string names (e.g. `mop ticket status <id> in_progress`). JSON payloads return both the integer value and `statusName`.

| Integer | Status Key / String | Display Name | Meaning & Lifecycle Stage |
| :---: | :--- | :--- | :--- |
| `0` | `backlog` | Backlog | Planned for future work; supports scheduled activation (`activateAt`) |
| `1` | `todo` | To Do | Queued and ready to be worked on |
| `2` | `in_progress` | In Progress | Active work currently underway |
| `3` | `in_review` | In Review | Under peer review, automated testing, or QA |
| `4` | `done` | Done | Successfully completed and closed |
| `5` | `blocked` | Blocked | Paused waiting on external dependency or blocker |
| `6` | `cancelled` | Cancelled | Abandoned or rejected without completion |
| `7` | `archived` | Archived | Historical record removed from active views |

**Uncompleted filter**: Statuses `0, 1, 2, 3, 5` are uncompleted (`--status backlog,todo,in_progress,in_review,blocked`).

### Ticket Priority (`ticket.priority` / `priorityName`)

CLI commands accept string names: `low`, `normal`, `high`, `urgent`.

| Integer | Priority Key | Display Name | Meaning |
| :---: | :--- | :--- | :--- |
| `-1` | `low` | Low | Low-urgency, cosmetic, or housekeeping items |
| `0` | `normal` | Normal | Default baseline priority for general tasks |
| `1` | `high` | High | Elevated priority, next up in iteration cycle |
| `2` | `urgent` | Urgent | P0/Critical blocker requiring immediate triage |

> [!WARNING]
> Ticket priority uses `-1` for `low` and `0` for `normal`. Never assume 0-indexed positive numbers (`0=low, 1=normal, 2=high, 3=urgent` is incorrect).

### Actor / Assignee Type (`assigneeType`, `creatorType`, `authorType`)

Polymorphic entity identifier for ticket assignees, creators, comment authors, and task requesters.

| Integer | Type Key | Companion Field | Description |
| :---: | :--- | :--- | :--- |
| `0` | `member` | `assigneeTypeName: "member"` | Human workspace member |
| `1` | `agent` | `assigneeTypeName: "agent"` | Autonomous AI agent |
| `2` | `system` | `creatorTypeName: "system"` | System automation / backend daemon (creator only) |
| `3` | `team` | `assigneeTypeName: "team"` | Multi-agent collaborative team (assignee only) |

---

## 2. Comments

### Comment Type (`comment.type` / `typeName`)

| Integer | Type Key | Description |
| :---: | :--- | :--- |
| `0` | `regular` | Standard user or agent markdown discussion comment |
| `1` | `status_change` | Automated record created when ticket status changes |
| `2` | `progress_update` | Milestone or progress report submitted by agent or member |
| `3` | `system` | System diagnostic, dispatch notification, or grill evaluation |
| `4` | `widget_event` | Interactive decision widget response event |

### Ticket Context Fields in Comment Events

Event payloads and comment webhooks include ticket context fields:
- `ticketStatus` (`int`) and `ticketStatusName` (`string`)
- `ticketPriority` (`int`) and `ticketPriorityName` (`string`)
- `authorType` (`int`: `0`=member, `1`=agent) and `authorTypeName` (`string`)

---

## 3. Agent Tasks

### Task Status (`agent_task.status` / `statusName`)

| Integer | Status Key | Description |
| :---: | :--- | :--- |
| `1` | `deferred` | Task registered and deferred until activation or trigger |
| `10` | `queued` | Queued in broker waiting for an available runtime |
| `20` | `dispatched` | Dispatched to a worker node / daemon runtime |
| `30` | `running` | Currently executing tool calls and reasoning in runtime |
| `40` | `completed` | Successfully completed; result output available |
| `50` | `failed` | Terminated with error; inspect `failureReason` |
| `60` | `cancelled` | Manually cancelled by user or watchdog |

### Task Priority (`agent_task.priority` / `priorityName`)

Matches Ticket Priority: `-1=low`, `0=normal`, `1=high`, `2=urgent`.

---

## 4. Jobs & Triggers

### Job Trigger Type (`job.triggerType` / `triggerTypeName`)

| Integer | Key | Description |
| :---: | :--- | :--- |
| `0` | `schedule` | Time-based cron schedule |
| `1` | `event` | Real-time internal workspace domain event (`ticket`, `comment`, `agent_task`, `runtime`) |
| `2` | `webhook` | Inbound webhook endpoint with token authentication |

Individual trigger records (`job_trigger.kind`) use string values: `"schedule"`, `"webhook"`, `"event"`.

### Cron Dialect (`job_trigger.cronDialect`)

- `standard` (`0`): Standard 5-field cron expression (`min hour dom month dow`, e.g. `0 9 * * 1-5`).
- `quartz` (`1`): 7-field Quartz cron expression (`sec min hour dom month dow year`, e.g. `0 0 9 ? * 2-6 *`).

### Job Run Status (`job_run.status` / `statusName`)

| Integer | Status Key | Description |
| :---: | :--- | :--- |
| `0` | `running` | Job run currently in progress |
| `1` | `completed` | Job run completed successfully |
| `2` | `failed` | Job run encountered an unrecoverable failure |
| `3` | `skipped` | Causal loop detected or preconditions unmet |

---

## 5. Runtimes

### Runtime Status (`runtime.status` / `statusName`)

| Integer | Status Key | Description |
| :---: | :--- | :--- |
| `0` | `offline` | Runtime node disconnected |
| `1` | `online` | Heartbeat active and ready to accept tasks |
| `2` | `busy` | Max concurrent tasks reached |
| `3` | `error` | Heartbeat unhealthy or runtime failure |

---

## 6. Companion `*Name` Fields in Event Filters & Templates

When authoring event-driven jobs or processing JSON streams, both integer enum values and companion `*Name` strings are supported:

```json
{
  "event": "ticket",
  "actions": ["created"],
  "conditions": {
    "priorityName": ["high", "urgent"],
    "assigneeTypeName": "agent"
  }
}
```

---

## 7. IT Asset Ontology Concepts & Relation Types

### Common Concepts (`conceptName`)

Inspect live workspace concepts with `mop asset concept list`:
- **Infrastructure**: `cloud_provider`, `region`, `vpc`, `subnet`, `security_group`, `host`, `network_interface`
- **Compute & Orchestration**: `k8s_cluster`, `k8s_namespace`, `k8s_workload`, `k8s_pod`
- **Data & Storage**: `database`, `database_instance`, `database_schema`, `storage_bucket`
- **Applications & Services**: `service`, `endpoint`, `api_gateway`, `load_balancer`

### Canonical Relation Types (`relationType`)

Directed relations connecting assets (`mop asset topology <id>`, `mop asset path`):
- `contains`: Hierarchical containment (VPC contains Subnet; Cluster contains Namespace)
- `runs_on`: Execution hosting (Pod runs on Host; Workload runs on Cluster)
- `depends_on`: Component or service logical dependency
- `connects_to`: Network traffic or protocol connection
- `routes_to`: Gateway / ingress routing target
- `persists_to`: Storage or database persistence relation

---

## 8. Labels (`label`)

Workspace labels (`mop label list --target-type ticket|skill`) carry:
- `id`: Label UUID
- `name`: Label display name (case-insensitive unique within workspace and target type)
- `color`: Hex color code (e.g. `#ef4444`, `#3b82f6`, `#10b981`)
