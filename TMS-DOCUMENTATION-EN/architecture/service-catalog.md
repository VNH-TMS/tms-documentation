# Service Catalog

Inventory of all **7 application repositories** and supporting infrastructure running on Production (`<SSH_USER>@<PROD_VM_IP>`).

## 1. Application Services

| Service / Repo | Stack | Internal Port | Domain / Container | Primary Responsibilities | Baseline Commit (`develop`) |
|---|---|---|---|---|---|
| **`tms-client`** | Next.js (App Router, React, TS, PWA) | `3000` | `https://app.clound.io.vn/` (`tms-server-tms-client-1`) | End-user UI & standalone PWA (Kanban, Excel Import, Group/1-1 Chat with unread badges, encrypted attachments/voice, room mute & `@mention`, Web Push, Light/Dark, VI/EN) | `6ae7c85` |
| **`tms-admin`** | Next.js (App Router, React, TS) | `3000` | `https://admin.clound.io.vn/` (`tms-server-tms-admin-1`) | Admin portal (Service latency dashboard, user CRUD, password reset, 4-tier RBAC, group rescue, Audit Log) | `d8c6b4c` |
| **`tms-gateway`** | Nginx `1.27-alpine` | `3001` | `tms-server-gateway-1` | HTTP & WebSocket reverse proxy, Docker DNS resolver, Socket.IO path routing | `d8a7cff` |
| **`tms-task`** | NestJS + Prisma | `3010` | `tms-server-tms-task-1` | Projects, shared/individual tasks, `?slim=1` Kanban, evidence, 7-col Excel import, `group.member.*` subscriber | `cfa8e97` |
| **`tms-group`** | NestJS + Prisma | `3020` | `tms-server-tms-group-1` | Groups, membership, username/link invitations, leader approval, ownership transfer, Redis event publishing | `5fe5fc4` |
| **`tms-notification`** | NestJS + Prisma + Socket.IO + `web-push` | `3040` | `tms-server-tms-notification-1` | Persists notifications & Web Push subscriptions; emits Socket.IO and VAPID OS push notifications strictly after commit | `148fa6b` |
| **`tms-chat`** | NestJS + Prisma + Socket.IO | `3050` | `tms-server-tms-chat-1` | Group chat, 1-1 direct messages (`pg_advisory_xact_lock`), AES-256-GCM attachments/voice, room mute & `@mention` push override, Redis sync, Web Push | `2dbb5e1` |

## 2. Supporting Infrastructure

| Component | Image | Purpose |
|---|---|---|
| **Keycloak SSO** | `quay.io/keycloak/keycloak:26.6.0` | Centralized OIDC/OAuth2 identity provider (realm `tms`, 24-hour / `86400`s session & token lifespan) |
| **Keycloak DB** | `postgres:16-alpine` | Dedicated database (`tms-keycloak-keycloak-postgres-1`) |
| **App PostgreSQL** | `postgres:16-alpine` | Isolated business databases (`tms-server-postgres-1`) |
| **Redis** | `redis:7-alpine` | Cross-service Pub/Sub bus (`tms-server-redis-1`) |
| **Watchtower** | `containrrr/watchtower:latest` | Automatic polling & rolling restart for `:develop` images |
| **Dokploy** *(Optional)* | `dokploy/dokploy:v0.29.13` | Optional host RAM/CPU & container monitoring UI (does **not** drive deployments — actual stack runs via `docker-compose.yml` + Watchtower) |

## 3. Production Capacity Baseline (`2026-12-28`)

- **Memory:** `2.5 GiB / 7.7 GiB` used (`5.3 GiB` available)
- **Disk (`/`):** `19G / 48G` (`42%`)
- **Load average:** `~0.48`
- **Healthy containers:** `14 / 14` running
