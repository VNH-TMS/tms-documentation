# Services & Microservices

Each deployed **VNH-TMS** service has its own dedicated specification below (matching all 7 repositories and Production containers 1-to-1).

## Backend Microservices (NestJS + Prisma)

| Service | Internal Port | Database / Transport | Specification |
|---|---|---|---|
| **`tms-task`** | `:3010` | `tms_task` (Postgres 16), Redis subscriber | [tms-task.md](./tms-task.md) |
| **`tms-group`** | `:3020` | `tms_group` (Postgres 16), Redis publisher | [tms-group.md](./tms-group.md) |
| **`tms-notification`** | `:3040` | `tms_notification` (Postgres 16), Socket.IO | [tms-notification.md](./tms-notification.md) |
| **`tms-chat`** | `:3050` | `tms_chat` (Postgres 16), Redis subscriber, Socket.IO | [tms-chat.md](./tms-chat.md) |

## Frontend Applications & API Gateway

| Service | Internal Port | Public Domain / Role | Specification |
|---|---|---|---|
| **`tms-client`** | `:3000` | `https://app.clound.io.vn/` (End-user Web & BFF) | [tms-client.md](./tms-client.md) |
| **`tms-admin`** | `:3000` (`127.0.0.1:3002`) | `https://admin.clound.io.vn/` (Admin Portal & BFF) | [tms-admin.md](./tms-admin.md) |
| **`tms-gateway`** | `:3001` | Nginx `1.27-alpine` Reverse Proxy / WS Router | [tms-gateway.md](./tms-gateway.md) |

## Shared Conventions

- All 4 backend microservices enforce **`InternalSecretGuard`** globally via `APP_GUARD` and load config with `ConfigModule.forRoot({ isGlobal: true })`.
- All service-to-service HTTP calls use `x-internal-secret` (never exposed to browser clients).
- Build checks required before pushing to `develop`: `npm run build` (NestJS) and `npm exec tsc -- --noEmit && npm run build` (Next.js).
