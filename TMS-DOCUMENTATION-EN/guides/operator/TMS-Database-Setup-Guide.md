---
title: TMS Database Setup Guide - Microservices Architecture
doc-type: Operator Guide
author: TMS Database Team
status: Active
version: 1.0
last-updated: 2026-06-09
classification: Internal – Database / Operations
---

# TMS Database Setup Guide

This guide documents the production database architecture for TMS.

TMS uses **5 separate PostgreSQL databases**, one per microservice, all running inside a single PostgreSQL 16 Docker container. Each service has its own database user with isolated permissions.

---

## 1. Architecture Overview

```
┌──────────────────────────────────────────────────────────────┐
│                      API GATEWAY                             │
│              (tms-gateway - Auth + Routing)                  │
└──────┬──────────┬──────────┬──────────┬──────────┬───────────┘
       │          │          │          │          │
       ▼          ▼          ▼          ▼          ▼
┌──────────┐ ┌──────────┐ ┌──────────┐ ┌──────────┐ ┌──────────┐
│ tms-user │ │tms-group │ │ tms-task │ │tms-noti  │ │ tms-chat │
│ service  │ │ service  │ │ service  │ │ service  │ │ service  │
└────┬─────┘ └────┬─────┘ └────┬─────┘ └────┬─────┘ └────┬─────┘
     │            │            │            │            │
     ▼            ▼            ▼            ▼            ▼
┌──────────┐ ┌──────────┐ ┌──────────┐ ┌──────────┐ ┌──────────┐
│tms_user  │ │tms_group │ │tms_task  │ │tms_notif │ │tms_chat  │
│   _db    │ │   _db    │ │   _db    │ │ication_db│ │   _db    │
└──────────┘ └──────────┘ └──────────┘ └──────────┘ └──────────┘
     ▲            ▲            ▲            ▲            ▲
     └────────────┴────────────┴────────────┴────────────┘
                 PostgreSQL 16 Docker Container
                   (tms-server-postgres-1)
```

### Design Principles

- **Database per service**: Each microservice owns its data. No cross-database joins.
- **API-based communication**: Services call each other via HTTP through the API Gateway.
- **Logical foreign keys**: Cross-service references (e.g., `owner_id` in tasks → users) are validated via API calls, not database FK constraints.
- **Prisma ORM**: All services use Prisma for type-safe data access and migrations.

---

## 2. Database Inventory

| Database | Owner | Service | Tables | Description |
|----------|-------|---------|--------|-------------|
| `tms_user_db` | `tms_user_svc` | tms-user | `users` | User profiles mirrored from Keycloak |
| `tms_group_db` | `tms_group_svc` | tms-group | `groups`, `group_members` | Work groups and membership |
| `tms_task_db` | `tms_task_svc` | tms-task | `tasks`, `unassigned_tasks`, `task_comments`, `approval_audit_log` | Task management and approval workflows |
| `tms_notification_db` | `tms_notif_svc` | tms-notification | `notifications` | In-app and email notifications |
| `tms_chat_db` | `tms_chat_svc` | tms-chat | `chat_rooms`, `chat_room_members`, `chat_messages` | Real-time chat and messaging |

**Total: 5 databases, 5 users, 11 tables**

---

## 3. Connection Strings

### For Docker-internal services (production)

Services running in the same Docker network use `postgres` as the hostname:

```bash
# tms-user/.env
DATABASE_URL="postgresql://tms_user_svc:TmsUser@Prod2026!@postgres:5432/tms_user_db"

# tms-group/.env
DATABASE_URL="postgresql://tms_group_svc:TmsGroup@Prod2026!@postgres:5432/tms_group_db"

# tms-task/.env
DATABASE_URL="postgresql://tms_task_svc:TmsTask@Prod2026!@postgres:5432/tms_task_db"

# tms-notification/.env
DATABASE_URL="postgresql://tms_notif_svc:TmsNotif@Prod2026!@postgres:5432/tms_notification_db"

# tms-chat/.env
DATABASE_URL="postgresql://tms_chat_svc:TmsChat@Prod2026!@postgres:5432/tms_chat_db"
```

### For local development

When developing locally and connecting to the server:

```bash
# Replace SERVER_IP with your Ubuntu server IP (e.g., <PROD_VM_IP>)
DATABASE_URL="postgresql://tms_user_svc:TmsUser@Prod2026!@SERVER_IP:5432/tms_user_db"
```

> **Note:** For local development, you may also run a local PostgreSQL instance. See section 7.

---

## 4. Schema Details

### 4.1 tms_user_db

**Prisma schema:** `tms-user/prisma/schema.prisma`

| Table | Description | Key Fields |
|-------|-------------|------------|
| `users` | User profiles mirrored from Keycloak | `keycloak_id` (unique), `email` (unique), `full_name`, `keycloak_role`, `is_active` |

**Keycloak Sync Strategy:**
- Users are NOT directly created in this database
- When a user logs in for the first time, the gateway extracts user info from the JWT token
- The tms-user service checks if `keycloak_id` exists in the database
- If not found, a new user record is automatically created
- On subsequent logins, `last_login_at` is updated

### 4.2 tms_group_db

**Prisma schema:** `tms-group/prisma/schema.prisma`

| Table | Description | Key Fields |
|-------|-------------|------------|
| `groups` | Work groups | `name`, `owner_id` (logical FK → users), `deleted_at` (soft delete) |
| `group_members` | Group membership | `group_id` (FK), `user_id` (logical FK), `role` (owner/staff), `left_at` |

### 4.3 tms_task_db

**Prisma schema:** `tms-task/prisma/schema.prisma`

| Table | Description | Key Fields |
|-------|-------------|------------|
| `tasks` | Personal + group tasks | `context` (personal/group), `task_type` (group/individual), self-referencing `parent_task_id`, `execution_status`, `approval_status` |
| `unassigned_tasks` | Backup pool when staff leaves | `task_id` (FK), `reason` (staff_left/staff_removed), `reassigned_to` |
| `task_comments` | Threaded comments on tasks | `task_id` (FK), `parent_comment_id` (self-ref), `content` |
| `approval_audit_log` | Approval history trail | `task_id` (FK), `action` (submitted/approved/rejected/reworked), `feedback` |

### 4.4 tms_notification_db

**Prisma schema:** `tms-notification/prisma/schema.prisma`

| Table | Description | Key Fields |
|-------|-------------|------------|
| `notifications` | All user notifications | `trigger_type`, `recipient_scope`, `is_read`, `email_sent`, `in_app_sent` |

### 4.5 tms_chat_db

**Prisma schema:** `tms-chat/prisma/schema.prisma`

| Table | Description | Key Fields |
|-------|-------------|------------|
| `chat_rooms` | Chat rooms (2 types) | `room_type` (group/custom), `group_id` (logical FK, NULL for custom) |
| `chat_room_members` | Room membership | `room_id` (FK), `user_id` (logical FK), `role` (admin/member) |
| `chat_messages` | Messages | `room_id` (FK), `sender_id` (logical FK), `message_type` (text/file/image) |

**Chat Room Types:**
- `group`: Auto-created when a work group is created. Members sync with group_members.
- `custom`: User creates a room and manually invites people. Creator is admin.

---

## 5. Cross-Service Data Access Rules

Since each service has its own database, cross-service data access MUST go through APIs:

| When service needs... | It calls... | Example |
|----------------------|-------------|---------|
| User name/email | `GET /api/users/:id` → tms-user | tms-task needs assignee name |
| Group members list | `GET /api/groups/:id/members` → tms-group | tms-task validates assignment |
| User role in group | `GET /api/groups/:id/members?userId=X` → tms-group | tms-task checks owner permission |
| User existence check | `GET /api/users/:id` → tms-user | tms-chat validates room member |

**Performance optimization:** Use Redis cache for frequently accessed cross-service data (e.g., user profiles, group membership).

---

## 6. Running Prisma Migrations

### First-time setup (create tables)

```bash
# In each service directory:
cd tms-user && npx prisma migrate dev --name init
cd tms-group && npx prisma migrate dev --name init
cd tms-task && npx prisma migrate dev --name init
cd tms-notification && npx prisma migrate dev --name init
cd tms-chat && npx prisma migrate dev --name init
```

### Production deployment

```bash
# Use 'deploy' instead of 'dev' in production:
npx prisma migrate deploy
```

### Generate Prisma Client (after schema changes)

```bash
npx prisma generate
```

### View database with Prisma Studio

```bash
npx prisma studio
```

---

## 7. Local Development Setup

For local development without the server, run PostgreSQL locally:

```bash
# Using Docker
docker run -d \
  --name tms-postgres-local \
  -e POSTGRES_USER=tms \
  -e POSTGRES_PASSWORD=<REDACTED> \
  -p 5432:5432 \
  postgres:16-alpine

# Then create the 5 databases locally using the setup script:
docker cp guides/operator/setup-databases.sh tms-postgres-local:/tmp/
docker exec tms-postgres-local bash /tmp/setup-databases.sh
```

---

## 8. Backup & Recovery

### Daily backup (all 5 databases)

```bash
#!/bin/bash
BACKUP_DIR="/home/vinh/backups/postgres"
DATE=$(date +%Y%m%d_%H%M%S)
CONTAINER="tms-server-postgres-1"

mkdir -p $BACKUP_DIR

for db in tms_user_db tms_group_db tms_task_db tms_notification_db tms_chat_db; do
  docker exec $CONTAINER pg_dump -U tms -Fc $db > "$BACKUP_DIR/${db}_${DATE}.dump"
  echo "✓ Backed up $db"
done

# Keep only last 7 days
find $BACKUP_DIR -name "*.dump" -mtime +7 -delete
echo "✓ Old backups cleaned"
```

### Restore a single database

```bash
# Restore tms_task_db from backup
docker exec -i tms-server-postgres-1 pg_restore -U tms -d tms_task_db --clean < tms_task_db_20260609.dump
```

---

## 9. Monitoring & Maintenance

### Check database sizes

```bash
docker exec tms-server-postgres-1 psql -U tms -c "
SELECT datname, pg_size_pretty(pg_database_size(datname)) as size
FROM pg_database
WHERE datname LIKE 'tms_%'
ORDER BY pg_database_size(datname) DESC;"
```

### Check active connections

```bash
docker exec tms-server-postgres-1 psql -U tms -c "
SELECT datname, usename, count(*)
FROM pg_stat_activity
WHERE datname LIKE 'tms_%'
GROUP BY datname, usename;"
```

### Vacuum and analyze (run weekly)

```bash
for db in tms_user_db tms_group_db tms_task_db tms_notification_db tms_chat_db; do
  docker exec tms-server-postgres-1 psql -U tms -d $db -c "VACUUM ANALYZE;"
done
```

---

## 10. Security Checklist

- [x] Separate database user per service (principle of least privilege)
- [x] Strong passwords with special characters
- [x] Each user can only access its own database
- [x] Extensions enabled only where needed
- [x] Timezone standardized to UTC
- [ ] Enable SSL connections (configure `postgresql.conf` when exposing externally)
- [ ] Set up automated backups (see section 8)
- [ ] Configure connection pooling (PgBouncer) when scaling

---

## 11. Troubleshooting

### Cannot connect to database

```bash
# Check if PostgreSQL container is running
docker ps | grep postgres

# Check logs
docker logs tms-server-postgres-1 --tail 50

# Test connection from inside container
docker exec tms-server-postgres-1 psql -U tms_user_svc -d tms_user_db -c "SELECT 1;"
```

### Prisma migration fails

```bash
# Reset database (WARNING: deletes all data)
npx prisma migrate reset

# Check migration status
npx prisma migrate status
```

---

**Document Version:** 1.0
**Last Updated:** June 9, 2026
**Status:** Active
