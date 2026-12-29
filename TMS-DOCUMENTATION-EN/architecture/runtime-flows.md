# Runtime Flows & Failure Handling

Detailed sequence flows for the **7 core production paths** in VNH-TMS, including edge cases, concurrency guards, and failure recovery.

---

## 1. Keycloak SSO Authentication Flow (realm `tms`)

```mermaid
sequenceDiagram
  actor U as User
  participant B as Browser
  participant FE as tms-client / tms-admin (BFF)
  participant KC as Keycloak 26.6 (realm: tms)
  participant API as Backend Microservice

  U->>B: Open /dashboard
  B->>FE: GET /dashboard (check session cookie)
  FE-->>B: 302 Redirect to Keycloak OIDC /auth
  U->>KC: Submit username + password
  KC-->>B: Redirect callback with Authorization Code
  B->>FE: GET /api/auth/callback?code=...
  FE->>KC: Exchange code for JWT (access_token + refresh_token)
  FE-->>B: Set HTTP-only session cookie
  B->>FE: Call BFF /api/...
  FE->>API: Proxy with Authorization: Bearer JWT or x-internal-secret
  API->>API: InternalSecretGuard validates JWT / internal secret
  API-->>FE: JSON response
  FE-->>B: Render UI
```

**Handled edge cases:**
- **Self-registration:** calls Keycloak via `client_credentials`, sets `emailVerified: true`, and handles single-word names (`lastName = firstName`).
- **Invite link login redirect:** stores destination URL in `tms_post_login_redirect` cookie so users land directly on the target group after SSO login.
- **Pre-login socket attempts:** notification WebSocket rejects empty tokens (`Missing access token`) and reconnects automatically once authenticated.
- **24-hour (`86400`s) session & token alignment:** realm `tms` configures `sso_idle_timeout = 86400`, `sso_max_lifespan = 86400`, `sso_idle_timeout_remember_me = 86400`, `sso_max_lifespan_remember_me = 86400`, and `access_token_lifespan = 86400`, keeping `tms-client` (both middleware refresh and client `token_exp` timer) and `tms-admin` active for 1 full day.

---

## 2. 7-Column Flat Excel Import → Auto-Create Project → Auto-Invite Staff

```mermaid
sequenceDiagram
  actor L as Leader (Owner)
  participant UI as ImportTasksModal (tms-client)
  participant T as tms-task (:3010)
  participant G as tms-group (:3020)
  participant N as tms-notification (:3040)
  participant R as Redis 7

  L->>UI: Upload .xlsx (7-column flat or legacy 5-column)
  UI->>T: POST /tasks/groups/import/preview
  T->>T: parseExcelFile() (header-based 7-col detection; UTC Date parsing)
  T->>T: validateAndPrepareImport() (no duplicate push: if taskChungTitle && !taskCaNhanTitle)
  T-->>UI: Preview tree (new / same-group / cross-group warning / dates / invites)
  L->>UI: Confirm Import
  UI->>T: POST /tasks/groups/import (60s SHA-256 idempotency)
  T->>T: $transaction: create new projects → deduplicated shared tasks → individual tasks (todo / pending_assignment)
  T->>G: Create invitations for non-member staff
  alt Invitation creation fails
    G-->>T: 4xx/5xx
    T->>T: Append explicit warning to importErrors + log unlinked taskIds
  else Invitation succeeds
    G-->>T: invitationId
    T->>T: Attach invitationId to matching pending_assignment tasks
  end
  T->>N: Send batched notification (skipped cleanly if !payload.userId)
  Note over L,R: When Staff accepts invite → Flow #3 flips tasks to todo instantly
```

**Data integrity guards:**
- Prevents duplicate rows on flat 7-column imports (`tms-task@d362a7a`).
- Normalizes Excel `Date` cells using UTC (`getUTCFullYear/Month/Date`) (`tms-task@0c24774`).
- Detects 7-column format strictly by row-1 header labels rather than `sheet.columnCount >= 7`.
- Deduplicates accidental double-submits for 60 seconds using SHA-256 key `(userId, currentGroupId, allowCrossGroup, fileBuffer)`.

---

## 3. Invitation Acceptance & Real-Time Activation (`group.member.added`)

```mermaid
sequenceDiagram
  actor S as Staff
  participant G as tms-group (:3020)
  participant GDB as PostgreSQL (group)
  participant R as Redis 7
  participant T as tms-task (:3010)
  participant C as tms-chat (:3050)
  participant N as tms-notification (:3040)

  S->>G: POST /api/v1/invitations/:id/accept
  G->>GDB: BEGIN $transaction
  G->>GDB: deleteMany(status='accepted', id != current) to avoid P2002 uq_active_invitation
  G->>GDB: updateMany(where id=:id AND status='pending' → 'accepted')
  alt claimed.count == 0
    G-->>S: 400 Invitation is already processed (prevents double-click race)
  end
  G->>GDB: upsert group_members (leftAt=null, role='staff')
  G->>GDB: COMMIT
  G->>R: publish group.member.added (wrapped in try/catch)
  R-->>T: updateMany(pending_assignment → todo) for (groupId, userId)
  R-->>C: upsert chat_room_members (instant group chat sync)
  G->>N: Notify Leader (INVITATION_ACCEPTED)
  G-->>S: 200 OK
```

---

## 4. Large-Board Kanban Optimization & Mobile Touch Drag

1. **Compact board fetch (`GET /tasks/groups/:groupId/tree?slim=1`):**
   - Strips heavy Base64 evidence payloads at board level → payload drops from `133.8 KB` to `3.6 KB` (**-97.31%**), response time improves from `284ms` to `57ms`.
   - Frontend uses `O(1)` Maps, windows **40 cards/column**, and supports instant client-side search.
   - Evidence images lazy-load only when opening a task detail drawer.
2. **Mobile touch drag-and-drop (`ProjectBoardView.tsx`):**
   - Uses `touchDragRef` + floating ghost (`pointerEvents: "none"`, theme-aware CSS variables for Light/Dark Mode).
   - Window `touchend`/`pointerup` cleanup is **deferred by `60ms`** (`tms-client@80bffa7`) so React's `handleTouchEnd` always reads `touchDragRef.current` and executes the drop mutation first.
   - `touchcancel`, `pointercancel`, `dragend`, `blur`, and `visibilitychange` clear the ghost immediately so cards never get stuck mid-screen.

---

## 5. 1-1 Direct Chat Creation (`pg_advisory_xact_lock`)

```mermaid
sequenceDiagram
  actor A as User A
  participant UI as ChatPanel (tms-client)
  participant C as tms-chat (:3050)
  participant DB as PostgreSQL (chat)

  A->>UI: Open "Personal" tab → click "Message" on User B
  UI->>C: POST /api/chat/rooms/direct { peerUserId: B }
  C->>DB: BEGIN
  C->>DB: tx.$executeRaw(SELECT pg_advisory_xact_lock(hash(min(A,B):max(A,B))))
  C->>DB: Return existing direct room or create a single new room
  C->>DB: COMMIT
  C-->>UI: Return room with peerName/displayName & auto-join Socket.IO
```

- **Important:** `pg_advisory_xact_lock` returns `void` and **must** be invoked via `tx.$executeRaw` (not `tx.$queryRaw`).

---

## 6. Mobile PWA & Web Push (VAPID) Delivery Flow

```mermaid
sequenceDiagram
  actor M as Mobile User (iOS 16.4+ PWA / Android)
  participant SW as Service Worker (sw.js)
  participant BFF as tms-client BFF (:3000)
  participant N as tms-notification (:3040)
  participant C as tms-chat (:3050)
  participant PUSH as Apple APNs / Google FCM

  M->>BFF: Tap "Enable Push" -> GET /api/notifications/push/vapid-public-key
  BFF->>N: Proxy with JWT + x-internal-secret
  N-->>M: Return VAPID_PUBLIC_KEY
  M->>SW: pushManager.subscribe(applicationServerKey)
  SW-->>M: PushSubscription (endpoint, p256dh, auth)
  M->>BFF: POST /api/notifications/push/subscribe
  BFF->>N: Upsert push_subscriptions (keyed by unique endpoint)
  par Task or Group Invitation Event
    N->>N: Persist notification row (COMMIT)
    N->>PUSH: web-push sendNotification() (RFC 8292 VAPID)
  and Incoming Group or 1-1 Chat Message
    C->>N: Fire-and-forget POST /notifications/push/send (x-internal-secret)
    Note right of C: Skips sender; does NOT insert rows into notifications table
    N->>PUSH: web-push sendNotification() to active room members
  end
  PUSH-->>SW: Wake background Service Worker (push event)
  SW-->>M: OS pop-up banner -> tap focuses/opens target URL
```

- **Automatic stale endpoint pruning:** whenever APNs/FCM returns HTTP `404` or `410` (app uninstalled or permission revoked), `PushService` immediately deletes that `endpoint` from `push_subscriptions`.

---

## 7. CI/CD & Production Auto-Deployment

```mermaid
flowchart LR
  Commit["git push origin develop"] --> Build["GitHub Actions: Build Docker image"]
  Build --> Push["Push Docker Hub (haivinh9051/<svc>:develop)"]
  Push --> Watch["Watchtower on VM"]
  Watch --> Pull["Pull image & restart container (~2 min)"]
  Pull --> DNS["Docker DNS 127.0.0.11 refreshes IP within 10s"]
```

- Sensitive rollouts tag backup images (`prev-<timestamp>`) on the VM for instant rollback (see [RB-03 in runbooks.md](../operations/runbooks.md)).
