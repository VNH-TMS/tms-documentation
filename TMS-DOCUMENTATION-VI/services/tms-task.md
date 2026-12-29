# Microservice `tms-task` (Port `:3010`)
- **Container:** `tms-server-tms-task-1` | **DB:** `tms_task` (Postgres 16) | **Baseline:** `cfa8e97`
- Quản lý cây công việc 3 tầng (`Dự án` → `Task chung` → `Task cá nhân`), API Kanban `?slim=1` (-97.31% payload), import Excel 7 cột phẳng (fallback 5 cột cũ, UTC date, chống trùng dòng, idempotency SHA-256 60s), cron đối soát 15 phút.
- **Redis subscriber:** `group.member.added` (kích hoạt `pending_assignment` → `todo`), `group.member.removed` (thu hồi task dở dang), `group.ownership.transferred` (đồng bộ `ownerId`).
- **Chặn lỗi thông báo:** cả 3 hàm gửi đều có `if (!payload.userId) return;`.
