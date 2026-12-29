---
title: TMS Authorization Model - Permission & Context Logic
doc-type: Architecture / Security
author: TMS Security Team
status: Active
version: 1.0
last-updated: 2026-04-12
classification: Internal – Architecture
---

# 🔒 TMS Authorization Model - Permission & Context Logic

**For:** Architects, Backend developers, anyone enforcing permissions  
**Not for:** End users (see [Roles & Permissions](../../knowledge/canonical/TMS-Roles-And-Permissions-Canonical.md))

---

## Overview

**This document explains:** How TMS decides who can do what.

```
Keycloak responsibility:
├─ AUTHENTICATION (who are you?)
└─ Global role assignment (tms-admin, tms-user, tms-operator)

TMS responsibility:
├─ AUTHORIZATION (what can you do?)
└─ Context-based permission checks (owner? staff? personal task?)
```

---

## Authorization Hierarchy

### Level 0: Authentication (Keycloak)

```
User attempts login
   ↓
Is password correct?
├─ YES → Issue JWT token (authenticated)
└─ NO → Deny login (not authenticated)
```

### Level 1: Global Role Check (Keycloak)

```
User makes API request with JWT token
   ↓
Is token valid? (signature, expiration, etc.)
├─ NO → Return 401 Unauthorized
   ↓
├─ YES → Extract Keycloak permission: tms-admin? tms-user? tms-operator?
   ├─ tms-admin: Can access admin APIs
   ├─ tms-user: Can access client APIs + auth endpoints
   └─ tms-operator: Can access monitoring endpoints
```

### Level 2: API Access Control

```
User (tms-user) wants: POST /api/tasks
   ↓
Is endpoint protected at all?
├─ NO → Allow (public endpoint, no auth needed)
   ↓
├─ YES → Does user have required Keycloak role?
├─ Required role: tms-user? ✓ User has it
└─ Allow request → proceed to Level 3
```

### Level 3: Business Logic Check (Context-Based)

```
User (tms-user, Alice) wants: POST /api/groups/group-123/tasks
                              (create task in group 123)
   ↓
Is user part of this group?
├─ Query database: SELECT * FROM group_members WHERE group_id=123 AND user_id=alice_uuid
├─ NO → Return 403 Forbidden (not in group)
   ↓
├─ YES → What is user's role in this group?
│  ├─ owner: Can create tasks
│  ├─ staff: Can create tasks
│  └─ member: CANNOT create tasks (view-only)
   ├─ Is user role in [owner, staff]?
│  ├─ NO → Return 403 Forbidden
│  └─ YES → Allow request ✓
```

---

## Permission Model: RBAC + Context

### Keycloak Roles (Global)

```
tms-admin:
├─ Keycloak admin console access
├─ Create/delete users
├─ Manage authentication
├─ View audit logs
└─ System-wide settings

tms-user:
├─ Access TMS client application
├─ Login/logout
├─ Create own profile
├─ Join/create groups
└─ Create/manage tasks

tms-operator:
├─ Monitor system health
├─ View service logs
├─ Check user connections
├─ Trigger backups
└─ Access ops endpoints
```

### Database Roles (Group-Scoped)

```
For each group (user → group relationship):

owner:
├─ Create/delete group
├─ Add/remove members
├─ Create group tasks
├─ Assign roles
├─ Delete group tasks
└─ View all member activities

staff:
├─ Create/complete group tasks
├─ Assign tasks to others
├─ View group details
├─ Comment on tasks
└─ View team activities

member:
├─ View group tasks
├─ Comment on tasks assigned to self
├─ View general info
└─ Access shared resources
```

---

## Permission Decision Tree

### Example 1: Create Group Task

```
User: Alice
Action: POST /api/groups/group-123/tasks

Step 1: Authentication
├─ Has valid JWT? YES ✓

Step 2: Global Role
├─ Has tms-user role? YES ✓

Step 3: API Authorization
├─ Is this endpoint protected? YES (requires tms-user)
├─ Has required role? YES ✓

Step 4: Business Logic - Group Membership
├─ SELECT * FROM group_members 
   WHERE group_id='group-123' AND user_id='alice-uuid'
├─ Found? YES (Alice is member) ✓
   └─ (If NO → return 403)

Step 5: Business Logic - Role Check
├─ Alice's role in group-123?
├─ Database returns: owner ✓
├─ Owner can create tasks? YES ✓

Step 6: Business Logic - Business Rules
├─ Group active? YES ✓
├─ Group not deleted? YES ✓
├─ Task limit not exceeded? YES ✓

Result: ALLOW ✓ (Create task)
```

### Example 2: Edit Someone Else's Personal Task

```
User: Bob
Action: PUT /api/tasks/task-456
        (task belongs to Alice, personal)

Step 1: Authentication
├─ Has valid JWT? YES ✓

Step 2: Global Role
├─ Has tms-user role? YES ✓

Step 3: API Authorization
├─ Is endpoint protected? YES
├─ Has required role? YES ✓

Step 4: Business Logic - Task Ownership
├─ SELECT * FROM tasks WHERE id='task-456'
├─ task.creator_id = 'alice-uuid'
├─ task.group_id = NULL (personal task)
├─ task.context = 'personal'
   ├─ Is Bob = Alice? NO
   └─ Can non-owner edit personal task? NO ✗

Result: DENY 403 (Forbidden)
        Bob cannot edit Alice's personal task
```

### Example 3: Operator Monitoring System

```
User: Charlie (ops team)
Action: GET /api/monitoring/services

Step 1: Authentication
├─ Has valid JWT? YES ✓

Step 2: Global Role
├─ Has tms-operator role? YES ✓

Step 3: API Authorization
├─ Is endpoint protected? YES (requires tms-operator)
├─ Has required role? YES ✓

Step 4: Business Logic - Monitoring Rights
├─ Operators always have full view (no context restrictions)

Result: ALLOW ✓ (Get monitoring data)
```

---

## Context-Based Authorization

### Three Contexts in TMS

**Personal Context**
```
Task creation: User creates task for self
Ownership: Task creator only
Permissions: Only creator can view/edit/delete
Access: creator_id = user_id AND group_id = NULL
Examples:
├─ "Remember to buy milk"
├─ "Call dentist"
└─ Personal reminders
```

**Group Context**
```
Task creation: Member creates task in group
Ownership: Group (not individual)
Permissions: Based on group role (owner/staff/member)
Access: Check group_members table for role
Examples:
├─ "Project deadline: April 30"
├─ "Design API endpoints"
└─ Team collaborative tasks
```

**Subtask Context**
```
Task creation: Created as child of parent task (group only)
Ownership: Inherits from parent task
Permissions: Same as parent group
Access: Check parent task's group
Relationships: parent_task_id NOT NULL
Examples:
├─ Task: "Build auth system"
│  └─ Subtask: "Implement JWT"
│  └─ Subtask: "Setup Keycloak"
```

---

## Authorization Checks in Code

### Check 1: Is User Authenticated?

```typescript
// Middleware/Guard
if (!request.user) {
  return 401 Unauthorized;
}
const userId = request.user.sub;  // From JWT
```

### Check 2: Does User Have Required Keycloak Role?

```typescript
// Middleware/Guard with @UseGuards(RolesGuard)
@UseGuards(RolesGuard)
@Roles('tms-user')  // Only tms-user+ allowed
@Post('/tasks')
createTask() { ... }
```

### Check 3: Is User Part of Group?

```typescript
// Business logic inside controller
@Post('/groups/:groupId/tasks')
async createGroupTask(
  @Param('groupId') groupId: string,
  @Request() req: any
) {
  const userId = req.user.sub;
  
  // Check group membership
  const membership = await db.groupMembers.findOne({
    where: { group_id: groupId, user_id: userId }
  });
  
  if (!membership) {
    throw new ForbiddenException('Not member of group');
  }
  
  // Proceed...
}
```

### Check 4: Does User Have Required Group Role?

```typescript
// After checking membership
const requiredRole = 'owner';  // or 'staff'
const userRole = membership.role;  // 'owner', 'staff', 'member'

const canCreate = ['owner', 'staff'].includes(userRole);

if (!canCreate) {
  throw new ForbiddenException(
    `Only ${requiredRole} can create tasks`
  );
}
```

### Check 5: Can User Access This Task?

```typescript
// For personal & group tasks
@Get('/tasks/:taskId')
async getTask(
  @Param('taskId') taskId: string,
  @Request() req: any
) {
  const userId = req.user.sub;
  
  const task = await db.tasks.findOne({ id: taskId });
  
  // Case 1: Personal task
  if (task.context === 'personal' && task.group_id === null) {
    if (task.creator_id !== userId) {
      throw new ForbiddenException('Not your personal task');
    }
    return task;
  }
  
  // Case 2: Group task
  if (task.context === 'group' && task.group_id) {
    const membership = await db.groupMembers.findOne({
      where: { group_id: task.group_id, user_id: userId }
    });
    
    if (!membership) {
      throw new ForbiddenException('Not member of group');
    }
    return task;
  }
  
  throw new NotFoundException('Task not found');
}
```

---

## Deny Conditions

### 401 Unauthorized

```
User NOT authenticated:
├─ No JWT token provided
├─ Token expired
├─ Token signature invalid
├─ Token revoked (logged out)
└─ Keycloak unreachable (can't validate)

User action: Must re-login
Example response: { "error": "Unauthorized" }
```

### 403 Forbidden

```
User authenticated BUT not authorized:
├─ Missing required Keycloak role
├─ Not member of group
├─ Wrong group role (member ≠ owner)
├─ Not task creator (personal task)
├─ Group deleted (task inaccessible)
└─ Account suspended

User action: Contact admin or group owner
Example response: { "error": "Forbidden", "reason": "Not group owner" }
```

### 404 Not Found

```
Resource doesn't exist OR user can't see it:
├─ Task truly doesn't exist
├─ Task deleted
├─ Task in group user doesn't have access to
   (Return 404 to avoid information leakage: "Is there a task here?" ≠ "You can't see it")

User action: Check ID or ask for access
Example response: { "error": "Not Found" }
```

---

## Permission Matrix

### TMS-User Roles vs Actions

```
                    Personal Task  Group Task   Monitoring   Group Mgmt
tms-user (basic)    Create✓        Create*      View✗        Create✓
                    Read✓          Read*        Access✗      Invite✓
                    Update✓        Update*
                    Delete✓        Delete*

tms-user + owner    Personal Task  Group Task   Monitoring   Group Mgmt
(in group)          Create✓        Create✓      View✗        Delete✓
                    Read✓          Read✓        Access✗      Remove✓
                    Update✓        Update✓      Manage✗      Invite✓
                    Delete✓        Delete✓                    Change✓

tms-operator        Personal Task  Group Task   Monitoring   Group Mgmt
                    View logs      View logs    View✓        View logs
                    Monitor        Monitor      Access✓      Monitor
                    None           None         Config✓      None

tms-admin           Everything     Everything   Everything   Everything
```

Legend: `*` = depends on group role, `✓` = allowed, `✗` = denied

---

## Special Cases

### Case 1: Group Owner Removal

```
Scenario: Alice is owner of group, removes herself
          Now nobody is owner

Solution:
├─ Prevent removal of last owner
├─ Check: SELECT COUNT(*) FROM group_members WHERE group_id=X AND role='owner'
├─ If count = 1 AND trying to remove self → DENY
└─ Message: "Cannot remove last owner"
```

### Case 2: Group Deletion

```
Scenario: Alice deletes group she owns
         Tasks already assigned to Bob

Behavior:
├─ Soft delete group (is_deleted = true)
├─ Bob's tasks still exist (foreign key intact)
├─ Bob query: SELECT * FROM tasks WHERE group_id=X
├─ Returns nothing (filtered by is_deleted = false)
└─ Bob sees: Group disappeared, tasks gone (but data preserved)
```

### Case 3: User Leaves Group

```
Scenario: Alice leaves group she owns
         Is there someone else who can manage it?

Options:
1. Require >= 2 owners before leaving
2. Auto-promote another owner
3. Allow leaving, group becomes orphaned (admin takes over)
4. Prevent owner from leaving

TMS choice: Option 1 (require another owner)
```

### Case 4: Rate Limiting

```
Anti-abuse: Prevent spam/DOS
Examples:
├─ Max 100 tasks created per day per user
├─ Max 10 groups created per day per user
├─ Max 1000 API calls per hour per user
└─ Ban after consecutive failed logins

Implementation:
├─ Track in cache/database
├─ Check counter before allowing action
├─ Return 429 Too Many Requests if exceeded
```

---

## Audit Trail

### What to Log

```
Every authorization decision:
├─ Timestamp (when)
├─ User ID (who)
├─ Action (what)
├─ Resource (which)
├─ Keycloak roles (global context)
├─ Group role (local context)
├─ Result (allowed/denied)
├─ Reason (why denied)
└─ IP address (from where)

Example entry:
{
  "timestamp": "2026-04-12T10:30:45Z",
  "user_id": "alice-uuid",
  "action": "POST /api/groups/group-123/tasks",
  "resource": "group-123",
  "keycloak_role": "tms-user",
  "group_role": "owner",
  "result": "ALLOWED",
  "ip_address": "192.168.1.100"
}
```

### Denied Action Logging

```
Example (DENIED):
{
  "timestamp": "2026-04-12T10:31:00Z",
  "user_id": "bob-uuid",
  "action": "PUT /api/tasks/task-123",
  "resource": "task-123",
  "keycloak_role": "tms-user",
  "group_role": null,
  "result": "DENIED",
  "reason": "Not creator of personal task",
  "ip_address": "192.168.1.101"
}

Alert if:
├─ Same user > 5 denials in 1 hour → Possible attack
├─ Same IP > 10 denials in 5 minutes → Possible attack
├─ Failed login attempts > 5 → Brute force
```

---

## Testing Authorization

### Test 1: User A Creates, User B Cannot Edit

```gherkin
Feature: User Isolation
  Scenario: Personal task isolation
    Given User A created personal task "Task-1"
    When User B tries to PUT /api/tasks/Task-1
    Then Response status = 403
    And Error message = "Not creator"
```

### Test 2: Group Owner Can, Member Cannot

```gherkin
Feature: Group Role Authority
  Scenario: Owner creates, member cannot create
    Given Group with members: alice (owner), bob (member)
    When Member Bob tries to POST /api/groups/group-1/tasks
    Then Response status = 403
    And Error message = "Insufficient permissions"
```

### Test 3: Non-Member Cannot Access

```gherkin
Feature: Group Boundary
  Scenario: Outsider has no access
    Given Group with members: alice, bob
    And User charlie not member
    When Charlie tries to GET /api/groups/group-1/tasks
    Then Response status = 403
```

### Test 4: Expired Token Rejected

```gherkin
Feature: Token Validation
  Scenario: Expired token denied
    Given Expired JWT token
    When Used in API request
    Then Response status = 401
```

---

## Deployment Checklist

```
□ Keycloak installed and running
□ JWT secret configured in .env
□ Database roles populated
□ Authorization guards enabled in controllers
□ Audit logging implemented
□ Rate limiting configured
□ HTTPS enforced
□ CORS properly configured
□ Environment separations (dev ≠ prod)
□ Admin secrets not in Git
□ Regular backups of Keycloak realm config
```

---

**Related:**
- [Keycloak Security Model](./Keycloak-Security-Model.md) - Authentication flow details
- [ADR-002: 3-Tier Roles](../decisions/ADR-002-3-Tier-Roles.md) - Why this design
- [Roles & Permissions](../../knowledge/canonical/TMS-Roles-And-Permissions-Canonical.md) - For end users
- [Keycloak Setup](../../guides/operator/Keycloak-Ubuntu-Setup.md) - Implementation
