---
title: TMS API Gateway Implementation Guide
doc-type: Implementation Guide
author: TMS Platform & Infrastructure Team
status: Active
version: 1.0
last-updated: 2026-06-10
classification: Internal – Operations / Implementation
---

# 1. Purpose

This document defines the **standard implementation procedure** for the TMS API Gateway — the single entry point for all backend microservices.

The purpose of this guide is to:

- Explain the API Gateway routing architecture
- Provide the Nginx configuration reference
- Document how to add new microservices to the gateway
- Ensure consistent routing across environments (local dev and production)

---

# 2. Architecture Overview

## 2.1 Traffic Flow

```
Internet → Cloudflare → Cloudflare Tunnel → Ubuntu Server → Nginx Gateway → Microservices

                    ┌─────────────────────────────────────┐
                    │         Cloudflare DNS               │
                    │                                     │
                    │  app.clound.io.vn   ─┐              │
                    │  admin.clound.io.vn  ├→ CF Tunnel ──┼──→ 127.0.0.1:3003
                    │  api.clound.io.vn   ─┘              │
                    │  auth.clound.io.vn ───→ CF Tunnel ──┼──→ 127.0.0.1:8081
                    └─────────────────────────────────────┘
                                                              │
                                                              ▼
                    ┌─────────────────────────────────────┐
                    │     Nginx Gateway (:3003→:3001)      │
                    │                                     │
                    │  admin.clound.io.vn → tms-admin:3000 │
                    │  app.clound.io.vn   → tms-client:3000│
                    │  api.clound.io.vn:                   │
                    │    /api/tasks/*  → tms-task:3010     │
                    │    /api/users/*  → tms-user:3011     │
                    │    /api/groups/* → tms-group:3012    │
                    │    /api/notifications/* → :3013      │
                    │    /api/chat/*   → tms-chat:3014     │
                    └─────────────────────────────────────┘
```

## 2.2 Subdomain Mapping

| Subdomain | Target | Purpose |
|---|---|---|
| `app.clound.io.vn` | tms-client:3000 | Frontend user application |
| `admin.clound.io.vn` | tms-admin:3000 | Frontend admin application |
| `api.clound.io.vn` | Nginx Gateway | **API Gateway — single entry for all microservices** |
| `auth.clound.io.vn` | Keycloak:8080 | Identity & authentication |

## 2.3 Microservice Port Mapping

| Service | Port | API Path | Status |
|---|---|---|---|
| tms-task | 3010 | `/api/tasks/*` | ✅ Active |
| tms-user | 3011 | `/api/users/*` | 🔜 Planned |
| tms-group | 3012 | `/api/groups/*` | 🔜 Planned |
| tms-notification | 3013 | `/api/notifications/*` | 🔜 Planned |
| tms-chat | 3014 | `/api/chat/*` | 🔜 Planned |

---

# 3. Prerequisites

## 3.1 Infrastructure Requirements

- Ubuntu Server 22.04 LTS with Docker installed
- Cloudflare account with tunnel configured
- DNS records for `api.clound.io.vn` pointing to tunnel

## 3.2 Platform Dependencies

- Docker & Docker Compose
- Cloudflare Tunnel (`cloudflared`) running as daemon
- Gateway container (`nginx:1.27-alpine`)

## 3.3 Access Requirements

- SSH access to server (`<SSH_USER>@<PROD_VM_IP>`)
- Cloudflare dashboard access (DNS management)

---

# 4. Cloudflare Configuration

## 4.1 DNS Records

All subdomains are CNAME records pointing to the Cloudflare Tunnel:

```
api.clound.io.vn     CNAME  c40c621f-824d-482c-a7fc-1ee7feca2e7b.cfargotun...  Proxied
app.clound.io.vn     CNAME  c40c621f-824d-482c-a7fc-1ee7feca2e7b.cfargotun...  Proxied
admin.clound.io.vn   CNAME  c40c621f-824d-482c-a7fc-1ee7feca2e7b.cfargotun...  Proxied
auth.clound.io.vn    CNAME  c40c621f-824d-482c-a7fc-1ee7feca2e7b.cfargotun...  Proxied
```

## 4.2 Tunnel Config

File: `~/.cloudflared/config.yml`

```yaml
tunnel: c40c621f-824d-482c-a7fc-1ee7feca2e7b
credentials-file: /home/vinh/.cloudflared/c40c621f-....json

ingress:
  - hostname: api.clound.io.vn
    service: http://127.0.0.1:3003

  - hostname: app.clound.io.vn
    service: http://127.0.0.1:3003

  - hostname: admin.clound.io.vn
    service: http://127.0.0.1:3003

  - hostname: auth.clound.io.vn
    service: http://127.0.0.1:8081

  - service: http_status:404
```

---

# 5. Gateway Nginx Configuration

## 5.1 Config Location

```
~/tms-server/gateway/default.conf
```

Mounted into gateway container via Docker Compose volume.

## 5.2 Key Design Decisions

1. **Variable upstream** (`set $upstream ...`): Nginx resolves DNS at request time, not at startup. This prevents the gateway from crashing when a microservice is not yet deployed.

2. **Docker DNS resolver** (`resolver 127.0.0.11`): Uses Docker's internal DNS to resolve container names.

3. **URL rewriting** (`rewrite ^/api/(.*) /$1 break`): Strips the `/api` prefix before forwarding to microservices.

## 5.3 Adding a New Microservice

To add a new service to the gateway, add a location block:

```nginx
# In the api.clound.io.vn server block:
location /api/<service-name>/ {
    set $upstream http://<container-name>:<port>;
    proxy_pass $upstream;
    rewrite ^/api/(.*) /$1 break;

    proxy_set_header Host $host;
    proxy_set_header X-Real-IP $remote_addr;
    proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    proxy_set_header X-Forwarded-Proto $scheme;
    proxy_set_header X-Request-ID $request_id;
}
```

Then reload:

```bash
docker exec tms-server-gateway-1 nginx -t
docker exec tms-server-gateway-1 nginx -s reload
```

---

# 6. Docker Compose Configuration

## 6.1 Main File

`~/tms-server/docker-compose.yml` — contains frontend apps, database, redis, gateway.

## 6.2 Override File

`~/tms-server/docker-compose.override.yml` — contains backend microservices.

Docker Compose automatically merges both files.

### Adding a New Microservice

```yaml
services:
  tms-<service>:
    image: ${SERVICE_IMAGE:-haivinh9051/tms-<service>:develop}
    restart: unless-stopped
    environment:
      - DATABASE_URL=postgresql://<user>:<password>@postgres:5432/<db_name>
      - PORT=<port>
      - NODE_ENV=production
      - CORS_ORIGIN=https://app.clound.io.vn,https://admin.clound.io.vn
    labels:
      - "com.centurylinklabs.watchtower.enable=true"
    networks:
      - tms-net
    depends_on:
      - postgres
```

---

# 7. Environment Comparison

## 7.1 Local Development (Windows)

```
Frontend → http://localhost:3000 (tms-client)
           http://localhost:3002 (tms-admin)

Backend  → http://localhost:3010/tasks/personal  (tms-task trực tiếp)
           http://localhost:3010/api              (Swagger docs)

Database → postgresql://...@<PROD_VM_IP>:5432  (trỏ trực tiếp tới server)
```

**Chạy local dev:**

```bash
cd tms-task
npx nest build; node dist/src/main.js
# Hoặc: pnpm start:dev (nếu đã fix nest-cli.json)
```

## 7.2 Production (Server)

```
Frontend → https://app.clound.io.vn
           https://admin.clound.io.vn

Backend  → https://api.clound.io.vn/api/tasks/personal
           https://api.clound.io.vn/api/docs          (Swagger docs)

Database → postgresql://...@postgres:5432  (Docker internal network)
```

---

# 8. Validation Checklist

- [x] Gateway config syntax valid (`nginx -t`)
- [x] Gateway reload successful
- [x] `api.clound.io.vn` DNS record exists on Cloudflare
- [x] Cloudflare tunnel routes `api.clound.io.vn` → `127.0.0.1:3003`
- [x] Health check: `https://api.clound.io.vn/health`
- [ ] tms-task Docker image built and pushed (pending CI/CD)
- [ ] `docker compose up -d` with override file

---

# 9. Common Failure Scenarios

| Issue | Cause | Solution |
|---|---|---|
| `502 Bad Gateway` | Microservice container not running | Check `docker ps`, start the service |
| `host not found in upstream` | Nginx can't resolve container name | Use `set $variable` pattern with resolver |
| `Connection refused` | Port mismatch | Verify PORT env var matches gateway config |
| `CORS error` in browser | CORS_ORIGIN not set | Add domain to CORS_ORIGIN env |

---

# 10. References

- [TMS Software Architecture Overview](../../architecture/foundation/TMS-Software-Architecture-Overview.md)
- [TMS Technology Stack Standard](../../architecture/foundation/TMS-Technology-Stack-Standard.md)
- [TMS Repository Architecture](../../architecture/foundation/TMS-Repository-Architecture.md)
- [TMS Database Setup Guide](TMS-Database-Setup-Guide.md)
- [Cloudflare Tunnel Deployment Guide](../DEPLOYMENT-CLOUDFLARE-GUIDE.md)

---

Document Status: Active
Last Updated: 2026-06-10
