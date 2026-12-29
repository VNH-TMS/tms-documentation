# `tms-group` Microservice (Port `:3020`)

- **Repository:** `https://github.com/VNH-TMS/tms-group`
- **Container:** `tms-server-tms-group-1`
- **Stack:** NestJS, TypeScript, Prisma, PostgreSQL 16 (`tms_group`), Redis 7 publisher
- **Baseline Commit (`develop`):** `5fe5fc4`

## Core Responsibilities

- Manages working groups (`groups`), active/former memberships (`group_members`), invitations (`group_invitations`), and shareable invite links.
- Enforces owner-only group mutations, leader approvals, member removal, and ownership transfer/rescue.
- Queries Keycloak realm `tms` via service account for `/users/search` (minimum 1 character, hides `service-account-*`).

## Key Reliability Guards (`src/invitation/invitation.service.ts`)

- **Re-invitation protection:** clears prior historical `accepted` rows for `(groupId, inviteeId)` inside `$transaction` before transitioning a new invitation to `accepted`, preventing `P2002 uq_active_invitation`.
- **Double-click race prevention:** uses atomic conditional `updateMany({ where: { id: invitationId, status: 'pending' }, data: { status: 'accepted', respondedAt: new Date() } })` inside `$transaction`.
- **Fault-isolated event publishing:** emits `publishMemberAdded()` across all invite/join flows (`acceptInvitation`, `approveInvitation`, `joinGroup`, `joinGroupWithInviteToken`, `joinViaLink`) wrapped in `try/catch` so transient Redis failures never break committed HTTP responses.
- Applies `UserContextMiddleware` globally to `'*'` alongside `APP_GUARD = InternalSecretGuard`.

## Redis Pub/Sub Publications

- `group.member.added`
- `group.member.removed`
- `group.ownership.transferred`

## Required Environment Variables

- `DATABASE_URL=<REDACTED>`
- `REDIS_URL=<REDACTED>`
- `NOTIFICATION_SERVICE_URL=http://tms-notification:3040` *(required — missing this breaks invitation alerts with `fetch failed`)*
- `INTERNAL_SECRET=<REDACTED>`
- `KEYCLOAK_*=<REDACTED>`
