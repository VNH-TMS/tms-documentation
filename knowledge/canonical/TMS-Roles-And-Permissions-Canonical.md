---
title: TMS Roles & Permissions Canonical Reference
doc-type: Knowledge / Canonical
author: TMS Architecture Team
status: Active
version: 1.0
last-updated: 2026-04-12
classification: Internal – Knowledge Reference
---

# 📋 TMS Roles & Permissions - Canonical Reference

**This is the source of truth for all roles and permissions in TMS.**

Use this document when:
- Creating new user accounts (what role should they get?)
- Implementing permission checks (can user do X?)
- Onboarding new team members (what can they access?)
- Auditing access levels (who has what permissions?)

---

## Role Hierarchy

```
TMS Application
├─ Keycloak Global Roles (WHO CAN ACCESS TMS)
│  ├─ tms-admin → Can access admin portal + operator features
│  ├─ tms-user → Can access client app + personal tasks + groups
│  └─ tms-operator → Can access operator/monitoring features (API endpoints + admin panel)
│
└─ Database Group Roles (WHAT CAN THEY DO IN EACH GROUP)
   ├─ owner → Full control within that group
   └─ staff → Limited control within that group
```

---

## Keycloak Global Roles

These roles determine **who can access the TMS application at all**.

### Role: `tms-admin`

**Who gets this?**
- Company administrators
- System managers
- DevOps/Infrastructure team

**Access Level:** Full system access

**Can Access:**
- ✅ Admin Portal (tms-admin app)
- ✅ Operator/Monitoring Features (via Admin Portal + API endpoints)
- ✅ Client App (tms-client app)
- ✅ User management (create/edit/delete users)
- ✅ Group management (create/edit/delete groups)
- ✅ Task management (modify any task)
- ✅ Audit logs (view who did what when)
- ✅ System settings (change config)

**Permissions:**
```sql
-- In admin portal
├─ View all users
├─ Create new users
├─ Assign Keycloak roles (tms-admin, tms-user, tms-operator)
├─ Delete users (with confirmation)
├─ Reset user passwords
├─ View all groups (from all users)
├─ Delete any group
├─ View all tasks (from any group/user)
├─ Delete any task
├─ View system audit logs
└─ Access Keycloak admin console (separate system)
```

**Example Scenarios:**
```
Scenario 1: Add new employee
├─ Admin: Create user in TMS
├─ Admin: Assign 'tms-user' role
├─ Employee: Can now login to client app

Scenario 2: Fix broken group
├─ Admin: Delete corrupted group
├─ Admin: Tasks in group auto-deleted (cascade)
├─ Team: Re-create group with clean tasks

Scenario 3: Reset forgotten password
├─ Admin: Find user in user management
├─ Admin: Send password reset email
├─ User: Click email, set new password
```

---

### Role: `tms-user`

**Who gets this?**
- All regular employees
- All customers
- Anyone using TMS for actual work

**Access Level:** Limited to own work + assigned work

**Can Access:**
- ✅ Client App (tms-client app)
- ✅ Personal tasks (create, edit, delete own only)
- ✅ Groups (see those they belong to)
- ✅ Group tasks (see assigned + visible ones)
- ✅ Subtasks (work on assigned, review if group leader)
- ❌ Admin Portal (no access)
- ❌ Operator/Monitoring Features (no access)
- ❌ Other users' personal tasks (no access)
- ❌ Audit logs (no access)

**Permissions by context:**

*Personal tasks:*
```
✅ Create personal task (for self)
✅ Edit personal task (own only)
✅ Delete personal task (own only)
✅ Change state (todo → processing → completed)
❌ See others' personal tasks
```

*Group membership:*
```
✅ Ask to join group (requests owner approval)
❌ Create group (would need tms-user + explicit permission)
Notes: Group owner can add members without approval
```

*Group tasks (as staff member):*
```
✅ See all group tasks (read-only)
✅ Work on assigned task (state changes)
✅ Suggest new task (via unassigned_tasks queue)
✅ Submit work for review (approval_status = 'pending')
✅ Resubmit if rejected (after fixes)
❌ Create group task (staff can't do this)
❌ Assign tasks to others (staff can't do this)
❌ Edit unassigned tasks
❌ Approve subtasks
```

*Group tasks (as owner/leader):*
```
✅ Create group task
✅ Create subtask (break down work)
✅ Assign task to staff member
✅ Edit any group task
✅ Mark task completed
✅ Add/remove group members
✅ Approve/reject subtask work
✅ Access group member list
❌ Delete the group itself
❌ Give themselves more Keycloak roles
```

**Example Scenarios:**
```
Scenario 1: Personal task (John as tms-user)
├─ John creates: "Fix my email"
├─ Only John sees it
├─ John marks: todo → processing → completed
└─ No one else involved

Scenario 2: Group work (Bob as staff in Marketing group)
├─ Alice (owner) creates: "Write blog post"
├─ Assigns to Bob
├─ Bob: "I'll do it", marks processing
├─ Bob: "Done", submits for approval (approval_status = pending)
├─ Alice reviews, approves → Bob's work visible as complete

Scenario 3: Bob suggests task (staff initiative)
├─ Bob submits suggestion: "Update social media"
├─ Goes to unassigned_tasks table (review queue)
├─ Alice sees pending suggestion
├─ Alice rejects: "Not priority right now", Bob gets feedback
├─ Suggestion removed from queue
```

---

### Role: `tms-operator`

**Who gets this?**
- Support/operations team
- Infrastructure/DevOps team
- Anyone handling user support and system monitoring

**Access Level:** Limited to support/monitoring tasks

**Can Access:**
- ✅ Operator/Monitoring Features (via Admin Panel + API endpoints)
- ✅ View system logs and audit trail
- ✅ Reset user passwords (support function)
- ✅ Unlock locked accounts
- ✅ View user access logs
- ❌ Admin Portal full features (limited operator features only)
- ❌ Client App (no access)
- ❌ Modify system settings
- ❌ Assign roles (only admins can do this)

**Permissions:**
```
Support Functions:
├─ View user list
├─ Send password reset (user clicks email link)
├─ Unlock locked account (after N failed logins)
├─ View user's login history (when did they last login?)
├─ Resend email verification
└─ Contact Keycloak admin if complex issues

System Monitoring:
├─ View application logs
├─ Check Keycloak health (up/down)
├─ Check database health (responding?)
├─ Monitor API performance
├─ Set up alerts (CPU, memory, disk)
└─ View error rates by endpoint
```

**Example Scenarios:**
```
Scenario 1: User locked out
├─ User: "Can't login, keep getting wrong password"
├─ Operator: "Let me check..."
├─ Operator: View user, see 10 failed attempts
├─ Operator: Click "Unlock account"
└─ User: Can now try login again

Scenario 2: API is slow
├─ Team: "The app is sluggish"
├─ Operator: Check monitoring dashboard
├─ Operator: See database response time is 2s (should be <100ms)
└─ Operator: Escalate to DBA for query optimization

Scenario 3: Email verification not working
├─ User: "Didn't get email verification"
├─ Operator: Find user, click "Resend verification"
└─ User: Receives new email → verifies account
```
└─ Contact Keycloak admin if complex issues

System Monitoring:
├─ View application logs
├─ Check Keycloak health (up/down)
├─ Check database health (responding?)
├─ Monitor API performance
├─ Set up alerts (CPU, memory, disk)
└─ View error rates by endpoint
```

**Example Scenarios:**
```
Scenario 1: User locked out
├─ User: "Can't login, keep getting wrong password"
├─ Operator: "Let me check..."
├─ Operator: View user, see 10 failed attempts
├─ Operator: Click "Unlock account"
├─ User: Can now try login again

Scenario 2: API is slow
├─ Team: "The app is sluggish"
├─ Operator: Check monitoring dashboard
├─ Operator: See database response time is 2s (should be <100ms)
├─ Operator: Escalate to DBA for query optimization

Scenario 3: Email verification not working
├─ User: "Didn't get email verification"
├─ Operator: Find user, click "Resend verification"
├─ User: Receives new email → verifies account
```

---

## Database Group-Local Roles

These roles determine **what users can do within a specific group**.

Each user can have a **different role in different groups**.

Example:
```
Alice:
├─ Group "Marketing" → role: owner (can create tasks, approve work)
├─ Group "Sales" → role: staff (can only work on assigned tasks)
└─ Group "Leadership" → role: owner (in leadership committee)
```

### Role: `owner` (within a group)

**Requirements:**
- Must also have `tms-user` Keycloak role (to access TMS at all)
- Can be granted by other group owner OR person who created group

**Within the group, can:**
```
Group Management:
├─ Add new members (staff role)
├─ Remove members
├─ Promote staff → owner
├─ Demote owner → staff (others admins only, can't do self)
└─ Delete the entire group

Task Management:
├─ Create group tasks
├─ Create subtasks (break down work)
├─ Assign task to specific staff member
├─ Edit any task in group
├─ Mark task completed
├─ Delete task (soft delete)
└─ Move task to different state

Approval:
├─ Review subtask work submitted by staff
├─ Approve subtask (mark as complete)
├─ Reject subtask (with feedback, staff can resubmit)
└─ See approval history (who approved what when)
```

**Cannot:**
```
❌ Change their own role (prevent privilege escalation)
❌ Delete the group (even if they're owner)
❌ Access Keycloak settings
❌ See personal tasks of staff members
```

---

### Role: `staff` (within a group)

**Requirements:**
- Must also have `tms-user` Keycloak role
- Can be granted by group owner

**Within the group, can:**
```
Visibility:
├─ See all group tasks (read-only)
├─ See tasks assigned to them (read-write)
├─ See group member list (but can't modify)
└─ See approval history for own work

Work Management:
├─ Change state of assigned task (todo ↔ processing ↔ completed)
├─ See work feedback/comments on own task
├─ Submit task for approval (if subtask)
├─ Resubmit after rejection (after making fixes)
└─ View unassigned tasks (suggestions queue)

Suggestions:
├─ Suggest new task to owner (via unassigned_tasks)
├─ Get rejected with feedback
└─ Resubmit improved suggestion

Cannot:
├─ Create group task directly
├─ Create subtask
├─ Assign task to others
├─ Approve/reject subtasks
├─ Edit task title/description
├─ Delete task
├─ Manage group members
├─ See personal tasks of others
└─ Access owner-only functions
```

---

## Permission Matrix

Quick reference: Can user do X?

| Action | tms-admin | tms-user (staff) | tms-user (owner) | tms-operator |
|--------|---|---|---|---|
| **Login to Client App** | ✅ | ✅ | ✅ | ❌ |
| **Access Admin Portal** | ✅ | ❌ | ❌ | ❌ |
| **Access Operator Features** | ✅ | ❌ | ❌ | ✅ |
| **Create Personal Task** | ✅ | ✅ | ✅ | ❌ |
| **Create Group Task** | ✅ | ❌ | ✅ | ❌ |
| **Create Subtask** | ✅ | ❌ | ✅ | ❌ |
| **Assign Task** | ✅ | ❌ | ✅ | ❌ |
| **Approve Subtask** | ✅ | ❌ | ✅ | ❌ |
| **View Audit Logs** | ✅ | ❌ | ❌ | ✅ |
| **Reset User Password** | ✅ | ❌ | ❌ | ✅ |
| **View System Health** | ✅ | ❌ | ❌ | ✅ |
| **Manage Groups** | ✅ | ❌ | ✅ | ❌ |
| **Delete Any Task** | ✅ | ❌ | ✅ | ❌ |
| **Change System Config** | ✅ | ❌ | ❌ | ❌ |

---

## Common Role Assignments

### New Regular Employee
```
Keycloak Roles: tms-user
Database Groups: (added to groups as 'staff' member by group owners)
Can: Create personal tasks, work on assigned group tasks
```

### Team Lead
```
Keycloak Roles: tms-user
Database Groups: 
├─ "Marketing" → owner
├─ "Sales" → owner
└─ "Leadership" → owner (in leadership meetings)
Can: Create tasks, assign work, approve team's work
```

### System Administrator
```
Keycloak Roles: tms-admin
Database Groups: (no group affiliation needed)
Can: Manage users, system config, view all data
```

### Support Team Member
```
Keycloak Roles: tms-operator
Database Groups: (no group affiliation)
Can: View logs, reset passwords, monitor system
```

### Contractor / Temporary Staff
```
Keycloak Roles: tms-user
Database Groups: 
└─ "Project X" → staff (temporary assignment)
Can: Work on Project X tasks only
After contract ends:
├─ Delete user from Keycloak
├─ Soft delete reflected in TMS DB
└─ Historical records preserved
```

---

## How to Check Permissions

### During Development

```typescript
// Backend
function canCreateGroupTask(user, groupId) {
  // Step 1: Has tms-user role?
  if (!user.keycloak_roles.includes('tms-user')) {
    return false; // Can't access TMS at all
  }
  
  // Step 2: Is in the group?
  const membership = db.query(
    'SELECT role FROM group_members WHERE user_id = ? AND group_id = ?',
    [user.id, groupId]
  );
  
  if (!membership) return false; // Not in group
  
  // Step 3: Is owner in this group?
  if (membership.role === 'owner') {
    return true; // Owners can create tasks
  }
  
  return false; // Staff cannot create tasks
}
```

### During Audit

```bash
# Check a user's roles
SELECT 
  u.email,
  k.keycloak_roles,  -- From Keycloak JWT
  gm.group_id,
  g.name,
  gm.role
FROM users u
LEFT JOIN group_members gm ON u.id = gm.user_id
LEFT JOIN groups g ON gm.group_id = g.id
WHERE u.email = 'john@example.com';

# Result shows: John's Keycloak role + all group memberships
```

---

## Role Escalation & Security

### Preventing Privilege Escalation

```
Risk: Owner promotes themselves to admin

Prevention:
└─ Keycloak roles (tms-admin) assigned only by system admin
   └─ Can't be changed via TMS app
   └─ Can only be changed in Keycloak admin console
   └─ Audit logged

Risk: Owner adds themselves as owner of 10 groups

Prevention:
└─ Owner can add staff to group
└─ But can't give themselves more power
└─ Can't demote themselves (prevents bypass)
└─ Audit tracked
```

### Audit Trail for Role Changes

```sql
INSERT INTO audit_logs (
  event_type, 
  entity_type, 
  entity_id, 
  change_from, 
  change_to, 
  user_id, 
  timestamp
) VALUES (
  'role_change',
  'group_member',
  'bob-member-in-marketing',
  'staff',
  'owner',
  'alice-admin-id',
  NOW()
);

-- Later, auditor can query:
SELECT * FROM audit_logs WHERE entity_type = 'group_member' AND entity_id LIKE '%bob%';
-- Shows: "Alice promoted Bob from staff to owner on 2024-04-12"
```

---

## FAQ

### Q: Can a user have multiple roles in one group?
**A:** No. A user is either `owner` or `staff` in a given group, not both.

### Q: What if owner leaves? Can they still access group?
**A:** Yes, if reinstated. Owner role is persistent in database until explicitly removed.

**Best practice:** When employee leaves:
```
Before deletion:
├─ Remove them from all groups (delete group_members rows)
├─ Transfer ownership of their groups to other owner
└─ Then soft-delete user

Result:
├─ User can't login (Keycloak user deleted)
├─ Group tasks preserved (historical record)
└─ Audit trail intact
```

### Q: Can I give someone tms-admin role temporarily?
**A:** Yes, but requires admin portal + Keycloak console access. Not ideal for temporary contractors.

**Better:** Give tms-operator role (monitoring only, no data modification).

### Q: If someone is demoted from owner to staff, what happens to their created tasks?
**A:** Tasks remain unchanged. No cascading effects.
```
Alice was owner (created 10 tasks)
Alice demoted to staff
    ↓
10 tasks still exist
10 tasks still have group_id (group owns them now)
Alice can still see/work on assigned tasks
Alice can suggest improvements (unassigned_tasks)
```

---

**Last Updated:** 2026-04-12  
**Status:** Canonical Reference  
**See Also:** [Task Management FAQ](../../learning/faq/Task-Management-FAQ.md) | [ADR-002: 3-Tier Roles](../decisions/ADR-002-3-Tier-Roles.md)
