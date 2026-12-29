# Data Contracts & Critical Constraints

## 1. Service Data Ownership

| Service | Primary Tables / Entities | Key Columns & Notes |
|---|---|---|
| **`tms-task`** | `tasks`, `unassigned_tasks` | `task_type` (`group` / `subtask` / `individual`), `parent_task_id`, `execution_status` (`todo`, `processing`, `review`, `done`, `pending_assignment`, `assignment_failed`), `approval_status`, `start_date`, `due_date`, `requires_evidence`, `import_batch_id`, `invitation_id`, `deleted_at` |
| **`tms-group`** | `groups`, `group_members`, `group_invitations` | Unique `(group_id, user_id)` on `group_members` (reactivated via `left_at = null`); unique **`uq_active_invitation`** on `(group_id, invitee_id, status)` in `group_invitations` |
| **`tms-notification`** | `notifications`, `push_subscriptions` | `notifications`: required `user_id` (`String`), default `recipient_scope = 'individual'`. `push_subscriptions`: `id` (`UUID` PK), `user_id` (`UUID`), unique `endpoint` (`TEXT`), `p256dh`, `auth`, `user_agent`, `created_at`, `updated_at`, index `idx_push_subscriptions_user_id` |
| **`tms-chat`** | `chat_rooms`, `chat_room_members`, `messages` | Distinguishes group rooms and 1-1 `direct` rooms; DM creation protected by `pg_advisory_xact_lock` |

## 2. Critical Technical Constraints

1. **`uq_active_invitation` (`group_id`, `invitee_id`, `status`)**:
   - Applies to `accepted` rows as well as `pending`. When a former member is re-invited, `tms-group` clears the prior historical `accepted` row inside the transaction before transitioning the new pending row (`tms-group@b99636d`).
   - V2 improvement: convert to a **partial unique index** scoped to `WHERE status = 'pending'`.
2. **`pg_advisory_xact_lock` returns `void`**:
   - With Prisma's Postgres adapter, always invoke via **`tx.$executeRaw`**, never `tx.$queryRaw` (prevents `P2010: Failed to deserialize column of type 'void'`).
3. **3 Kanban Composite Indexes (`tms-task`)**:
   - Created with `CONCURRENTLY` to accelerate `?slim=1` tree queries (`284ms` → `57ms`).
4. **UTC Date Normalization for Excel Import**:
   - Both ExcelJS `Date` objects and Excel serial numbers are normalized in **UTC** to `YYYY-MM-DD` before persisting as `T00:00:00.000Z`.
5. **Unique Web Push Endpoint & Stale Subscription Pruning (`push_subscriptions`)**:
   - `endpoint` carries a `UNIQUE` constraint so device re-subscriptions upsert cleanly; any APNs/FCM `404` or `410` delivery status triggers immediate deletion of that stale endpoint row. Also note that incoming chat Web Pushes (`POST /notifications/push/send`) do **not** insert rows into `notifications`.

## 3. Schema Change Workflow

1. Update `prisma/schema.prisma` in the owning service repository.
2. Create a backward-compatible migration.
3. Verify `npm run build` before pushing to `develop`.
4. Document the change in [CHANGELOG.md](../CHANGELOG.md).
