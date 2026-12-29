# VNH-TMS — Tài liệu Tổng hợp Kiến trúc, Bảo mật & Quyết định Công nghệ (Tiếng Việt)

> **Phiên bản:** `2.1.0-production` | **Ngày cập nhật:** `2026-12-28` | **Trạng thái:** Production Live (`https://app.clound.io.vn/`, `https://admin.clound.io.vn/`)
> **Ghi chú:** Bộ tài liệu tiếng Anh chuẩn GitHub nằm riêng trong thư mục **`TMS-DOCUMENTATION-NEW/`** (giữ 100% tiếng Anh). File này là **bản tiếng Việt toàn diện** để bạn đọc, ôn phỏng vấn và bảo vệ đồ án/kiến trúc nhanh chóng.

---

## 1. Tổng quan Hệ thống

**VNH-TMS** (*Task Management System*) là nền tảng quản lý công việc, nhóm làm việc, nộp minh chứng – phê duyệt, trò chuyện nhóm/1-1 và thông báo thời gian thực theo kiến trúc **microservices**.

### 7 Dịch vụ đang chạy thực tế trên Production
| Dịch vụ | Công nghệ | Cổng nội bộ | Domain / Container | Nhiệm vụ chính |
|---|---|---|---|---|
| **`tms-client`** | Next.js (App Router, React, TS, PWA) | `3000` | `https://app.clound.io.vn/` (`tms-server-tms-client-1`) | Giao diện người dùng & PWA màn hình chính, BFF proxy, Kanban, Excel 7 cột, Chat nhóm/1-1, Service Worker Web Push, Sáng/Tối, VI/EN |
| **`tms-admin`** | Next.js (App Router, React, TS) | `3000` (`127.0.0.1:3002`) | `https://admin.clound.io.vn/` (`tms-server-tms-admin-1`) | Cổng quản trị: theo dõi độ trễ 5 service, CRUD user, Reset mật khẩu, RBAC 4 bậc, cứu hộ nhóm, Audit Log |
| **`tms-gateway`** | Nginx `1.27-alpine` | `3001` (`127.0.0.1:3001`) | `tms-server-gateway-1` | Reverse proxy HTTP/WebSocket, `50M` body limit, Docker DNS `127.0.0.11 valid=10s`, route `/socket.io` & `/notification-ws` |
| **`tms-task`** | NestJS + Prisma | `3010` | `tms-server-tms-task-1` | Phân cấp 3 tầng (`Dự án` → `Task chung` → `Task cá nhân`), Kanban `?slim=1`, Excel 7 cột, Redis subscriber |
| **`tms-group`** | NestJS + Prisma | `3020` | `tms-server-tms-group-1` | Nhóm, thành viên, lời mời username/link, duyệt thành viên, chuyển quyền Leader, Redis publisher |
| **`tms-notification`** | NestJS + Prisma + Socket.IO + `web-push` | `3040` | `tms-server-tms-notification-1` | Lưu thông báo & đăng ký thiết bị (`push_subscriptions`), đẩy Socket.IO và Web Push (VAPID) lên điện thoại sau khi commit DB |
| **`tms-chat`** | NestJS + Prisma + Socket.IO | `3050` | `tms-server-tms-chat-1` | Chat nhóm (đồng bộ qua Redis), chat riêng 1-1 (`pg_advisory_xact_lock` qua `$executeRaw`), kích hoạt Web Push tin nhắn mới |

Hạ tầng phụ trợ gồm: **Keycloak `26.6.0`** (realm `tms`, DB riêng), **PostgreSQL `16-alpine`** (4 database tách biệt theo service), **Redis `7-alpine`** (Pub/Sub), **Watchtower**, **Dokploy `v0.29.13`** và **Cloudflare Tunnel (`cloudflared`)**.

---

## 2. Tại sao chọn Công nghệ A thay vì Công nghệ B? (Bảng ADR)

Đây là phần giải trình **rõ ràng từng quyết định kiến trúc** của VNH-TMS so với các lựa chọn phổ biến khác:

| Hạng mục | Công nghệ ĐÃ CHỌN | Công nghệ KHÔNG CHỌN | Lý do kỹ thuật & thực tế (Trade-offs) |
|---|---|---|---|
| **Triển khai & Điều phối** | **Docker Compose + Watchtower + Dokploy** | **Kubernetes (K8s)** | Quy mô 1 VM (4 vCPU, 8 GB RAM, 7 service) chạy K8s sẽ tốn tài nguyên control plane (~1.5–2 GB RAM chỉ để nuôi cụm), tăng độ phức tạp YAML/Helm/Ingress gấp nhiều lần mà không cần auto-scaling hàng trăm pod. Docker Compose gọn, dễ debug, dễ rollback. |
| **CI/CD** | **GitHub Actions → Docker Hub → Watchtower** | **Jenkins tự host** | Jenkins tự dựng tốn thêm 1 server/RAM liên tục, phải tự vá bảo mật và backup plugin. GitHub Actions miễn phí, tích hợp sẵn repo, push image xong Watchtower tự kéo về VM trong ~2 phút. |
| **Frontend & BFF** | **Next.js (App Router)** | **React SPA thuần (Vite/CRA)** | React SPA thuần gọi API trực tiếp từ trình duyệt dễ lộ kiến trúc/endpoint nội bộ và xử lý cookie `HttpOnly` phức tạp hơn. Next.js vừa render giao diện mượt vừa có **Route Handlers làm BFF** để đọc cookie JWT ở phía server, giấu hoàn toàn `x-internal-secret` khỏi trình duyệt. |
| **Backend Framework** | **NestJS (TypeScript)** | **Express.js thuần** | Express tự do quá mức nên khi tách 4 microservice dễ bị lệch cấu trúc. NestJS có sẵn Dependency Injection, Module, Guard (`APP_GUARD`), DTO Validation (`class-validator`), Schedule/Cron và cùng ngôn ngữ TypeScript với Next.js. |
| **Xác thực & Định danh (IAM)** | **Keycloak `26.6.0` (OIDC/OAuth2)** | **Tự code Auth (bcrypt + JWT tay)** | Tự code SSO, refresh token rotation, reset mật khẩu, khóa tài khoản và phân quyền đa ứng dụng rất dễ dính lỗ hổng bảo mật. Keycloak là chuẩn công nghiệp, tách hẳn database định danh riêng, cấp SSO dùng chung cho cả `tms-client` và `tms-admin`. |
| **Cơ sở dữ liệu** | **PostgreSQL `16` (mỗi service 1 DB riêng)** | **MongoDB hoặc 1 DB dùng chung** | Dữ liệu VNH-TMS có tính quan hệ & giao dịch chặt (cây công việc 3 tầng, thành viên nhóm, lời mời, khóa tư vấn `pg_advisory_xact_lock`, unique constraint). Postgres đảm bảo ACID mạnh. Tách DB riêng giúp từng service độc lập, không bị SQL JOIN chéo khóa chặt nhau. |
| **Message Bus / Sự kiện** | **Redis `7` Pub/Sub** | **Apache Kafka / RabbitMQ** | Với 3 kênh sự kiện nhẹ (`group.member.added`, `group.member.removed`, `group.ownership.transferred`), Kafka quá nặng (tốn RAM lớn, cần quản lý partition/offset). Redis nhẹ (~vài MB RAM), độ trễ cực thấp và dễ tích hợp NestJS. *(Đánh đổi: Pub/Sub không lưu bền message khi subscriber tắt hẳn → bù bằng cron đối soát 15 phút ở `tms-task`.)* |
| **Giao tiếp Real-time** | **Socket.IO + Fallback Polling** | **Chỉ HTTP Polling / SSE** | Chat 1-1 và thông báo cần đẩy 2 chiều tức thì độ trễ thấp khi đang mở app. Bổ sung polling nhẹ (`5.5s` thông báo, `3.75s` thành viên) đảm bảo người dùng vẫn nhận được cập nhật dù mạng di động rớt WebSocket tạm thời. |
| **Thông báo đẩy Điện thoại** | **PWA + W3C Web Push (RFC 8292 VAPID / `web-push`)** | **App Native iOS/Android hoặc dịch vụ trả phí (OneSignal Pro)** | Chuẩn mở W3C Web Push + VAPID hoàn toàn **miễn phí 100%**, gửi mã hóa trực tiếp qua Apple APNs (cho iPhone iOS 16.4+ *Thêm vào Màn hình chính*) và Google FCM (Android/Desktop) mà không tốn phí Apple Developer `$99/năm` hay phụ thuộc bên thứ ba thu phí theo thuê bao. |
| **Mở cổng ra Internet** | **Cloudflare Tunnel (`cloudflared`)** | **Mở thẳng port 80/443/5432 trên router/IP public** | Không phải lộ IP thật của máy chủ ra Internet, tự có HTTPS/TLS, chặn dò quét thẳng vào Postgres/Redis/service nội bộ. |

---

## 3. Kiến trúc Bảo mật Đa tầng (Defense in Depth)

Hệ thống bảo vệ theo **6 lớp từ ngoài vào trong**:

### Lớp 1 — Mạng & Biên (Edge / Network Security)
- Toàn bộ cổng dịch vụ trên VM (`3001`, `3002`, `8081`, `80`, `20241`) **chỉ bind `127.0.0.1`** — không mở trực tiếp ra Internet.
- Lưu lượng bên ngoài đi qua **Cloudflare Tunnel (`cloudflared`)** có mã hóa TLS/HTTPS.
- PostgreSQL (`5432`) và Redis (`6379`) chỉ nằm trong mạng Docker nội bộ, không map port ra host.

### Lớp 2 — Định danh & Xác thực Tập trung (Keycloak `26.6.0` SSO)
- 2 realm riêng biệt: **`master`** (chỉ quản trị Keycloak) và **`tms`** (người dùng & ứng dụng VNH-TMS).
- **4 custom clients:** `tms-client`, `tms-admin`, `tms-gateway`, `tms-task-service` (đều là confidential client, `public_client = false`).
- Đăng nhập theo chuẩn **OIDC Authorization Code Flow** kèm **PKCE** (`code_challenge` SHA-256), lưu token ở cookie `HttpOnly` phía BFF thay vì `localStorage`.
- **Phiên đăng nhập 1 ngày (`86400` giây / 24 giờ):** đồng bộ `sso_idle_timeout = 86400`, `sso_max_lifespan = 86400`, `sso_idle_timeout_remember_me = 86400`, `sso_max_lifespan_remember_me = 86400` và `access_token_lifespan = 86400` trên realm `tms`, giữ phiên xuyên suốt 24 giờ trên cả `tms-client` (middleware refresh + bộ đếm `token_exp`) lẫn `tms-admin`.
- Đăng ký tài khoản mới và tìm kiếm user thực hiện qua **service account (`client_credentials`)**, tự ẩn mọi `service-account-*`.

### Lớp 3 — Phân quyền 4 bậc (RBAC) & Cô lập cấp nhóm
```text
Admin  >  Manager  >  Operations (Điều hành)  >  Staff (Nhân sự)
```
- **Admin:** quyền cao nhất toàn hệ thống (quản lý cả `Manager`, xem Audit Log, cứu hộ nhóm).
- **Manager:** quản lý vận hành & cấp dưới; **bị chặn** không được khóa/xóa/sửa `Admin` hoặc `Manager` khác.
- **Chống tự khóa:** không tài khoản nào (kể cả `Admin`) được tự vô hiệu hóa hoặc tự xóa chính mình.
- **Cấp nhóm:** chỉ `Owner (Leader)` mới được tạo dự án, nhập Excel hàng loạt, mời/xóa thành viên, duyệt minh chứng và chuyển quyền sở hữu.

### Lớp 4 — Bảo vệ giao tiếp Microservice (`InternalSecretGuard`)
- Cả 4 microservice backend (`tms-task`, `tms-group`, `tms-chat`, `tms-notification`) đều đăng ký **`InternalSecretGuard`** làm **`APP_GUARD` toàn cục**.
- Mọi request nội bộ giữa các service—bao gồm `POST /notifications`, `POST /notifications/bulk` và `POST /notifications/push/send` (từ `tms-chat` sang `tms-notification`)—phải kèm header **`x-internal-secret`** hợp lệ (hoặc JWT Bearer hợp lệ).
- Payload thông báo đẩy Web Push được mã hóa đầu-cuối tới khóa thiết bị (`p256dh` + `auth`) và ký bằng cặp khóa VAPID (`VAPID_PRIVATE_KEY` tuyệt đối chỉ nằm trong `~/tms-server/.env`, quyền `600`).
- Trình duyệt **không bao giờ** nhìn thấy hoặc gửi trực tiếp `x-internal-secret` hay `VAPID_PRIVATE_KEY`.

### Lớp 5 — An toàn Dữ liệu & Chống Race Condition
- **Tách riêng 4 database user đặc quyền tối thiểu:** `DB_PASS_TASK`, `DB_PASS_GROUP`, `DB_PASS_CHAT`, `DB_PASS_NOTIF` — một service bị lỗi cũng không đọc/sửa được DB của service khác.
- **Chống race condition:**
  - `tms-group` (`acceptInvitation`): claim nguyên tử `updateMany` với điều kiện `status = 'pending'` bên trong `$transaction` (ngăn double-click).
  - `tms-chat` (`createDirectRoom`): khóa giao dịch `pg_advisory_xact_lock` qua `$executeRaw` (ngăn tạo trùng 2 phòng chat 1-1).
  - `tms-task` (`bulkImport`): SHA-256 idempotency cache 60s (ngăn submit đúp file Excel).
- **Soft Delete (`deleted_at`):** xóa task/nhóm theo kiểu đánh dấu ẩn, hạn chế xóa cứng để giữ khả năng kiểm toán và khôi phục.

### Lớp 6 — Vệ sinh Bí mật (Secret Hygiene) & Quyền file
- Mọi file `.env*`, `docker-compose.yml.bak*`, `.backup` trên Production VM đều khóa quyền **`600` (`-rw-------`)** — chỉ tài khoản chủ sở hữu đọc/ghi.
- Tài liệu trong **`TMS-DOCUMENTATION-NEW/`** và `.env.example` của 7 repo đã làm sạch **100%**, không chứa mật khẩu, token hay IP nội bộ thật (`<REDACTED>`, `<PROD_VM_IP>`, `<SSH_USER>`).

### Những điểm bảo mật nên nâng cấp ở vòng V2 (trung thực theo hiện trạng)
1. Bổ sung **response security headers** (`HSTS`, `X-Frame-Options`, `X-Content-Type-Options`) vào `tms-gateway/config/default.conf`.
2. Thu hẹp `redirect_uri` / `web_origin` của `tms-gateway` (hiện đang là `/*`).
3. Dọn khoảng trắng dư ở Web Origin của `tms-client` (`'http://localhost:3000 '`) và bổ sung `http://localhost:3002/*` cho `tms-admin` nếu test Local.
4. Chuyển ảnh minh chứng sang Object Storage đám mây (S3/R2) và bật sao lưu `pg_dump` tự động ra ngoài VM.
5. Bổ sung Rate Limiting & bộ kiểm thử E2E tự động chạy trên GitHub Actions trước khi push image `:develop`.

---

## 4. Tách biệt Môi trường `Local` vs `Production`

| Thành phần | Local Development | Production (Live) |
|---|---|---|
| `tms-client` | `http://localhost:3000` | `https://app.clound.io.vn/` |
| `tms-admin` | `http://localhost:3002` | `https://admin.clound.io.vn/` (`127.0.0.1:3002`) |
| `tms-task` / `group` / `notif` / `chat` | `localhost:3010 / 3020 / 3040 / 3050` | Mạng nội bộ Docker |
| Keycloak fallback & Phiên | `http://localhost:8080` *(khi `NODE_ENV !== 'production'`)* | `https://auth.clound.io.vn/auth` (`86400`s / 24h) |
| PWA & Web Push VAPID | Tùy chọn (tự bỏ qua an toàn nếu chưa khai báo VAPID) | `/manifest.json`, `/sw.js`, khóa VAPID riêng trong `~/tms-server/.env` |
| File `.env` | `.env` / `.env.local` chưa commit | `~/tms-server/.env` (`chmod 600`) |

---

## 5. Tài liệu liên quan

- Trang chủ tài liệu tiếng Việt: [README.md](../README.md)
- Bộ tài liệu chuẩn **100% tiếng Anh** (đẩy GitHub): [TMS-DOCUMENTATION-NEW/README.md](../../TMS-DOCUMENTATION-NEW/README.md)
- Hướng dẫn dựng server từ con số 0 (9 bước): [deployment-guide.md](../operations/deployment-guide.md)
- Ma trận môi trường Local vs Production: [environments.md](../operations/environments.md)
- 7 Runbook xử lý sự cố Production: [runbooks.md](../operations/runbooks.md)
