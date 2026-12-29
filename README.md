# VNH-TMS — Distributed Task Management & Real-time Collaboration Platform

[![Architecture](https://img.shields.io/badge/Architecture-Microservices-2b5466)](#architecture)
[![Backend](https://img.shields.io/badge/Backend-NestJS%20%7C%20Prisma-e0234e)](#services)
[![Frontend](https://img.shields.io/badge/Frontend-Next.js%2014%20(App%20Router)-000000)](#services)
[![Auth](https://img.shields.io/badge/Auth-Keycloak%2026%20(OIDC%2FSSO)-4d4d4d)](#security--highlights)
[![Database](https://img.shields.io/badge/Database-PostgreSQL%2016%20%7C%20Redis%207-336791)](#architecture)
[![Deploy](https://img.shields.io/badge/Deploy-Docker%20Compose%20%7C%20Cloudflare%20Tunnel-f38020)](#deployment)

**VNH-TMS** is a production-grade microservices platform for 3-tier task management (Project → Shared Task → Personal Task), drag-and-drop Kanban boards, bulk Excel imports, encrypted real-time chat (text, images, documents, voice messages), and mobile **PWA Web Push** notifications (including iOS 16.4+).

---

## Documentation

| Language | Directory | Description |
| :--- | :--- | :--- |
| **English** | [`TMS-DOCUMENTATION-NEW/`](./TMS-DOCUMENTATION-NEW/README.md) | Complete production architecture, API contracts, runtime flows, security, and setup guides. |
| **Tiếng Việt** | [`TMS-DOCUMENTATION-VI/`](./TMS-DOCUMENTATION-VI/README.md) | Full Vietnamese documentation mirror covering architecture, ADR decisions, and operations. |

---

## Architecture

```mermaid
flowchart LR
    U["Web / Admin / iOS PWA"] -->|HTTPS| CF["Cloudflare Tunnel"]
    CF --> GW["Nginx Gateway (1.27)"]

    GW -->|/| CL["tms-client (Next.js 14 BFF)"]
    GW -->|/admin| AD["tms-admin (Next.js 14)"]
    GW -->|/socket.io| CH["tms-chat (Socket.IO)"]
    GW -->|/notification-ws| NO["tms-notification (Web Push)"]

    CL -->|HTTP| TA["tms-task"]
    CL -->|HTTP| GR["tms-group"]
    CL -->|HTTP| CH
    CL -->|HTTP| NO
    CL -->|OIDC / JWT| KC["Keycloak 26.6"]

    GR -->|Publish| RD["Redis 7 Pub/Sub"]
    RD -->|Subscribe| TA
    RD -->|Subscribe| CH
    CH -->|Internal Secret| NO

    TA --> DBT[("tms_task")]
    GR --> DBG[("tms_group")]
    CH --> DBC[("tms_chat")]
    NO --> DBN[("tms_notification")]
    KC --> DBK[("keycloak")]
```

---

## Services

| Repository | Port | Stack | Responsibility | Database |
| :--- | :-: | :--- | :--- | :--- |
| [`tms-client`](./tms-client) | `3000` | Next.js 14, React, TypeScript | User app (Kanban, Tasks, Excel Import, Chat, Voice, PWA Web Push) & BFF routes | — |
| [`tms-admin`](./tms-admin) | `3002` | Next.js 14, React, TypeScript | Admin console (Users, RBAC hierarchy, password resets, group rescue, audit logs) | — |
| [`tms-gateway`](./tms-gateway) | `3001` | Nginx `1.27-alpine` | Reverse proxy for HTTP & WebSocket (`/socket.io`, `/notification-ws`, `50M` body) | — |
| [`tms-task`](./tms-task) | `3010` | NestJS 11, Prisma 7 | 3-tier tasks, Kanban `?slim=1`, Excel bulk import, 15-min reconciliation cron | `tms_task` |
| [`tms-group`](./tms-group) | `3020` | NestJS, Prisma 7 | Groups, memberships, atomic invitations, ownership transfer, Redis event publisher | `tms_group` |
| [`tms-chat`](./tms-chat) | `3050` | NestJS, Prisma 6, Socket.IO | Group/1-1 chat, advisory lock dedup, AES-256-GCM files & voice, mute/`@mention` | `tms_chat` |
| [`tms-notification`](./tms-notification) | `3040` | NestJS, Prisma 7, `web-push` | Notifications, Socket.IO delivery, VAPID Web Push subscriptions & deep-linking | `tms_notification` |

---

## Security & Highlights

- **Database-per-Service Isolation:** 4 dedicated backend PostgreSQL 16 databases plus a separate Keycloak database; zero public database or Redis ports.
- **Centralized Identity (Keycloak 26.6):** OIDC/OAuth2 SSO (`realm: tms`), stateless JWT verification, 24-hour session configuration for mobile PWAs, and RBAC.
- **Encrypted Chat Attachments & Voice:** Files (images including HEIC/HEIF, PDF, Word, Excel, audio voice clips up to `25 MB`) are encrypted with **AES-256-GCM** at rest and streamed only via authenticated room-member checks (`401` / `403`).
- **Concurrency Safety:** PostgreSQL `pg_advisory_xact_lock` prevents duplicate 1-1 DM rooms; conditional `updateMany` transactions guard invitation acceptance against race conditions.
- **Event-Driven Sync with Self-Healing:** Redis 7 Pub/Sub propagates `group.member.added`, `group.member.removed`, and `group.ownership.transferred`, backed by a 15-minute reconciliation cron in `tms-task`.
- **Performance Optimization:** Kanban `?slim=1` mode with composite indexes cuts payload size by **97.31%** (`133.8 KB → 3.6 KB`) and latency from **`284 ms → 57 ms`**.
- **Mobile Web Push (VAPID):** Zero-cost push delivery via APNs/FCM with deep-linking (`/chat?roomId=...`), per-room mute with `@mention` override, and automatic unsubscribe/rebind on logout/login.

---

## Deployment

- **Host:** Ubuntu `24.04.4 LTS` with Docker Engine & Docker Compose.
- **Ingress:** Cloudflare Tunnel (`cloudflared`) provides TLS/HTTPS without exposing host HTTP/DB ports.
- **CI/CD:** Push to `develop` or `main` triggers **GitHub Actions** (with concurrency cancellation) to build and push Docker images to Docker Hub; **Watchtower** rolls out updates automatically.
- **Monitoring:** Optional **Dokploy** UI for viewing container health, CPU, and RAM usage.

---

## Local Development

1. Copy `.env.example` to `.env` (or `.env.local`) inside each service and configure your local credentials.
2. Start local PostgreSQL, Redis, and Keycloak instances.
3. Run each service with `pnpm install && pnpm dev` (see individual service READMEs for details).

> Never commit `.env` files, private keys, or server credentials.
