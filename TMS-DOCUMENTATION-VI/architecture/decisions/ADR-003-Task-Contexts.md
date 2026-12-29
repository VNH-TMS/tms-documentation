---
title: ADR-003 - Why Personal vs Group Task Contexts Separated
doc-type: Architecture / Decision Record
author: TMS Architecture Team
status: Active
version: 1.0
last-updated: 2026-04-12
classification: Internal – Architecture
---

# ADR-003: Separate Task Contexts (Personal vs. Group vs. Individual/Subtask)

**Status:** Accepted (Decision Made)  
**Date:** 2026-04-12  
**Participants:** Architecture Team, Product Lead, Business Analyst

---

## 1. Decision Statement

**Tasks are organized into THREE separate contexts with different rules:**
1. **Personal Tasks:** User-only, no approval needed, simple workflow
2. **Group Tasks:** Team collaboration, with approval for subtasks
3. **Individual/Subtasks:** Work breakdown within group tasks, formal approval

Each context has different permissions, workflows, and visibility rules.

---

## 2. Context & Problem

TMS needed to support diverse work styles:

### Scenario
```
Alice (Manager):
├─ Personal: "Buy office supplies" (only Alice sees, decides alone)
├─ Group: "Q4 Marketing Campaign" (team project, needs coordination)
│   ├─ Individual: "Design mockups" (assigned to Bob, needs Alice approval)
│   └─ Individual: "Write copy" (assigned to Carol, needs Alice approval)
└─ Group: "Sales Presentation" (different team, different rules)

Bob (Staff Member):
├─ Personal: "Write blog post" (own to-do)
├─ Assigned work 1: "Design mockups" (for Alice, needs approval)
├─ Assigned work 2: "Content review" (for other manager)
└─ Personal: "Email follow-ups" (own business)

Carol (Individual Contributor):
└─ Personal: Can't see anyone else's personal tasks
   ├─ Can see group tasks she's member of
   └─ Can see group tasks assigned to her
```

### The Challenge

"What happens if all tasks are one table with no context separation?"

```
Tasks table (everything mixed):
├─ Alice's personal "Buy supplies" 
├─ Alice's group "Q4 Campaign"
│   ├─ Subtask "Design mockups" (assigned to Bob, pending approval)
│   └─ Subtask "Write copy" (assigned to Carol, pending approval)
├─ Bob's personal "Write blog"
├─ Carol's assigned work "Design mockups"
└─ ... 100s of tasks

Problems:
❌ Who can see what? (complex visibility rules)
❌ Who can edit what? (different for personal vs group)
❌ How to query efficiently? (WHERE user_id=alice AND context=personal gets messy)
❌ Approval needed? (depends on context, complex business logic)
❌ Sharing model? (personal vs group mixing confuses users)
❌ Performance? (N+1 queries to check permissions on each task)
```

### Options Evaluated

**Option A: Single Table, Complex Rules**
```sql
CREATE TABLE tasks (
  id UUID,
  owner_id UUID,
  group_id UUID,
  parent_task_id UUID,
  title VARCHAR,
  visibility VARCHAR,  -- 'personal', 'group', 'subtask'
  requires_approval BOOLEAN,
  -- ... many conditional fields
);

-- Permission logic becomes:
-- "If visibility=personal AND owner_id=user_id → can edit"
-- "Else if visibility=group AND group_id=user's_group 
--    AND (owner_id=user_id OR is_group_member) → can edit"
-- "Else if visibility=subtask AND parent belongs to group 
--    AND (parent.owner_id=user_id OR parent belongs to user's group) → can edit"

Problems:
❌ Messy business logic spread everywhere
❌ Easy to introduce security bugs
❌ Hard to test all combinations
❌ Permissions scattered (one table doesn't match one permission model)
❌ Audit trail unclear (why is this person seeing this task?)

Code example:
if (task.visibility === 'personal') {
  if (task.owner_id === user.id) {
    // personal task logic
  }
} else if (task.visibility === 'group') {
  if (task.owner_id === user.id || isMemberOfGroup(user, task.group_id)) {
    // group task logic
  }
} else if (task.visibility === 'subtask') {
  if (parentTaskOwner === user.id || 
      (subTaskOwner === user.id && hasApprovalPermission) ||
      (isMemberOfParentTasksGroup && hasApprovalPermission)) {
    // subtask logic
  }
} // ... nightmare maintains this?
```

**Option B: Separate Tables with Clear Boundaries ← CHOSEN**
```sql
-- Regular tasks: User OR Group
CREATE TABLE tasks (
  id UUID,
  user_id UUID,      -- If not NULL → personal task
  group_id UUID,     -- If not NULL → group task
  parent_task_id UUID, -- If not NULL → subtask (belongs to parent task)
  title VARCHAR,
  state VARCHAR,     -- 'todo', 'processing', 'completed'
  approval_status VARCHAR, -- Only for subtasks: 'pending', 'approved', 'rejected'
  CONSTRAINT exactly_one_owner CHECK (
    (user_id IS NOT NULL AND group_id IS NULL AND parent_task_id IS NULL)
    OR (user_id IS NULL AND group_id IS NOT NULL AND parent_task_id IS NULL)
    OR (user_id IS NULL AND group_id IS NULL AND parent_task_id IS NOT NULL)
  )
);

-- Clear separation:
-- ├─ user_id set, others NULL → Personal task (owner decides everything)
-- ├─ group_id set, others NULL → Group task (leader decides, staff work)
-- └─ parent_task_id set → Subtask of group task (formal approval)

Permission logic becomes simple:
if (task.user_id) {
  // Personal: Only owner can do anything
  if (task.user_id === user.id) { /* allow */ }
} else if (task.group_id) {
  // Group: Members of group, plus leader has more perms
  if (user is in group) { /* allow based on role */ }
} else if (task.parent_task_id) {
  // Subtask: Assigned user or group leader
  if (task.assigned_to === user.id || is_group_leader) { /* allow */ }
}

Benefits:
✅ Clear ownership (one and only one of: user, group, or parent)
✅ Simple permission logic (separate branches don't cross-contaminate)
✅ Audit clean (someone in personal task context = owner)
✅ Easier testing (test each context separately)
```

---

## 3. Rationale

### Why Separate Contexts Make Sense

#### 1. Different Business Logic

**Personal context:**
```
"Buy office supplies tomorrow"
├─ No one else involved
├─ No approval needed
├─ User decides: todo → processing → completed
├─ No discussion/feedback loop
└─ Simple state machine
```

**Group context:**
```
"Q4 Marketing Campaign"
├─ Multiple people involved
├─ Leader coordinates
├─ Subtasks (work breakdown)
├─ Approval gates (leader reviews work)
├─ Feedback loop (reject → fix → resubmit)
└─ Complex policies
```

**Subtask context:**
```
"Design 3 mockups" (part of Q4 Campaign)
├─ Assigned to specific person
├─ Must be approved by leader
├─ Feedback loop
├─ Can't be deleted independently
└─ Formal audit trail
```

→ **Same table would make business logic convoluted**

#### 2. Visibility Rules Differ

**Personal Task Visibility:**
```
Who can see "Office supplies"?
├─ Owner (Alice) → Always
├─ Alice's manager → NO
├─ Alice's coworkers → NO
├─ Admins → NO
→ Only Alice (period)
```

**Group Task Visibility:**
```
Who can see "Q4 Campaign"?
├─ Group owner (Alice) → YES
├─ Group members (Bob, Carol) → YES
├─ Alice's manager → NO
├─ Other employees → NO
→ Alice + all members
```

**Subtask Visibility:**
```
Who can see "Design mockups"?
├─ Assigned person (Bob) → YES
├─ Group owner (Alice) → YES
├─ Other group members (Carol) → Read-only
├─ Unrelated people → NO
→ Bob + Alice + group members
```

→ **Same view query would need complex WHERE clauses**

#### 3. Workflow States Differ

**Personal:**
```
todo → processing → completed (user's choice)
state machine is linear, user-driven
```

**Group:**
```
leader creates → (maybe needs staff approval?) → completed
state machine is hierarchical, leader-driven
```

**Subtask:**
```
pending → approved (leader says ok) → done
pending → rejected (leader says resubmit) → pending
state machine has approval gate
```

→ **Can't use one state machine for all**

#### 4. Performance & Query Clarity

**Separate contexts:**
```sql
-- My personal tasks (simple, fast)
SELECT * FROM tasks WHERE user_id = 'alice-id' AND parent_task_id IS NULL;

-- My group tasks (simple, fast, uses index on group_id)
SELECT * FROM tasks WHERE group_id IN (
  SELECT group_id FROM group_members WHERE user_id = 'alice-id'
);

-- Tasks needing my approval (simple)
SELECT * FROM tasks WHERE approval_status = 'pending' 
  AND group_id IN (
    SELECT group_id FROM group_members 
    WHERE user_id = 'alice-id' AND role = 'owner'
  );
```

**Mixed context (complex):**
```sql
-- Tasks I can see (with all conditions)
SELECT * FROM tasks WHERE
  (user_id = 'alice-id')  -- personal
  OR (group_id IS NOT NULL AND group_id IN (
    SELECT group_id FROM group_members WHERE user_id = 'alice-id'
  ))  -- group tasks
  OR (parent_task_id IS NOT NULL AND parent_task_id IN (
    SELECT id FROM tasks WHERE group_id IN (
      SELECT group_id FROM group_members WHERE user_id = 'alice-id'
    )
  ))  -- subtasks of my group tasks
  -- PLUS handle visibility permissions?
  -- PLUS check if I'm assigned?
  -- PLUS check if I'm approver?
;  -- Nightmare query that's hard to index
```

→ **Separate contexts means faster, clearer queries**

#### 5. Security & Auditability

**Separate contexts:**
```
If task.user_id is set:
  → This is personal
  → Only owner can touch
  → No need to check groups, assignments, etc.
  → Clear audit: "Alice created personal task"

If task.group_id is set:
  → This is group work
  → Check group membership
  → Audit: "Alice created group task for Marketing"

If task.parent_task_id is set:
  → This is formal work
  → Check assignment + approval permissions
  → Audit: "Alice approved Bob's design work"
```

**Mixed context:**
```
Check task.visibility field?
  → Visibility can change, permission boundaries unclear
  → What was visibility at creation? History?
  → Can owner change visibility later? Breaks audit trail
  → Hard to audit: why did person see this task?

One field to rule them all:
  → Easier to introduce bugs
  → Harder to reason about
  → More hard-to-debug security issues
```

→ **Separate tables = clear audit trail**

---

## 4. Decision

✅ **Implement three separate task contexts:**

### 1. Personal Task Context
```sql
CREATE TABLE tasks (
  -- ... columns ...
  user_id UUID NOT NULL,       -- Set: personal task
  group_id UUID NULL,          -- NULL (not a group task)
  parent_task_id UUID NULL,    -- NULL (not a subtask)
  approval_status VARCHAR IGNORE  -- Not used
);
```

**Rules:**
- Only user (owner) can see it
- Only user can edit it
- User can delete it
- No approval needed
- Simple state: todo → processing → completed

### 2. Group Task Context
```sql
CREATE TABLE tasks (
  -- ... columns ...
  user_id UUID NULL,           -- NULL (not personal)
  group_id UUID NOT NULL,      -- Set: group task
  parent_task_id UUID NULL,    -- NULL (not a subtask)
  approval_status VARCHAR IGNORE  -- Not used
);
```

**Rules:**
- All group members can see it
- Group leader can create + edit + assign
- Staff can see assigned tasks, can only edit their own
- No subtasks = no approval
- Simple state: todo → processing → completed

### 3. Individual/Subtask Context
```sql
CREATE TABLE tasks (
  -- ... columns ...
  user_id UUID NULL,           -- NULL
  group_id UUID NULL,          -- NULL (stored in parent)
  parent_task_id UUID NOT NULL,  -- Set: subtask
  approval_status VARCHAR NOT NULL  -- 'pending', 'approved', 'rejected'
);
```

**Rules:**
- Assigned user can work on it
- Group leader can review + approve/reject
- Formal approval workflow required
- Rejection requires feedback + resubmit
- Complex state: pending → approved (done) / rejected → pending (resubmit)

---

## 5. Implementation Example

### How Queries Separate the Contexts

```typescript
// Get personal tasks
async getPersonalTasks(userId: string) {
  return db.query(
    `SELECT * FROM tasks WHERE user_id = $1 AND group_id IS NULL AND parent_task_id IS NULL`,
    [userId]
  );
}

// Get group tasks
async getGroupTasks(userId: string) {
  return db.query(
    `SELECT t.* FROM tasks t
     WHERE t.group_id IN (SELECT group_id FROM group_members WHERE user_id = $1)
       AND t.parent_task_id IS NULL
     ORDER BY t.created_at DESC`,
    [userId]
  );
}

// Get subtasks needing approval (personal view)
async getPendingApprovals(userId: string) {
  return db.query(
    `SELECT t.* FROM tasks t
     WHERE t.parent_task_id IN (
       SELECT id FROM tasks 
       WHERE group_id IN (
         SELECT group_id FROM group_members 
         WHERE user_id = $1 AND role = 'owner'
       )
     )
     AND t.approval_status = 'pending'`,
    [userId]
  );
}
```

### How Permissions Stay Clear

```typescript
// Personal task
async editPersonalTask(userId: string, taskId: string, updates: any) {
  const task = await db.query(
    `SELECT * FROM tasks WHERE id = $1 AND user_id = $2`,
    [taskId, userId]
  );
  
  if (!task) throw new ForbiddenException('Not your task');
  
  // Can edit (simple, one check)
  return db.query(`UPDATE tasks SET ... WHERE id = $1`, [taskId]);
}

// Group task
async editGroupTask(userId: string, taskId: string, updates: any) {
  const task = await db.query(`SELECT * FROM tasks WHERE id = $1`, [taskId]);
  
  // Check: Are you in the group?
  const membership = await db.query(
    `SELECT role FROM group_members WHERE user_id = $1 AND group_id = $2`,
    [userId, task.group_id]
  );
  
  if (!membership) throw new ForbiddenException('Not in this group');
  if (membership.role !== 'owner') throw new ForbiddenException('Only owner can edit');
  
  // Can edit (clear permission path)
  return db.query(`UPDATE tasks SET ... WHERE id = $1`, [taskId]);
}

// Subtask
async approveSubtask(userId: string, subtaskId: string, status: 'approved' | 'rejected') {
  const subtask = await db.query(`SELECT * FROM tasks WHERE id = $1`, [subtaskId]);
  const parent = await db.query(`SELECT * FROM tasks WHERE id = $1`, [subtask.parent_task_id]);
  
  // Check: Are you group leader for parent's group?
  const isLeader = await db.query(
    `SELECT 1 FROM group_members WHERE user_id = $1 AND group_id = $2 AND role = 'owner'`,
    [userId, parent.group_id]
  );
  
  if (!isLeader) throw new ForbiddenException('Only group leader can approve');
  
  // Can approve (formal workflow)
  return db.query(
    `UPDATE tasks SET approval_status = $1 WHERE id = $2`,
    [status, subtaskId]
  );
}
```

---

## 6. Consequences

### Positive ✅
- **Clarity:** Each context has clear rules (no mixing)
- **Security:** Permissions are straightforward, hard to mess up
- **Performance:** Queries are fast (simple WHERE clauses, good indexes)
- **Maintainability:** Business logic stays in separate branches
- **Auditability:** Clear what type of work is being done
- **Scalability:** Easy to add features per context without affecting others

### Negative ❌
- **Complexity:** More tables and context awareness needed
- **Learning Curve:** Team must understand three different workflows
- **Code Duplication:** Some task logic repeated across contexts

### Mitigations
```
Complexity?
 → Document task types with diagrams (✅ Task Domain Spec)
 → Use helper methods (getPersonalTasks, getGroupTasks, etc.)

Learning Curve?
 → Training session on task model
 → Examples for each context

Code Duplication?
 → Create base Task class (abstract common fields)
 → Use shared utility functions (formatTask, validateState, etc.)
```

---

## 7. Alternative Rejected

### ❌ Option A: Single Table with "Context" Field
- Violates Single Responsibility Principle
- Mixing unrelated business logic
- Permission checks become convoluted
- Hard to audit ("Why did Alice see Bob's personal task?")
- Bug-prone (easy to forget context in permission checks)

---

## 8. Related Decisions

- **ADR-002:** 3-Tier Role System (who can do what in groups)
- **ADR-004:** PostgreSQL Schema Design (table structure)

---

## 9. Validation Criteria

How will we know this decision was right?

- ✅ Permission logic is simple to understand (one check per context)
- ✅ Permission logic is hard to get wrong (clear boundaries)
- ✅ Query performance is good (simple WHERE, good indexes)
- ✅ New features easy to add (to specific context, doesn't affect others)
- ✅ Audit trail is clear (what type of work, who involved)
- ✅ Team doesn't confuse the three contexts (training effectiveness)

---

**Status:** ✅ Accepted & Implemented  
**Last Review:** 2026-04-12  
**Next Review:** 2027-04-12 (annual)

**See Also:** [Task Management FAQ](../../learning/faq/Task-Management-FAQ.md) | [Database Schema](../../architecture/reference/Database-Schema-Reference.md) | [TMS Task Domain Spec](../platform/TMS-Task-Domain-Spec-REVISED.md)
