---
title: Environment Promotion Standard
doc-type: Governance / Standard
status: Active
last-updated: 2026-04-03
---

# 🔄 Environment Promotion Standard

This document defines the approved environment model for TMS.

**The documentation uses three environments only:**
- **dev** – development and implementation
- **uat** – user acceptance and pre-release validation
- **pro** – live service

> The middle environment is **uat**.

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
| **uat** | Validate a release candidate with business flows | QA, Product, Tech Lead | Pro-like but controlled | Only approved release candidates |
| **pro** | Serve live users | Operations, on-call, approved release managers | Live customer data | Strict change control |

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

### 2.2 uat

Use **uat** for:
- business acceptance testing
- regression testing
- release candidate review
- final sign-off before pro

Rules:
- uat must be close to pro in configuration
- uat should use controlled test data only
- uat approval is required before promotion to pro

### 2.3 pro

Use **pro** for:
- live customer traffic
- approved pro releases
- operational monitoring and incident response

Rules:
- no ad-hoc testing in pro
- no unapproved changes in pro
- every change must have traceability and rollback planning

---

## 3. Promotion Flow

The approved path is:

**dev → uat → pro**

Promotion is allowed only when:
1. the change has a clear scope
2. testing evidence is available
3. the release candidate is approved in uat
4. rollback steps are documented
5. the owner for the change is named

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
| uat | QA / Product / Tech lead | Architecture or release owner |
| pro | Operations / release owner | Security / on-call as needed |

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
