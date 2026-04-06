---
title: Task Management System - Repository Architecture
doc-type: Architecture Overview
author: TMS Architecture Team
status: Active
version: 2.0
last-updated: 2026-04-06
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

- `tms-documentation`
- `tms-backend`
- `tms-client`
- `tms-admin`

It also defines the boundary rules for any future repository that may be added later.

Out of scope:

- Tool installation steps
- Pipeline implementation details
- Environment-specific configuration

---

# 2. Core Repository Design Principles

- Domain-driven ownership
- One primary concern per repository
- No application code in the documentation repository
- Keep backend, client, and admin concerns in separate repositories
- Shared code is only allowed when a clear boundary exists
- Add new repositories only when a real boundary exists

---

## 3. Current Repository Map

| Repository | Type | Primary Responsibility |
|------------|------|------------------------|
| `tms-documentation` | Documentation | Architecture, governance, lifecycle, guides, and knowledge |
| `tms-backend` | Application | API, business logic, data access, background jobs, and auth integration |
| `tms-client` | Application | End-user task experience and collaboration UI |
| `tms-admin` | Application | Administration, support workflows, and operational views |

Rules:

- `tms-documentation` is docs-only and contains no runtime code
- `tms-backend` is the only place for server-side domain logic
- `tms-client` is the only place for the public user-facing web app
- `tms-admin` is the only place for the administrative interface
- Each application repository owns its own build, test, and release flow

## 4. Recommended Expansion Rules

If the system grows beyond the current four repositories, add a new repository only when one of these boundaries becomes real:

- Shared packages that are reused by more than one application repo
- Infrastructure as code that should be isolated from application source
- Release-state or deployment manifests that need separate ownership

When that happens, create a new repository with a clearly limited purpose instead of expanding an existing one.

---

# 5. Ownership and Responsibility Model

| Repository | Primary Owner | Write Access |
|------------|---------------|--------------|
| `tms-documentation` | Architecture / Governance | Controlled |
| `tms-backend` | Backend / Domain Team | Domain Team |
| `tms-client` | Frontend / Product Team | Domain Team |
| `tms-admin` | Admin / Platform Team | Restricted |

---

# 6. Enforcement Rules

- No application code may be added to the documentation repository
- No backend, client, and admin code may be mixed across repositories
- Protected branches are required for production-impacting repositories
- Repository ownership must be visible through Git history and code owners

---

# 7. Non-Goals

- Monorepo for all TMS concerns
- Mixing documentation and source code in the same repository
- Blending backend, client, and admin code into one application repo by default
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
