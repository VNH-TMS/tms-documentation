# Microservice `tms-notification` (Port `:3040`)
- **Container:** `tms-server-tms-notification-1` | **DB:** `tms_notification` (Postgres 16) | **Baseline:** `ed665a3`
- Lưu thông báo (`notifications`) và thuê bao thiết bị (`push_subscriptions`); phát đồng thời **Socket.IO** lẫn **Web Push (VAPID / `web-push@4.0.0`)** lên điện thoại **sau khi** commit PostgreSQL (`create()` & `createBulk()`).
- Mở 4 endpoint Web Push: `GET /notifications/push/vapid-public-key`, `POST /notifications/push/subscribe`, `POST /notifications/push/unsubscribe`, và `POST /notifications/push/send` (`x-internal-secret` cho `tms-chat`); tự động xóa endpoint hết hạn khi APNs/FCM trả `404`/`410`.
- Proxied WebSocket qua `tms-gateway` tại `/notification-ws/socket.io*` (timeout `3600s`).
