# Standard Templates

## 1. New Service Template

```markdown
# <service-name> (Port :<port>)

- **Repository:** `<repo-url>`
- **Domain / Container:** `<domain>` / `<container>`
- **Stack:** `<stack>`
- **Data Scope:** `<tables / database>`

## Core Responsibilities
- ...

## APIs & Events
- `METHOD /path` — description, auth requirement.
- Redis publish/subscribe: `<channel>`.

## Required Environment Variables
- `DATABASE_URL=<REDACTED>`
```

## 2. Incident Runbook Template

```markdown
## RB-XX: <Incident Title>

- **Symptoms:** ...
- **Diagnostics:** `<read-only command>`
- **Common Root Cause:** ...
- **Remediation:** ...
- **Post-Fix Verification:** ...
```

## 3. ADR (Architecture Decision Record) Template

```markdown
# ADR-XXX: <Decision Title>

- **Date:** YYYY-MM-DD
- **Status:** Proposed | Accepted | Superseded
- **Context:** problem statement and constraints.
- **Decision:** selected approach and rationale.
- **Consequences:** benefits, trade-offs, follow-ups.
```

## 4. API / Event Change Proposal Template

```markdown
- **Endpoint / Channel:** `METHOD /path` or `redis.channel`
- **Change:** added / modified / deprecated fields
- **Backward Compatibility:** yes / no (migration plan if no)
- **Verification:** happy path, validation error, authorization error
```
