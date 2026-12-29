---
title: Task Management System - Repository Architecture
doc-type: Architecture Overview
author: TMS Architecture Team
status: Active
version: 2.0
last-updated: 2026-04-18
classification: Internal - Technical Standards
---

# Repository Architecture

This document defines the official repository architecture and governance model for TMS.

Its purpose is to:

- Establish clear repository boundaries and responsibilities
- Define approved repository categories and ownership
- Keep documentation separate from implementation repositories
- Ensure auditability and scalable repository management

This document is normative. New repositories should follow the current split and rules below.

---

# 1. Scope

This architecture applies to the current TMS repository set:

- `tms-documentation` (docs-only)
- `tms-client` (user-facing frontend)
- `tms-admin` (admin dashboard frontend)
- `tms-gateway` (API gateway)
- `tms-user` (user domain)
- `tms-task` (task domain)
- `tms-group` (group domain)
- `tms-chat` (chat domain)
- `tms-notification` (notification domain)

It also defines the boundary rules for any future repository that may be added later (e.g. web clients, shared packages, or infrastructure).

Out of scope:

- Tool installation steps
- Pipeline implementation details
- Environment-specific configuration

---

# 2. Core Repository Design Principles

- Domain-driven ownership
- One primary concern per repository
- No application code in the documentation repository
- Keep gateway concerns separate from domain services
- Keep domain services separate from each other when they have independent deployment / scaling needs
- Shared code is only allowed when a clear boundary exists
- Add new repositories only when a real boundary exists

---

## 3. Current Repository Map

| Repository | Type | Primary Responsibility |
|------------|------|------------------------|
| `tms-documentation` | Documentation | Architecture, governance, lifecycle, guides, and knowledge |
| `tms-client` | Frontend | User-facing web interface (Next.js) |
| `tms-admin` | Frontend | Admin dashboard and management interface (Next.js) |
| `tms-gateway` | Service | API edge, auth enforcement, routing to domain services |
| `tms-user` | Service | User domain (profile, identity linkage, user preferences) |
| `tms-task` | Service | Task domain (tasks, subtasks, workflows) |
| `tms-group` | Service | Group domain (groups/teams, membership, roles-in-context) |
| `tms-chat` | Service | Collaboration chat (messages, realtime events where applicable) |
| `tms-notification` | Service | Notifications (in-app, email, background dispatch) |

Rules:

- `tms-documentation` is docs-only and contains no runtime code
- `tms-client` and `tms-admin` are frontend-only repositories (Next.js) and contain no backend logic
- `tms-gateway` is the only public entrypoint service and is responsible for request-edge concerns (authn/authz enforcement, routing, throttling)
- Each domain service owns its domain logic and its data access for that domain
- Cross-domain workflows are coordinated explicitly (through gateway orchestration and/or async messaging), not by sharing internal modules across repos
- Each service repository owns its own build, test, and release flow
- Frontend repositories share common CI/CD patterns but operate independently

## 4. Recommended Expansion Rules

If the system grows beyond the current repository set, add a new repository only when one of these boundaries becomes real:

- Shared packages that are reused by more than one service repo
- Additional frontend applications beyond user-facing and admin interfaces
- Infrastructure as code that should be isolated from application source
- Release-state or deployment manifests that need separate ownership

When that happens, create a new repository with a clearly limited purpose instead of expanding an existing one.

Note: `tms-client` and `tms-admin` were added as separate frontend repositories to isolate user and admin experiences, enabling independent feature development and deployment schedules.

---

# 5. Ownership and Responsibility Model

| Repository | Primary Owner | Write Access |
|------------|---------------|--------------|
| `tms-documentation` | Architecture / Governance | Controlled |
| `tms-client` | Frontend / Product | Frontend team + maintainers |
| `tms-admin` | Frontend / Operations | Frontend team + maintainers |
| `tms-gateway` | Platform / Backend | Platform team + backend maintainers |
| `tms-user` | Backend / User domain | Domain team |
| `tms-task` | Backend / Task domain | Domain team |
| `tms-group` | Backend / Group domain | Domain team |
| `tms-chat` | Backend / Collaboration | Domain team |
| `tms-notification` | Backend / Platform | Domain team |

---

# 6. Enforcement Rules

- No application code may be added to the documentation repository
- No gateway and domain service responsibilities may be mixed across repositories by default
- Protected branches are required for production-impacting repositories
- Repository ownership must be visible through Git history and code owners

---

# 7. Non-Goals

- Monorepo for all TMS concerns
- Mixing documentation and source code in the same repository
- Single shared frontend application for all use cases (user + admin integrated)
- Ad-hoc repositories without architectural approval

---

# 8. References

- [Software Architecture Overview](./TMS-Software-Architecture-Overview.md)
- [Technology Stack Standard](./TMS-Technology-Stack-Standard.md)
- [CI/CD Architecture](./TMS-CI-CD.md)


---

**Document Version:** 2.0  
**Last Updated:** April 6, 2026  
**Status:** Active
