# Danh sách 7 Microservices & Ứng dụng

Mỗi dịch vụ đang chạy trên Production có **1 file đặc tả riêng** khớp 1-1 với 7 repositories:

## 4 Backend Microservices (NestJS + Prisma)
| Dịch vụ | Port | Database / Transport | File chi tiết |
|---|---|---|---|
| `tms-task` | `:3010` | `tms_task` (Postgres 16), Redis subscriber | [tms-task.md](./tms-task.md) |
| `tms-group` | `:3020` | `tms_group` (Postgres 16), Redis publisher | [tms-group.md](./tms-group.md) |
| `tms-notification` | `:3040` | `tms_notification` (Postgres 16), Socket.IO | [tms-notification.md](./tms-notification.md) |
| `tms-chat` | `:3050` | `tms_chat` (Postgres 16), Redis subscriber, Socket.IO | [tms-chat.md](./tms-chat.md) |

## 2 Frontend Apps & API Gateway
| Dịch vụ | Port | Domain / Vai trò | File chi tiết |
|---|---|---|---|
| `tms-client` | `:3000` | `https://app.clound.io.vn/` (Web user & BFF) | [tms-client.md](./tms-client.md) |
| `tms-admin` | `:3000` (`127.0.0.1:3002`) | `https://admin.clound.io.vn/` (Cổng quản trị & BFF) | [tms-admin.md](./tms-admin.md) |
| `tms-gateway` | `:3001` | Nginx `1.27-alpine` Reverse Proxy / WS | [tms-gateway.md](./tms-gateway.md) |
