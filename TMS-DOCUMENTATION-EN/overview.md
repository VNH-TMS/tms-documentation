# VNH-TMS System Overview

## 1. Context & Goals

**VNH-TMS** (*Task Management System*) is a microservices-based platform for project tracking, group coordination, evidence-based task approval, real-time messaging, and live notifications. It is designed for SMB teams requiring strict accountability across the **Assign → Execute → Submit Evidence → Approve** lifecycle.

## 2. System Boundaries

- **In Scope (V1 Production):**
  - Centralized authentication and user directory via **Keycloak 26.6 SSO** (realm `tms`).
  - **Group management:** invitations by username or shareable link, leader approval, and ownership transfer/rescue.
  - **3-tier task hierarchy:** Project (`group`) → Shared Task (`subtask`) → Individual Task (`individual`).
  - **Kanban board:** responsive desktop/mobile drag-and-drop, start/due dates, overdue indicators, and evidence attachments.
  - **Bulk Excel import:** flat **7-column** template (backward-compatible with legacy 5-column files).
  - **Real-time chat, notifications & mobile PWA Web Push:** group chat, 1-1 direct messaging, live in-app notifications, and OS-level Web Push (VAPID) pop-up notifications on iOS 16.4+ Home Screen PWA, Android, and desktop browsers.
  - **Admin portal (`tms-admin`):** service health/latency dashboard, account CRUD, password resets, 4-tier RBAC, group rescue, and Audit Log.
- **Out of Scope (V2 Roadmap):**
  - App Store / Google Play native mobile binaries (mobile install & OS push pop-ups are delivered in V1 via standalone PWA + W3C Web Push VAPID).
  - Cloud object storage for evidence images (S3 / Cloudflare R2).
  - Multi-tenant SaaS billing and subscription management.

## 3. Four-Tier RBAC Model

| Role | Access Scope | Notes |
|---|---|---|
| **Admin** | Highest system-wide privilege; manages `Manager` accounts, Audit Log, group rescue, account lock/reset | Cannot self-lock or self-delete |
| **Manager** | Manages operations and subordinate accounts, assists with group rescue, views service health | Cannot disable or delete `Admin` accounts |
| **Operations (`Điều hành`)** | Coordinates groups and monitors task execution progress | Scoped below `Manager` |
| **Staff (`Nhân sự`)** | Joins groups, executes assigned tasks, submits evidence, proposes tasks, uses group & 1-1 chat | Default role on self-registration |

Within any **working group**, the creator (or transferred/rescued owner) holds the **Owner (Leader)** role: inviting/removing members, creating projects, running Excel bulk imports, approving evidence, and reassigning tasks.

## 4. Verified Production Feature Matrix (2026-12)

| Capability | Status | Technical Notes |
|---|---|---|
| Keycloak SSO & 24h Session Lifespan | Live | Realm `tms`, `client_credentials`, `emailVerified: true`; `sso_idle_timeout`, `sso_max_lifespan` & `access_token_lifespan` set to `86400`s (24h) across `tms-client` & `tms-admin` |
| Mobile PWA & Web Push (VAPID) | Live | Standalone `manifest.json` + `sw.js` + `web-push@4.0.0`; free APNs/FCM pop-ups on iOS 16.4+ Home Screen & Android for Tasks, Group Invites, and Group/1-1 Chat |
| Large-Board Kanban Optimization | Live | `?slim=1` API cuts payload by **97.31%** (`133.8 KB` → `3.6 KB`, `284ms` → `57ms`), 3 composite DB indexes, lazy evidence loading |
| 7-Column Flat Excel Bulk Import | Live | Allows filling both Shared & Individual Task on every row; auto-creates projects & invites; validates `dueDate >= startDate`; legacy 5-col fallback |
| Desktop & Mobile Kanban Drag-and-Drop | Live | `touchDragRef` + `60ms` deferred `touchend`/`pointerup` cleanup prevents dropped gestures on iOS/Android |
| Real-Time Notifications & Sync | Live | Socket.IO + Redis + fallback polling (`5.5s` / `3.75s`); instant `pending_assignment` → `todo` activation via `group.member.added` |
| Group Chat & 1-1 Direct Messaging | Live | Deduplicated via `pg_advisory_xact_lock` (`$executeRaw`); member sync via Redis |
| Light/Dark Theme & VI/EN i18n | Live | Synced across `tms-client` & `tms-admin`, crisp stroke SVG icons |
| Full Admin Portal (`tms-admin`) | Live | Live latency for 5 services, user CRUD, password reset, group rescue, Audit Log |

## 5. Related Documentation

- Architecture & diagrams: [architecture/README.md](./architecture/README.md)
- Service details: [services/README.md](./services/README.md)
- Operations & runbooks: [operations/runbooks.md](./operations/runbooks.md)
