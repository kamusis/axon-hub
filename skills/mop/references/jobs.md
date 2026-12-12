# Jobs & Triggers

## Querying Definitions & Run History

```bash
mop job list --output json --compact
mop job get "$job_id" --output json --compact
mop job trigger-list "$job_id" --output json --compact
mop job runs "$job_id" --limit 10 --output json --compact
```

A **Job** defines the automation action, **Triggers** define when it fires, and **Runs** record executions. For "my jobs", resolve the current user UUID via `mop user profile get --output json --compact` and filter by `ownerId == "$user_id"`. For relative time queries (such as "yesterday's runs"), confirm the target job and timezone first.

## Configuring & Triggering Automation

- **Creating Jobs**: Check `mop job create --help` to confirm `--action-type` (`create_ticket`, `assign_agent`, `send_notification`), `--action-config`, `--trigger-type` (`schedule`, `event`, `webhook`), `--project-id`, and `--instruction`.
- **Schedule Triggers**: Confirm timezone (IANA format, e.g. `Asia/Shanghai`) and optional `--start-at` / `--expires-at` windows. `standard` uses 5-field cron; `quartz` uses 7-field cron with different weekday numbering (`1=SUN`..`7=SAT`).
- **Event Triggers**: Inspect supported events and fields before writing filters, and pass JSON via `--event-filter-file` or `--event-filter-stdin`:
  ```bash
  mop job event-list --output json --compact
  mop job event-schema "$event_type" --output json --compact
  ```
  Read [`event_jobs.md`](event_jobs.md) for full `event-filter` matching semantics (OR arrays, AND conditions, label intersection) and `{{event.var}}` instruction template placeholders.
- **Manual Trigger**: Verify what action the job will perform before executing `mop job trigger "$job_id"`, then check execution status via `mop job runs "$job_id" --limit 5 --output json --compact`.

Example—add a weekday 09:00 Asia/Shanghai schedule trigger to a confirmed job:

```bash
mop job trigger-add "$job_id" --kind schedule \
  --cron '0 9 * * 1-5' --timezone Asia/Shanghai
```

See [`enums.md`](enums.md) for job trigger type and job run status integers (`0=running, 1=completed, 2=failed, 3=skipped`) and [`json_conventions.md`](json_conventions.md) for pagination envelopes.

## Shared CLI Reference

<!-- cli-ref:begin:jobs -->
- `mop job list --output json` — List jobs (scheduled/event/webhook agent automations; see `enums.md` for `triggerType` `0=schedule, 1=event, 2=webhook`).
- `mop job get <id> --output json` — Get job details including triggers (`job_trigger.kind` uses strings `schedule`, `webhook`, `event`).
- `mop job runs <id> --output json` — List job run history (`{ runs, page, perPage, total, totalPages, hasMore }`; `status`: `0=running, 1=completed, 2=failed, 3=skipped`).
- `mop job transfer-owner --ids <id1,id2> --to <user-id> --output json` — Transfer ownership of selected jobs to a workspace member.
<!-- cli-ref:end:jobs -->
