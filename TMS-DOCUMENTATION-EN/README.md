# VNH-TMS — Technical & Operations Documentation (Production Standard 2026-12)

> **Version:** `2.0.0-production` | **Last Updated:** `2026-12-28` | **Status:** Production Live (`https://app.clound.io.vn/`, `https://admin.clound.io.vn/`)

---

## 1. Documentation Scope

This is the **official, standalone** technical and operations documentation repository for **VNH-TMS** (7 application repositories + Keycloak 26.6 SSO + PostgreSQL 16 + Redis 7 + Docker Compose / Watchtower):

- **Production Baseline (`overview.md` → `CHANGELOG.md` & `architecture/` core docs):** the single source of truth aligned 100% with live source code, Nginx routing, database schemas, Redis channels, CI/CD, and Production VM state as of `2026-12-28`.
- **Deep Domain & Reference Library (`architecture/`, `documentation/`, `governance/`, `guides/`, `knowledge/`, `learning/`, `lifecycle/`):** comprehensive technical specifications, ADRs, developer/operator guides, governance docs, and domain knowledge (all hardcoded secrets scrubbed to `<REDACTED>`).

## 2. Production Baseline Map (`2026-12`)

| Section | Contents | Audience |
|---|---|---|
| [overview.md](./overview.md) | Business context, system boundaries, 4-tier RBAC, live feature matrix | PO, Mentor, New Engineers |
| [architecture/](./architecture/README.md) | System Mermaid diagram, real `tms-gateway` & `app.module.ts` specs, [service-catalog.md](./architecture/service-catalog.md), [runtime-flows.md](./architecture/runtime-flows.md) | Architect, Backend, DevOps |
| [services/](./services/README.md) | 7 dedicated service specs: [tms-task](./services/tms-task.md), [tms-group](./services/tms-group.md), [tms-notification](./services/tms-notification.md), [tms-chat](./services/tms-chat.md), [tms-client](./services/tms-client.md), [tms-admin](./services/tms-admin.md), [tms-gateway](./services/tms-gateway.md) | Developers |
| [database/](./database/README.md) | Isolated PostgreSQL 16 & Redis 7 platform and [data-contracts.md](./database/data-contracts.md) | Backend, DBA |
| [api/](./api/README.md) | API entry points, JWT/Internal Secret conventions, 7-col Excel contract, [realtime-and-events.md](./api/realtime-and-events.md) | Frontend, Backend, QA |
| [operations/](./operations/README.md) | [Zero-to-Production Setup Guide](./operations/deployment-guide.md), CI/CD Watchtower, [7 Incident Runbooks](./operations/runbooks.md) | DevOps, On-call |
| [security/identity-and-access.md](./security/identity-and-access.md) | Keycloak 26.6 `tms` realm, SSO, 4-tier RBAC, Internal Secret isolation | Security, Admin |
| [standards/](./standards/README.md) | Documentation, Git, UI/UX standards and [reusable templates](./standards/templates.md) | All Teams |
| [CHANGELOG.md](./CHANGELOG.md) | Dated documentation and production release changelog | All Teams |

## 3. Detailed Technical Reference Library

- [architecture/](./architecture/) — System architecture specs, service catalog, runtime flows, and ADRs.
- [documentation/](./documentation/) — Consolidated documentation resources.
- [governance/](./governance/) — Governance processes and project standards.
- [guides/](./guides/) — Developer, deployment, and operator guides.
- [knowledge/](./knowledge/) — Domain knowledge base.
- [learning/](./learning/) — Engineering study and research notes.
- [lifecycle/](./lifecycle/) — Development lifecycle artifacts.

## 4. Maintenance Rules

1. Whenever DB schemas, Redis channels, environment variables, or service ports change, update the matching section (`architecture/` → `standards/`) and append an entry to [CHANGELOG.md](./CHANGELOG.md).
2. Top-level numbered documents (`overview.md`, `CHANGELOG.md`, `architecture/`, `services/`, `database/`, `api/`, `operations/`, `security/`, `standards/`) and `architecture/README.md`, `service-catalog.md`, `runtime-flows.md` serve as the authoritative source of truth whenever historical notes differ.
3. Never commit real passwords, tokens, or secrets into documentation — always use `<REDACTED>`.
