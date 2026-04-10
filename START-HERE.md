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

### Developers

1. [Enterprise Overview](./learning/overview/TMS-Enterprise-Overview.md)
2. [Repository Architecture](./architecture/foundation/TMS-Repository-Architecture.md)
3. [Task Domain Spec](./architecture/platform/TMS-Task-Domain-Spec.md)
4. [Developer Guides](./guides/developer/README.md)

### DevOps and Operators

1. [CI/CD Complete Setup Guide](./guides/CI-CD-COMPLETE-SETUP.md) ⭐ **START HERE FOR DEPLOYMENT**
2. [Cloudflare Tunnel Deployment Guide](./guides/DEPLOYMENT-CLOUDFLARE-GUIDE.md)
3. [Deployment Reference & Monitoring](./knowledge/DEPLOYMENT-REFERENCE.md)
4. [Lifecycle Index](./lifecycle/README.md)
5. [Operations & Runbooks](./lifecycle/operations/README.md)
6. [CI/CD Architecture](./architecture/foundation/TMS-CI-CD.md)
7. [Operator Guides](./guides/operator/README.md)

### Architects and Tech Leads

1. [Platform Big Picture](./architecture/platform/TMS-Platform-Big-Picture.md)
2. [Software Architecture Overview](./architecture/foundation/TMS-Software-Architecture-Overview.md)
3. [Technology Stack Standard](./architecture/foundation/TMS-Technology-Stack-Standard.md)
4. [Task Domain Spec](./architecture/platform/TMS-Task-Domain-Spec.md)
5. [Database Design](./architecture/platform/TMS-Database-Design-Migration.md)

## 4. What To Read First

- Start with the documentation hub if you want the shortest path.
- Open the repository architecture doc if you want to understand the repo landscape.
- Open the platform big picture if you want the system shape and the major components.

## 5. Repository Map

TMS is organized as four separate repositories:

| Repository | Role |
|------------|------|
| `tms-documentation` | Docs-only repository for architecture, governance, lifecycle, and guides |
| `tms-backend` | Backend API, business logic, and background processing |
| `tms-client` | Main end-user application |
| `tms-admin` | Administration and support console |

## 6. Quick Answers

- Where is the repository landscape documented? [Repository Architecture](./architecture/foundation/TMS-Repository-Architecture.md)
- Where is the platform overview? [Platform Big Picture](./architecture/platform/TMS-Platform-Big-Picture.md)
- Where are the environment rules? [Environment Promotion Standard](./governance/policies/TMS-Environment-Promotion.md)
- How do I set up CI/CD deployment? [CI/CD Complete Setup Guide](./guides/CI-CD-COMPLETE-SETUP.md)
- How do I configure Cloudflare Tunnel? [Cloudflare Tunnel Deployment Guide](./guides/DEPLOYMENT-CLOUDFLARE-GUIDE.md)
- What services are running in production? [Deployment Reference](./knowledge/DEPLOYMENT-REFERENCE.md)

**Last Updated:** 2026-04-06
