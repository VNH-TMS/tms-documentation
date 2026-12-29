# Socket.IO, Web Push VAPID & 3 Kênh Sự kiện Redis
- **Web Push Điện thoại (W3C Push API + RFC 8292 VAPID):** `tms-notification` bắn pop-up qua `web-push@4.0.0` tới Apple APNs (iPhone iOS 16.4+ PWA) & Google FCM (Android/Desktop) ngay sau khi commit DB (`create()` & `createBulk()`); `tms-chat` gửi bất đồng bộ `POST /notifications/push/send` (`x-internal-secret`) cho tin nhắn Nhóm & 1-1 mới (trừ người gửi, không ghi vào `notifications`); tự xóa endpoint trả `404`/`410`.
- `group.member.added` (`tms-group` → `tms-task`, `tms-chat`): kích hoạt `pending_assignment` → `todo`, thêm vào `chat_room_members`.
- `group.member.removed` (`tms-group` → `tms-task`, `tms-chat`): thu hồi task dở dang về `assignedTo = null`.
- `group.ownership.transferred` (`tms-group` → `tms-task`): đồng bộ `ownerId` cho toàn bộ task trong nhóm.
- Fallback polling phía client: `5.5s` cho thông báo, `3.75s` cho thành viên nhóm.
