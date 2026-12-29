---
title: Environment Promotion Standard
doc-type: Governance / Standard
status: Active
last-updated: 2026-04-03
---

# 🔄 Environment Promotion Standard

This document defines the approved environment model for TMS.

**The documentation uses two environments only:**
- **dev** – development and implementation
- **prod** – live service

---

## 1. Purpose

This standard explains:
- what each environment is for
- where developers should work
- where QA/business validation happens
- how changes move toward pro
- which environment is allowed to do what

This is a documentation and governance standard, not a system startup guide.

---

## 2. Environment Definitions

| Environment | Purpose | Typical Users | Data Level | Change Policy |
|-------------|---------|---------------|------------|---------------|
| **dev** | Build and validate work in progress | Developers, reviewers | Non-production, disposable | Frequent change, low risk |
| **prod** | Serve live users | Operations, on-call, approved release managers | Live customer data | Strict change control |

### 2.1 dev

Use **dev** for:
- feature development
- code review
- local and integration verification
- experimenting with implementation details

Rules:
- do not store real customer data
- do not treat dev as stable
- do not use dev evidence as release approval

### 2.2 prod

Use **prod** for:
- live customer traffic
- approved production releases
- operational monitoring and incident response

Rules:
- no ad-hoc testing in prod
- no unapproved changes in prod
- every change must have traceability and rollback planning

---

## 3. Promotion Flow

The approved path is:

**dev → prod**

Promotion is allowed only when:
1. the change has a clear scope
2. testing evidence is available
3. rollback steps are documented
4. the owner for the change is named

### 3.1 Promotion Gate Checks

Before moving from one environment to the next, confirm:
- code review is complete
- security requirements are met
- environment-specific configuration is defined
- secrets come from approved secret storage
- no hardcoded credentials exist in docs or code

---

## 4. Ownership Model

| Environment | Primary Owner | Secondary Review |
|-------------|---------------|------------------|
| dev | Development team | Tech lead |
| prod | Operations / release owner | Security / on-call as needed |

---

## 5. Documentation Rule

When writing documentation for TMS:
- describe the structure of the app first
- describe where work belongs second
- describe environment promotion third
- avoid startup instructions in core overview docs
- keep execution commands in role-specific guides only when necessary

---

## 6. Related Documents

- [TMS-Branching-Strategy.md](TMS-Branching-Strategy.md)
- [TMS-Contribution-Guidelines.md](TMS-Contribution-Guidelines.md)
- [governance/README.md](../README.md)
- [lifecycle/README.md](../../lifecycle/README.md)
- [architecture/README.md](../../architecture/README.md)

---

**Last Updated:** 2026-04-03
