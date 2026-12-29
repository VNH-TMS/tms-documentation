# 7 Runbooks Xử lý Sự cố Production
- **RB-01 Health Check:** `docker ps`, `free -h`, `df -h`, `curl` (`app:200`, `admin:200`, `auth_me:401`).
- **RB-02 Deploy:** pass `npm run build` / `tsc --noEmit` → push `origin/develop` → chờ Watchtower (~2 phút) → xem log 2m.
- **RB-03 Rollback:** đổi về tag `prev-*`, `docker compose up -d <service>` (nếu trùng tên do race Watchtower → `docker rename`).
- **RB-04 Task kẹt `pending_assignment`:** kiểm tra `tms-group` phát `group.member.added` và `tms-task` đang subscribe Redis.
- **RB-05 Lỗi thông báo `500` / `fetch failed`:** kiểm tra `NOTIFICATION_SERVICE_URL` ở `tms-group` và guard `if (!payload.userId) return;`.
- **RB-06 Lỗi tạo DM (`P2010 void`):** dùng `tx.$executeRaw` cho `pg_advisory_xact_lock`.
- **RB-07 Lỗi nhận lại lời mời (`P2002`):** kiểm tra `tms-group >= b99636d`.
