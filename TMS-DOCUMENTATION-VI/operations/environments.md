# Ma trận Môi trường (`Local` vs `Production` & `Staging`)
- **Local:** `localhost:3000` (`tms-client`), `3002` (`tms-admin`), `3010` (`task`), `3020` (`group`), `3040` (`notif`), `3050` (`chat`), Keycloak fallback `http://localhost:8080`, VAPID tùy chọn (tự bỏ qua nếu chưa cấu hình), `.env` / `.env.local` không commit.
- **Production:** `https://app.clound.io.vn/` (kèm PWA `/manifest.json`, `/sw.js`, `/api/notifications/push/*`), `https://admin.clound.io.vn/`, DNS Docker nội bộ, Keycloak `https://auth.clound.io.vn/auth` (**phiên `86400`s / 24h**), `~/tms-server/.env` (`chmod 600`, chứa khóa `VAPID_*` riêng), 4 DB user tách biệt.
- **Staging (mở rộng V2):** nhánh `staging`, tag `:staging`, realm `tms-staging`.
