# Changelog

## 2026-12-28 — Mobile PWA Web Push (VAPID) & 24-Hour Keycloak Session Lifespan
- **Mobile PWA & OS Push Notifications (W3C Push API + RFC 8292 VAPID, zero-cost APNs / FCM delivery):**
  - `tms-notification@ed665a3`: added `web-push@4.0.0`, Prisma `PushSubscription` (`push_subscriptions` table + `idx_push_subscriptions_user_id`), `PushService` with automatic `404`/`410` stale endpoint cleanup, post-commit push dispatch in `create()` and `createBulk()` (covering all Task and Group Invitation notifications), and endpoints `GET /notifications/push/vapid-public-key`, `POST /notifications/push/subscribe`, `POST /notifications/push/unsubscribe`, and internal `POST /notifications/push/send`.
  - `tms-chat@18b3de3`: added fire-and-forget `dispatchChatWebPush()` in `ChatService.createMessage()` posting to `POST /notifications/push/send` (`x-internal-secret`) for all active room members except the sender across both Group Chat and 1-1 Direct Messages (without writing transient chat rows into `notifications`).
  - `tms-client@b3f6c3f`, `150d92d` & `09da8a2`: added standalone PWA Web App Manifest (`public/manifest.json`), icons (`apple-touch-icon.png`, `icon-192.png`, `icon-512.png`), Service Worker (`public/sw.js` for `push` and `notificationclick`), `PushNotificationToggle.tsx` inside `NotificationBell.tsx` (with iOS 16.4+ Safari "Add to Home Screen" guidance), BFF forwarding on `/api/notifications/[[...path]]`, `COPY --from=builder /app/public ./public` in `Dockerfile`, and accurate per-tab unread message badges on **Group** and **Personal** chat tabs.
- **Keycloak `tms` Realm 1-Day (`86400`s / 24-Hour) Session & Token Lifespan:**
  - Updated `sso_idle_timeout`, `sso_max_lifespan`, `sso_idle_timeout_remember_me`, `sso_max_lifespan_remember_me`, and `access_token_lifespan` on realm `tms` to `86400` seconds so sessions stay active for a full 24 hours across both `tms-client` (including client `token_exp` timer + refresh middleware) and `tms-admin`.

## 2026-12-28 — Baseline `2.0.0-production` (Documentation Standardization)
- Published standalone Production documentation repository **`TMS-DOCUMENTATION-NEW/`** (100% English Production baseline, single consolidated `architecture/` folder, zero leaked secrets).
- Redacted legacy hardcoded DB password in `guides/operator/TMS-Database-Setup-Guide.md` to `<REDACTED>`.
- **Production hardening after Local MCP (`[9Router | gpt-6-luna[1m]]`) audit:**
  - `tms-group@b99636d`: atomic conditional `status: 'pending'` claim inside `$transaction` in `acceptInvitation()`, wrapped `publishMemberAdded()` calls in `try/catch`.
  - `tms-task@0c24774`: strict header-based 7-column Excel detection, UTC-consistent Excel `Date` parsing, explicit invitation-failure warnings in `importErrors`.
  - `tms-client@ac7f78d`: replaced hardcoded muted hex colors in `NotificationBell.tsx` with theme CSS variables (`var(--tms-text-muted)`, `var(--tms-text-secondary)`).
- Soft-deleted **11 stale `pending_assignment` test tasks** in legacy test group `test113` (global `pending_assignment` count is now **`0`**).

## 2026-12-28 — Excel Import, SVG Icons, Mobile Drag & Real-Time Task Activation
- `tms-task@41a9625`: added `if (!payload.userId) return;` guards across all 3 notification senders to prevent `500 Argument userId is missing`.
- `tms-task@e80b451`: added Redis subscriber for `group.member.added` to activate `pending_assignment` → `todo` immediately on invitation acceptance.
- `tms-task@d362a7a`: fixed duplicate task creation on flat 7-column rows (`if (row.taskChungTitle && !row.taskCaNhanTitle)`).
- `tms-task@784aa81`: standardized **7-column flat Excel template** (start date, due date, evidence flag, separate `Hướng dẫn` sheet) with legacy 5-column fallback.
- `tms-group@667fc5c`: cleared prior historical `accepted` row before re-accepting to prevent `P2002 uq_active_invitation`.
- `tms-client@80bffa7`: deferred window `touchend`/`pointerup` cleanup by `60ms` so React `handleTouchEnd` commits task drops on mobile.
- `tms-client@867d2e2`: fixed Dark Mode contrast in `ImportTasksModal.tsx`, exposed Excel Import & Invite Member actions on empty groups, prevented stuck drag ghost overlays.
- `tms-client@7bbeced` & `3b20761`: fixed Vietnamese button encoding in `ImportTasksModal.tsx`, replaced decorative emojis with minimal SVG stroke icons, capped group header avatar stack at `4 + +N`.

## 2026-12-27 — 1-1 Direct Messaging, Chat Sync, Real-Time & Royal Indigo UI
- `tms-chat@6f4bc80` & `tms-client@accc9f7`: added 1-1 direct messaging (`POST /api/chat/rooms/direct` using `pg_advisory_xact_lock` via `$executeRaw`) with Group / Personal tabs.
- `tms-group@64505c5`: emitted `publishMemberAdded()` across all invite/join flows; backfilled `43/43` active members into `chat_room_members`.
- `tms-notification@348b305`: defaulted `recipientScope: 'individual'`, emitted Socket.IO strictly after DB commit.
- `tms-client@a716162` & `tms-admin@ca1e556`: upgraded layered Slate canvas with Royal Indigo accents and color-coded Kanban column top bars.

## Earlier Foundation Milestones (2026-12)
- Kanban large-board optimization (`tms-task@956d13e`, `tms-client@5259f89`): `?slim=1` reduced payload by **97.31%**.
- `tms-admin` 4-module portal upgrade & 4-tier RBAC (`Admin / Manager / Operations / Staff`).
- Light/Dark theme toggle & bilingual `VI / EN` across both `tms-client` and `tms-admin`.
