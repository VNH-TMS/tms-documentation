# `tms-task` Microservice (Port `:3010`)

- **Repository:** `https://github.com/VNH-TMS/tms-task`
- **Container:** `tms-server-tms-task-1`
- **Stack:** NestJS, TypeScript, Prisma, PostgreSQL 16 (`tms_task`), Redis 7 subscriber, ExcelJS
- **Baseline Commit (`develop`):** `cfa8e97`

## Core Responsibilities

- Manages the 3-tier task hierarchy: **Project (`group`) → Shared Task (`subtask`) → Individual Task (`individual`)**.
- Serves the compact Kanban tree API (`GET /tasks/groups/:groupId/tree?slim=1`), cutting payload size by **97.31%** (`133.8 KB` → `3.6 KB`, `284ms` → `57ms`) backed by three composite indexes created concurrently.
- Handles task lifecycle transitions, start/due dates, evidence submission/approval, and reassignment of unassigned tasks.
- Runs **7-column flat Excel bulk import** (`src/task/group-task.service.ts`) with legacy 5-column fallback.

## Key Implementation Details

- **Excel Bulk Import:**
  - `generateImportTemplate()` produces a `.xlsx` workbook with a flat 7-column **`Dữ liệu`** sheet (`Project | Shared Task | Individual Task | Staff | Start Date | Due Date | Requires Evidence`) and a separate **`Hướng dẫn`** sheet.
  - `parseExcelFile()` detects 7-column format strictly by row-1 headers, normalizes Excel `Date` cells in **UTC**, validates `dueDate >= startDate`, and deduplicates flat rows (`if (row.taskChungTitle && !row.taskCaNhanTitle)`).
  - `executeBulkImportGroupTasks()` wraps creation in `$transaction`, deduplicates Shared Tasks by `(projectId, title.toLowerCase())`, logs invitation failures into `importErrors`, and applies a 60s SHA-256 idempotency guard.
- **Notification Safety:** all 3 notification senders check `if (!payload.userId) return;` to prevent `PrismaClientValidationError` in `tms-notification`.
- **Reconciliation Cron:** `ScheduleModule.forRoot()` runs a backup reconciliation sweep every 15 minutes (`@Cron('0 */15 * * * *')`).

## Redis Pub/Sub Subscriptions (`src/events/group-events.subscriber.ts`)

| Channel | Action |
|---|---|
| `group.member.added` | Immediately activates `pending_assignment` tasks for `(groupId, userId)` → `todo` |
| `group.member.removed` | Reclaims unfinished tasks (`assignedTo = null`) into `unassigned_tasks` |
| `group.ownership.transferred` | Updates `ownerId` across all tasks belonging to the group |

## Required Environment Variables

- `DATABASE_URL=<REDACTED>`
- `REDIS_URL=<REDACTED>`
- `NOTIFICATION_SERVICE_URL=http://tms-notification:3040`
- `GROUP_SERVICE_URL=http://tms-group:3020`
- `INTERNAL_SECRET=<REDACTED>`
- `KEYCLOAK_TASK_CLIENT_ID=<REDACTED>` / `KEYCLOAK_TASK_CLIENT_SECRET=<REDACTED>`
