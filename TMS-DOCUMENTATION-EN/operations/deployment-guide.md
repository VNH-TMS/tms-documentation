# Zero-to-Production Server Setup Guide

This guide walks a new engineer through standing up a complete **VNH-TMS** Production environment on a clean Ubuntu server so every service starts cleanly with zero missing configuration.

> **Language & Secret Policy:** All example secrets below use `<GENERATE_STRONG_SECRET>` placeholders. Never commit a populated `.env` file to Git.

---

## 1. Prerequisites

| Requirement | Recommended Minimum |
|---|---|
| **OS** | Ubuntu 22.04 LTS or 24.04 LTS (x86_64) |
| **Compute** | 4 vCPU, 8 GB RAM, 50 GB SSD (Production baseline uses ~2.5 GB RAM, ~19 GB disk) |
| **Software** | Docker Engine 24+, Docker Compose v2, `git`, `curl`, `openssl` |
| **Network / DNS** | Domain controlled on Cloudflare (recommended: Cloudflare Tunnel `cloudflared` pointing to `127.0.0.1` ports — no need to expose Postgres/Redis/services publicly) |

Install Docker & Compose:

```bash
curl -fsSL https://get.docker.com | sudo sh
sudo usermod -aG docker $USER
newgrp docker
docker --version && docker compose version
```

---

## 2. Clone Repositories (for Local Builds or Source Access)

```bash
mkdir -p ~/vnh-tms && cd ~/vnh-tms
for repo in tms-client tms-admin tms-gateway tms-task tms-group tms-chat tms-notification; do
  git clone "https://github.com/VNH-TMS/${repo}.git"
done
```

---

## 3. Create Server Stack Directory & `.env`

```bash
mkdir -p ~/tms-server ~/tms-server/gateway-config
cd ~/tms-server
```

Copy `tms-gateway/config/default.conf` into `~/tms-server/gateway-config/default.conf`, then create `~/tms-server/.env` with **all 19 required production keys** (generate secrets with `openssl rand -hex 32` and VAPID keys with `npx web-push generate-vapid-keys --json`):

```env
# PostgreSQL root & isolated per-service DB passwords
POSTGRES_PASSWORD=<GENERATE_STRONG_PASSWORD>
DB_PASS_TASK=<GENERATE_STRONG_PASSWORD>
DB_PASS_GROUP=<GENERATE_STRONG_PASSWORD>
DB_PASS_CHAT=<GENERATE_STRONG_PASSWORD>
DB_PASS_NOTIF=<GENERATE_STRONG_PASSWORD>

# Redis Pub/Sub
REDIS_PASSWORD=<GENERATE_STRONG_PASSWORD>

# Keycloak 26.6 SSO (realm: tms; note KC_HTTP_RELATIVE_PATH=/auth on Production)
KEYCLOAK_ISSUER=https://<YOUR_SSO_DOMAIN>/auth/realms/tms
KEYCLOAK_JWKS_URL=https://<YOUR_SSO_DOMAIN>/auth/realms/tms/protocol/openid-connect/certs
KEYCLOAK_TOKEN_URL=https://<YOUR_SSO_DOMAIN>/auth/realms/tms/protocol/openid-connect/token
KEYCLOAK_CLIENT_SECRET=<FROM_KEYCLOAK_CLIENT_CREDENTIALS>
KEYCLOAK_TASK_CLIENT_ID=tms-task-service
KEYCLOAK_TASK_CLIENT_SECRET=<FROM_KEYCLOAK_TASK_CLIENT_CREDENTIALS>

# Internal Service-to-Service Security
INTERNAL_SECRET=<GENERATE_64_HEX_SECRET>
BFF_INTERNAL_HMAC_SECRET=<GENERATE_64_HEX_SECRET>
CHAT_SOCKET_TICKET_SECRET=<GENERATE_64_HEX_SECRET>
AUTH_GUARD_MODE=enforce

# Web Push VAPID Configuration (RFC 8292)
VAPID_PUBLIC_KEY=<GENERATE_VAPID_PUBLIC_KEY>
VAPID_PRIVATE_KEY=<GENERATE_VAPID_PRIVATE_KEY>
VAPID_SUBJECT=mailto:admin@<YOUR_APP_DOMAIN>
```

Lock file permissions immediately:

```bash
chmod 600 ~/tms-server/.env
```

---

## 4. Set Up Keycloak 26.6 SSO (Dedicated Stack)

Run Keycloak (`quay.io/keycloak/keycloak:26.6.0`) backed by its own `postgres:16-alpine` instance (`tms-keycloak-keycloak-postgres-1`), then configure in the Keycloak Admin UI:

1. **Create Realm:** `tms`.
2. **Create Realm Roles (4-tier RBAC):**
   - `admin` (highest authority)
   - `manager`
   - `operations`
   - `staff` (default role for self-registration)
3. **Create Confidential Clients:**
   - `tms-client` — enable **Standard Flow**, **Direct Access Grants** (optional), **Service Accounts Enabled** (for self-registration and `/users/search`). Set Valid Redirect URIs to `https://<YOUR_APP_DOMAIN>/*`.
   - `tms-admin` — enable **Standard Flow**; set Valid Redirect URIs to `https://<YOUR_ADMIN_DOMAIN>/*`.
   - `tms-task-service` (service account client) — copy client ID (`tms-task-service`) & secret into `.env` (`KEYCLOAK_TASK_CLIENT_ID`, `KEYCLOAK_TASK_CLIENT_SECRET`).
4. **Assign Service Account Roles:** grant `realm-management` roles (`manage-users`, `view-users`, `query-users`) to the client used by `tms-client`/`tms-admin`/`tms-group` for user search, registration, and admin CRUD.
5. **Configure 24-Hour (`86400`s) Session & Token Lifespan:** in **Realm Settings → Sessions** and **Tokens** (for realm `tms`), set **SSO Session Idle**, **SSO Session Max**, **SSO Session Idle Remember Me**, **SSO Session Max Remember Me**, and **Access Token Lifespan** to `24 Hours` (`86400` seconds) so both `tms-client` and `tms-admin` remain authenticated for a full day.
6. **Copy Client Secrets** into `~/tms-server/.env`.

---

## 5. Prepare PostgreSQL Databases & Roles

Start **PostgreSQL** and **Redis** first:

```bash
cd ~/tms-server
docker compose up -d postgres redis
```

Create **4 separate databases and roles** inside `tms-server-postgres-1` (matching `DB_PASS_TASK`, `DB_PASS_GROUP`, `DB_PASS_CHAT`, `DB_PASS_NOTIF` — do **not** share superuser credentials across apps):

- `tms_task` (user: `tms_task`)
- `tms_group` (user: `tms_group`)
- `tms_chat` (user: `tms_chat`)
- `tms_notification` (user: `tms_notification`)

---

## 6. Start Application Stack & Gateway

Verify `docker-compose.yml` wires these **critical service environment variables**:
- **`tms-group`:** `NOTIFICATION_SERVICE_URL=http://tms-notification:3040` (required — missing this breaks invitation notifications with `fetch failed`).
- **`tms-task`:** `NOTIFICATION_SERVICE_URL=http://tms-notification:3040`, `GROUP_SERVICE_URL=http://tms-group:3020`, `REDIS_URL=redis://:<REDIS_PASSWORD>@redis:6379`.
- **`tms-chat`:** `REDIS_URL=redis://:<REDIS_PASSWORD>@redis:6379`, `CHAT_SOCKET_TICKET_SECRET`, `NOTIFICATION_SERVICE_URL=http://tms-notification:3040` (required for incoming chat Web Push notifications).
- **`tms-notification`:** `DATABASE_URL`, `INTERNAL_SECRET`, `VAPID_PUBLIC_KEY=${VAPID_PUBLIC_KEY}`, `VAPID_PRIVATE_KEY=${VAPID_PRIVATE_KEY}`, `VAPID_SUBJECT=${VAPID_SUBJECT}`.
- **`tms-client`:** ensure production Docker images include `COPY --from=builder /app/public ./public` so `/manifest.json`, `/sw.js`, and `/icons/*` are served properly.
- **`gateway` (`nginx:1.27-alpine`):** mounts `~/tms-server/gateway-config/default.conf`, listens on `127.0.0.1:3001` only.
- **`tms-admin`:** binds to `127.0.0.1:3002` only.

Launch the full stack:

```bash
cd ~/tms-server
docker compose up -d
```

Lock permissions on any backup compose files:

```bash
chmod 600 ~/tms-server/docker-compose.yml.bak* 2>/dev/null || true
```

---

## 7. Run Database Migrations & Smoke-Test Everything

For each backend service (`tms-task`, `tms-group`, `tms-chat`, `tms-notification`), apply Prisma schema migrations (`npx prisma migrate deploy` from the service repo or container) and verify:

```bash
# 1. All containers healthy/running
docker ps --format 'table {{.Names}}\t{{.Image}}\t{{.Status}}'

# 2. HTTP & PWA endpoint checks (expect 200, 200, 401, 200, 200)
curl -s -o /dev/null -w 'app:%{http_code}\n' https://<YOUR_APP_DOMAIN>/
curl -s -o /dev/null -w 'admin:%{http_code}\n' https://<YOUR_ADMIN_DOMAIN>/
curl -s -o /dev/null -w 'auth_me:%{http_code}\n' https://<YOUR_APP_DOMAIN>/api/auth/me
curl -s -o /dev/null -w 'manifest:%{http_code}\n' https://<YOUR_APP_DOMAIN>/manifest.json
curl -s -o /dev/null -w 'sw:%{http_code}\n' https://<YOUR_APP_DOMAIN>/sw.js

# 3. Verify Redis Pub/Sub & Web Push VAPID initialization
docker logs --tail 20 tms-server-tms-group-1 | grep -i redis
docker logs --tail 20 tms-server-tms-task-1 | grep -i "Subscribed to Redis"
docker logs tms-server-tms-notification-1 2>&1 | grep -i "Web Push (VAPID) initialized"
```

---

## 8. Post-Install Functional Verification Checklist

1. **Self-register** a new user → confirm `emailVerified` allows immediate login.
2. **Create a group** → verify **Excel Import** and **Invite Members** buttons appear even with 0 projects.
3. **Download 7-column Excel template** → preview & import → confirm exact task count (no duplicates) and dates display properly.
4. **Accept invitation** as the invited staff → verify `pending_assignment` flips to `todo` immediately and the user appears in **Group Chat**.
5. **Send a 1-1 Direct Message** from the **Personal** tab → verify real-time delivery.
6. **Drag a task across columns on mobile** → confirm the status updates and no drag ghost stays stuck.
7. **Enable Mobile Web Push** (on iOS 16.4+ Safari: **Share → Add to Home Screen** first; on Android: directly in browser) → open Bell panel → tap **Enable Push** → verify OS pop-up notifications arrive for Task updates, Group Invitations, and incoming Group/1-1 Chat messages.
8. **Open `tms-admin`** as an `admin` account → verify all 5 services report healthy latency in the Overview panel and 24-hour SSO sessions stay active without premature 30-minute logouts.

---

## 9. Automatic Updates (Watchtower + GitHub Actions)

Configure GitHub Actions in each repository to push `:develop` images to Docker Hub. **Watchtower** (`containrrr/watchtower:latest`) monitors running containers and rolls out newly pushed images automatically (~2 minutes after push).

> **Operational Gotcha:** Watchtower recreates containers using their **existing** runtime environment variables. Whenever new environment keys (such as `VAPID_*`) are added to `~/tms-server/.env` and `docker-compose.yml`, run `docker compose pull <service> && docker compose up -d <service>` once manually so Docker Compose injects the newly declared variables.

For incidents or rollbacks, see [runbooks.md](./runbooks.md).
