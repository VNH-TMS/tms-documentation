---
title: Disaster Recovery Standard
doc-type: Governance / Standard
status: Active
last-updated: 2026-04-03
---

# 🛟 Disaster Recovery Standard

This document defines the recovery expectations for TMS when a serious incident affects service availability or data integrity.

## 1. Recovery Objectives
- protect customer data
- restore service as quickly as possible
- minimize lost work
- preserve evidence for review

## 2. Recovery Principles
- backups are verified, not assumed
- restore procedures are documented
- recovery steps are tested in dev before prod use
- every recovery is followed by a review

## 3. Required Recovery Assets
- backup policy
- restore procedure
- ownership list
- incident communication template
- validation checklist

## 4. When to Use
Use this standard when:
- a database restore is required
- a release causes major service impact
- data corruption is suspected
- an infrastructure failure affects availability

## 5. Related Documents
- [TMS-Environment-Promotion.md](TMS-Environment-Promotion.md)
- [TMS-Change-Control.md](TMS-Change-Control.md)
- [TMS-Security-Requirements.md](../compliance/TMS-Security-Requirements.md)

---

**Last Updated:** 2026-04-03
