---
title: START HERE - TMS Documentation Reading Guide
doc-type: Documentation Guide
author: TMS Architecture Team
status: Active
version: 2.0
last-updated: 2026-04-06
classification: Internal - Canonical Entry Point
---

# START HERE - TMS Documentation Reading Guide

This repository is not meant to be read top-to-bottom.

Documents are organized by role, domain, and lifecycle responsibility. This guide tells you which documents to read and in what order.

## 1. Canonical Reading Path

1. [TMS Documentation Hub](./README.md)
2. [Enterprise Overview](./learning/overview/TMS-Enterprise-Overview.md)
3. [Glossary](./knowledge/glossary/TMS-Glossary.md)
4. [Architecture Index](./architecture/README.md)
5. [Repository Architecture](./architecture/foundation/TMS-Repository-Architecture.md)
6. [Task Domain Spec](./architecture/platform/TMS-Task-Domain-Spec.md)
7. [Lifecycle Index](./lifecycle/README.md)
8. [Governance Index](./governance/README.md)

## 2. Reading Levels

- Level 1: Business and product context
- Level 2: Technical architecture and implementation rules
- Level 3: Deep system design, lifecycle control, and operational rules
- Level 4: Complex edge cases and specialized reference material

## 3. Role Paths

### Backend Developers (First 4 Hours)

1. **[Backend Developer Onboarding](./guides/onboarding/Backend-Developer-Onboarding.md)** ⭐ **START HERE**
2. [Enterprise Overview](./learning/overview/TMS-Enterprise-Overview.md)
3. [Repository Architecture](./architecture/foundation/TMS-Repository-Architecture.md)
4. [Task Domain Spec](./architecture/platform/TMS-Task-Domain-Spec.md)
5. [Database Design](./architecture/platform/TMS-Database-Design-Migration.md)

### DevOps and Operators (First 3 Hours)

1. **[DevOps Operator Onboarding](./guides/onboarding/DevOps-Operator-Onboarding.md)** ⭐ **START HERE**
2. [CI/CD Complete Setup Guide](./guides/CI-CD-COMPLETE-SETUP.md)
3. [Cloudflare Tunnel Deployment Guide](./guides/DEPLOYMENT-CLOUDFLARE-GUIDE.md)
4. [Deployment Reference & Monitoring](./knowledge/DEPLOYMENT-REFERENCE.md)
5. [Lifecycle Index](./lifecycle/README.md)
6. [Operations & Runbooks](./lifecycle/operations/README.md)

### Architects and Tech Leads

1. [Platform Big Picture](./architecture/platform/TMS-Platform-Big-Picture.md)
2. [Software Architecture Overview](./architecture/foundation/TMS-Software-Architecture-Overview.md)
3. [Technology Stack Standard](./architecture/foundation/TMS-Technology-Stack-Standard.md)
4. [Task Domain Spec](./architecture/platform/TMS-Task-Domain-Spec.md)
5. [Database Design](./architecture/platform/TMS-Database-Design-Migration.md)
6. **Architecture Decisions:** [ADR Index](./architecture/decisions/)

## 4. What To Read First

- Start with the documentation hub if you want the shortest path.
- Open the repository architecture doc if you want to understand the repo landscape.
- Open the platform big picture if you want the system shape and the major components.

## 5. Repository Map

TMS is organized as four separate repositories:

| Repository | Role | Domain | Port (Dev) |
|------------|------|--------|-----------|
| `tms-documentation` | Docs-only repository for architecture, governance, lifecycle, and guides | - | - |
| `tms-backend` | Backend API, business logic, task/group management | api.clound.io.vn | 3000 |
| `tms-admin` | Administration and support console (Angular) | admin.clound.io.vn | 4173 |
| `tms-client` | Main end-user application (Next.js) | app.clound.io.vn | 5173 |

**Authentication:** Both frontend applications (tms-admin & tms-client) authenticate via Keycloak OAuth2/OIDC. Backend API validates tokens via Keycloak.  
**Keycloak:** Separate identity provider deployment (See: [KEYCLOAK-COMPLETE-INDEX.md](guides/KEYCLOAK-COMPLETE-INDEX.md))

## 6. Quick Answers - Where to Find Everything

**Onboarding & Getting Started:**
- I'm a new backend developer: [Backend Developer Onboarding](./guides/onboarding/Backend-Developer-Onboarding.md)
- I'm a new DevOps/operator: [DevOps Operator Onboarding](./guides/onboarding/DevOps-Operator-Onboarding.md)

**Architecture & Design Decisions:**
- Why did you choose Keycloak for auth? [ADR-001: Keycloak OAuth2](./architecture/decisions/ADR-001-Keycloak-OAuth2.md)
- Why the 3-tier role system? [ADR-002: 3-Tier Roles](./architecture/decisions/ADR-002-3-Tier-Roles.md)
- Why separate personal/group/subtask contexts? [ADR-003: Task Contexts](./architecture/decisions/ADR-003-Task-Contexts.md)
- Why PostgreSQL with UUIDs & soft deletes? [ADR-004: PostgreSQL Design](./architecture/decisions/ADR-004-PostgreSQL-Design.md)

**Security & Authentication:**
- How does Keycloak work? [Keycloak Security Model](./architecture/security/Keycloak-Security-Model.md)
- How are permissions decided? [TMS Authorization Model](./architecture/security/TMS-Authorization-Model.md)

**Roles & Permissions (Canonical):**
- Complete role definitions: [Roles & Permissions](./knowledge/canonical/TMS-Roles-And-Permissions-Canonical.md)
- Task states & workflows: [Task States & Workflows](./knowledge/canonical/Task-States-And-Workflows-Canonical.md)
- All TMS terms defined: [Glossary](./knowledge/canonical/TMS-Glossary-Canonical.md)

**FAQ (Troubleshooting):**
- Keycloak errors? [Keycloak FAQ](./learning/faq/Keycloak-FAQ.md) (16 common errors)
- Database questions? [Database FAQ](./learning/faq/Database-FAQ.md)
- Task management workflow? [Task Management FAQ](./learning/faq/Task-Management-FAQ.md)

**Setup & Configuration:**
- How do I set up Keycloak on Ubuntu? [Keycloak Ubuntu Setup](./guides/operator/Keycloak-Ubuntu-Setup.md)
- How do I set up CI/CD deployment? [CI/CD Complete Setup Guide](./guides/CI-CD-COMPLETE-SETUP.md)
- How do I configure Cloudflare Tunnel? [Cloudflare Tunnel Deployment Guide](./guides/DEPLOYMENT-CLOUDFLARE-GUIDE.md)

**Repository Structure:**
- What's in each folder? [Repository Architecture](./architecture/foundation/TMS-Repository-Architecture.md)
- What services run where? [Deployment Reference](./knowledge/DEPLOYMENT-REFERENCE.md)

**Other Questions:**
- How is the environment promoted? [Environment Promotion Standard](./governance/policies/TMS-Environment-Promotion.md)
- What's the task management business logic? [Task Domain Spec](./architecture/platform/TMS-Task-Domain-Spec.md)
- What does the database look like? [Database Design](./architecture/platform/TMS-Database-Design-Migration.md)

---

## 7. Document Organization Map

This is how the new documentation is organized by purpose:

### By Purpose

**📚 Learning (Read First - No Prerequisites)**
- [FAQ - Keycloak](./learning/faq/Keycloak-FAQ.md) (16 common errors solved)
- [FAQ - Database](./learning/faq/Database-FAQ.md) (Schema & design Q&A)
- [FAQ - Task Management](./learning/faq/Task-Management-FAQ.md) (Workflow & permission Q&A)
- [Onboarding - Backend Developers](./guides/onboarding/Backend-Developer-Onboarding.md) (4-6 hour first month)
- [Onboarding - DevOps Operators](./guides/onboarding/DevOps-Operator-Onboarding.md) (2-3 hour daily ops)

**🏗️ Architecture (Deep Dives - For Understanding System)**
- Decisions (Why we chose this):
  - [ADR-001: Why Keycloak](./architecture/decisions/ADR-001-Keycloak-OAuth2.md)
  - [ADR-002: Why 3-Tier Roles](./architecture/decisions/ADR-002-3-Tier-Roles.md)
  - [ADR-003: Why Task Contexts](./architecture/decisions/ADR-003-Task-Contexts.md)
  - [ADR-004: Why PostgreSQL Design](./architecture/decisions/ADR-004-PostgreSQL-Design.md)

- Security (How it works):
  - [Keycloak Security Model](./architecture/security/Keycloak-Security-Model.md) (OAuth2, OIDC, tokens)
  - [TMS Authorization Model](./architecture/security/TMS-Authorization-Model.md) (Permissions, contexts)

**🧠 Knowledge (Reference - Source of Truth)**
- [Roles & Permissions Canonical](./knowledge/canonical/TMS-Roles-And-Permissions-Canonical.md) (All role definitions)
- [Task States & Workflows Canonical](./knowledge/canonical/Task-States-And-Workflows-Canonical.md) (Complete state machine)
- [Glossary Canonical](./knowledge/canonical/TMS-Glossary-Canonical.md) (50+ term definitions)

**🛠️ Guides (Step-by-Step - How to Do Things)**
- [Keycloak Ubuntu Setup](./guides/operator/Keycloak-Ubuntu-Setup.md) (Setup in 6 steps)
- [CI/CD Complete Setup](./guides/CI-CD-COMPLETE-SETUP.md) (Deployment)
- [Cloudflare Tunnel Guide](./guides/DEPLOYMENT-CLOUDFLARE-GUIDE.md) (Expose to internet)

### By Audience

| Role | Start With | Then Read | For Reference |
|------|-----------|-----------|----------------|
| **Backend Dev** | [Backend Onboarding](./guides/onboarding/Backend-Developer-Onboarding.md) | [Architecture Decisions](./architecture/decisions/), [Security Model](./architecture/security/) | [FAQ](./learning/faq/), [Canonical](./knowledge/canonical/) |
| **DevOps Ops** | [DevOps Onboarding](./guides/onboarding/DevOps-Operator-Onboarding.md) | [CI/CD Setup](./guides/CI-CD-COMPLETE-SETUP.md), [Keycloak Setup](./guides/operator/Keycloak-Ubuntu-Setup.md) | [FAQ](./learning/faq/), [Deployment Reference](./knowledge/DEPLOYMENT-REFERENCE.md) |
| **Architect** | [Platform Big Picture](./architecture/platform/TMS-Platform-Big-Picture.md) | [Architecture Decisions](./architecture/decisions/), [Security Model](./architecture/security/) | [Canonical](./knowledge/canonical/), [Database Design](./architecture/platform/TMS-Database-Design-Migration.md) |
| **New Team Member** | This document (START-HERE) | Your role's onboarding | Role-specific docs |

### By Phase

| Phase | Documents | Purpose |
|-------|-----------|---------|
| **Phase 1: Learn** | FAQ, Onboarding, Glossary | Understand what TMS is + Get your environment working |
| **Phase 2: Understand** | Architecture Decisions, Security Models, Canonical | Deep dive into why and how |
| **Phase 3: Do Work** | Setup Guides, Onboarding Checklists | Execute your role |
| **Phase 4: Master** | All architecture docs, Deep reference | Become expert |

---

**Last Updated:** 2026-04-12 (Phase 7: Added comprehensive navigation)
