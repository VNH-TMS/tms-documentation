---
title: ADR-001 - Why Keycloak OAuth2 Instead of Custom JWT Auth
doc-type: Architecture / Decision Record
author: TMS Architecture Team
status: Active
version: 1.0
last-updated: 2026-04-12
classification: Internal – Architecture
---

# ADR-001: OAuth2 + Keycloak vs Custom JWT Authentication

**Status:** Accepted (Decision Made)  
**Date:** 2026-04-12  
**Participants:** Architecture Team, Security Lead, Backend Lead

---

## 1. Decision Statement

**We have chosen to use OAuth2 via Keycloak (external provider) rather than implement custom JWT authentication.**

---

## 2. Context & Problem

The TMS system needed authentication for 2 separate applications:
- **tms-admin**: Angular admin panel (separate deployment) - admin.clound.io.vn
- **tms-client**: Next.js customer app (separate deployment) - app.clound.io.vn

### Challenge
- Both apps needed shared user authentication
- Both apps have different tech stacks (Angular, Next.js)
- Users should be able to login once → access both apps
- Need to manage roles (tms-admin, tms-user, tms-operator)
- Need to revoke access instantly across all apps
- Need audit trail of logins/logouts

### Options Evaluated

**Option A: Custom JWT (Implement ourselves)**
```
Pros:
✅ Simple to understand initially
✅ No external dependencies
✅ Full control

Cons:
❌ Must implement refresh token logic (complex)
❌ Must implement logout properly (hard with JWTs)
❌ Must implement role management (add users, grant roles = manual)
❌ Must secure secret keys (hard to rotate)
❌ Must handle password reset/recovery (non-trivial)
❌ No audit trail (who logged in when?)
❌ Token revocation doesn't work well with JWTs
❌ Single logout across 2 frontend apps = very complex
```

**Option B: Keycloak OAuth2 (Managed Service)**
```
Pros:
✅ Instant logout across all apps (single sign-out)
✅ Role management via admin console (add users, assign roles)
✅ Password reset self-service portal
✅ Audit logs built-in (who logged in when)
✅ Multi-factor auth if needed later (MFA)
✅ Token revocation works reliably
✅ Easy to rotate secrets (UI button)
✅ Industry standard (OIDC/OAuth2)
✅ Can add SSO providers later (Google, GitHub)

Cons:
❌ External dependency (must maintain Keycloak)
❌ Additional server to operate
❌ Learning curve for team
```

---

## 3. Rationale

**Decision:** Choose **Option B - Keycloak OAuth2**

**Why this makes sense:**

### 1. **Single Sign-Out Requirement**
With custom JWT alone, there's no "logout" in OAuth2 sense:
```
User clicks logout in admin
  ↓
Token deleted from frontend
  ↓
BUT: Token still valid in backend until expiry!
  ↓
User's browser still has valid token
  ↓
User can still access if they navigate back

Keycloak solves this:
User clicks logout
  ↓
Backend tells Keycloak: "Revoke token X"
  ↓
Keycloak marks token invalid
  ↓
ALL apps check: "Is this token valid?" → NO
  ↓
User must re-login everywhere (true logout)
```

### 2. **Role Management at Scale**
Custom JWT = manual role assignments:
```
Custom JWT:
- Add new user → manually add row to users table
- Assign role → manually UPDATE users SET role = 'admin'
- Change role → manual UPDATE users SET role = 'new'
- Remove user → manual DELETE

Keycloak:
- Add new user → Click "Add User" button (1 minute)
- Assign role → Click checkbox (1 second)
- Change role → Click different checkbox (1 second)
- Remove user → Click "Delete" (confirmed)
- Bulk operations → Import CSV
```

### 3. **Multi-App Complexity**
Two separate apps need to share auth:

Custom JWT:
```
Frontend A (tms-client):
├─ Stores JWT in localStorage
├─ Must refresh token every 5 minutes
├─ Token expires? User logged out

Frontend B (tms-admin):
├─ Stores JWT in localStorage
├─ Must refresh token every 5 minutes
├─ But what if Frontend A already refreshed?
├─ Sync issue: tokens out of sync

Backend:
├─ Must validate JWT signature
├─ Must check if token is revoked
├─ But how? Must query database on every request?
├─ Performance problem
```

Keycloak:
```
Both frontends (tms-client & tms-admin):
├─ Ask Keycloak for token once
├─ Keycloak says: "Token valid until 10:47 AM"
├─ Both frontends use same expiry
├─ Both frontends auto-refresh from Keycloak
├─ No sync issues

Backend (tms-backend):
├─ Caches JWKS (public keys)
├─ Validates locally (no DB query needed!)
├─ Checks if revoked? Keycloak handles it
├─ Performance: ✅ Fast
```

### 4. **Audit & Compliance**
Who logged in when?

Custom JWT:
```
Nowhere to log this!
"User was logged in"? Check logs. 
"When did user logout?" Unknown.
"Did someone try to guess the token?" No record.

Compliance auditors: 😞
```

Keycloak:
```
Keycloak logs every login:
├─ USER: john@example.com
├─ TIME: 2024-04-12 14:32:15 UTC
├─ IP: 192.168.1.1
├─ METHOD: password
├─ SUCCESS: yes
└─ DURATION: 1 minute 23 seconds

Can export audit logs for compliance.
Can alert on suspicious patterns.
Compliance auditors: ✅
```

### 5. **Future Features Enabled**
Once OAuth2 is in place, these are easy:
```
Keycloak + OAuth2 already supports:
├─ Multi-factor authentication (MFA)
├─ Social login (Google, GitHub, Facebook)
├─ Password-reset self-service
├─ Password policies (complexity, expiry)
├─ Brute-force protection
├─ Account lockout after N failed attempts
├─ Session timeout settings
└─ IP-based access control

Custom JWT would require rewriting all of this.
```

---

## 4. Decision

✅ **Implement OAuth2 using Keycloak as external auth provider**

### Architecture
```
┌─────────────────────┐      ┌──────────────────────┐
│  Frontend A         │      │  Frontend B          │
│  (tms-client)       │      │  (tms-admin)         │
│  app.clound.io.vn   │      │  admin.clound.io.vn  │
└──────────┬──────────┘      └──────────┬───────────┘
           │                           │
           └───────────────┬───────────┘
                           │
                  ┌────────▼─────────┐
                  │  Keycloak        │
                  │  (OAuth2)        │
                  │  Port: 8081      │
                  └────────┬─────────┘
                           │
                           │ Issues tokens
                           │
                    ┌──────▼───────┐
                    │              │
                    ▼              ▼
              ┌──────────┐   ┌───────────┐
              │Backend   │   │ Backend   │
              │API       │   │  Services │
              │Validates │   │ Validates │
              │token     │   │ token     │
              │(NestJS)  │   │           │
              └──────────┘   └───────────┘
```

### Configuration
- **Provider:** Keycloak 20+
- **Realm:** tms
- **Client Applications:** 2 Frontend + 1 Backend (tms-client, tms-admin, tms-backend)
- **Auth Flow:** Authorization Code + PKCE (for frontends), Client Credentials (for backend services)
- **Token Expiry:** 15 minutes (access), 7 days (refresh)

---

## 5. Consequences

### Positive ✅
- Single logout across all apps (best security)
- Easy role management (no database queries)
- Instant access revocation (one source of truth)
- Audit logs for compliance
- Foundation for MFA, SSO, social login later
- Industry standard (easy for new team members)

### Negative ❌
- Team must learn OAuth2 concepts
- Must run Keycloak server 24/7 (availability dependency)
- If Keycloak down, users can't login to either app
- Admin needs to manage Keycloak (maintenance burden)

### Mitigations for Negatives
```
Learning curve?
 → Document OAuth2 concepts (✅ planned in architecture/)
    
Keycloak availability?
 → Run PostgreSQL in high-availability mode
 → Monitor Keycloak uptime
 → Have backup auth mechanism if needed
    
Admin burden?
 → Automate user provisioning from external system
 → Use LDAP/Active Directory if available
 → Write scripts for common operations
```

---

## 6. Alternatives Rejected

### ❌ Option A: Custom JWT
- Deemed too risky (logout problem, revocation)
- Maintenance burden too high
- No audit trail

### ❌ Option C: Third-party auth service (Okta, Auth0)
- Rejected due to cost ($ per user)
- Team prefers self-hosted control
- Can use Keycloak (open source) instead

### ❌ Option D: Session-based authentication (old school)
- Rejected for multi-app architecture
- Difficult to sync sessions across 3 different servers
- Not suitable for REST APIs with distributed clients

---

## 7. Related Decisions

- **ADR-002:** 3-Tier Role System (Keycloak + Database roles)
- **ADR-003:** Personal vs Group Task Contexts
- **ADR-004:** PostgreSQL Schema Design

---

## 8. Implementation Notes

### For Backend Team
- Integrate `nestjs-keycloak-connect` library
- Configure auth/realms endpoint
- Add guards to protected routes

### For Frontend Teams
- Use `keycloak-js` library
- Configure redirect URIs
- Implement login/logout flows

### For DevOps Team
- Run Keycloak in Docker
- Maintain PostgreSQL backend
- Monitor service health
- Plan backups

---

## 9. Validation Criteria

How will we know this decision was right?

- ✅ Users can login once → access both apps (client + admin)
- ✅ Single logout works (logout in admin → also logged out of client)
- ✅ User roles manageable via admin console
- ✅ Token revocation takes < 1 second
- ✅ Audit logs capture login/logout events
- ✅ No custom JWT management code in backend

---

**Status:** ✅ Accepted & Implemented  
**Last Review:** 2026-04-12  
**Next Review:** 2027-04-12 (annual)

**See Also:** [ADR-002: 3-Tier Roles](./ADR-002-3-Tier-Roles.md) | [Keycloak Setup Guide](../../guides/operator/Keycloak-Ubuntu-Setup.md)
