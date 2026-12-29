# Danh mục Dịch vụ (Service Catalog)

| Dịch vụ / Repo | Công nghệ | Port | Domain / Container | Commit Baseline (`develop`) |
|---|---|---|---|---|
| `tms-client` | Next.js + React + TS + PWA | `3000` | `https://app.clound.io.vn/` (`tms-server-tms-client-1`) | `6ae7c85` |
| `tms-admin` | Next.js + React + TS | `3000` (`127.0.0.1:3002`) | `https://admin.clound.io.vn/` (`tms-server-tms-admin-1`) | `d8c6b4c` |
| `tms-gateway` | Nginx `1.27-alpine` | `3001` | `tms-server-gateway-1` | `d8a7cff` |
| `tms-task` | NestJS + Prisma | `3010` | `tms-server-tms-task-1` | `cfa8e97` |
| `tms-group` | NestJS + Prisma | `3020` | `tms-server-tms-group-1` | `5fe5fc4` |
| `tms-notification` | NestJS + Prisma + Socket.IO + `web-push` | `3040` | `tms-server-tms-notification-1` | `148fa6b` |
| `tms-chat` | NestJS + Prisma + Socket.IO | `3050` | `tms-server-tms-chat-1` | `2dbb5e1` |

**Năng lực VM baseline (`2026-12-28`):** RAM `2.5 / 7.7 GiB`, ổ cứng `19G / 48G` (`42%`), `14/14` container đang chạy khỏe.
