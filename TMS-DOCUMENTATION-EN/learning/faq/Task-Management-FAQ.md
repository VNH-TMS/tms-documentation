---
title: TMS Task Management FAQ - Workflow, Permissions, & Design
doc-type: Learning / FAQ
author: TMS Support Team
status: Active
version: 1.0
last-updated: 2026-04-12
classification: Internal – Support / Learning
---

# ✅ TMS Task Management FAQ - How Tasks Work

**This document covers:**
- Personal vs. group vs. individual (subtask) workflows
- Permissions & who can do what
- State transitions and approval workflows
- Group ownership and staff roles
- Practical examples for all scenarios

---

## Task Types Overview

### Q: What are the three types of tasks in TMS?

**A:** Three separate contexts:

| Type | Owner | Visibility | Workflow | Approval |
|------|-------|------------|----------|----------|
| **Personal** | User | Only user | todo → processing → completed | None (user decides) |
| **Group** | Group leader | Group members | todo → processing → completed | Leader approves completion |
| **Individual** | Subtask of main task | Subtask owner + group | Depends on parent | Leader reviews (reject/approve) |

**Visual:**
```
User's Personal Tasks
├─ My Task 1 (only I see this)
├─ My Task 2
└─ My Task 3

Group Tasks Owned by Me (as leader)
├─ Team Project A (all group members see)
│   ├─ Subtask A1 (staff member assigned)
│   └─ Subtask A2 (staff member assigned)
├─ Team Project B
└─ Team Project C

Group Tasks I Work On (as staff)
├─ Project from Project A (seeing)
│   ├─ My Subtask (I own this)
│   └─ Other's Subtask (read-only)
└─ Project from Project B
```

---

## Personal Tasks

### Q: How do personal tasks work?

**A:** Complete ownership of user:

**Rules:**
- Only the creator (user) can see it
- Only the creator can edit/delete it
- User can mark as: todo → processing → completed
- No approval needed
- No one else involved

**Example:**
```
User: John
Personal Task: "Grocery Shopping"
- State: todo (initial)
- John changes to: processing (going now)
- John changes to: completed (done)
- No one else sees this task ever
```

**Database:**
```sql
INSERT INTO tasks (id, user_id, group_id, title, state)
VALUES (gen_random_uuid(), 'john-id', NULL, 'Grocery Shopping', 'todo');
-- user_id = john-id
-- group_id = NULL (this is personal)
```

---

### Q: Can I share a personal task with someone?

**A:** **No, not directly. TMS doesn't support that.**

**Alternatives:**
1. **Create a group task instead** - Assign to that person as group member
2. **Tell them verbally** - Synchronous communication
3. **Email/message externally** - Use email, Slack, etc.

**Why not share:** Personal tasks are private by design. For collaboration, use groups.

---

### Q: Can I delete a personal task?

**A:** Yes, they're under your control:

```sql
-- Soft delete (recommended - keeps history)
UPDATE tasks SET deleted_at = NOW() 
WHERE id = 'task-uuid' AND user_id = 'your-id';

-- Hard delete (not recoverable)
DELETE FROM tasks WHERE id = 'task-uuid' AND user_id = 'your-id';
```

**Best practice:** Use soft delete for audit trail.

---

## Group Tasks

### Q: How do group tasks work?

**A:** Tasks owned by group leader, work assigned to staff:

**Setup:**
```
Group "Marketing Team"
├─ Owner: Alice
├─ Staff: Bob, Carol
└─ Tasks (created by Alice)
    ├─ Task 1: "Campaign Design" 
    │   └─ Assigned to: Bob or no one yet
    ├─ Task 2: "Content Writing"
    │   └─ Assigned to: Carol
    └─ Task 3: "Social Media"
        └─ Not yet assigned
```

**Permissions:**

| Who | Can Create | Can Edit | Can Mark Complete | Can See |
|-----|------------|----------|-------------------|---------|
| **Leader (Alice)** | ✅ | ✅ | ✅ | ✅ (all) |
| **Staff (Bob)** | ❌ (suggest via unassigned) | ✅ only assigned to them | ✅ if assigned | ✅ (assigned + visible) |
| **Other Users** | ❌ | ❌ | ❌ | ❌ |

---

### Q: What's the difference between creating a group task and unassigned task?

**A:** **Two different workflows:**

**Workflow 1: Leader creates task directly**
```
Alice (leader) creates task
    ↓
INSERT INTO tasks (group_id=group-mkt, title=..., user_id=NULL)
    ↓
Task appears immediately in group
    ↓
Alice assigns to Bob: INSERT INTO task_assignments (task_id, user_id=bob)
    ↓
Bob sees task, starts work
```

**Workflow 2: Staff suggests task (unassigned_tasks)**
```
Bob (staff) suggests task
    ↓
INSERT INTO unassigned_tasks (group_id=group-mkt, created_by=bob, title=...)
    ↓
Task appears in Alice's "Pending Review" queue
    ↓
Alice reviews, then:
    ├─ Approves: INSERT INTO tasks + send notification
    └─ Rejects: DELETE from unassigned_tasks + send feedback
    ↓
Bob sees result
```

**Which to use:**
- **Direct task:** Leader already has the work defined
- **Unassigned queue:** Staff needs approval before the task "exists"

---

### Q: Can a staff member see all group tasks or only assigned ones?

**A:** **Both, with different permissions:**

**All group tasks:** ✅ Staff can see
```sql
-- Bob sees all tasks in "Marketing Team"
SELECT * FROM tasks WHERE group_id = 'mkt-id';
```

**Edit permissions:** ❌ Only assigned ones
```
Bob can EDIT task only if:
├─ task is assigned to Bob (task.assigned_to = 'bob-id')
├─ OR Bob is the group leader
```

**Completion:** ✅ Only assigned ones
```
Bob can MARK COMPLETE only if:
├─ task is assigned to Bob
├─ AND Bob has marked it processing
└─ Leader validates before marking done
```

---

## Individual Tasks (Subtasks)

### Q: What are individual/subtask workflows?

**A:** Work items within a group task:

**Example:**
```
Group Task: "Q4 Marketing Campaign"
├─ Individual Task 1: "Design 3 mockups" 
│   ├─ Assigned to: Bob
│   ├─ State: processing
│   └─ Approval status: pending
├─ Individual Task 2: "Write copy" 
│   ├─ Assigned to: Carol
│   ├─ State: todo
│   └─ Approval status: pending
└─ Individual Task 3: "Schedule posts"
    ├─ Assigned to: Dave
    ├─ State: todo
    └─ Approval status: pending
```

**Workflow:**
```
Bob works on mockups
    ↓
Bob marks complete: state='processing' or state='completed'
    ↓
Alice (leader) reviews: approval_status='pending' → 'approved' or 'rejected'
    ↓
If approved:
    ├─ Bob sees: "Approved!"
    ├─ Task marked done
    └─ Move to next individual task
    
If rejected:
    ├─ Bob sees: "Revision needed: ..."
    ├─ Bob fixes work
    └─ Resubmit (back to pending)
```

---

### Q: Can an individual task exist without a main group task?

**A:** **No, forbidden by design.**

```sql
-- This constraint prevents orphan subtasks:
ALTER TABLE tasks 
ADD CONSTRAINT subtask_needs_parent
DE CHECK (
    parent_task_id IS NOT NULL OR group_id IS NOT NULL OR user_id IS NOT NULL
);

-- In other words:
-- Every task must have one of:
-- ├─ parent_task_id (I'm a subtask)
-- ├─ group_id (I'm a group task)
-- └─ user_id (I'm a personal task)
```

**Why:** Prevents orphaned work items. Everything belongs to someone.

---

### Q: Who can create individual (sub) tasks?

**A:** **Group leader only:**

```
Group "Marketing"
├─ Alice (leader) → can create group tasks + subtasks
├─ Bob (staff) → can create subtasks? NO!
└─ Carol (staff) → can create subtasks? NO!
```

**If staff need to suggest subtasks:**
1. Suggest via unassigned_tasks
2. Leader reviews & creates subtask if approved

**Why:** Prevents scope creep. Leader controls work breakdown.

---

### Q: How does approval workflow work for subtasks?

**A:** Leader reviews, can approve or reject:

**States:**
```sql
approval_status:
  'pending' → 'approved' (leader says ✅)
  'pending' → 'rejected' (leader says 🚫)
  'rejected' → 'pending' (staff resubmits)
```

**Example:**
```
Subtask: "Design Mockup"
├─ Created by: Alice (leader)
├─ Assigned to: Bob (staff)
├─ Bob marks complete
├─ Alice reviews:
│   ├─ If approved: approval_status = 'approved', feedback = NULL
│   └─ If rejected: approval_status = 'rejected', feedback = "Need darker colors"
└─ If rejected, Bob fixes and resubmits
```

**Database:**
```sql
-- Subtask after Bob marks complete:
SELECT id, title, approval_status, feedback FROM tasks 
WHERE id = 'subtask-123';
-- Result: 'subtask-123' | 'Design Mockup' | 'pending' | NULL

-- After Alice rejects:
UPDATE tasks SET approval_status = 'rejected', feedback = 'Need darker colors'
WHERE id = 'subtask-123';

-- Bob resubmits (after fixing):
UPDATE tasks SET approval_status = 'pending', feedback = NULL
WHERE id = 'subtask-123';
```

---

## Permissions & Roles

### Q: What's the difference between Keycloak roles and group roles?

**A:** **Two different permission systems:**

| System | Purpose | Set Where | Examples |
|--------|---------|-----------|----------|
| **Keycloak Role** | Global application access | Admin portal | tms-admin, tms-user, tms-operator |
| **Group Role** | Access within group | TMS database | owner, staff |

**Example:**
```
User: John
Keycloak roles: tms-user (can access TMS app)
Group roles:
├─ "Marketing Team" → owner (can create tasks for this group)
├─ "Sales Team" → staff (can only work on assigned tasks)
└─ "Finance Team" → (not a member)
```

---

### Q: What can a "tms-operator" (Keycloak role) do?

**A:** Depends on implementation, but typically:

**tms-operator = Admin/Support Staff**
```
Permissions:
├─ Can CRUD any task (from any user/group)
├─ Can CRUD groups
├─ Can manage users
├─ Can see audit logs
├─ Can reset permissions
└─ Cannot: Change Keycloak settings (that's tms-admin)
```

**Example:**
```
User: Support Team Member
├─ Keycloak Role: tms-operator
├─ Can fix: "Delete John's stuck task"
├─ Can fix: "Reset password" (via Keycloak admin)
└─ Can fix: "Unlock group that's broken"
```

---

### Q: Can a user be in multiple groups?

**A:** **Yes, with different roles:**

```
User: Bob
├─ Group "Marketing" → role = 'staff'
├─ Group "Product" → role = 'owner'
├─ Group "Finance" → role = 'staff'
└─ Group "Leadership" → role = 'owner'

Meaning:
├─ In Marketing: Bob follows others' tasks (staff)
├─ In Product: Bob creates & leads tasks (owner)
├─ In Finance: Bob reports tasks (staff)
└─ In Leadership: Bob reviews everyone (owner)
```

**Database:**
```sql
SELECT g.name, gm.role FROM group_members gm
JOIN groups g ON gm.group_id = g.id
WHERE gm.user_id = 'bob-id';

Result:
  Marketing | staff
  Product | owner
  Finance | staff
  Leadership | owner
```

---

### Q: What can a group leader (owner) do?

**A:** Full control over group tasks:

```
As group leader, Bob can:
├─ Create group tasks
├─ Create subtasks within tasks
├─ Assign tasks to group members
├─ Edit any task in the group
├─ Mark tasks completed
├─ Review subtask approval
├─ Approve/reject staff work
├─ Manage group members (add/remove)
├─ Delete tasks (soft delete recommended)
└─ ❌ Cannot: Remove their own owner role
```

**Cannot do:**
```
Bob CANNOT:
├─ Edit other groups' tasks
├─ Change Keycloak roles (tms-user, tms-admin)
├─ Access personal tasks of others
└─ Delete the group itself
```

---

### Q: What can a staff member (staff role) do?

**A:** Limited to assigned work:

```
As group staff, Bob can:
├─ See all group tasks (read-only)
├─ See assigned tasks (read-write)
├─ Update state of assigned task
├─ Suggest new tasks (via unassigned_tasks)
├─ Create subtasks? NO (leader only)
├─ Submit subtask for approval
├─ Resubmit if rejected
└─ ❌ Cannot: Edit unassigned tasks, see personal tasks
```

**Blocked operations:**
```
Bob CANNOT:
├─ Create group tasks directly
├─ Assign tasks to others
├─ Edit tasks not assigned to him
├─ Approve/reject subtasks
├─ Remove group members
└─ ❌ Promote himself to leader
```

---

## State Transitions

### Q: What are valid task state transitions?

**A:** States and allowed moves:

```
todo → processing ✅
    ↓
    processing → completed ✅
    processing → todo ✅ (revert to start)
    
completed → (locked, can't change) ❌
```

**Rules:**
- Can move freely between todo ↔ processing
- Can only complete once (processing → completed)
- Completed tasks are locked (read-only after)

**For subtasks specifically:**
```
personal/group task: todo → processing → completed (locked)
     ↓ (if has subtasks)
subtask approval: pending → approved/rejected
                  rejected → pending (resubmit)
```

---

### Q: Can I transition from completed back to processing?

**A:** **Depends on task type:**

**Personal task:** ❌ No, user's choice is final
```
Completed = done, move on
```

**Group task:** ✅ Yes, but leader must do it
```
Leader can reopen: completed → processing
(Staff cannot, only leader can)
```

**Subtask:** ❌ No, if rejected it goes to 'rejected', not back to processing
```
Subtask workflow:
├─ pending → approved (done, locked)
├─ pending → rejected (need fixes)
└─ rejected → pending (resubmit)

NOT:
completed → processing
```

---

## Practical Scenarios

### Scenario 1: Personal Task Workflow

```
John is freelancer creating a personal task list

Step 1: Create task
INSERT INTO tasks (user_id='john', title='Design website', state='todo')

Step 2: Start work
UPDATE tasks SET state='processing'

Step 3: Work progresses
(No one can see it, no approval)

Step 4: Finish
UPDATE tasks SET state='completed'

Result: Task is done, no notifications, no approval needed
```

---

### Scenario 2: Group Task with Subtasks

```
Alice (leader) creates campaign task for Marketing group

Step 1: Create main group task
INSERT INTO tasks (group_id='mkt', title='Q4 Campaign', state='todo')

Step 2: Create 3 subtasks
├─ INSERT INTO tasks (parent_task_id=main, title='Design', user_id='bob')
├─ INSERT INTO tasks (parent_task_id=main, title='Copy', user_id='carol')
└─ INSERT INTO tasks (parent_task_id=main, title='Schedule', user_id='dave')

Step 3: Bob works on Design
UPDATE tasks SET state='processing' WHERE id='design-task'
(Carol sees Bob is working)

Step 4: Bob submits Design for approval
UPDATE tasks SET state='completed', approval_status='pending'
(Alice sees pending approval)

Step 5: Alice reviews & rejects
UPDATE tasks SET approval_status='rejected', feedback='Need darker colors'
(Bob sees feedback)

Step 6: Bob fixes & resubmits
UPDATE tasks SET approval_status='pending'

Step 7: Alice approves
UPDATE tasks SET approval_status='approved'

Step 8: When ALL subtasks approved → main task = completed
(system or manual)

Result: Campaign fully executed with audit trail
```

---

### Scenario 3: Staff Suggests Task (Unassigned Queue)

```
Bob (staff in Marketing) suggests new task

Step 1: Bob can't create directly, so suggests
INSERT INTO unassigned_tasks (group_id='mkt', created_by='bob', title='Blog post')
(Appears in Alice's queue, not as real task yet)

Step 2: Alice sees suggestion
SELECT * FROM unassigned_tasks WHERE group_id='mkt'
(Alice reviews pending requests)

Step 3: Alice approves
DELETE FROM unassigned_tasks WHERE id=...
INSERT INTO tasks (group_id='mkt', user_id='bob', title='Blog post', state='todo')
(Becomes real task)

Step 3b OR Alice rejects
DELETE FROM unassigned_tasks WHERE id=...
(Task never created, send feedback via notification)

Result: Controlled task creation, no scope creep
```

---

## Common Questions

### Q: Can a task be part of multiple groups?

**A:** **No, one task = one owner context:**

```sql
-- A task must be:
-- ├─ Personal (user_id set, group_id NULL), OR
-- ├─ Group (group_id set, user_id NULL), OR
-- └─ Subtask (parent_task_id set)

-- NOT multiple groups simultaneously
```

**Workaround:** If "multiple teams need to see," use shared group:
```
Instead of:
├─ Task in Marketing
├─ Task in Sales
└─ (same work)

Create:
├─ "Marketing+Sales Task Force" group
└─ Single task visible to both
```

---

### Q: What happens to subtasks if main task is deleted?

**A:** All subtasks deleted automatically (CASCADE):

```sql
-- Delete main task
DELETE FROM tasks WHERE id='campaign-id'

-- All subtasks go too:
-- Any row with parent_task_id='campaign-id' → DELETED

-- Recommendation: Soft delete instead
UPDATE tasks SET deleted_at=NOW() WHERE id='campaign-id' OR parent_task_id='campaign-id'
```

---

### Q: How do I see all tasks I need to review (as leader)?

**A:** Query subtasks in pending approval:

```sql
-- All subtasks I need to approve
SELECT t.* FROM tasks t
WHERE t.parent_task_id IN (
    SELECT id FROM tasks 
    WHERE group_id IN (
        SELECT group_id FROM group_members 
        WHERE user_id = 'alice-id' AND role = 'owner'
    )
)
AND t.approval_status = 'pending'
ORDER BY t.created_at ASC;
```

---

### Q: Can I search for tasks by state or status?

**A:** Yes, with indexes:

```sql
-- Performance: Must have index on state
CREATE INDEX idx_tasks_state ON tasks(state);

-- Find all "in progress" tasks
SELECT * FROM tasks WHERE state = 'processing' AND deleted_at IS NULL;

-- Find pending approvals
SELECT * FROM tasks 
WHERE approval_status = 'pending' AND deleted_at IS NULL;
```

---

**Last Updated:** 2026-04-12  
**Status:** Complete Reference  
**See Also:** [Database FAQ](./Database-FAQ.md) | [Keycloak FAQ](./Keycloak-FAQ.md) | [TMS Task Domain Spec](../../architecture/platform/TMS-Task-Domain-Spec-REVISED.md)
