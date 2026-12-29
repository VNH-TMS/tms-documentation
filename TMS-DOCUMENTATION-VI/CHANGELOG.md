# Nhật ký Thay đổi (Changelog)

- **2026-12-28 (`2.1.0-production` — Mobile PWA Web Push VAPID & Phiên Keycloak 24 giờ):**
  - **Thông báo đẩy Pop-up Điện thoại (W3C Push API + RFC 8292 VAPID — miễn phí 100% qua Apple APNs & Google FCM):**
    - `tms-notification@ed665a3`: cài `web-push@4.0.0`, bảng `push_subscriptions` (`idx_push_subscriptions_user_id`), `PushService` tự dọn endpoint hết hạn (`404`/`410`), tự phát Web Push ngay sau khi commit DB ở `create()` & `createBulk()` (bao phủ toàn bộ thông báo Công việc & Lời mời nhóm), mở 4 endpoint `/notifications/push/*`.
    - `tms-chat@18b3de3`: thêm `dispatchChatWebPush()` bất đồng bộ trong `ChatService.createMessage()` gọi `POST /notifications/push/send` (`x-internal-secret`) tới toàn bộ thành viên phòng trừ người gửi cho cả Chat Nhóm và Chat Riêng 1-1 (không ghi rác vào bảng `notifications`).
    - `tms-client@b3f6c3f`, `150d92d` & `09da8a2`: thêm PWA `public/manifest.json` (`display: "standalone"`), bộ icon iOS/Android, Service Worker `public/sw.js`, nút **`Bật Push`** (`PushNotificationToggle.tsx` trong `NotificationBell.tsx` kèm hướng dẫn Safari *Thêm vào MH chính* trên iPhone iOS 16.4+), route BFF `/api/notifications/[[...path]]`, cập nhật `Dockerfile` copy `public/` vào image Production, và hiển thị chuẩn xác huy hiệu số tin nhắn chưa đọc trên cả hai tab **Nhóm** và **Cá nhân**.
  - **Phiên đăng nhập Keycloak `tms` 1 ngày (`86400`s / 24 giờ):** cập nhật đồng bộ `sso_idle_timeout`, `sso_max_lifespan`, `*_remember_me` và `access_token_lifespan = 86400` giây cho cả `tms-client` lẫn `tms-admin`.
- **2026-12-28 (`2.0.0-production`):**
  - Hoàn thiện bộ tài liệu tiếng Anh `TMS-DOCUMENTATION-NEW/` (tách riêng 7 microservice, thêm `deployment-guide.md`, `environments.md`, che toàn bộ secret & IP nội bộ `<PROD_VM_IP>` / `<REDACTED>`).
  - Tạo bản mirror tiếng Việt `TMS-DOCUMENTATION-VI/` để đọc nội bộ (không push Git).
  - Dịch sạch toàn bộ 79 dòng comment tiếng Việt sang tiếng Anh trên 4 repo (`tms-admin@f9658d1`, `tms-client@e69670b`, `tms-group@b761af5`, `tms-task@540453f`).
  - Tách fallback Keycloak sang `http://localhost:8080` khi `NODE_ENV !== 'production'` (`tms-client@43d9be2`, `tms-admin@45dd59a`) & thêm `.env.example` sạch secret (`tms-task@cfa8e97`, `tms-group@5fe5fc4`).
  - Vá cứng 6 điểm MEDIUM (`tms-group@b99636d`, `tms-task@0c24774`, `tms-client@ac7f78d`), vá lỗi thiếu `userId` (`tms-task@41a9625`), thêm subscriber `group.member.added` (`tms-task@e80b451`), vá duplicate Excel (`tms-task@d362a7a`), vá `P2002 uq_active_invitation` (`tms-group@667fc5c`), vá mobile drag `60ms` (`tms-client@80bffa7`).
  - Dọn sạch 11 task test cũ bị kẹt (`pending_assignment = 0`), khóa quyền `600` cho 20 file `.env*`/backup trên Production VM, dọn 28 file/thư mục cũ rác ở gốc `VNH-TMS/`.
