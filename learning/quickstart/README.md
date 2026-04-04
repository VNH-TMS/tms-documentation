---
title: Project Orientation & Environment Model
doc-type: Orientation
status: Active
last-updated: 2026-04-03
---

# 🧭 Project Orientation & Environment Model

This document explains how to read the repository, not how to boot the system.

## 1. What This Document Is For

Use this page to understand:
- the documentation order
- where implementation work belongs
- how the three environments are separated
- what changes are allowed in each environment

## 2. Recommended Reading Order

1. [TMS Enterprise Overview](../overview/TMS-Enterprise-Overview.md)
2. [TMS Glossary](../../knowledge/glossary/TMS-Glossary.md)
3. [Environment Promotion Standard](../../governance/policies/TMS-Environment-Promotion.md)
4. [Architecture Index](../../architecture/README.md)
5. [Governance Index](../../governance/README.md)
6. [Lifecycle Index](../../lifecycle/README.md)

## 3. Environment Model

| Environment | Purpose | Typical Work |
|-------------|---------|--------------|
| **dev** | Build and validate change | Feature work, code review, local verification |
| **uat** | Validate a release candidate | Business testing, regression checks, sign-off |
| **pro** | Serve live users | Controlled releases, monitoring, incident response |

Rules:
- dev is where work is created
- uat is where work is validated
- pro is where approved work is released

## 4. Where to Make Changes

| Area | Location |
|------|----------|
| App structure and system layout | [architecture/](../../architecture/) |
| Working rules and release policy | [governance/](../../governance/) |
| Step-by-step role procedures | [guides/](../../guides/) |
| Terminology and decisions | [knowledge/](../../knowledge/) |
| Release and operational lifecycle | [lifecycle/](../../lifecycle/) |

## 5. What Not To Use This For

- not a system startup guide
- not a deployment checklist
- not a place for credentials
- not a substitute for the environment promotion standard

## 6. Related Documents

- [README.md](../../README.md)
- [START-HERE.md](../../START-HERE.md)
- [TMS-Environment-Promotion.md](../../governance/policies/TMS-Environment-Promotion.md)

---

**Last Updated:** 2026-04-03
