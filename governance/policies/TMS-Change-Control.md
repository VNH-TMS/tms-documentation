---
title: Change Control Standard
doc-type: Governance / Standard
status: Active
last-updated: 2026-04-03
---

# 📌 Change Control Standard

This document defines how changes are proposed, approved, and promoted in TMS.

## 1. What Counts as a Change
- code changes
- configuration changes
- schema changes
- operational changes
- documentation changes that affect structure or meaning

## 2. Change Flow
1. create the change in dev
2. review the change against standards
3. validate the change in uat
4. promote the approved change to pro
5. record the outcome

## 3. Approval Rules
- production-impacting changes need explicit approval
- security-impacting changes need security review
- schema changes need migration review
- rollback plan must exist before promotion

## 4. Required Artifacts
- issue or change request
- implementation notes
- test evidence
- deployment or promotion notes
- rollback steps

## 5. Emergency Changes
Emergency changes may skip normal timing, but not normal accountability.
They still require:
- traceability
- post-change review
- documentation update

## 6. Related Documents
- [TMS-Environment-Promotion.md](TMS-Environment-Promotion.md)
- [TMS-Branching-Strategy.md](TMS-Branching-Strategy.md)
- [TMS-Code-Review-Standards.md](TMS-Code-Review-Standards.md)

---

**Last Updated:** 2026-04-03
