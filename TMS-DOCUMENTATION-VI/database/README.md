# Hạ tầng Dữ liệu & Hợp đồng Dữ liệu

- **PostgreSQL 16 (`tms-server-postgres-1`):** 4 DB/user tách biệt (`tms_task`, `tms_group`, `tms_chat`, `tms_notification`), không JOIN chéo service.
- **Keycloak DB (`tms-keycloak-keycloak-postgres-1`):** tách biệt hoàn toàn dữ liệu định danh SSO.
- **Redis 7 (`tms-server-redis-1`):** Pub/Sub 3 kênh (`group.member.added`, `group.member.removed`, `group.ownership.transferred`).
- Chi tiết ràng buộc `uq_active_invitation`, `pg_advisory_xact_lock` (`$executeRaw`), 3 index Kanban `CONCURRENTLY`, UTC date xem [data-contracts.md](./data-contracts.md).
