---
title: Data Protection Policy
doc-type: Governance / Compliance
status: Active
last-updated: 2026-04-03
---

# 🔐 Data Protection Policy

This policy defines how TMS handles customer and system data.

## 1. Data Rules
- store only the data required for the product
- classify sensitive data before use
- avoid exposing personal data in documentation
- never commit customer data into source control

## 2. Environment Rules
- dev uses disposable or synthetic data
- prod uses live data; dev uses controlled test data
- pro uses live customer data and requires strict access control

## 3. Access Rules
- access is granted by role
- access is logged
- access is reviewed periodically
- least privilege always applies

## 4. Retention and Deletion
- keep only data required by business or compliance
- define retention periods for each data category
- remove data when it is no longer required

## 5. Related Documents
- [TMS-Security-Requirements.md](TMS-Security-Requirements.md)
- [TMS-Audit-Traceability.md](TMS-Audit-Traceability.md)
- [TMS-Secret-Protection-Policy.md](TMS-Secret-Protection-Policy.md)

---

**Last Updated:** 2026-04-03
