---
title: TMS Documentation Hub
doc-type: Documentation Index
author: TMS Architecture Team
status: Active
version: 2.0
last-updated: 2026-04-06
classification: Internal - Documentation Navigation
---

# TMS Documentation Hub

## Getting Started

If you are unsure where to begin, start with:

- [START-HERE.md](START-HERE.md)
- [learning/overview/TMS-Enterprise-Overview.md](learning/overview/TMS-Enterprise-Overview.md)

---

# 1. Purpose

This document is the central navigation hub for TMS documentation.

It provides the canonical structure, ownership boundaries, and the main entry points for architecture, lifecycle, governance, learning, and operational material.

---

# 2. Scope

This documentation index applies to:

- The TMS product and its task-management domain
- Architectural and platform overview documents
- Operational and lifecycle guidance
- Governance, policy, and contribution material

It defines how the documentation is organized and how readers should navigate it.

---

# 3. Definitions

**Canonical Document** - The authoritative source for a topic. Any deviation must be explicitly approved and documented.

**Documentation Hub** - The root index used for navigation, traceability, and governance.

**Docs-Only Repository** - A repository that describes the system, standards, and operating model without containing application source code.

---

# 4. Documentation Structure

## 4.1 Learning & Overview

High-level business and product context for understanding TMS.

- [Learning Index](learning/overview/README.md)
- [Enterprise Overview](learning/overview/TMS-Enterprise-Overview.md)
- [FAQ](learning/faq/README.md)
- [Troubleshooting](learning/troubleshooting/README.md)

## 4.2 Architecture

Core system, platform, and foundation architecture for TMS.

### Foundation Architecture

- [Architecture Index](architecture/README.md)
- [Foundation Index](architecture/foundation/README.md)
- [Repository Architecture](architecture/foundation/TMS-Repository-Architecture.md)
- [Software Architecture Overview](architecture/foundation/TMS-Software-Architecture-Overview.md)
- [Technology Stack Standard](architecture/foundation/TMS-Technology-Stack-Standard.md)
- [CI/CD Architecture](architecture/foundation/TMS-CI-CD.md)

### Platform Architecture

- [Platform Index](architecture/platform/README.md)
- [Platform Big Picture](architecture/platform/TMS-Platform-Big-Picture.md)
- [Database Design](architecture/platform/TMS-Database-Design-Migration.md)
- [Task Domain Spec](architecture/platform/TMS-Task-Domain-Spec.md)

## 4.3 Lifecycle

Release, operations, monitoring, and scaling guidance.

- [Lifecycle Index](lifecycle/README.md)
- [Platform Lifecycle](lifecycle/platform/README.md)
- [Operations & Runbooks](lifecycle/operations/README.md)
- [Scalability & Performance](lifecycle/platform/TMS-Scalability-Performance.md)
- [Operations Maintenance](lifecycle/operations/TMS-Operations-Maintenance.md)
- [Troubleshooting & Monitoring](lifecycle/operations/TMS-Troubleshooting-Monitoring.md)

## 4.4 Governance

Policies, compliance, and contribution rules.

- [Governance Index](governance/README.md)
- [Policies Index](governance/policies/README.md)
- [Compliance Index](governance/compliance/README.md)

## 4.5 Guides and Knowledge

- [Developer Guides](guides/developer/README.md)
- [Operator Guides](guides/operator/README.md)
- [Knowledge Index](knowledge/README.md)
- [Glossary](knowledge/glossary/TMS-Glossary.md)
- [Strategy Index](knowledge/strategy/README.md)

---

# 5. Notes

- Always follow the canonical files in the folders above.
- This repository explains the system and its standards; it does not contain application code.
- Application repositories are maintained separately from this documentation hub.

## 6. Repository Landscape

TMS is currently split into four repositories:

| Repository | Role |
|------------|------|
| `tms-documentation` | Documentation hub, architecture, governance, lifecycle, and knowledge |
| `tms-backend` | Backend API, business logic, data access, and background jobs |
| `tms-client` | End-user web application |
| `tms-admin` | Administration interface and internal support workflows |

The documentation repo defines the standards for the other three repos.
