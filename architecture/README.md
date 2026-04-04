---
title: Architecture Index
doc-type: Navigation / Index
status: Active
last-updated: 2026-04-03
---

# 📐 Architecture

This section contains system design, platform architecture, and infrastructure patterns for TMS.

## 🏗️ Foundation Architecture
Fundamental system design and core infrastructure decisions.

- **[Repository Architecture](foundation/TMS-Repository-Architecture.md)** – Folder structure, project organization, naming conventions
- **[CI/CD Architecture](foundation/TMS-CI-CD.md)** – Deployment pipelines, build processes, automation
- **[Technology Stack Standard](foundation/TMS-Technology-Stack-Standard.md)** – Approved technologies, versions, usage guidelines

## 🖥️ Platform Architecture
Detailed system design and platform components.

- **[Architecture Overview (Minimal)](platform/README.md)** – System overview, key flows, RBAC, business rules
- **[Software Architecture Overview](../TMS-Software-Architecture-Overview.md)** – Layers, components, patterns
- **[Database Design](../TMS-Database-Design-Migration.md)** – Schema, migrations, query patterns
- **[Task Domain Spec](./platform/TMS-Task-Domain-Spec.md)** – State machine, assignment, deadline, KPI, notification, concurrency
- **[API Specifications](platform/TMS-API-Specifications.md)** – Endpoint design, request/response formats

## 🔄 Environment Model

TMS is designed and governed across three controlled environments.

| Environment | Role in the architecture |
|-------------|--------------------------|
| **dev** | Development baseline for implementation and review |
| **uat** | Release candidate validation and business acceptance |
| **pro** | Pro baseline for live traffic and controlled releases |

See [governance/policies/TMS-Environment-Promotion.md](../governance/policies/TMS-Environment-Promotion.md) for promotion rules.

## 📋 Related Documents
- See [TMS-Platform-Big-Picture.md](../TMS-Platform-Big-Picture.md) for 10,000-foot overview
- See [TMS-Task-Domain-Spec.md](./platform/TMS-Task-Domain-Spec.md) for the canonical task workflow rules
- See [governance/policies/](../governance/policies/) for architecture review procedures

---

**Last Updated:** 2026-04-03
