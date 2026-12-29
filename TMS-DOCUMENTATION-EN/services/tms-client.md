# `tms-client` Frontend & BFF (Port `:3000`)

- **Repository:** `https://github.com/VNH-TMS/tms-client`
- **Container:** `tms-server-tms-client-1`
- **Public URL:** `https://app.clound.io.vn/`
- **Stack:** Next.js (App Router), React, TypeScript, Standalone PWA + Web Push Service Worker
- **Baseline Commit (`develop`):** `09da8a2`

## Core Modules

- **`ProjectBoardView.tsx`:** 4-column Kanban board with color-coded top bars, 40-card/column windowing, instant search, lazy evidence loading, group header avatar stack capped at **4 visible avatars (`+N` overflow badge)**, desktop/mobile drag-and-drop (`touchDragRef`, `60ms` deferred `touchend`/`pointerup` cleanup), and immediate **Excel Import** / **Invite Members** buttons even on brand-new groups with 0 projects.
- **`ImportTasksModal.tsx`:** 7-column flat Excel import modal with top-placed template download and dropzone, collapsible format guide, explicit Shared Task preview tree, start/due date chips, crisp stroke SVG icons, and full Light/Dark contrast.
- **`NotificationBell.tsx` & `PushNotificationToggle.tsx`:** dual-tab center (**Invitations** & **Tasks**), header Web Push toggle pill (**Enable Push / Push Enabled**) managing Service Worker registration, user-gesture `Notification.requestPermission()`, automatic subscription sync, and iOS Safari "Add to Home Screen" standalone guidance, paired with Socket.IO and `5.5s` fallback polling.
- **PWA Assets (`public/`):** `manifest.json` (`display: "standalone"`, `start_url: "/dashboard"`), `sw.js` (background `push` pop-up display and `notificationclick` tab focus/navigation), and `icons/` (`apple-touch-icon.png`, `icon-192.png`, `icon-512.png`), copied explicitly into the production Docker stage (`COPY --from=builder /app/public ./public`).
- **`ChatPanel.tsx`:** dual-tab **Group** & **Personal** (1-1 DM) messaging with real-time per-tab unread count badges (preventing silent cross-tab auto-read), tab-contextual search, group members drawer, and direct **Message** action.
- **`ThemeLocaleContext`:** **Light/Dark** mode (layered Slate canvas + Royal Indigo `#4F46E5` / `#6366F1`) and **VI/EN** localization.
- **BFF Routes (`app/api/**`):** server-side proxy reading HttpOnly JWT cookies (with automatic `refresh_token` rotation in `middleware.ts` aligned to the 24-hour Keycloak session) to forward authenticated requests—including `/api/notifications/push/*`—to microservices.
