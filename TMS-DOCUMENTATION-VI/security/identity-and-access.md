# Bảo mật, Định danh & Phân quyền (IAM)
- **Keycloak 26.6 SSO:** 2 realm (`master`, `tms`), 4 custom clients (`tms-client`, `tms-admin`, `tms-gateway`, `tms-task-service`), OIDC + PKCE, cookie `HttpOnly`, **phiên đăng nhập & access token 1 ngày (`86400`s / 24h)** đồng bộ trên cả `tms-client` và `tms-admin`.
- **RBAC 4 bậc:** `Admin > Manager > Điều hành > Nhân sự` (chặn tự khóa/tự xóa, chặn `Manager` đụng `Admin`).
- **Nội bộ & Mã hóa Web Push:** `InternalSecretGuard` (`APP_GUARD`) bắt buộc `x-internal-secret` (bao gồm `POST /notifications/push/send`) hoặc JWT hợp lệ; Web Push mã hóa đầu-cuối tới khóa thiết bị (`p256dh`/`auth`) và ký bằng VAPID (`VAPID_PRIVATE_KEY` tuyệt đối chỉ lưu ở `~/tms-server/.env`).
- **Vệ sinh secret:** 100% `<REDACTED>` trong tài liệu, quyền `600` cho `.env*` và backup trên VM. Xem phân tích 6 lớp bảo mật đầy đủ tại [adr-va-bao-mat.md](../architecture/adr-va-bao-mat.md).
