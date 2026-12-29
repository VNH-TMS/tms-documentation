# Real-Time Socket.IO, Web Push & Redis Event Contracts

## 1. Socket.IO & Web Push (Notifications & Chat)

- **Publishers:**
  - `tms-notification` (`:3040`) — pushes new notifications to the target `userId` Socket.IO room **and** dispatches encrypted W3C Web Push (RFC 8292 VAPID) notifications via `web-push@4.0.0` to all registered `push_subscriptions` **strictly after** PostgreSQL commit (`create()` and `createBulk()`, covering Task and Group Invitation events).
  - `tms-chat` (`:3050`) — relays group and 1-1 messages in real time over Socket.IO, and fires a non-blocking `POST /notifications/push/send` (`x-internal-secret`) to deliver OS Web Push banners to all active room members except the sender (without writing rows into `notifications`).
- **Client Handling (`tms-client`):**
  - `useNotificationSocket.ts` connects over WebSocket with the user's JWT; pre-login attempts log `Missing access token` and reconnect automatically after sign-in.
  - Dispatches internal `CustomEvent('tms:realtime')` so `NotificationBell`, `ProjectBoardView`, `GroupsBoard`, and `TasksBoard` sync without page reloads.
  - **Fallback Polling:**
    - `NotificationBell`: lightweight `5.5s` poll if socket drops.
    - `ProjectBoardView`: `3.75s` member-list sync (skipped when tab is hidden or dragging a card).

## 2. Redis Pub/Sub Event Contracts

| Channel | Publisher | Subscribers | Payload | Required Action |
|---|---|---|---|---|
| **`group.member.added`** | `tms-group` (`acceptInvitation`, `approveInvitation`, `joinGroup`, `joinGroupWithInviteToken`, `joinViaLink`) | `tms-task`, `tms-chat` | `{ groupId, userId, addedBy }` | `tms-task`: flip all `pending_assignment` tasks for `(groupId, userId)` → **`todo`**. `tms-chat`: upsert into `chat_room_members`. |
| **`group.member.removed`** | `tms-group` (leave / remove) | `tms-task`, `tms-chat` | `{ groupId, userId, removedBy }` | `tms-task`: reclaim unfinished tasks (`assignedTo = null`) into `unassigned_tasks`. |
| **`group.ownership.transferred`** | `tms-group` (transfer / rescue leader) | `tms-task` | `{ groupId, previousOwnerId, newOwnerId }` | `tms-task`: update `ownerId = newOwnerId` on all tasks in the group. |

## 3. Fault Tolerance Rules

- `tms-group` **always wraps `publishMemberAdded()` in `try/catch`** after DB commit so transient Redis outages never return false HTTP `500` responses after membership has already been saved.
- `tms-chat` dispatches Web Push asynchronously (fire-and-forget with caught errors) so push gateway latency never blocks chat message persistence or Socket.IO delivery.
- `tms-notification` automatically deletes expired `push_subscriptions` endpoints whenever Apple APNs or Google FCM responds with HTTP `404` or `410`.
- Subscribers must remain idempotent: processing duplicate events must yield the same final database state.
