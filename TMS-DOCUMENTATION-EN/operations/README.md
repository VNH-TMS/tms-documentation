# Operations

## Contents

- [environments.md](./environments.md) — **Local vs Production (and future Staging) matrix** covering all endpoints, ports, Keycloak URLs/redirect URIs, DBs, and secret separation.
- [deployment-guide.md](./deployment-guide.md) — **Complete zero-to-production setup guide** (Ubuntu VM, all 16 `.env` keys, Keycloak 26.6, Postgres DBs, Docker Compose, Nginx, Watchtower, and verification checklist).
- [runbooks.md](./runbooks.md) — Deployment, health-check, rollback, and incident-response procedures for Production.

## 1. Production Deployment Model

- **Host:** Ubuntu VM (`<SSH_USER>@<PROD_VM_IP>`), compose stack directory `~/tms-server/`.
- **Container Orchestration:** Docker Compose + **Watchtower** (`containrrr/watchtower:latest`). *(Note: **Dokploy `v0.29.13`** is installed strictly as an optional host CPU/RAM and container monitoring dashboard and is not required to deploy VNH-TMS.)*
- **CI/CD Pipeline:**
  1. Push commits to `origin/develop` on GitHub.
  2. GitHub Actions builds and pushes Docker images to Docker Hub (`haivinh9051/<service>:develop`).
  3. Watchtower automatically pulls updated images and restarts containers (**~2 minutes** end-to-end).

## 2. Required Environment Variables (Secrets Redacted)

| Service | Critical Variables |
|---|---|
| `tms-group` | `DATABASE_URL=<REDACTED>`, `REDIS_URL=<REDACTED>`, `NOTIFICATION_SERVICE_URL=http://tms-notification:3040`, `INTERNAL_SECRET=<REDACTED>`, `KEYCLOAK_*=<REDACTED>` |
| `tms-task` | `DATABASE_URL=<REDACTED>`, `REDIS_URL=<REDACTED>`, `NOTIFICATION_SERVICE_URL=http://tms-notification:3040`, `GROUP_SERVICE_URL=http://tms-group:3020`, `INTERNAL_SECRET=<REDACTED>`, `KEYCLOAK_TASK_CLIENT_ID=tms-task-service`, `KEYCLOAK_TASK_CLIENT_SECRET=<REDACTED>` |
| `tms-notification` | `DATABASE_URL=<REDACTED>`, `INTERNAL_SECRET=<REDACTED>` |
| `tms-chat` | `DATABASE_URL=<REDACTED>`, `REDIS_URL=<REDACTED>`, `CHAT_SOCKET_TICKET_SECRET=<REDACTED>`, `INTERNAL_SECRET=<REDACTED>` |
| `tms-client` / `tms-admin` | `NEXTAUTH_SECRET=<REDACTED>`, `KEYCLOAK_ISSUER=<REDACTED>`, `KEYCLOAK_CLIENT_ID=<REDACTED>`, `KEYCLOAK_CLIENT_SECRET=<REDACTED>` |

## 3. V2 Operational Roadmap
- Move evidence attachments to cloud object storage (S3 / Cloudflare R2).
- Automate off-VM `pg_dump` backups for both PostgreSQL clusters.
- Add automated E2E tests in GitHub Actions prior to publishing `:develop` images.
- Add rate limiting and proactive monitoring/alerting (Uptime Kuma / Prometheus + Grafana).
