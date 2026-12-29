---
title: TMS Task Service - Developer Guide
doc-type: Implementation Guide
author: TMS Platform & Infrastructure Team
status: Active
version: 1.0
last-updated: 2026-06-10
classification: Internal – Development / Implementation
---

# 1. Purpose

This document provides the **developer guide** for the TMS Task Service (`tms-task`) — the core microservice handling personal tasks, group tasks, and approval workflows.

The purpose of this guide is to:

- Explain how to run and develop the tms-task service locally
- Document the API endpoints and business rules
- Provide state machine reference for task workflows
- Guide deployment to production server

---

# 2. Service Overview

| Property | Value |
|---|---|
| Service name | `tms-task` |
| Framework | NestJS (TypeScript) |
| ORM | Prisma 7 |
| Database | PostgreSQL 16 (`tms_task_db`) |
| Port (local) | `3010` |
| Port (server) | `3010` (Docker internal) |
| Package Manager | `pnpm` |
| API Gateway path | `/api/tasks/*` |

---

# 3. Prerequisites

## 3.1 Development Machine (Windows)

- Node.js 22+
- pnpm (installed globally: `npm install -g pnpm`)
- SSH access to server (for database)

## 3.2 Database

PostgreSQL running on server `<PROD_VM_IP>:5432`:
- Database: `tms_task_db`
- User: `tms_task_svc`
- Password: in `.env` file (DO NOT commit)

---

# 4. Local Development Setup

## 4.1 First Time Setup

```bash
cd tms-task

# Install dependencies
pnpm install

# Generate Prisma Client
npx prisma generate

# Build
npx nest build
```

## 4.2 Run Development Server

```bash
cd tms-task

# Option 1: Build and run (recommended)
npx nest build; node dist/src/main.js

# Option 2: Watch mode (requires nest-cli.json packageManager: pnpm)
pnpm start:dev
```

Server will start at:
- **API**: `http://localhost:3010`
- **Swagger docs**: `http://localhost:3010/api`

## 4.3 Environment Variables

File: `tms-task/.env`

```env
# Database connection (local dev → server IP)
DATABASE_URL="postgresql://tms_task_svc:<password>@<PROD_VM_IP>:5432/tms_task_db"

# App config
PORT=3010
NODE_ENV=development

# CORS
CORS_ORIGIN=*
```

---

# 5. API Endpoints — Personal Tasks

Base URL: `http://localhost:3010` (local) | `https://api.clound.io.vn` (production)

**Authentication**: Header `x-user-id: <UUID>` (temporary, will be replaced by Keycloak JWT).

## 5.1 Create Personal Task

```
POST /tasks/personal
```

Body:
```json
{
  "title": "Task title (required, 1-255 chars)",
  "description": "Optional description"
}
```

Response: `201 Created` with task object.

## 5.2 List Personal Tasks

```
GET /tasks/personal
```

Query parameters:
| Param | Type | Default | Description |
|---|---|---|---|
| `status` | `todo\|processing\|done` | all | Filter by status |
| `sortBy` | `createdAt\|updatedAt` | `createdAt` | Sort field |
| `sortOrder` | `asc\|desc` | `desc` | Sort direction |
| `page` | number | 1 | Page number |
| `limit` | number | 50 | Items per page |

Response: `200 OK` with `{ data: [...], meta: { total, page, limit, totalPages } }`.

## 5.3 Get One Task

```
GET /tasks/personal/:id
```

Response: `200 OK` with task object. `404` if not found. `403` if not owner.

## 5.4 Update Task

```
PATCH /tasks/personal/:id
```

Body (all optional):
```json
{
  "title": "Updated title",
  "description": "Updated description"
}
```

## 5.5 Update Task Status

```
PATCH /tasks/personal/:id/status
```

Body:
```json
{
  "executionStatus": "processing"
}
```

## 5.6 Delete Task

```
DELETE /tasks/personal/:id
```

Response: `200 OK` with `{ message: "Task đã xóa thành công" }`.

---

# 6. State Machine — Personal Tasks

```
           ┌──────────────────────────────┐
           │                              │
           ▼                              │
       ┌────────┐                  ┌────────────┐
       │  Todo  │ ──────────────→  │ Processing │
       └────────┘  (Start work)    └────────────┘
           ▲                              │
           │       (Reset to Todo)        │ (Mark complete)
           └──────────────────────────────┤
                                          ▼
                                      ┌────────┐
                                      │  Done  │
                                      └────────┘
                                          │
                          (Reopen)        │
                     ┌────────────────────┘
                     ▼
               ┌────────────┐
               │ Processing │
               └────────────┘
```

### Valid Transitions

| From | To | Action | Allowed By |
|---|---|---|---|
| `todo` | `processing` | Start work | Owner |
| `processing` | `done` | Mark complete | Owner |
| `done` | `processing` | Reopen | Owner |
| `processing` | `todo` | Reset to Todo | Owner |

### Invalid Transitions

| From | To | Reason |
|---|---|---|
| `todo` | `done` | Must go through `processing` first |
| `done` | `todo` | Must go through `processing` first |

---

# 7. Project Structure

```
tms-task/
├── .env                          # Environment variables (NOT committed)
├── .dockerignore                 # Docker build exclusions
├── .gitignore
├── Dockerfile                    # Multi-stage production build
├── nest-cli.json                 # NestJS CLI config (pnpm)
├── package.json                  # Dependencies (type: module)
├── pnpm-lock.yaml
├── prisma.config.ts              # Prisma 7 config (datasource URL)
├── tsconfig.json
├── tsconfig.build.json
├── prisma/
│   ├── schema.prisma             # Database schema (4 tables)
│   └── migrations/               # SQL migration history
├── generated/
│   └── prisma/                   # Auto-generated Prisma Client
├── src/
│   ├── main.ts                   # App bootstrap (CORS, Swagger, Validation)
│   ├── app.module.ts             # Root module
│   ├── prisma/
│   │   ├── prisma.module.ts      # Global Prisma module
│   │   └── prisma.service.ts     # Prisma 7 + PrismaPg adapter
│   └── task/
│       ├── task.module.ts        # Task feature module
│       ├── task.controller.ts    # REST API controller
│       ├── task.service.ts       # Business logic + state machine
│       └── dto/
│           ├── index.ts
│           ├── create-personal-task.dto.ts
│           ├── update-personal-task.dto.ts
│           └── update-task-status.dto.ts
└── test/                         # E2E tests
```

---

# 8. Database Schema

4 tables in `tms_task_db`:

| Table | Purpose |
|---|---|
| `tasks` | Core task entity — personal + group contexts |
| `unassigned_tasks` | Backup pool when staff leaves group |
| `task_comments` | Threaded comments on tasks |
| `approval_audit_log` | Compliance trail for approval actions |

Schema defined in: `prisma/schema.prisma`

### Run Migration

```bash
npx prisma migrate dev --name <migration_name>
```

### Generate Client

```bash
npx prisma generate
```

---

# 9. Deployment to Server

## 9.1 Build Docker Image

```bash
cd tms-task
docker build -t haivinh9051/tms-task:develop .
docker push haivinh9051/tms-task:develop
```

## 9.2 Server Docker Compose

Microservices are defined in `~/tms-server/docker-compose.override.yml`:

```yaml
services:
  tms-task:
    image: haivinh9051/tms-task:develop
    restart: unless-stopped
    environment:
      - DATABASE_URL=postgresql://tms_task_svc:<password>@postgres:5432/tms_task_db
      - PORT=3010
      - NODE_ENV=production
      - CORS_ORIGIN=https://app.clound.io.vn,https://admin.clound.io.vn
    networks:
      - tms-net
    depends_on:
      - postgres
```

## 9.3 Start on Server

```bash
cd ~/tms-server
docker compose up -d tms-task
```

## 9.4 Auto-update (Watchtower)

Label `com.centurylinklabs.watchtower.enable=true` enables automatic image pull and restart when new images are pushed.

---

# 10. Troubleshooting

| Issue | Solution |
|---|---|
| `Cannot find module 'generated/prisma/client.js'` | Run `npx prisma generate` |
| `exports is not defined in ES module scope` | Ensure `"type": "module"` in package.json |
| `P3014: Could not create shadow database` | User needs CREATEDB permission |
| `DATABASE_URL not set` | Check `.env` file exists |
| `Connection refused` on port 3010 | Service not running, check `docker ps` |

---

# 11. References

- [TMS Task Domain Spec](../../architecture/platform/TMS-Task-Domain-Spec-REVISED.md)
- [TMS API Gateway Guide](../operator/TMS-API-Gateway-Guide.md)
- [TMS Database Setup Guide](../operator/TMS-Database-Setup-Guide.md)
- [TMS Technology Stack Standard](../../architecture/foundation/TMS-Technology-Stack-Standard.md)

---

Document Status: Active
Last Updated: 2026-06-10
