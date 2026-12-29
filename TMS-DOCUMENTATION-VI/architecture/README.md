# Kiến trúc Hệ thống — VNH-TMS (Bản Tiếng Việt)

- [technology-stack.md](./technology-stack.md) — **Hạ tầng & toàn bộ công nghệ thực tế** (Ubuntu `24.04.4 LTS`, Kernel, Docker `29.4.0`, Compose `v5.1.3`, `cloudflared`, Watchtower, Keycloak, Postgres, Redis, trạng thái BullMQ & phiên bản `package.json`).
- [service-catalog.md](./service-catalog.md) — Danh mục 7 repo, cổng, container, commit baseline và tài nguyên VM.
- [runtime-flows.md](./runtime-flows.md) — 6 luồng thực thi chính (SSO, Excel 7 cột, `group.member.added`, Kanban mobile, Chat 1-1, CI/CD).
- [adr-va-bao-mat.md](./adr-va-bao-mat.md) — **Bảng ADR giải trình tại sao chọn công nghệ A thay vì B** & **kiến trúc bảo mật 6 lớp**.

## Cấu hình thực tế `tms-gateway` (Nginx `1.27-alpine`)
- `listen 3001`, `client_max_body_size 50M`.
- Docker DNS resolver `127.0.0.11 valid=10s ipv6=off`, `resolver_timeout 5s`.
- `/` → `http://tms-client:3000` (timeout `300s`, buffers `16k` / `8 16k` / busy `32k`).
- `^~ /socket.io` → `http://tms-chat:3050` (WebSocket upgrade, timeout `3600s`, tắt buffering).
- `~ ^/notification-ws(/socket\.io.*)$` → `http://tms-notification:3040$1$is_args$args` (timeout `3600s`, tắt buffering).

## Guard & Module 4 Backend Microservices (`app.module.ts`)
- Cả 4 dịch vụ đều nạp `ConfigModule.forRoot({ isGlobal: true })` và đăng ký **`InternalSecretGuard`** làm **`APP_GUARD`** toàn cục.
- `tms-task` thêm `ScheduleModule.forRoot()` (cron đối soát 15 phút); `tms-group` thêm `UserContextMiddleware` cho `'*'`; `tms-chat` đăng ký `GroupEventListenerService`.
