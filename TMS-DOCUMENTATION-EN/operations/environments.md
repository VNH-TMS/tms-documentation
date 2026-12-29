# Environments Matrix (`Local` vs `Production` & Future `Staging`)

VNH-TMS currently operates **two active environments**: **Local Development** and **Production**. A third **Staging** slot is documented below so the team can introduce it later without redesigning endpoints or Keycloak configuration.

---

## 1. Service Endpoints & Ports

| Component | Local Development | Production (Live) | Staging *(Optional V2)* |
|---|---|---|---|
| **`tms-client`** | `http://localhost:3000` | `https://app.clound.io.vn/` (`:3000` behind gateway) | `https://staging-app.<domain>` |
| **`tms-admin`** | `http://localhost:3002` | `https://admin.clound.io.vn/` (`127.0.0.1:3002`) | `https://staging-admin.<domain>` |
| **`tms-gateway`** | `http://localhost:3001` (optional) | `127.0.0.1:3001` (Nginx `1.27-alpine`) | `127.0.0.1:3001` (separate host/stack) |
| **`tms-task`** | `http://localhost:3010` | `http://tms-task:3010` (Docker internal only) | `http://tms-task:3010` |
| **`tms-group`** | `http://localhost:3020` | `http://tms-group:3020` (Docker internal only) | `http://tms-group:3020` |
| **`tms-notification`** | `http://localhost:3040` | `http://tms-notification:3040` (Docker internal only) | `http://tms-notification:3040` |
| **`tms-chat`** | `http://localhost:3050` | `http://tms-chat:3050` (Docker internal only) | `http://tms-chat:3050` |
| **Chat WebSocket** | `ws://localhost:3050/socket.io` | `wss://app.clound.io.vn/socket.io` | `wss://staging-app.<domain>/socket.io` |
| **Notification WS** | `ws://localhost:3040/socket.io` | `wss://app.clound.io.vn/notification-ws/socket.io` | `wss://staging-app.<domain>/notification-ws/socket.io` |
| **PWA & Web Push BFF** | `http://localhost:3000/manifest.json`, `/sw.js`, `/api/notifications/push/*` | `https://app.clound.io.vn/manifest.json`, `/sw.js`, `/api/notifications/push/*` | `https://staging-app.<domain>/api/notifications/push/*` |

---

## 2. Keycloak SSO Separation (`realm: tms`)

| Setting | Local Development | Production (Live) |
|---|---|---|
| **Issuer (`KEYCLOAK_ISSUER`)** | `http://localhost:8080/realms/tms` *(or `/auth/realms/tms` if `KC_HTTP_RELATIVE_PATH=/auth`)* | `https://<YOUR_SSO_DOMAIN>/auth/realms/tms` |
| **JWKS (`KEYCLOAK_JWKS_URL`)** | `http://localhost:8080/realms/tms/protocol/openid-connect/certs` | `https://<YOUR_SSO_DOMAIN>/auth/realms/tms/protocol/openid-connect/certs` |
| **Token (`KEYCLOAK_TOKEN_URL`)** | `http://localhost:8080/realms/tms/protocol/openid-connect/token` | `https://<YOUR_SSO_DOMAIN>/auth/realms/tms/protocol/openid-connect/token` |
| **Valid Redirect URIs (`tms-client`)** | `http://localhost:3000/*` | `https://app.clound.io.vn/*` |
| **Valid Redirect URIs (`tms-admin`)** | `http://localhost:3002/*` | `https://admin.clound.io.vn/*` |
| **Client Secrets & Service Account** | Dedicated local dev secret (never reuse Prod) | Unique secret stored only in `~/tms-server/.env` (`chmod 600`) |
| **Session & Token Lifespan (`realm: tms`)** | Local Keycloak default (or `86400`s if configured) | **`86400`s (24 hours)** across `sso_idle_timeout`, `sso_max_lifespan`, `*_remember_me`, and `access_token_lifespan` |

---

## 3. Data & Secret Isolation

| Resource | Local Development | Production (Live) |
|---|---|---|
| **PostgreSQL** | Local Postgres instance or dev Docker container | `tms-server-postgres-1` (4 isolated least-privilege DB users) |
| **Keycloak DB** | Local Postgres or dev Keycloak container | `tms-keycloak-keycloak-postgres-1` (separate container) |
| **Redis** | `redis://localhost:6379` | `redis://:<REDIS_PASSWORD>@redis:6379` (`tms-server-redis-1`) |
| **Secret Storage** | Uncommitted `.env.local` / `.env` per repo | `~/tms-server/.env` (`600`), never committed to Git |
| **Web Push VAPID Keys** | Optional (graceful no-op if omitted locally) | Unique `VAPID_PUBLIC_KEY`, `VAPID_PRIVATE_KEY=<REDACTED>`, `VAPID_SUBJECT` in `~/tms-server/.env` |
| **Logging & Guard Mode** | Verbose dev logs; `AUTH_GUARD_MODE=enforce` recommended | Structured container logs; `AUTH_GUARD_MODE=enforce` |
| **Deploy Branch** | Local working branch / `develop` | `origin/develop` → GitHub Actions → Docker Hub → Watchtower |

> **Recommendation when adding Staging (3rd environment):** create a separate `staging` branch + Docker tag `:staging` + isolated Postgres/Keycloak realm (`tms-staging`) so test data never touches Production users.
