# Infrastructure & Technology Stack (Exact Production Versions)

> **Verified Live:** `2026-12-28` directly against the Production VM and every repository's `package.json`. Zero placeholder guesses; no sensitive credentials included.

---

## 1. Host Server & Operating System

| Component | Exact Production Version / Spec | Purpose in VNH-TMS |
|---|---|---|
| **Operating System** | `Ubuntu 24.04.4 LTS` (`6.8.0-155-generic`) | Linux host running all containers, Cloudflare Tunnel, cron backups, and SSH administration |
| **Compute** | `4 vCPU`, `7.7 GiB RAM`, `48 GB SSD` | Baseline footprint: ~`2.5 GiB` RAM used, ~`19 GB` (`42%`) disk used |
| **Docker Engine** | `Docker 29.4.0` (build `9d7ad9f`) | Container runtime isolating all services, databases, Redis, Keycloak, and Nginx |
| **Docker Compose** | `v5.1.3` | Declarative multi-container orchestration (`~/tms-server/docker-compose.yml`) |
| **Dokploy** *(Optional)* | `dokploy/dokploy:v0.29.13` | Optional host CPU/RAM & container monitoring dashboard (not part of the deployment pipeline; deployments run via `docker-compose.yml` + Watchtower) |

---

## 2. Networking, Edge & Automated Deployment

| Technology | Version / Image | What It Actually Does in VNH-TMS |
|---|---|---|
| **Cloudflare Tunnel (`cloudflared`)** | `2026.3.0` (`/usr/local/bin/cloudflared tunnel`) | Exposes `app.clound.io.vn` and `admin.clound.io.vn` over encrypted outbound tunnels without opening public inbound ports (`80/443/5432/6379`) or revealing the VM IP |
| **Nginx Reverse Proxy (`tms-gateway`)** | `nginx:1.27-alpine` (`listen 3001`) | Routes `/` → `tms-client:3000`, `^~ /socket.io` → `tms-chat:3050`, and `~ ^/notification-ws(/socket\.io.*)$` → `tms-notification:3040`; refreshes container IPs via Docker DNS `127.0.0.11 valid=10s`; allows `50M` uploads |
| **GitHub & GitHub Actions** | GitHub (`VNH-TMS/*` repos) | Hosts all 7 source repos; automatically builds Docker images on push to `develop` and pushes to Docker Hub (`haivinh9051/*:develop`) |
| **Docker Hub** | Container Registry (`:develop`) | Stores built images consumed by Production VM |
| **Watchtower** | `containrrr/watchtower:latest` | Polls Docker Hub and automatically pulls updated `:develop` images & restarts containers (~2 minutes after push) |

---

## 3. Identity, Data & Messaging

| Technology | Version / Image | What It Actually Does in VNH-TMS |
|---|---|---|
| **Keycloak SSO** | `quay.io/keycloak/keycloak:26.6.0` | Centralized OIDC/OAuth2 + PKCE authentication (`realm: tms`), 24-hour (`86400`s) SSO session & access-token lifespan, 4 custom clients (`tms-client`, `tms-admin`, `tms-gateway`, `tms-task-service`), 4-tier RBAC (`Admin / Manager / Operations / Staff`), self-registration, and admin user management |
| **PostgreSQL** | `postgres:16-alpine` (2 clusters) | Primary relational ACID store. Cluster 1 (`tms-keycloak-keycloak-postgres-1`) stores Keycloak IAM data; Cluster 2 (`tms-server-postgres-1`) hosts 4 isolated business DBs/users (`tms_task`, `tms_group`, `tms_chat`, `tms_notification`) |
| **Redis** | `redis:7-alpine` (`ioredis 5.3–6.2`) | Lightweight Pub/Sub event bus for 3 cross-service channels: `group.member.added`, `group.member.removed`, and `group.ownership.transferred` |
| **BullMQ** | **Not used** *(verified `0` occurrences in all `package.json`)* | Not installed in VNH-TMS today. Background reconciliation uses `@nestjs/schedule` (`^12.0.2`, 15-minute cron in `tms-task`). BullMQ is reserved only as a future V2 option if durable async job queues are needed |

---

## 4. Application Code Stack (Verified from `package.json`)

| Technology | Services & Versions | What It Does |
|---|---|---|
| **Next.js (App Router)** | `tms-client` (`^14.2.35`), `tms-admin` (`14.2.35`) | Renders React UI and acts as the **BFF (Backend-for-Frontend)** reading `HttpOnly` JWT cookies server-side so browsers never see `x-internal-secret` |
| **NestJS** | `tms-task`, `tms-group`, `tms-chat`, `tms-notification` (`@nestjs/core ^11.0.1`) | Structured TypeScript backend framework providing DI, global `APP_GUARD` (`InternalSecretGuard`), middleware, and modular architecture |
| **Prisma ORM** | `task/group/notification` (`^7.8.0`), `chat` (`^6.0.0`) | Type-safe database access, migrations, `$transaction`, and `$executeRaw` (for `pg_advisory_xact_lock`) |
| **Socket.IO** | `chat` (`^4.7.4`), `notification` (`^4.8.3`), `client/admin` (`socket.io-client ^4.8.3`) | Bi-directional real-time messaging and instant in-app notification push (paired with `5.5s`/`3.75s` fallback polling) |
| **Web Push (VAPID) & PWA** | `tms-notification` (`web-push ^4.0.0`), `tms-client` (`manifest.json` + `sw.js`) | Zero-cost W3C Push API + RFC 8292 VAPID encrypted OS push notifications via Apple APNs (iOS 16.4+ Home Screen PWA) and Google FCM / Mozilla autopush (Android/Desktop) |
| **jose** | `client/task/group/chat` (`^6.3.1`), `notification` (`^6.2.9`), `admin` (`^5.10.0`) | JWT signature verification against Keycloak JWKS |
| **class-validator** | `tms-task`, `tms-group` (`^0.15.1`) | Request DTO validation |
| **ExcelJS** | `tms-task` (`^4.4.0`) | Generates and parses the 7-column flat `.xlsx` bulk import template (plus legacy 5-column fallback) |
| **@nestjs/schedule** | `tms-task` (`^12.0.2`) | Runs the 15-minute backup reconciliation cron for `pending_assignment` tasks |

---

## 5. Related Documents

- Service catalog & commits: [service-catalog.md](./service-catalog.md)
- Zero-to-production server setup: [deployment-guide.md](../operations/deployment-guide.md)
- Local vs Production matrix: [environments.md](../operations/environments.md)
