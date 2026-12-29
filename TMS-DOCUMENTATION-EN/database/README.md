# Data Platform (PostgreSQL 16 & Redis 7)

## Contents

- [data-contracts.md](./data-contracts.md) — Table ownership, unique constraints, performance indexes, and migration rules.
- **[erd-and-diagrams.md](./erd-and-diagrams.md)** — Exact Mermaid `erDiagram` for all 4 live PostgreSQL 16 databases (`tms_task_db`, `tms_group_db`, `tms_chat_db`, `tms_notification_db`), cross-service logical FKs, and core sequence diagrams.

## Storage Topology

| Cluster | Image | Container | Role |
|---|---|---|---|
| **App PostgreSQL** | `postgres:16-alpine` | `tms-server-postgres-1` | Business databases isolated per microservice (`tms-task`, `tms-group`, `tms-notification`, `tms-chat`) |
| **Keycloak PostgreSQL** | `postgres:16-alpine` | `tms-keycloak-keycloak-postgres-1` | Dedicated identity database for Keycloak SSO, realms, clients, and sessions |
| **Redis** | `redis:7-alpine` | `tms-server-redis-1` | Pub/Sub event bus for cross-service synchronization (non-authoritative) |

## Data Safety Rules

1. **Database-per-Service:** No cross-service SQL JOINs or foreign keys; synchronize via internal HTTP APIs or Redis events.
2. **Soft Deletes:** Prefer `deleted_at` timestamps on task records to preserve recoverability and audit trails.
3. **Zero-Downtime Migrations:** Add nullable/optional columns first and create indexes on active tables with **`CREATE INDEX CONCURRENTLY`**.
4. **Backups:** Schedule off-VM `pg_dump` backups for both `tms-server-postgres-1` and `tms-keycloak-keycloak-postgres-1`.
