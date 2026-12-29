# `tms-admin` Admin Portal & BFF (Port `:3000`)

- **Repository:** `https://github.com/VNH-TMS/tms-admin`
- **Container:** `tms-server-tms-admin-1` (bound to `127.0.0.1:3002`)
- **Public URL:** `https://admin.clound.io.vn/`
- **Stack:** Next.js (App Router), React, TypeScript
- **Baseline Commit (`develop`):** `45dd59a`

## Core Modules

1. **`OverviewPanel.tsx`:** real-time health & latency checks for 5 services (`Keycloak SSO`, `Task`, `Group`, `Chat`, `Notification`), plus user, group, project, and task totals.
2. **Account & RBAC Management (`UsersList.tsx`, `UserCreateModal.tsx`, `UserEditModal.tsx`, `PasswordResetModal.tsx`):**
   - Create Keycloak accounts, reset passwords (permanent or temporary), toggle active/locked state, and assign 4-tier roles (`Admin > Manager > Operations > Staff`).
   - Enforces self-lock/self-delete prevention and prevents `Manager` from modifying `Admin` or `Manager` accounts.
3. **`GroupsAdminPanel.tsx`:** lists all groups with warnings for locked/deleted leaders, supports **Group Rescue / Leader Reassignment**, and cleans up obsolete groups.
4. **Audit Log:** unified log of sensitive administrative actions.
