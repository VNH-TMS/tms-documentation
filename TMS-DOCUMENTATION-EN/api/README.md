# API & Inter-Service Contracts

## Contents

- [realtime-and-events.md](./realtime-and-events.md) — Socket.IO namespaces, Web Push (VAPID) delivery, fallback polling intervals, and Redis Pub/Sub contracts.

## 1. Primary API Entry Points

| API Area | Route (BFF / Gateway) | Auth Requirement |
|---|---|---|
| **Auth Session** | `GET /api/auth/me` (`401` when signed out) | Keycloak session cookie |
| **User Search** | `GET /api/users/search?q=<keyword>` | JWT Bearer (filters out `service-account-*`) |
| **Kanban Tree** | `GET /tasks/groups/:groupId/tree?slim=1` | JWT Bearer (group member) |
| **Excel Template** | `GET /tasks/groups/import/template` | JWT Bearer (Owner) |
| **Excel Preview** | `POST /tasks/groups/import/preview` | JWT Bearer (Owner) |
| **Excel Import** | `POST /tasks/groups/import` | JWT Bearer (Owner) |
| **Invitations** | `POST /api/v1/invitations/:id/accept` / `reject` / `approve` | JWT Bearer (invitee / Leader) |
| **Direct Chat** | `POST /api/chat/rooms/direct` | JWT Bearer |
| **Web Push Key** | `GET /api/notifications/push/vapid-public-key` | Keycloak session cookie (BFF → JWT + `x-internal-secret`) |
| **Web Push Subscribe** | `POST /api/notifications/push/subscribe` / `unsubscribe` | Keycloak session cookie (BFF → JWT + `x-internal-secret`) |
| **Internal Notify** | `POST /notifications` & `POST /notifications/bulk` (`tms-notification:3040`) | Header `x-internal-secret` |
| **Internal Push Send** | `POST /notifications/push/send` (`tms-notification:3040`) | Header `x-internal-secret` (used by `tms-chat`) |

## 2. HTTP Status Conventions

- **`200` / `201`**: Success.
- **`400`**: Validation error (invalid Excel dates, `dueDate < startDate`, invitation already processed).
- **`401`**: Unauthenticated or expired JWT.
- **`403`**: Forbidden (insufficient role or non-owner group access).
- **`409`**: State/data conflict.
- **`500`**: Unexpected server error (logged internally; never leaks secrets or raw SQL).

## 3. 7-Column Excel Bulk Import Contract

| Col | Canonical Header | Required | Example |
|---|---|---|---|
| A | `Dự án` (Project) | Yes | `Dự án Test Excel` |
| B | `Task chung` (Shared Task) | Yes (optional on legacy 5-col child rows) | `Chuẩn bị thiết kế` |
| C | `Task cá nhân` (Individual Task) | Yes (flat format) | `Lên ý tưởng bố cục trang chủ` |
| D | `Staff (username)` | Yes when Col C is filled | `quynh` |
| E | `Ngày bắt đầu (YYYY-MM-DD)` | No | `2026-12-28` |
| F | `Hạn chót (YYYY-MM-DD)` | No (`>= startDate`) | `2026-12-30` |
| G | `Cần minh chứng (Có/Không)` | No (default `false`) | `Có` |
