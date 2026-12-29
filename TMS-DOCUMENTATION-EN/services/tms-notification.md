# `tms-notification` Microservice (Port `:3040`)

- **Repository:** `https://github.com/VNH-TMS/tms-notification`
- **Container:** `tms-server-tms-notification-1`
- **Stack:** NestJS, TypeScript, Prisma, PostgreSQL 16 (`tms_notification`), Socket.IO, Redis 7, `web-push@4.0.0` (W3C Push API / RFC 8292 VAPID)
- **Baseline Commit (`develop`):** `ed665a3`

## Core Responsibilities

- Persists user notifications and read/unread state (`notifications`) plus mobile/browser Web Push endpoints (`push_subscriptions`) in PostgreSQL.
- Delivers real-time Socket.IO notifications **and** OS-level Web Push (VAPID) notifications to individual user devices **strictly after** database commit (`create()` and `createBulk()`), covering all Task and Group Invitation events.
- Exposes internal `POST /notifications`, `POST /notifications/bulk`, and `POST /notifications/push/send` guarded by `InternalSecretGuard` (`x-internal-secret`) so `tms-task`, `tms-group`, and `tms-chat` can trigger pushes securely.

## Key Implementation Details

- **Web Push (`PushService`):** initializes RFC 8292 VAPID credentials when `VAPID_PUBLIC_KEY` and `VAPID_PRIVATE_KEY` are configured (graceful no-op if omitted in local dev). Automatically deletes stale `push_subscriptions` rows whenever Apple APNs or Google FCM responds with HTTP `404` or `410`.
- **Web Push Endpoints:**
  - `GET /notifications/push/vapid-public-key` — returns `{ publicKey, enabled }` for browser `pushManager.subscribe()`.
  - `POST /notifications/push/subscribe` — upserts `(user_id, endpoint, p256dh, auth, user_agent)` in `push_subscriptions`.
  - `POST /notifications/push/unsubscribe` — removes an endpoint for the authenticated user.
  - `POST /notifications/push/send` — internal service-to-service endpoint (`x-internal-secret`) used by `tms-chat` to push incoming Group and 1-1 chat alerts without creating `notifications` table rows.
- Defaults `recipientScope` to `'individual'` when omitted by callers and requires a valid non-empty `userId` (`String`) on every notification record.
- Pre-login WebSocket connection attempts without a JWT log `Missing access token` and reconnect cleanly after authentication.
- Proxied externally via `tms-gateway` path `/notification-ws/socket.io*` (prefix stripped, query string preserved, `3600s` WS timeout).

## Required Environment Variables

- `DATABASE_URL=<REDACTED>`
- `INTERNAL_SECRET=<REDACTED>`
- `REDIS_HOST=redis` / `REDIS_PORT=6379` / `REDIS_PASSWORD=<REDACTED>` (or `REDIS_URL=<REDACTED>`)
- `VAPID_PUBLIC_KEY=<YOUR_VAPID_PUBLIC_KEY>`
- `VAPID_PRIVATE_KEY=<REDACTED>`
- `VAPID_SUBJECT=mailto:admin@example.com`
