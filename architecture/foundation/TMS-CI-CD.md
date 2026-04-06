---
title: Task Management System - CI/CD Architecture
doc-type: DevOps / Deployment
author: TMS DevOps Team
status: Active
version: 2.0
last-updated: 2026-04-06
classification: Internal - DevOps / Delivery
---

# CI/CD Architecture

This document defines the delivery architecture for TMS.

It describes how changes move from source control to validated artifacts to promoted environments. It does not provide tool-specific installation or pipeline authoring instructions.

## 1. Purpose

The CI/CD model exists to ensure that TMS changes are built, tested, packaged, reviewed, and promoted in a controlled and repeatable way.

## 2. Approved CI/CD Tooling

| Category | Approved Technology | Role |
|----------|---------------------|------|
| CI orchestration | GitHub Actions | Automate build, test, and verification steps |
| Artifact registry | Docker Hub | Store and distribute versioned container images |

## 3. Scope

This architecture applies to:

- Source control events
- Build and verification stages
- Artifact packaging
- Environment promotion
- Release verification and rollback

Out of scope:

- Provider-specific workflow syntax
- Detailed container build examples
- Tool installation steps
- Per-repository pipeline scripts
- DNS and domain management (Cloudflare)
- Identity provider integration (Keycloak)
- VM provisioning and host setup (VMware-hosted Ubuntu)

## 4. Delivery Principles

- Build once, promote many
- Reuse the same artifact across environments
- Separate verification from deployment
- Never store secrets in pipeline definitions
- Prefer automated checks with manual approval only where needed
- Keep deployment state traceable through Git history

## 5. Delivery Flow

1. A change is committed to source control.
2. Automated checks validate quality and correctness.
3. A versioned artifact is produced.
4. The artifact is promoted through controlled environments.
5. Release verification confirms the system is healthy.
6. Rollback uses the previous approved state if needed.

## 6. Environment Promotion

TMS promotes changes through the controlled environments defined in the architecture overview:

- dev
- uat
- pro

Promotion rules should ensure:

- The same artifact is used across environments
- Configuration varies by environment, not the artifact itself
- Production promotion is deliberate and traceable

## 7. Control Points

- Code review before merge
- Automated validation before packaging
- Artifact approval before promotion
- Operational verification after deployment
- Clear rollback path for failed releases

## 8. Related Documents

- [Software Architecture Overview](TMS-Software-Architecture-Overview.md)
- [Technology Stack Standard](TMS-Technology-Stack-Standard.md)
- [Repository Architecture](TMS-Repository-Architecture.md)
- [Platform Big Picture](../platform/TMS-Platform-Big-Picture.md)
