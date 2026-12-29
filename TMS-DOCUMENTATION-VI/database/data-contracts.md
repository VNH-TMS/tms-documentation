# Hợp đồng Dữ liệu & Ràng buộc Quan trọng
- `tasks`: `task_type` (`group`/`subtask`/`individual`), `execution_status` (`todo`/`processing`/`review`/`done`/`pending_assignment`/`assignment_failed`), `start_date`, `due_date`, `requires_evidence`, `deleted_at`.
- `group_invitations`: unique `uq_active_invitation (group_id, invitee_id, status)` → dọn bản ghi `accepted` cũ trước khi nhận lại lời mời.
- `push_subscriptions` (`tms_notification_db`): `id` (`UUID` PK), `user_id` (`UUID`), `endpoint` (`TEXT UNIQUE`), `p256dh`, `auth`, `user_agent`, index `idx_push_subscriptions_user_id`; tự động xóa endpoint hết hạn khi APNs/FCM trả `404`/`410`. Tin nhắn chat đẩy qua `POST /notifications/push/send` **không** ghi thêm dòng vào bảng `notifications`.
- `tms-chat`: `pg_advisory_xact_lock` trả `void` → bắt buộc dùng `tx.$executeRaw`.
- **Excel 7 cột:** chuẩn hóa `Date` theo UTC thành `YYYY-MM-DD` trước khi lưu `T00:00:00.000Z`.
