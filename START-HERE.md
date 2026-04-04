---
title: START HERE – TMS Documentation Reading Guide
doc-type: Documentation Guide
author: TMS Architecture Team
status: Active
version: 1.0
last-updated: 2026-04-03
classification: Internal – Canonical Entry Point
---

# START HERE – TMS Documentation Reading Guide

**Project:** TMS (Task Management System)  
**Audience:** All team members across development, QA, operations, and architecture

This repository is a standards reference. It explains structure, ownership, environment boundaries, and release rules. It does not teach system bootstrapping end to end.

---

## 1. How to Use This Document

Read this repository in the following order:

1. Read the reading levels in [Section 2](#2-reading-level-labels)
2. Read the environment model in [Section 3](#3-environment-model-dev--uat--pro)
3. Follow the canonical path in [Section 4](#4-canonical-reading-path)
4. Open the role path that matches your work in [Section 5](#5-quick-navigation-by-role)

---

## 2. Reading Level Labels

This documentation uses reading difficulty levels:

- 🟢 **Level 1 (Beginner)** – High-level business and product context
- 🔵 **Level 2 (Intermediate)** – Technical architecture and implementation rules
- 🟠 **Level 3 (Advanced)** – Deep system design, operational control, and optimizations
- 🔴 **Level 4 (Expert)** – Complex edge cases, internals, research documents

---

## 3. Environment Model: dev / uat / pro

| Environment | Purpose | Typical Work |
|-------------|---------|--------------|
| **dev** | Build and validate change | Feature work, code review, local verification |
| **uat** | Validate a release candidate | Business testing, regression checks, sign-off |
| **pro** | Serve live users | Controlled releases, monitoring, incident response |

Rules:
- dev is where work is created
- uat is where work is validated
- pro is where approved work is released

The governing policy is [governance/policies/TMS-Environment-Promotion.md](governance/policies/TMS-Environment-Promotion.md).

---

## 4. Canonical Reading Path

Complete this path first if you are new to the repository:

1. 🟢 [TMS Enterprise Overview](learning/overview/TMS-Enterprise-Overview.md)
2. 🟢 [TMS Glossary](knowledge/glossary/TMS-Glossary.md)
3. 🟢 [Environment Promotion Standard](governance/policies/TMS-Environment-Promotion.md)
4. 🔵 [Architecture Index](architecture/README.md)
5. 🔵 [Governance Index](governance/README.md)
6. 🔵 [Lifecycle Index](lifecycle/README.md)
7. 🔵 [TMS Task Domain Spec](architecture/platform/TMS-Task-Domain-Spec.md)

---

## 5. Quick Navigation by Role

### 👨‍💻 For Developers

**Goal:** Build features inside the dev baseline and prepare them for promotion.

**Reading Path:**
1. 🟢 [TMS Enterprise Overview](learning/overview/TMS-Enterprise-Overview.md)
2. 🟢 [Glossary](knowledge/glossary/TMS-Glossary.md)
3. 🟢 [Environment Promotion Standard](governance/policies/TMS-Environment-Promotion.md)
4. 🔵 [TMS Software Architecture](TMS-Software-Architecture-Overview.md)
5. 🔵 [TMS Task Domain Spec](architecture/platform/TMS-Task-Domain-Spec.md)
6. 🔵 [Developer Guides](guides/developer/README.md)
7. 🔵 [Repository Architecture](TMS-Repository-Architecture.md)

**After Reading:**
- Review [governance/](governance/) for contribution and branching rules
- Review [architecture/](architecture/) for where code and modules belong

### 🔧 For DevOps / Infrastructure Engineers

**Goal:** Control environment promotion, release gates, and runtime governance.

**Reading Path:**
1. 🟢 [TMS Enterprise Overview](learning/overview/TMS-Enterprise-Overview.md)
2. 🟢 [Environment Promotion Standard](governance/policies/TMS-Environment-Promotion.md)
3. 🔵 [Lifecycle & Operations](lifecycle/README.md)
4. 🔵 [Operator Guides](guides/operator/README.md)
5. 🔵 [Deployment CI/CD](TMS-Deployment-CI-CD.md)

**After Reading:**
- Review [governance/](governance/) for release and change-control rules
- Review [TMS-Troubleshooting-Monitoring.md](TMS-Troubleshooting-Monitoring.md) for control and incident context

### 👔 For Architects / Tech Leads

**Goal:** Define the application structure, set technical standards, and approve the target state.

**Reading Path:**
1. 🟢 [TMS Enterprise Overview](learning/overview/TMS-Enterprise-Overview.md)
2. 🔵 [TMS Platform Big Picture](TMS-Platform-Big-Picture.md)
3. 🔵 [Software Architecture](TMS-Software-Architecture-Overview.md)
4. 🔵 [Technology Stack Standard](TMS-Technology-Stack-Standard.md)
5. 🟠 [Knowledge Strategy](knowledge/strategy/README.md)
6. 🟠 [Governance Policies](governance/policies/README.md)

### 🎯 For Product / Business Readers

**Goal:** Understand the system at a planning and structure level.

**Reading Path:**
1. 🟢 [TMS Enterprise Overview](learning/overview/TMS-Enterprise-Overview.md)
2. 🟢 [FAQ](learning/faq/README.md)
3. 🟢 [TMS Platform Big Picture](TMS-Platform-Big-Picture.md)
4. 🟠 [Environment Promotion Standard](governance/policies/TMS-Environment-Promotion.md)

---

## 6. Frequently Asked Questions

**Q: Where do I understand the application structure?**  
A: Start with [TMS-Platform-Big-Picture.md](TMS-Platform-Big-Picture.md) and [architecture/README.md](architecture/README.md)

**Q: Where are the environment rules?**  
A: See [governance/policies/TMS-Environment-Promotion.md](governance/policies/TMS-Environment-Promotion.md)

**Q: Where do I contribute code?**  
A: Follow [governance/policies/](governance/policies/) and [guides/developer/](guides/developer/)

**Q: Where do I learn release and runtime control?**  
A: See [lifecycle/](lifecycle/) and [guides/operator/](guides/operator/)

**Q: My pro system is down. What do I do?**  
A: Use [TMS-Troubleshooting-Monitoring.md](TMS-Troubleshooting-Monitoring.md)

---

## 7. Where to Start Next

1. Read the environment policy
2. Read your role path
3. Use the detailed guides only when you are performing a specific task

---

**Document Maintained By:** TMS Architecture Team  
**Last Updated:** 2026-04-03  
**Status:** Active & Evergreen
