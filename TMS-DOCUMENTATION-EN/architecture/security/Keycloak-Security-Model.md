---
title: Keycloak Security Model - OAuth2 & OIDC Explained
doc-type: Architecture / Security
author: TMS Security Team
status: Active
version: 1.0
last-updated: 2026-04-12
classification: Internal – Architecture
---

# 🔐 Keycloak Security Model - OAuth2 & OIDC Explained

**For:** Architects, Security leads, anyone understanding TMS auth  
**Not for:** Step-by-step setup (see [Keycloak Setup Guide](../../guides/operator/Keycloak-Ubuntu-Setup.md))

---

## Overview

Keycloak implements **OAuth 2.0 + OpenID Connect (OIDC)** standards.

```
User wants to login
        ↓
Keycloak: "Who are you? (authenticate)"
  ├─ User: "I'm alice@example.com password:secret"
  ├─ Keycloak: "Verified! ✓"
        ↓
Keycloak issues: JWT token
  ├─ Contains: User ID, email, roles
  ├─ Signed with: Secret key (Keycloak only knows)
  ├─ Expires: 12 hours
        ↓
Frontend stores JWT in browser
        ↓
Frontend sends JWT with API requests
        ↓
Backend verifies: "Is signature valid?"
  ├─ Gets public key from Keycloak
  ├─ Checks signature matches
  ├─ Token valid? Allow request
  ├─ Token invalid? Deny request (401 Unauthorized)
```

---

## OAuth 2.0 (Authentication)

**Question:** How do we prove "I am who I claim to be?"

**Answer:** OAuth 2.0 - Industry standard protocol

### The Flow (Simplified)

```
1. User clicks "Login"
   ↓
2. Frontend redirects to Keycloak
   Frontend: "Please authenticate this user"
   Keycloak URL: /auth/realms/tms/protocol/openid-connect/auth?client_id=tms-client...
   ↓
3. Keycloak shows login form
   User enters: email + password
   ↓
4. Keycloak verifies password (database lookup)
   Password matches? YES ✓
   ↓
5. Keycloak generates token
   Token = {
     "user_id": "uuid-123",
     "email": "alice@example.com",
     "name": "Alice",
     "roles": ["tms-user"],
     "iat": 1234567890,         // issued at
     "exp": 1234571490          // expires in 12 hours
   }
   Signed with: Keycloak's private key
   ↓
6. Keycloak redirects back to frontend
   URL: http://localhost:3000/?code=AUTH_CODE
   ↓
7. Frontend exchanges code for token
   Frontend → Keycloak: "Give me token for this code"
   Keycloak → Frontend: "Here's your JWT"
   ↓
8. Frontend stores JWT
   localStorage.setItem('auth_token', jwt)
   ↓
9. User now logged in
   Frontend shows: "Welcome Alice"
```

### Why OAuth 2.0?

```
✅ Standard (Google, GitHub, everyone uses it)
✅ Secure (passwords not shared with app, only with Keycloak)
✅ Tokens expire (prevents indefinite access)
✅ Tokens can be revoked (logout everywhere at once)
✅ Supports multiple apps (one login, multiple services)
✅ Can integrate with external providers (Google login, etc.)
```

---

## OpenID Connect (OIDC)

**Question:** What additional user info should we send with the token?

**Answer:** OIDC - Extension on top of OAuth 2.0

### OIDC adds: User info in JWT

```
Standard OAuth 2.0 token says:
"Access granted until 12 hours"

OIDC token says:
"Access granted until 12 hours to user alice@example.com with roles [tms-user]"

Additional claims in JWT:
├─ sub (subject/user ID)
├─ email
├─ name
├─ email_verified
├─ roles (from Keycloak assignment)
└─ resource_access (app-specific roles)
```

### JWT Token Structure

```
JWT = Header.Payload.Signature

Example JWT (decoded):
{
  "alg": "RS256",              // Algorithm: RSA 256-bit
  "typ": "JWT"
}
.
{
  "jti": "12345-abcde",
  "exp": 1712970000,           // Expires April 12 2026 10:00 UTC
  "iat": 1712883600,           // Issued April 11 2026 10:00 UTC
  "auth_time": 1712883600,
  "jti": "session-id",
  "iss": "http://keycloak:8080/auth/realms/tms",  // Issuer (who made this?)
  "aud": "tms-client",         // Audience (who is this for?)
  "sub": "alice-uuid-123",     // Subject (who is this?)
  "typ": "Bearer",
  "azp": "tms-client",         // Authorized party (who asked for this?)
  "email": "alice@example.com",
  "name": "Alice",
  "preferred_username": "alice",
  "email_verified": true,
  "realm_access": {
    "roles": ["tms-user"]       // Keycloak roles
  },
  "resource_access": {
    "tms-client": {
      "roles": []               // App-specific roles (if needed)
    }
  }
}
.
<256-character signature created by Keycloak private key>
```

### Verifying JWT

**Backend verifies token is legit:**

```
1. Get JWT from request header
   Authorization: Bearer eyJhbGc...

2. Get Keycloak public key
   GET http://keycloak:8080/auth/realms/tms/protocol/openid-connect/certs
   Response: { "keys": [{"kid": "XYZ", "n": "...", "e": "AQAB"}] }
   
3. Check signature
   Signature valid? (using public key)
   YES ✓ → Token is real, from Keycloak
   NO ✗ → Token is fake, deny access
   
4. Check expiration
   Token expired? (check "exp" claim)
   NO ✓ → Still valid
   YES ✗ → Token expired, deny access
   
5. Check issuer
   Issued by Keycloak? (check "iss" claim)
   YES ✓ → We trust this token
   NO ✗ → Unknown source, deny access

6. Check audience
   Token for our app? (check "aud" claim = "tms-client")
   YES ✓ → This token is for us
   NO ✗ → Token is for different app, deny access

Result: Token valid + trusted → Allow request ✓
```

---

## TMS Uses: Authorization Code + PKCE

**PKCE = "Proof Key for Code Exchange"**

### Why PKCE?

Protection against code interception in mobile/desktop apps.

```
Standard OAuth 2.0 (vulnerable to code interception):
Frontend: "Give me token"
Keycloak: "Here's code XXX"
Attacker: Intercepts code XXX
Attacker: Uses code to get token (doesn't need frontend secret)
Result: Attacker gets access ☠️

OAuth 2.0 + PKCE (secure):
Frontend generates: challenge = hash(random_string)
Frontend: "Give me token using challenge ABC"
Keycloak: "Here's code XXX"
Frontend says: "Give me token for code XXX, here's random_string"
Keycloak verifies: hash(random_string) matches ABC
Keycloak: "Only original frontend has random_string, token approved"
Attacker intercepts code: Can't complete flow without random_string
Result: Attacker can't get token ✓
```

---

## Role-Based Access Control (RBAC)

**Question:** How does Keycloak determine permissions?

### Two Role Systems (As Explained in ADR-002)

**1. Keycloak Roles** (Global)
```
Keycloak manages:
├─ tms-admin (full access)
├─ tms-user (client app access)
└─ tms-operator (monitoring access)

When user logs in:
1. Keycloak checks: What roles assigned?
2. Includes in JWT: "roles": ["tms-user"]
3. Frontend/Backend uses: If has tms-user → allow access
```

**2. Database Roles** (Local)
```
Database manages:
├─ Per group: owner, staff
└─ Dynamic (no Keycloak changes needed)

When checking permission:
1. App queries: Is user owner in group X?
2. Database answers: Yes or No
3. App allows: Create task, assign, etc.
```

---

## Security Boundaries

### What Keycloak Protects

```
✓ Password storage (hashed, salted)
✓ Authentication (who are you?)
✓ Token issuance (here's proof)
✓ Token validation (is this legit?)
✓ Token revocation (logout everywhere)
✓ Multi-factor auth (if enabled)
```

### What Keycloak Doesn't Protect

```
✗ What user can do in group (app decides: database roles)
✗ Business logic permissions (app decides: Keycloak has roles, but app enforces rules)
✗ Data isolation (app decides: user1 can't see user2's personal tasks)
✗ Rate limiting (app/ops decides: prevent spam)
```

### TMS's Responsibility: Authorization

```
Keycloak: "Alice is authenticated, has tms-user role"

TMS Application:
├─ Check: "Can Alice create group task?"
├─ Look up: "Is Alice group owner?" (database)
├─ Result: "Only owners can create" → DENY
├─ Send response: 403 Forbidden
```

---

## Token Expiration & Refresh

### Short-Lived Access Tokens

```
Access token:
├─ Expiration: 12 hours (balance between security & UX)
├─ Use: Sent with every API request
├─ Risk: If stolen, valid for 12 hours

Why not longer?
├─ If token leaked, attacker has 12 hours, not forever
├─ Token can be revoked within 12 hours

Why not shorter?
├─ Users would need to re-login constantly
├─ Bad user experience
```

### Refresh Tokens (Offline)

```
After 12 hours:
1. Access token expires
2. Frontend can't make API calls (401 Unauthorized)
3. Frontend uses refresh token to get new access token
4. User stays logged in without re-entering password

Refresh token:
├─ Expiration: 7 days (longer lifetime)
├─ Use: Only to get new access tokens
├─ Stored: In HTTP-only cookie (can't access from JavaScript)
└─ Can be revoked: User logouts → refresh token invalid

After 7 days:
└─ User must re-login (refresh token expired)
```

### Logout Flow

```
User clicks "Logout"
   ↓
Frontend: "Tell Keycloak I'm logging out"
   ↓
Keycloak:
├─ Invalidates access token (immediate)
├─ Invalidates refresh token (immediate)
├─ Clears session
   ↓
Frontend:
├─ Deletes JWT from localStorage
├─ Redirects to login page
   ↓
If attacker has old token:
├─ Token invalid (Keycloak revoked it)
├─ API request fails: 401 Unauthorized
└─ Attacker can't access anymore ✓
```

---

## Security Best Practices

### ✅ DO

```
✅ Use HTTPS everywhere (encrypt in transit)
✅ Store JWT securely (HTTP-only cookie in browser)
✅ Validate token expiration on backend
✅ Check token signature on every request
✅ Log login/logout events
✅ Monitor failed login attempts
✅ Enforce password complexity
✅ Use strong Keycloak secret
✅ Rotate Keycloak secret periodically
✅ Keep Keycloak updated
```

### ❌ DON'T

```
❌ Store password anywhere (only Keycloak)
❌ Send JWT in URL (logs history)
❌ Skip token validation in backend
❌ Trust JWT claims without verifying signature
❌ Store JWT in localStorage (vulnerable to XSS)
❌ Commit secrets to Git
❌ Use weak passwords
❌ Keep Keycloak secret in code
❌ Allow expired tokens
❌ Skip HTTPS (even in development)
```

---

## Common Attacks & Defenses

### Attack: Token Theft (XSS)

```
Attacker injects JavaScript: localStorage.getItem('auth_token')
Attacker steals token, uses it to access API

TMS Defense:
├─ Store JWT in HTTP-only cookie (JavaScript can't read)
├─ CSRF token for state-changing operations
├─ Content Security Policy headers
└─ Input validation (prevent XSS)
```

### Attack: Token Replay

```
Attacker intercepts old token, replays it repeatedly

TMS Defense:
├─ Token expiration (token only valid for 12 hours)
├─ HTTPS encryption (hard to intercept)
├─ Token revocation (logout invalidates token)
└─ Rate limiting (prevent spam replay)
```

### Attack: Brute Force Login

```
Attacker tries 1000000 passwords automatically

Keycloak Defense:
├─ Account lockout after N failed attempts
├─ Delay between login attempts
├─ IP-based rate limiting (optional)
├─ Alert on suspicious patterns
└─ Audit logging (know it happened)
```

### Attack: Token Guessing

```
Attacker tries to guess random token

TMS Defense:
├─ Used cryptographic secure random (2^128 entropy)
├─ Impossible to guess (1 in trillion chance)
├─ Token signed by Keycloak (can't forge)
└─ Signature validates on backend (rejects fakes)
```

---

## Monitoring & Audit

### What to Monitor

```
Keycloak Events (admin console):
├─ LOGIN events (when users login)
├─ LOGIN_ERROR (failed logins - brute force?)
├─ LOGOUT events (when users logout)
├─ CODE_TO_TOKEN_ERROR (token exchange failed?)
└─ TOKEN_REVOKED (logout happened)

Metrics:
├─ Failed login rate (spike = attack?)
├─ Average response time (slow = problem?)
├─ Error rate (high = bug?)
└─ Concurrent sessions (spike = load?)
```

### Alerts to Set Up

```
❌ Many failed logins for same user
   → Possible brute force, lock account

❌ Multiple failed logins from same IP
   → Possible brute force attack

❌ Login from unexpected geographic location
   → Possible account compromise

✅ Successful login after previous failures
   → Brute force attempt succeeded? Reset password?
```

---

## Compliance

### What We Meet

```
✓ Authentication best practices (OWASP)
✓ Secure password storage (bcrypt or Argon2)
✓ Token expiration (not infinite sessions)
✓ Audit logging (who logged in when)
✓ HTTPS enforcement (encrypt in transit)
✓ Role-based access control (least privilege)
```

### What You Should Verify

```
Audit checklist:
□ All passwords required >= 8 characters
□ Failed login lockout after 5 attempts
□ Access tokens expire after 12 hours
□ Audit logs kept for 90+ days
□ All admin actions logged
□ HTTPS enforced everywhere
□ Keycloak running latest version
□ Regular security updates applied
```

---

## Troubleshooting

### Token Invalid?

1. Is token expired? (Check "exp" claim)
2. Is signature valid? (Check Keycloak still has key)
3. Is Keycloak running? (Can't validate without it)
4. Are you using correct secret? (Check .env)

### Login Fails?

1. Is Keycloak running? (Check docker ps)
2. Is database running? (Keycloak needs it)
3. Is user account active? (Not deleted?)
4. Is password correct? (No typos?)

### Logout Not Working?

1. Is frontend deleting JWT? (Check localStorage)
2. Is backend checking token revocation? (Might not be)
3. Is refresh token invalidated? (Should be on logout)

---

**For Setup & Troubleshooting:** See [Keycloak Setup Guide](../../guides/operator/Keycloak-Ubuntu-Setup.md) and [Keycloak FAQ](../../learning/faq/Keycloak-FAQ.md)

**For Roles/Permissions:** See [ADR-002: 3-Tier Roles](../decisions/ADR-002-3-Tier-Roles.md)
