# Hạ tầng & Toàn bộ Công nghệ Sử dụng (Phiên bản Production Thực tế)

> **Đã kiểm chứng trực tiếp:** `2026-12-28` trên máy chủ Production VM và `package.json` của cả 7 repository. Không suy đoán, không chứa secret.

---

## 1. Máy chủ & Hệ điều hành

| Thành phần | Phiên bản / Thông số thực tế | Vai trò trong VNH-TMS |
|---|---|---|
| **Hệ điều hành** | `Ubuntu 24.04.4 LTS` (Kernel `6.8.0-155-generic`) | Máy chủ Linux chạy toàn bộ container Docker, Cloudflare Tunnel, backup định kỳ và quản trị SSH |
| **Cấu hình phần cứng** | `4 vCPU`, `7.7 GiB RAM`, `48 GB SSD` | Mức dùng thực tế: ~`2.5 GiB` RAM, ~`19 GB` (`42%`) ổ cứng |
| **Docker Engine** | `Docker 29.4.0` (build `9d7ad9f`) | Môi trường chạy cô lập cho từng microservice, DB, Redis, Keycloak và Nginx |
| **Docker Compose** | `v5.1.3` | Quản lý toàn bộ cụm container bằng `~/tms-server/docker-compose.yml` |
| **Dokploy** *(Tùy chọn)* | `dokploy/dokploy:v0.29.13` | Công cụ giao diện web tùy chọn để xem nhanh CPU/RAM và trạng thái container mà không cần SSH vào Ubuntu (không tham gia luồng deploy chính — hệ thống chạy bằng `docker-compose.yml` + Watchtower) |

---

## 2. Mạng, Proxy & Tự động Triển khai (CI/CD)

| Công nghệ | Phiên bản / Image | Làm gì trong VNH-TMS? |
|---|---|---|
| **Cloudflare Tunnel (`cloudflared`)** | `2026.3.0` (`/usr/local/bin/cloudflared tunnel`) | Đưa `app.clound.io.vn` và `admin.clound.io.vn` ra Internet qua đường hầm mã hóa HTTPS — **không cần mở cổng** `80/443/5432/6379` và giấu kín IP thật của VM |
| **Nginx Reverse Proxy (`tms-gateway`)** | `nginx:1.27-alpine` (`listen 3001`) | Điều phối `/` → `tms-client:3000`, `^~ /socket.io` → `tms-chat:3050`, `~ ^/notification-ws(/socket\.io.*)$` → `tms-notification:3040`; tự cập nhật IP container qua Docker DNS `127.0.0.11 valid=10s`; hỗ trợ upload tối đa `50M` |
| **GitHub & GitHub Actions** | GitHub (`VNH-TMS/*`) | Lưu trữ 7 repo code; mỗi lần push nhánh `develop` sẽ tự build Docker image và đẩy lên Docker Hub (`haivinh9051/*:develop`) |
| **Docker Hub** | Container Registry (`:develop`) | Kho chứa image Docker đã build cho máy chủ Production kéo về |
| **Watchtower** | `containrrr/watchtower:latest` | Tự động quét Docker Hub và kéo image `:develop` mới về restart container (~2 phút sau khi push code) |

---

## 3. Định danh, Dữ liệu & Hàng đợi Sự kiện

| Công nghệ | Phiên bản / Image | Làm gì trong VNH-TMS? |
|---|---|---|
| **Keycloak SSO** | `quay.io/keycloak/keycloak:26.6.0` | Hệ thống đăng nhập một lần (OIDC/OAuth2 + PKCE) cho realm `tms`, phiên đăng nhập & access token **24 giờ (`86400`s)**, gồm 4 custom client (`tms-client`, `tms-admin`, `tms-gateway`, `tms-task-service`), phân quyền 4 bậc (`Admin / Manager / Điều hành / Nhân sự`), đăng ký và quản trị tài khoản |
| **PostgreSQL** | `postgres:16-alpine` (2 cụm riêng) | Cơ sở dữ liệu quan hệ chuẩn ACID. Cụm 1 (`tms-keycloak-keycloak-postgres-1`) riêng cho Keycloak; Cụm 2 (`tms-server-postgres-1`) tách 4 DB/user riêng (`tms_task`, `tms_group`, `tms_chat`, `tms_notification`) |
| **Redis** | `redis:7-alpine` (`ioredis 5.3–6.2`) | Truyền sự kiện Pub/Sub nhẹ, độ trễ cực thấp qua 3 kênh: `group.member.added`, `group.member.removed`, `group.ownership.transferred` |
| **BullMQ** | **CHƯA sử dụng** *(đã quét `0` repo cài đặt)* | Hiện tại dự án **không dùng BullMQ**. Tác vụ đối soát nền đang dùng `@nestjs/schedule` (`^12.0.2`, cron 15 phút ở `tms-task`). BullMQ chỉ là tùy chọn mở rộng ở V2 nếu cần job queue lưu bền |

---

## 4. Ngăn xếp Mã nguồn (Code Stack — kiểm chứng từ `package.json`)

| Công nghệ | Dịch vụ & Phiên bản | Vai trò |
|---|---|---|
| **Next.js (App Router)** | `tms-client` (`^14.2.35`), `tms-admin` (`14.2.35`) | Giao diện React + lớp **BFF** đọc cookie JWT `HttpOnly` phía server, giấu hoàn toàn `x-internal-secret` khỏi trình duyệt |
| **NestJS** | 4 backend microservice (`@nestjs/core ^11.0.1`) | Framework TypeScript chuẩn hóa DI, module, global `APP_GUARD` (`InternalSecretGuard`), middleware |
| **Prisma ORM** | `task/group/notification` (`^7.8.0`), `chat` (`^6.0.0`) | Truy vấn DB an toàn kiểu, migration, `$transaction`, `$executeRaw` (`pg_advisory_xact_lock`) |
| **Socket.IO** | `chat` (`^4.7.4`), `notification` (`^4.8.3`), `client/admin` (`^4.8.3`) | Chat & thông báo real-time 2 chiều trong ứng dụng (kèm polling dự phòng `5.5s` / `3.75s`) |
| **Web Push (VAPID) & PWA** | `tms-notification` (`web-push ^4.0.0`), `tms-client` (`manifest.json` + `sw.js`) | Thông báo đẩy pop-up chuẩn W3C Push API + RFC 8292 VAPID miễn phí qua Apple APNs (iPhone iOS 16.4+ *Thêm vào MH chính*) & Google FCM (Android/Desktop) |
| **jose** | `client/task/group/chat` (`^6.3.1`), `notification` (`^6.2.9`), `admin` (`^5.10.0`) | Xác thực chữ ký JWT qua JWKS của Keycloak |
| **class-validator** | `tms-task`, `tms-group` (`^0.15.1`) | Kiểm tra hợp lệ dữ liệu DTO đầu vào |
| **ExcelJS** | `tms-task` (`^4.4.0`) | Tạo và đọc file Excel `.xlsx` bảng phẳng 7 cột (hỗ trợ fallback 5 cột cũ) |
| **@nestjs/schedule** | `tms-task` (`^12.0.2`) | Cron 15 phút đối soát dự phòng các task `pending_assignment` |
