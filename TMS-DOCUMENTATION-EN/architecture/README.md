# System Architecture — VNH-TMS (Production Specification)

> **Baseline Updated:** `2026-12-28` | **Environment:** `<SSH_USER>@<PROD_VM_IP>` (`~/tms-server/`) | **Verified Against:** `tms-gateway/config/default.conf` and all 4 backend `src/app.module.ts` files.
> **Detailed Design & ADRs:** all supporting architecture specs and ADRs live directly inside this [architecture/](./) directory.

---

## 1. High-Level Production Architecture

```mermaid
flowchart LR
  User["End Users (Desktop / Mobile Safari & Chrome)"]
  AdminUser["Administrators (Admin / Manager)"]

  subgraph Edge["Edge & Reverse Proxy (Docker Network)"]
    GW["tms-gateway (Nginx 1.27-alpine, listen :3001)"]
  end

  subgraph Frontend["Next.js App Router (BFF)"]
    Client["tms-client (:3000) — app.clound.io.vn"]
    Admin["tms-admin (:3000) — admin.clound.io.vn"]
  end

  subgraph Auth["Identity & Access"]
    KC["Keycloak 26.6.0 (realm: tms)"]
    KCDB[("tms-keycloak-keycloak-postgres-1 (postgres:16-alpine)")]
  end

  subgraph Backend["NestJS Microservices"]
    Task["tms-task (:3010)"]
    Group["tms-group (:3020)"]
    Notif["tms-notification (:3040)"]
    Chat["tms-chat (:3050)"]
  end

  subgraph Data["Data & Messaging"]
    PG[("tms-server-postgres-1 (postgres:16-alpine)")]
    RD[("tms-server-redis-1 (redis:7-alpine)")]
  end

  User --> GW
  AdminUser --> Admin
  GW -->|"/"| Client
  GW -->|"/socket.io"| Chat
  GW -->|"/notification-ws/socket.io*"| Notif
  Client --> KC
  Admin --> KC
  KC --> KCDB
  Client -.->|"BFF HTTP + JWT / x-internal-secret"| Task
  Client -.->|"BFF HTTP + JWT / x-internal-secret"| Group
  Client -.->|"BFF HTTP + JWT / x-internal-secret"| Chat
  Client -.->|"BFF HTTP + JWT / x-internal-secret"| Notif
  Admin -.->|"BFF HTTP + Keycloak Service Account"| Task
  Admin -.->|"BFF HTTP + Keycloak Service Account"| Group
  Task --> PG
  Group --> PG
  Notif --> PG
  Chat --> PG
  Group -->|"publish group.member.* & ownership.*"| RD
  RD -->|"subscribe"| Task
  RD -->|"subscribe"| Chat
  Group -.->|"HTTP x-internal-secret"| Notif
  Task -.->|"HTTP x-internal-secret"| Notif
```

---

## 2. Actual `tms-gateway` Configuration (Nginx `1.27-alpine`)

Extracted directly from `tms-gateway/config/default.conf`:

| Setting | Production Value | Operational Purpose |
|---|---|---|
| **Listen port** | `listen 3001` | Receives proxied HTTP and WebSocket traffic from the outer reverse proxy |
| **Max request body** | `client_max_body_size 50M` | Supports large evidence image uploads and Excel workbooks |
| **Docker DNS resolver** | `127.0.0.11 valid=10s ipv6=off`, `resolver_timeout 5s` | Re-resolves container IPs every 10s after Watchtower restarts, avoiding stale-IP `502` errors |
| **Route `/` (Next.js BFF)** | `proxy_pass http://tms-client:3000` (`$client_upstream`) | `proxy_cache_bypass $http_upgrade`, buffers `16k` / `8 16k` / busy `32k`, timeouts `300s` |
| **Route `^~ /socket.io`** | `proxy_pass http://tms-chat:3050` (`$chat_upstream`) | HTTP/1.1 WebSocket upgrade, `proxy_read_timeout 3600`, `proxy_send_timeout 3600`, buffering disabled |
| **Route `~ ^/notification-ws(/socket\.io.*)$`** | `proxy_pass http://tms-notification:3040$1$is_args$args` (`$notif_upstream`) | Strips `/notification-ws` prefix while preserving query string, HTTP/1.1 upgrade, `3600s` timeouts, buffering disabled |
| **Forwarded headers** | `Host`, `X-Real-IP`, `X-Forwarded-For`, `X-Forwarded-Proto` | Preserves original client IP and protocol for backend services and SSO |
| **Upgrade map** | `Connection: $connection_upgrade` | Maps non-empty `Upgrade` header to `upgrade`, otherwise `close` |

> **Security hardening note:** `tms-gateway/config/default.conf` does not currently declare response `add_header` security headers (e.g., `HSTS`, `X-Frame-Options`, `X-Content-Type-Options`). Recommended for the next edge hardening pass.

---

## 3. Backend Microservice Module & Guard Topology

Extracted directly from each service's `src/app.module.ts`:

| Service | Port | Global Modules & Guard | Domain Modules / Middleware / Providers |
|---|---|---|---|
| **`tms-task`** | `:3010` | `ConfigModule.forRoot({ isGlobal: true })`, `APP_GUARD = InternalSecretGuard` | `ScheduleModule.forRoot()` (15-min reconciliation cron), `PrismaModule`, `TaskModule` (including `GroupTaskService`, `GroupEventsSubscriberService`) |
| **`tms-group`** | `:3020` | `ConfigModule.forRoot({ isGlobal: true })`, `APP_GUARD = InternalSecretGuard` | `PrismaModule`, `RedisModule`, `GroupModule`, `InvitationModule`, `UserContextMiddleware` applied to `'*'` |
| **`tms-chat`** | `:3050` | `ConfigModule.forRoot({ isGlobal: true })`, `APP_GUARD = InternalSecretGuard` | `PrismaModule`, `RedisModule`, `AppController`, `ChatController`, `ChatService`, `ChatGateway`, `GroupEventListenerService` |
| **`tms-notification`** | `:3040` | `ConfigModule.forRoot({ isGlobal: true })`, `APP_GUARD = InternalSecretGuard` | `PrismaModule`, `RedisModule`, `NotificationModule`, `AppController`, `AppService` |

---

## 4. Data Boundaries & Fault Isolation

1. **Database-per-service isolation:**
   - Identity/SSO data resides exclusively in `tms-keycloak-keycloak-postgres-1`.
   - Business data resides in `tms-server-postgres-1`, logically separated per service with zero cross-service SQL JOINs or foreign keys.
2. **Event publish fault isolation:**
   - `tms-group` wraps `publishMemberAdded()` in `try/catch` after DB commits (`tms-group@b99636d`) so transient Redis issues never fail membership HTTP calls.
3. **Notification payload safety:**
   - `tms-task` guards all 3 notification senders with `if (!payload.userId) return;` (`tms-task@41a9625`), preventing `PrismaClientValidationError` in `tms-notification`.
4. **Performance & real-time resilience:**
   - **Kanban `?slim=1`:** cuts payload by **97.31%** (`133.8 KB` → `3.6 KB`, `284ms` → `57ms`), windows **40 cards/column**, lazy-loads evidence on drawer open.
   - **Multi-layer sync:** Socket.IO instant push + lightweight fallback polling (`5.5s` notifications, `3.75s` members), automatically paused during drags or hidden tabs.

---

## 5. Architecture Index

- [technology-stack.md](./technology-stack.md) — **Exact verified infrastructure & code stack** (Ubuntu `24.04.4 LTS`, Kernel, Docker `29.4.0`, Compose `v5.1.3`, `cloudflared`, Watchtower, Keycloak, Postgres, Redis, BullMQ status, and exact `package.json` versions).
- [service-catalog.md](./service-catalog.md) — 7 repos, ports, images, baseline commits, and VM capacity.
- [runtime-flows.md](./runtime-flows.md) — 6 end-to-end sequence diagrams with edge cases and failure behavior.
- Subfolders inside `architecture/` — Detailed design specs, database designs, and ADRs.
