---
title: TMS Documentation - Structure & Organization Analysis
doc-type: Documentation / Architecture
author: TMS Documentation Team
status: Active
version: 1.0
last-updated: 2026-04-12
classification: Internal – Documentation Standards
---

# TMS Documentation Structure & Organization

## 1. Current CSNP Structure (Standards)

```
csnp-docs-main/
├── architecture/
│   ├── cicd/                    ← CI/CD architecture & design
│   ├── decisions/               ← Why we chose X over Y
│   ├── foundation/              ← Core platform foundation
│   ├── operations/              ← Operational architecture
│   ├── platform/                ← Big picture & components
│   ├── reference/               ← Technical reference (APIs, schemas, data types)
│   ├── security/                ← Security architecture
│   ├── services/                ← Service descriptions
│   └── strategy/                ← Strategic decisions
│
├── governance/
│   ├── compliance/              ← Compliance rules
│   └── policies/                ← Policies & standards
│
├── guides/
│   ├── developer/               ← Developer HOW-TO guides
│   ├── onboarding/              ← Getting started for new team members
│   └── operator/                ← Operator HOW-TO guides
│
├── knowledge/
│   ├── canonical/               ← Canonical (authoritative) documents
│   ├── glossary/                ← Definitions & terminology
│   └── strategy/                ← Strategic knowledge
│
├── learning/
│   ├── faq/                     ← Frequently Asked Questions
│   ├── overview/                ← High-level overviews (non-technical)
│   ├── quickstart/              ← Quick start guides
│   └── troubleshooting/         ← Common problems & solutions
│
├── lifecycle/                   ← Product lifecycle, release, operations
├── standards/                   ← Code standards, best practices
└── operations/                  ← Day-to-day operational docs
```

---

## 2. TMS-DOC Current Structure

```
TMS-DOC/
├── architecture/
│   ├── foundation/              ← Repository, software architecture
│   ├── operations/              ← Operations architecture
│   └── platform/                ← Platform, task domain, database (NEEDS REORGANIZATION)
│
├── guides/
│   ├── developer/               ← Developer guides
│   ├── operator/                ← Operator guides, setup
│   └── *.md files               ← CI-CD, Deployment, Keycloak (MIXED - SHOULD ORGANIZE)
│
├── governance/                  ← (Placeholder if needed)
│
├── knowledge/
│   ├── glossary/                ← Definitions
│   └── *.md files               ← Deployment reference
│
├── learning/
│   ├── faq/                     ← (Empty - needs FAQ!)
│   ├── overview/                ← Overview docs
│   ├── quickstart/              ← Quick starts
│   └── troubleshooting/         ← (Empty - needs troubleshooting!)
│
├── lifecycle/                   ← (Not yet used)
└── START-HERE.md
```

---

## 3. CSNP Folder Purposes (Mapped to TMS Context)

### 3.1 `architecture/`

**Purpose:** Theory, design decisions, WHY (not HOW)

| CSNP Subfolder | TMS Equivalent | Content | Examples |
|----------------|----------------|---------|----------|
| **foundation/** | foundation/ | Core platform foundation, repo structure, tech stack decisions | Repository-Architecture, Software-Architecture-Overview, Technology-Stack |
| **platform/** | platform/ | System design, domain model, "big picture" | Platform-Big-Picture, Task-Domain-Spec |
| **reference/** | reference/ (NEW) | Technical reference: data types, constraints, relationships (NO SQL code) | Database-Schema-Reference, API-Reference |
| **decisions/** | decisions/ (NEW) | Why we chose Keycloak, Why 3-tier roles, Why personal+group tasks | Decision-Records |
| **operations/** | operations/ | Operations-facing architecture | Deployment-Architecture |
| **security/** | security/ (FUTURE) | Auth, RBAC, encryption | Keycloak-Security-Model |

**RULE:** No SQL code in architecture/ folder. Only design & decisions.

---

### 3.2 `guides/`

**Purpose:** HOW TO guides - step-by-step procedures

| Level | CSNP Subfolder | Purpose | TMS Equivalent | NO ERROR DETAILS HERE |
|-------|----------------|---------|---------------|----------------------|
| **Setup** | operator/ | Infrastructure setup (deploy, install, configure) | Keycloak-Ubuntu-Setup, Database-Initialization | Errors belong to FAQ, not here |
| **Development** | developer/ | Write code, integrate, implement features | Keycloak-Backend-Integration, Keycloak-Frontend-Integration, Task-Management-Implementation | Errors belong to FAQ |
| **Onboarding** | onboarding/ (NEW) | New team member getting started | TMS-Developer-Onboarding, TMS-Operator-Onboarding | Errors belong to FAQ |

**RULE:** Guides should be cleanly written, errors → FAQ. No error lists in HOW-TO.

---

### 3.3 `knowledge/`

**Purpose:** Reference information, canonical facts

| CSNP Subfolder | Purpose | TMS Equivalent | Examples |
|----------------|---------|----------------|----------|
| **canonical/** | Single source of truth for key concepts | TMS-Canonical-Roles, TMS-Canonical-Task-States | User roles, task states |
| **glossary/** | Definitions & terminology | TMS-Glossary | Personal Task, Group Task, Staff, Leader |
| **strategy/** | Strategic knowledge, long-term planning | (Future: Product Strategy, Roadmap) | - |

**RULE:** Glossary is reference, not tutorial. Pure definitions.

---

### 3.4 `learning/`

**Purpose:** Educational & troubleshooting content

| CSNP Subfolder | Purpose | TMS Equivalent | Content Examples |
|----------------|---------|----------------|------------------|
| **overview/** | High-level, non-technical intro | TMS-Enterprise-Overview, Business-Model-Overview | What is TMS? Who uses it? Why? |
| **quickstart/** | Get something working in 30 minutes | Keycloak-5-Minute-Setup, Backend-Local-Setup | Bare minimum to try |
| **faq/** | Q&A format: questions users ask | Keycloak-FAQ, TMS-FAQ, Database-FAQ | All 16 Keycloak errors here! |
| **troubleshooting/** | Problems & solutions, organized by symptom | Authentication-Troubleshooting, Network-Troubleshooting | Docker error → solution |

**RULE:** ALL errors, problems, troubleshooting → FAQ or troubleshooting/ folder. Not in Setup guides.

---

### 3.5 Other Folders

| Folder | Purpose | TMS Usage |
|--------|---------|-----------|
| **governance/** | Policies, compliance, contribution rules | (Minimal for TMS - use CSNP's) |
| **lifecycle/** | Release, support, maintenance, scaling | (For future: Release-Plan, Support-Model) |
| **standards/** | Code standards, best practices | (Share from CSNP) |
| **operations/** | Day-to-day operational docs, runbooks | (For future: Keycloak-Operations, Database-Operations) |

---

## 4. Reorganization Plan for TMS-DOC

### Current Issues

| Issue | Current State | Problem |
|-------|---------------|---------|
| **SQL Code Public** | database-design-complete.md has SQL CREATE TABLE | ⚠️ SQL injection risk |
| **Errors Mixed** | KEYCLOAK-UBUNTU-SETUP.md has 16 errors + solutions | ❌ Should be in FAQ, not setup guide |
| **Guides Not Clean** | Operator guides contain troubleshooting | ❌ Violates CSNP standard (guides = HOW TO only) |
| **No FAQ** | learning/faq/ empty | ❌ No central place for Q&A & errors |
| **No Decisions** | No architecture/decisions/ | ❌ Why do we use 3 roles? Why Keycloak? |
| **Files in Wrong Places** | KEYCLOAK-*.md at guides/ root | ❌ Should be in guides/operator/ or guides/developer/ |

---

### Proposed File Movement & Reorganization

```
BEFORE (Current - Mixed):
guides/
├── KEYCLOAK-COMPLETE-INDEX.md          ← Mix of overview + config
├── KEYCLOAK-GETTING-STARTED.md         ← Mix of setup + errors
├── KEYCLOAK-UBUNTU-SETUP-COMPLETE.md   ← Setup + 16 ERRORS (wrong!)
├── KEYCLOAK-TROUBLESHOOTING.md         ← Errors (should be FAQ!)
├── operator/
└── developer/

AFTER (Reorganized by CSNP Standard):
guides/
├── README.md (index all child guides)
├── operator/
│   ├── README.md
│   ├── Keycloak-Ubuntu-Setup.md        ← SETUP ONLY (clean steps)
│   ├── Database-Initialization.md       ← SETUP ONLY (clean steps)
│   └── (NO errors here!)
│
├── developer/
│   ├── README.md
│   ├── Keycloak-Backend-Integration.md ← CODE ONLY
│   └── Keycloak-Frontend-Integration.md ← CODE ONLY
│
└── onboarding/                          ← NEW subfolder
    ├── README.md
    ├── Developer-Onboarding.md          ← First steps for devs
    └── Operator-Onboarding.md           ← First steps for ops

learning/
├── overview/
│   ├── TMS-Enterprise-Overview.md       ← Keep: What is TMS?
│   └── Keycloak-Overview.md             ← Keep: What is Keycloak?
│
├── quickstart/
│   ├── README.md (index)
│   ├── Keycloak-5-Minute-Setup.md       ← NEW: Minimal setup
│   └── TMS-Local-Development-Setup.md   ← NEW: Dev environment
│
├── faq/
│   ├── README.md (organize by category)
│   ├── Keycloak-FAQ.md                  ← NEW: 16 errors + Q&A moved here!
│   ├── Database-FAQ.md                  ← NEW: Schema, migration Q&A
│   ├── Task-Management-FAQ.md           ← NEW: Task, group, approval Q&A
│   └── Authentication-FAQ.md            ← NEW: Login, roles, permissions Q&A
│
└── troubleshooting/
    ├── README.md (organize by symptom)
    ├── Network-Troubleshooting.md       ← New: DNS, ens33, connectivity
    ├── Docker-Troubleshooting.md        ← New: Docker, compose errors
    └── Authentication-Troubleshooting.md ← New: Login, token errors

architecture/
├── foundation/
│   └── (existing: repo, tech stack)
│
├── platform/
│   ├── TMS-Platform-Big-Picture.md      ← Keep: Architecture overview
│   ├── TMS-Task-Domain-Architecture.md  ← Rename from *-SPEC (remove REVISED)
│   └── (NO SQL code here!)
│
├── reference/                           ← NEW subfolder
│   ├── README.md
│   ├── Database-Schema-Reference.md     ← MOVED: Schema (NO CREATE TABLE)
│   │   ├── Tables: users, groups, tasks (describe, not code)
│   │   ├── Relationships, constraints
│   │   ├── Data types, indexes
│   │   └── NO: SQL CREATE TABLE statements
│   │
│   ├── API-Reference.md                 ← (Future)
│   └── Error-Codes-Reference.md         ← (Future)
│
├── decisions/                           ← NEW subfolder
│   ├── README.md
│   ├── ADR-001-Keycloak-vs-JWT.md       ← Why Keycloak?
│   ├── ADR-002-3-Tier-Roles.md         ← Why 3 Keycloak roles + DB roles?
│   ├── ADR-003-Personal-Group-Tasks.md ← Why split personal/group?
│   └── ADR-004-Database-Design.md      ← Why this schema?
│
└── security/                            ← NEW subfolder
    ├── README.md
    └── Keycloak-Security-Model.md       ← How roles work, RBAC

knowledge/
├── glossary/
│   └── TMS-Glossary.md
│
├── canonical/                           ← NEW subfolder
│   ├── README.md
│   ├── TMS-Canonical-Roles.md          ← What are the 3 roles? (reference)
│   └── TMS-Canonical-Task-States.md    ← What states exist? (reference)
│
└── strategy/
    └── (Future: product strategy)
```

---

## 5. Content Distribution Rules

### 5.1 By Document Type

| Document Type | Folder | Allowed Content | NOT Allowed |
|--------------|--------|-----------------|------------|
| **Setup Steps** | guides/operator/ | Step-by-step instructions, prerequisites, validation | Errors, troubleshooting, theory |
| **Integration Code** | guides/developer/ | Code examples, API usage, configuration | Theory, setup infrastructure, errors |
| **Theory & Why** | architecture/ | Design decisions, why we chose X, system design | How-to steps, SQL code, error lists |
| **Reference** | architecture/reference/ | Schema tables, field types, constraints (NO CODE) | SQL CREATE statements, procedures |
| **Q&A & Errors** | learning/faq/ or learning/troubleshooting/ | Questions, problems, solutions, all error codes | Theory, step-by-step setups |
| **Terminology** | knowledge/glossary/ | Definitions only | Explanations, context, examples |

### 5.2 By Audience

| Audience | Should Read | Should NOT Read |
|----------|------------|------------------|
| **DevOps/Operator** | guides/operator/, learning/quickstart, learning/faq | guides/developer/, architecture/decisions |
| **Backend Developer** | guides/developer/, architecture/platform, learning/faq | guides/operator/, quickstart |
| **Architect** | architecture/, knowledge/canonical, decisions | guides/.  (implementation details) |
| **Manager/PM** | learning/overview/, knowledge/strategy | anything with code/tech details |

### 5.3 Security Rules

| Rule | Why | Example |
|------|-----|---------|
| **NO SQL Code in Public Docs** | SQL injection risk, accidental exposure | Don't put CREATE TABLE in guide |
| **NO Credentials/Secrets** | Security risk | Don't put real admin password |
| **NO Internal IPs in Public** | Can be sensitive | Doc shows 192.168.*.* → OK in internal, not public |
| **NO Error Details in Setup** | Confuses users, errors → FAQ | Setup should be clean success path |

---

## 6. Implementation Steps

### Phase 1: Create New Folder Structure
```bash
mkdir -p TMS-DOC/architecture/reference
mkdir -p TMS-DOC/architecture/decisions
mkdir -p TMS-DOC/architecture/security
mkdir -p TMS-DOC/guides/onboarding
mkdir -p TMS-DOC/knowledge/canonical
```

### Phase 2: Reorganize Files
```
Move & Reorganize:
✅ TMS-Database-Design-COMPLETE.md 
   → Split into:
      - architecture/reference/Database-Schema-Reference.md (NO SQL)
      - implementation/Database-Implementation.md [INTERNAL USE ONLY] (has SQL)

✅ KEYCLOAK-UBUNTU-SETUP-COMPLETE.md 
   → Split into:
      - guides/operator/Keycloak-Ubuntu-Setup.md (clean steps only)
      - learning/faq/Keycloak-FAQ.md (move 16 errors here)

✅ KEYCLOAK-TROUBLESHOOTING.md 
   → learning/troubleshooting/Keycloak-Troubleshooting.md (rename, reorganize by symptom)

✅ KEYCLOAK-COMPLETE-INDEX.md 
   → guides/README.md or learning/Keycloak-Getting-Started.md (index all Keycloak docs)

✅ TMS-Task-Domain-Spec-REVISED.md 
   → architecture/platform/TMS-Task-Domain-Architecture.md

✅ Create guides/onboarding/ guides for new team members
```

### Phase 3: Create New Docs
```
architecture/decisions/
├── ADR-001-Keycloak-vs-JWT.md
├── ADR-002-3-Tier-Roles-Design.md
├── ADR-003-Personal-vs-Group-Tasks.md
└── ADR-004-PostgreSQL-Schema-Design.md

architecture/security/
└── Keycloak-Security-Model.md (explain OAuth2, OIDC, roles authorization)

knowledge/canonical/
├── TMS-Canonical-Roles.md (tms-admin, tms-user, tms-operator)
└── TMS-Canonical-Task-States.md (todo, processing, done)

learning/faq/
├── Keycloak-FAQ.md (16 errors moved here)
├── Database-FAQ.md
└── Task-Management-FAQ.md

guides/onboarding/
├── Backend-Developer-Onboarding.md
└── DevOps-Operator-Onboarding.md
```

---

## 7. Example Output After Reorganization

### Setup Guide becomes CLEAN:

**Before (Mixed):**
```md
# Keycloak Ubuntu Setup Complete

... [100 lines of steps] ...

## Error #1: Permission denied
## Error #2: Port 8080 conflict
... [16 errors with solutions] ...
```

**After (Clean):**
```md
# Keycloak Ubuntu Setup

[Clean 50-line step-by-step guide]

---
**Troubleshooting?** See [Keycloak-FAQ.md](../../learning/faq/Keycloak-FAQ.md)
```

### FAQ has all errors:

```md
# Keycloak FAQ

## Q1: Permission denied when running docker
[Detailed explanation + solution]

## Q2: Port 8080 already in use
[Detailed explanation + solution]

... (all 16 errors) ...
```

---

## 8. Status By Document

| Document | Current Folder | Action | Target Folder | Status |
|----------|----------------|--------|---------------|--------|
| TMS-Task-Domain-Spec-REVISED | architecture/platform/ | Rename, remove REVISED | architecture/platform/TMS-Task-Domain-Architecture.md | ⏳ TODO |
| TMS-Database-Design-COMPLETE | architecture/platform/ | Split: schema overview + implementation | architecture/reference/Database-Schema-Reference.md | ⏳ TODO |
| KEYCLOAK-UBUNTU-SETUP-COMPLETE | guides/ | Split: clean setup + errors | guides/operator/Keycloak-Ubuntu-Setup.md | ⏳ TODO |
| KEYCLOAK-TROUBLESHOOTING | guides/ | Move & reorganize by symptom | learning/troubleshooting/Keycloak-Troubleshooting.md | ⏳ TODO |
| KEYCLOAK-COMPLETE-INDEX | guides/ | Keep as overview link | learning/overview/Keycloak-Overview.md or guides/README.md | ⏳ TODO |
| (NEW) CREATE Keycloak-FAQ | - | - | learning/faq/Keycloak-FAQ.md | ⏳ TODO |
| (NEW) ADR-001-Keycloak-vs-JWT | - | - | architecture/decisions/ADR-001-Keycloak-vs-JWT.md | ⏳ TODO |

---

## 9. Review & Sign-Off

**Question for User:** 
- Does this structure match CSNP standards? ✅
- Are errors correctly moved to FAQ? ✅
- Is SQL code removed from public docs? ✅
- Are guides clean (HOW-TO only)? ✅

---

**Version:** 1.0  
**Status:** Ready for Implementation  
**Next Step:** Begin reorganization Phase 1-3
