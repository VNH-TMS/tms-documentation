---
title: Architecture Index
doc-type: Navigation / Index
status: Active
last-updated: 2026-04-06
---

# Architecture

This section contains the canonical design reference for TMS.

## Foundation Architecture

- [Repository Architecture](foundation/TMS-Repository-Architecture.md) - repository landscape and ownership
- [Software Architecture Overview](foundation/TMS-Software-Architecture-Overview.md) - approved patterns and principles
- [Technology Stack Standard](foundation/TMS-Technology-Stack-Standard.md) - approved technologies and versions
- [CI/CD Architecture](foundation/TMS-CI-CD.md) - build and deployment flow

## Platform Architecture

- [Platform Index](platform/README.md) - system overview and major relationships
- [Platform Big Picture](platform/TMS-Platform-Big-Picture.md) - end-to-end conceptual architecture
- [Database Design](platform/TMS-Database-Design-Migration.md) - schema and migration rules
- [Task Domain Spec](platform/TMS-Task-Domain-Spec.md) - state machine and task rules

## Operations Architecture

- [Operations Architecture](operations/TMS-Operations-Architecture.md) - monitoring, maintenance, incident handling design

(For implementation details and runbooks, see [Lifecycle > Operations](../lifecycle/operations/))

## Environment Model

TMS uses three controlled environments.

| Environment | Role |
|-------------|------|
| dev | Development baseline |
| uat | Release candidate validation |
| pro | Live traffic and controlled release |

Promotion rules are defined in [governance/policies/TMS-Environment-Promotion.md](../governance/policies/TMS-Environment-Promotion.md).

## Related Documents

- [Documentation Hub](../README.md)
- [Lifecycle Index](../lifecycle/README.md)
- [Governance Index](../governance/README.md)

**Last Updated:** 2026-04-06
