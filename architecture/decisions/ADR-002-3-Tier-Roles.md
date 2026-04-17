---
title: ADR-002 - Why 3-Tier Role System (Keycloak + DB Roles)
doc-type: Architecture / Decision Record
author: TMS Architecture Team
status: Active
version: 1.0
last-updated: 2026-04-12
classification: Internal – Architecture
---

# ADR-002: 3-Tier Role System (Keycloak Global + Database Group Roles)

**Status:** Accepted (Decision Made)  
**Date:** 2026-04-12  
**Participants:** Architecture Team, Backend Lead, Product Lead

---

## 1. Decision Statement

**We maintain TWO separate role systems:**
1. **Keycloak Roles** (global): `tms-admin`, `tms-user`, `tms-operator` (who can access TMS at all)
2. **Database Group Roles** (local): `owner`, `staff` per group (what users can do within groups)

---

## 2. Context & Problem

After selecting Keycloak for auth (ADR-001), we needed to model authorization:

### Scenario
```
TMS has two frontend applications serving different users:

1. Admin Portal (tms-admin)
   ├─ Access: Company admins only (via tms-admin Keycloak role)
   ├─ Can: Manage users, assign roles, view all tasks
   
2. Client App (tms-client)  
   ├─ Access: Customers/end-users (via tms-user Keycloak role)
   ├─ Can: Create personal tasks, join groups, see assigned work

Additionally, the tms-operator Keycloak role is for support/ops team:
├─ Access: Support/ops features (not a separate app)
├─ Can: Access via Admin Portal + dedicated API endpoints
├─ Allows: Help reset passwords, unlock accounts, view logs
```

### The Question
"How do we model: *Who is allowed to access what?*"

### Options Evaluated

**Option A: All roles in Keycloak**
```
Keycloak roles:
├─ tms-admin (admin portal)
├─ tms-user (client app)
├─ tms-operator (support/monitoring features - not a separate app)
├─ group-owner-marketing (owner in marketing group)
├─ group-staff-marketing (staff in marketing group)
├─ group-owner-sales (owner in sales group)
├─ group-staff-sales (staff in sales group)
└─ ... (add 2 roles per group)

Problems:
❌ Keycloak cluttered with 100s of roles (if 50 groups = 100 roles)
❌ Can't dynamically add roles (new group = needs manual Keycloak setup)
❌ Hard to revoke: need to remove user from multiple group-owner- roles
❌ Not scalable: what if user in 20 groups? 40 roles in Keycloak
❌ Doesn't match business logic: "owner in 3 groups" ≠ "has 3 roles"
```

**Option B: All roles in Database**
```
Database tables:
├─ user roles: tms_admin, tms_user, tms_operator
├─ group roles: owner, staff

Application logic:
├─ Check: Is user tms-admin? → Allow admin portal
├─ Check: Is user tms-user? → Allow client app
├─ Query: What groups is user owner in? → Can manage those groups

Simplified Keycloak:
├─ Just 3 roles total (tms-admin, tms-user, tms-operator)
├─ Dynamic group roles in DB (no Keycloak changes needed)

Problems:
❌ Must query DB on every permission check (performance?)
❌ Can't use Keycloak's built-in role-based access (RBAC)
❌ Splitting auth & authz across systems (confusing)
```

**Option C: Two-Tier System (Hybrid) ← CHOSEN**
```
Keycloak handles:
├─ Global application access roles (tms-admin, tms-user, tms-operator)
└─ This answers: "Can this user access the TMS app at all?"

Database handles:
├─ Group-specific roles (owner, staff)
└─ This answers: "What can this user do within groups they belong to?"

Best of both worlds:
✅ Keycloak stays simple (only 3 roles)
✅ Group roles scale automatically (no Keycloak changes needed)
✅ Performance good (cache Keycloak roles, DB roles checked rarely)
✅ Clear separation of concerns
✅ Matches business logic
```

---

## 3. Rationale

### Why Hybrid Model Makes Sense

**Problem:** Authorization has two different scopes

```
Scope 1: GLOBAL (App-level access)
Question: "Is John allowed to use the TMS app at all?"
Answer: Check Keycloak → "Is John in tms-user role?" → YES
Result: Grant access to application

Scope 2: LOCAL (Group-level actions)
Question: "Can John create tasks in the Marketing group?"
Answer: Check Database → "Is John group owner?" → NO (staff only)
Result: Deny action, show "Contact group owner"
```

**Why can't Keycloak handle both?**
```
Because groups are dynamic:

Today: 5 groups exist
  → Need 10 Keycloak roles (2 per group)
  → Setup complete

Tomorrow: User creates 6th group
  → Keycloak doesn't know about it yet
  → Must manually add 2 new roles to Keycloak
  → User must be assigned roles manually
  → Delays the group creation

With DB roles:
Tomorrow: User creates 6th group
  → INSERT group_members (user_id, group_id, role='owner')
  → Done, instantly
  → No Keycloak coordination needed
```

### Cost-Benefit Analysis

| Aspect | Keycloak Only | Database Only | Hybrid ✅ |
|--------|---|---|--|
| **Simplicity** | Complex (N roles per group) | Simple | Simple |
| **Scalability** | Poor (manual role creation) | Good | Good |
| **Performance** | Good (cached) | OK (need DB query) | Great |
| **Standard Compliance** | Good (OIDC roles) | Fair | Good |
| **Implementation** | Hard (custom plugin) | Medium | Easy |

---

## 4. Decision

✅ **Implement two-tier role system:**
- **Keycloak:** Global application roles (3 roles)
- **Database:** Group-local roles (dynamic)

### How It Works

```
Login Process:
┌─────────────────────────────────┐
│ User clicks "Login"             │
└──────────────┬──────────────────┘
               │
               ▼
┌─────────────────────────────────┐
│ Redirected to Keycloak          │
│ User enters: john@example.com   │
│ Password: secret                │
└──────────────┬──────────────────┘
               │
               ▼
┌─────────────────────────────────┐
│ Keycloak validates              │
│ ✅ Password correct             │
│ ✅ User exists                  │
│ ✅ User has 'tms-user' role     │
└──────────────┬──────────────────┘
               │
               ▼
┌─────────────────────────────────┐
│ JWT Token issued                │
│ Contains:                       │
│ ├─ sub: john-uuid               │
│ ├─ roles: [tms-user]            │
│ └─ exp: (12 hours)              │
└──────────────┬──────────────────┘
               │
               ▼
┌─────────────────────────────────┐
│ Frontend stores token           │
│ User now logged in              │
│ Can access tms-client app       │
└──────────────┬──────────────────┘
               │
               ▼
┌─────────────────────────────────┐
│ User clicks "Marketing Group"   │
│ App queries database:           │
│ "Is John owner or staff here?"  │
└──────────────┬──────────────────┘
               │
               ▼
┌─────────────────────────────────────┐
│ Database query returns:            │
│ group_members(user=john,           │
│              group=marketing,      │
│              role=staff)           │
│                                    │
│ ❌ John is staff, NOT owner        │
│ Deny: "Create Task" button hidden  │
└─────────────────────────────────────┘
```

### Keycloak (3 Roles)
```
tms-admin
├─ Who: Company administrators
├─ Access: Admin portal
├─ Can: Manage users, see all data, change settings

tms-user
├─ Who: All end-users (customers, staff)
├─ Access: Client app, create tasks, join groups
├─ Can: Personal tasks, collaborate in groups

tms-operator
├─ Who: Support/DevOps team
├─ Access: Support/monitoring features (API endpoints + admin panel)
├─ Can: Reset passwords, unlock accounts, view audit logs
```

### Database Group Roles
```
Per group (group_members table):

owner
├─ Who: Group creator or designated leader
├─ In this group, can:
│  ├─ Create group tasks
│  ├─ Create subtasks
│  ├─ Assign tasks to staff
│  ├─ Approve/reject staff work
│  └─ Manage group members

staff
├─ Who: Group members not designated as owner
├─ In this group, can:
│  ├─ View all group tasks (read-only)
│  ├─ View assigned tasks (read-write)
│  ├─ Mark progress on own tasks
│  └─ Suggest new tasks (for approval)
```

---

## 5. Implementation

### For Backend

```typescript
// Check Keycloak global role (from JWT)
function hasGlobalRole(token, roleName) {
  return token.resource_access?.tms?.roles?.includes(roleName);
}

// Check database group role (from query)
async function hasGroupRole(userId, groupId, roleName) {
  const member = await db.query(
    `SELECT role FROM group_members 
     WHERE user_id = $1 AND group_id = $2`,
    [userId, groupId]
  );
  return member?.role === roleName;
}

// Usage
@Get('/admin/dashboard')
@RequireRole('tms-admin')  // Check Keycloak
async adminDashboard(req) {
  if (!hasGlobalRole(req.user, 'tms-admin')) {
    throw new ForbiddenException('Requires tms-admin role');
  }
  return { /* admin data */ };
}

@Get('/groups/:groupId/tasks')
async getGroupTasks(req, groupId) {
  // Check: User in group at all?
  const member = await hasGroupRole(req.user.id, groupId, null);
  if (!member) {
    throw new ForbiddenException('Not in this group');
  }
  
  // Return user's visible tasks (depends on role below)
  const isMember = await hasGroupRole(req.user.id, groupId, 'owner') ||
                   await hasGroupRole(req.user.id, groupId, 'staff');
  return getTasks(groupId, isMember);
}
```

### For Frontend

```typescript
// Frontend has access to JWT
function canCreateGroupTask(groupId) {
  // Has tms-user role at app level?
  if (!currentUser.roles.includes('tms-user')) {
    return false; // Can't create at all
  }
  
  // Is owner of this group?
  if (currentUser.groupRoles[groupId] === 'owner') {
    return true; // Can create
  }
  
  return false; // Staff can't create
}

// Usage
<Button 
  onClick={createTask}
  disabled={!canCreateGroupTask(groupId)}
>
  {canCreateGroupTask(groupId) ? 'Create Task' : 'Contact Group Owner'}
</Button>
```

### For DevOps / Keycloak Admin

```bash
# 3 roles to create once in Keycloak realm

Adding a new user:
1. Create user in Keycloak
2. Set password
3. Assign GLOBAL role: 'tms-user' (most users get this)
4. If admin: Also assign 'tms-admin'
5. If operator: Also assign 'tms-operator'

# NO need to add group-specific roles in Keycloak!
# Those are handled by .addGroupMember(userId, groupId, 'owner'/'staff')
```

---

## 6. Consequences

### Positive ✅
- **Simplicity:** Keycloak has only 3 roles (easy to understand)
- **Scalability:** New groups don't require Keycloak changes
- **Performance:** Cache Keycloak roles, DB roles rarely queried
- **Business Logic:** Matches real-world org structure perfectly
- **Standard:** Keycloak handles auth, DB handles authz (clean separation)

### Negative ❌
- **Complexity:** Applications must check two systems
- **Learning Curve:** Team must understand both Keycloak + DB roles
- **Consistency Risk:** Roles can drift if DB and Keycloak disagree

### Mitigations
```
Complexity?
 → Document role model clearly (✅ this ADR)
 → Create utility functions (hasGlobalRole, hasGroupRole)
 → Code review audits Keycloak vs DB mismatches

Learning Curve?
 → Training session on OAuth2 + RBAC
 → Reference implementation in guides

Consistency Risk?
 → Add audit logging: log all role changes
 → Add validation: periodically check consistency
 → Admin dashboard to view both role systems
```

---

## 7. Alternatives Rejected

### ❌ Option A: All Roles in Keycloak
- Violates DRY principle (duplicate group ownership info)
- Groups become non-dynamic (require Keycloak admin every time)
- Bloats Keycloak with hundreds of roles

### ❌ Option B: All Roles in Database
- Loses benefits of Keycloak's RBAC
- Must query DB on every auth decision (performance)
- Can't use industry-standard OAuth2 role-based access patterns

---

## 8. Related Decisions

- **ADR-001:** Keycloak OAuth2 (auth mechanism)
- **ADR-003:** Personal vs. Group Task Contexts
- **ADR-004:** PostgreSQL Schema Design

---

## 9. Configuration Examples

### Setting Up a New Group with Members

```bash
# Scenario: Marketing team creates a new group

Step 1: User (Alice) creates group
POST /api/groups
{
  "name": "Marketing Campaign Q4",
  "description": "..."
}
# Response: { id: group-123 }

Step 2: System automatically makes Alice the owner
INSERT INTO group_members (user_id='alice', group_id='group-123', role='owner')

Step 3: Alice adds team members
POST /api/groups/group-123/members
{
  "user_id": "bob-id",
  "role": "staff"
}
# System inserts: group_members(user='bob', group='group-123', role='staff')

Result:
├─ Alice (tms-user + owner in group-123) → Can create tasks
├─ Bob (tms-user + staff in group-123) → Can view, suggest tasks
└─ Carol (tms-user, not a member) → Can't see the group at all
```

### Permission Check Examples

```javascript
// Example 1: Create Group Task
Can Alice create a task in Marketing Group?
├─ Step 1: Is Alice tms-user? (Keycloak) → YES ✅
├─ Step 2: Is Alice in marketing group? (DB) → YES ✅
├─ Step 3: Is Alice owner or staff? (DB) → owner ✅
├─ Step 4: Only owners can create? (Business rule) → YES, owner ✅
Result: ALLOW

// Example 2: Create Group Task (Staff Member)
Can Bob create a task in Marketing Group?
├─ Step 1: Is Bob tms-user? (Keycloak) → YES ✅
├─ Step 2: Is Bob in marketing group? (DB) → YES ✅
├─ Step 3: Is Bob owner or staff? (DB) → staff ✓
├─ Step 4: Only owners can create? (Business rule) → Bob is staff ❌
Result: DENY

// Example 3: Access Admin Portal
Can Bob access admin portal?
├─ Step 1: Is Bob tms-admin? (Keycloak) → NO ❌
Result: DENY (doesn't even reach DB checks)
```

---

## 10. Validation Criteria

How will we know this decision was right?

- ✅ Adding new group members is fast (no Keycloak coordination)
- ✅ Group owner can be changed easily (single DB update)
- ✅ Keycloak stays manageable (3 roles only)
- ✅ Permission checks work correctly (both systems consulted)
- ✅ No performance issues from DB queries
- ✅ Team understands role model (training effective)

---

**Status:** ✅ Accepted & Implemented  
**Last Review:** 2026-04-12  
**Next Review:** 2027-04-12 (annual)

**See Also:** [ADR-001: Keycloak OAuth2](./ADR-001-Keycloak-OAuth2.md) | [Task Management FAQ](../../learning/faq/Task-Management-FAQ.md) | [Database Schema](../../architecture/reference/Database-Schema-Reference.md)
