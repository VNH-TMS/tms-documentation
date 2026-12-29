# Microservice `tms-chat` (Port `:3050`)
- **Container:** `tms-server-tms-chat-1` | **DB:** `tms_chat` (Postgres 16) | **Baseline:** `18b3de3`
- Chat nhóm (tự đồng bộ thành viên từ `group.member.added`) và Chat riêng 1-1 (`POST /api/chat/rooms/direct`).
- **Chống trùng phòng 1-1:** dùng `pg_advisory_xact_lock` qua **`tx.$executeRaw`** (vì trả `void`).
- **Thông báo đẩy tin nhắn mới (`dispatchChatWebPush`):** sau khi lưu tin nhắn, gửi bất đồng bộ `POST ${NOTIFICATION_SERVICE_URL}/notifications/push/send` (`x-internal-secret`) tới mọi thành viên phòng trừ người gửi (không ghi thêm bản ghi vào bảng `notifications`).
- Proxied qua `tms-gateway` tại `^~ /socket.io` (timeout `3600s`).
