# Microservice `tms-group` (Port `:3020`)
- **Container:** `tms-server-tms-group-1` | **DB:** `tms_group` (Postgres 16) | **Baseline:** `5fe5fc4`
- Quản lý nhóm, thành viên, lời mời username/link, duyệt tham gia, chuyển quyền/cứu hộ Trưởng nhóm, tìm kiếm user Keycloak (`/users/search`).
- **Bảo vệ:** dọn bản ghi `accepted` cũ chống `P2002 uq_active_invitation`; claim `status: 'pending'` nguyên tử bằng `updateMany` trong `$transaction`; bọc `try/catch` quanh `publishMemberAdded()`.
- **Biến bắt buộc:** `NOTIFICATION_SERVICE_URL=http://tms-notification:3040`.
