---
title: Backend Developer Onboarding - TMS First Steps
doc-type: Guide / Onboarding
author: TMS Team
status: Active
version: 1.0
last-updated: 2026-04-18
classification: Internal – Onboarding
target-audience: Backend developers (NestJS)
---

# 🚀 Backend Developer Onboarding - TMS First Steps

**Time:** 4-6 hours  
**Goal:** Setup dev environment + first code contribution  
**Prerequisites:** Node.js 18+, npm/yarn, Git

---

## Day 1: Understanding the System

### 1.1 Read These Docs (30 mins)
Go in this order:

1. **Big Picture:**
   - [START-HERE.md](../../START-HERE.md) - Overview of TMS system (docs + microservices)

2. **Task Model:**
   - [Task Management FAQ](../../learning/faq/Task-Management-FAQ.md) - Read "Scenario" sections

3. **Architecture Decisions:**
   - [ADR-001: Keycloak OAuth2](../../architecture/decisions/ADR-001-Keycloak-OAuth2.md) - Why OAuth2?
   - [ADR-002: 3-Tier Roles](../../architecture/decisions/ADR-002-3-Tier-Roles.md) - Role system

4. **Glossary:**
   - [TMS Glossary](../../knowledge/canonical/TMS-Glossary-Canonical.md) - Know the terms

### 1.2 Ask Questions (30 mins)
Know nothing is obvious:
- "What does 'pending approval' mean?" → Read [Task Management FAQ](../../learning/faq/Task-Management-FAQ.md)
- "Why split personal & group tasks?" → Read [ADR-003](../../architecture/decisions/ADR-003-Task-Contexts.md)
- "How are roles managed?" → Read [TMS Roles Canonical](../../knowledge/canonical/TMS-Roles-And-Permissions-Canonical.md)

---

## Day 2: Setup Dev Environment

### 2.1 Clone & Install (20 mins)
```bash
# Clone ONE service repo to start (recommend: gateway or the task domain)
git clone https://github.com/VNH-TMS/tms-gateway.git
cd tms-gateway

# Use develop for day-to-day work
git checkout develop
git pull origin develop

# Install dependencies
npm install

# Create .env (ask team for values)
nano .env
# Need (varies by service): DATABASE_URL, KEYCLOAK_SERVER_URL, JWT_SECRET
```

### 2.2 Understand Project Structure (20 mins)
```
tms-gateway/
├─ src/
│  ├─ app.module.ts          # Main module
│  ├─ main.ts                # Entry point
│  ├─ app.controller.ts      # Routes
│  └─ [features]/             # Feature modules
├─ test/                      # Tests
├─ package.json
└─ README.md
```

Quick read: `README.md` in the service repo

### 2.3 Understand Database (20 mins)

**Key Tables:**
```sql
users          -- Keycloak user info
groups         -- Team/projects
group_members  -- Who's in group + role
tasks          -- Personal/group/subtasks
```

**Don't memorize, just know:**
- Users linked to Keycloak
- Groups have owner (1) + staff (many)
- Tasks belong to user OR group OR parent task

See: [Database FAQ](../../learning/faq/Database-FAQ.md)

### 2.4 Run Backend Locally (20 mins)
```bash
# Start dev server
npm run start:dev

# Expected: a local port (see the repo README / .env)

# Test health endpoint (path may vary by service)
curl http://localhost:<PORT>/health
```

---

## Day 3: First Code Changes

### 3.1 Find Keycloak Code (30 mins)

In the microservice setup, auth enforcement typically lives in `tms-gateway` (edge) and may be mirrored in domain services if needed.

Look for:
```bash
# Find auth-related files
grep -r "keycloak\|auth" src/ --include="*.ts" | head -20

# You'll find:
# - Auth guard (checks JWT)
# - Role decorator (checks permissions)
# - Auth module (Keycloak config)
```

Read: `src/auth/` (or wherever auth code is)

**Understand:**
- How JWT token is validated
- How roles are checked
- How Keycloak secret is used

### 3.2 Make Small Contribution (1-2 hours)
Pick one:

**Option A: Add a new endpoint**
```
Task: Add GET /users/me (return current user)
├─ Implement in `tms-user` OR route through `tms-gateway` (team choice)
├─ Must be protected by auth guard
└─ Test: curl http://localhost:<PORT>/users/me
```

**Option B: Add validation**
```
Task: Add validation to create task
├─ Title must be 5-100 characters
├─ Description max 1000 chars
└─ Return 400 if invalid
```

**Option C: Add a simple test**
```
Task: Write test for one function
├─ Test happy path
├─ Test error case
└─ Run: npm test
```

### 3.3 Create Pull Request (30 mins)
```bash
# Create branch
git checkout -b feat/small-task

# Push & create PR
git push origin feat/small-task

# On GitHub: Create PR, describe changes
# Wait for review
```

---

## Week 2: Real Work

### 4.1 Read Code Daily (1 hour)
```bash
# Pick random file, understand it
# Ask: "Why is this coded this way?"
# Look at tests for clues
```

### 4.2 Contribute More (2-3 hours/day)
- Fix bugs found by QA
- Add features from backlog
- Write tests
- Review team's PRs

### 4.3 Understand Workflow (2 hours)
Learn:
- How to structure database queries
- How to handle Keycloak tokens
- How to validate permissions
- How to structure API responses

---

## Important Rules

### ✅ DO
- Read docs before coding
- Ask questions (no dumb questions)
- Test locally before pushing
- Write descriptive commit messages
- Review others' code

### ❌ DON'T
- Hardcode credentials in code
- Bypass authentication checks
- Modify database schema without migration
- Push to main branch directly
- Copy-paste code without understanding

---

## Useful Commands

```bash
# Start dev server
npm run start:dev

# Run tests
npm test

# Run single test file
npm test -- auth.service.spec.ts

# Check code style
npm run lint

# Format code
npm run format

# Build for production
npm run build

# Database migration (if needed)
npm run typeorm migration:run

# View database
psql postgresql://user:pass@localhost:5432/tms_db
```

---

## When You're Stuck

**"How do I call Keycloak from my code?"**
→ Search for existing code: `grep -r "keycloak" src/`
→ Copy pattern from working code

**"What SQL query should I write?"**
→ Check [Database FAQ](../../learning/faq/Database-FAQ.md)
→ Look at similar queries in codebase

**"What should the API response look like?"**
→ Check existing endpoints in `app.controller.ts`
→ Keep format consistent

**"How do I know if user has permission?"**
→ Read [TMS Roles Canonical](../../knowledge/canonical/TMS-Roles-And-Permissions-Canonical.md)
→ Check `hasGroupRole()` in auth code

---

## Checklist: First Month

- [ ] Read all docs (Day 1)
- [ ] Setup environment locally (Day 2)
- [ ] Understand database schema
- [ ] Understand Keycloak integration
- [ ] Make 3+ code contributions
- [ ] Review 2+ PRs from team
- [ ] Write 1+ test
- [ ] Understand CI/CD pipeline
- [ ] Know how to deploy changes

---

## Next Steps

After first month:
- Take on larger features
- Mentor new developers
- Help with architecture decisions
- Contribute to technical design

---

**Welcome to the team! 🎉**

**Need help?** Ask team on Slack/Teams  
**Confused about docs?** See [TMS Glossary](../../knowledge/canonical/TMS-Glossary-Canonical.md)
