# `tms-chat` Microservice (Port `:3050`)

- **Repository:** `https://github.com/VNH-TMS/tms-chat`
- **Container:** `tms-server-tms-chat-1`
- **Stack:** NestJS, TypeScript, Prisma, PostgreSQL 16 (`tms_chat`), Socket.IO, Redis 7 subscriber
- **Baseline Commit (`develop`):** `18b3de3`

## Core Responsibilities

- Real-time **group chat** synchronized with `tms-group` membership via `GroupEventListenerService`.
- **1-1 Direct Messaging** (`POST /api/chat/rooms/direct`) with peer display name enrichment (`peerName` / `displayName`) and automatic Socket.IO room joining.
- Message persistence, read receipts, WebSocket relay proxied via `tms-gateway` path `^~ /socket.io`, and **OS Web Push triggers** for incoming group and 1-1 messages.

## Key Implementation Details

- **Zero duplicate DM rooms:** `POST /api/chat/rooms/direct` acquires a PostgreSQL transaction advisory lock via **`tx.$executeRaw`** (`pg_advisory_xact_lock` keyed on the sorted pair of user IDs). Must use `$executeRaw` (not `$queryRaw`) because the function returns `void`.
- **Automatic member sync:** subscribes to `group.member.added` from Redis to upsert newly accepted/joined users into `chat_room_members`.
- **Incoming chat Web Push (`dispatchChatWebPush`):** after persisting a message in `ChatService.createMessage()`, fires a non-blocking `POST ${NOTIFICATION_SERVICE_URL}/notifications/push/send` (`x-internal-secret`) targeting all active room members except `sender.id`. This delivers instant mobile/desktop pop-up banners for both Group Chat and 1-1 Direct Messages without polluting the `notifications` table.

## Required Environment Variables

- `DATABASE_URL=<REDACTED>`
- `REDIS_URL=<REDACTED>`
- `CHAT_SOCKET_TICKET_SECRET=<REDACTED>`
- `INTERNAL_SECRET=<REDACTED>`
- `NOTIFICATION_SERVICE_URL=http://tms-notification:3040`
