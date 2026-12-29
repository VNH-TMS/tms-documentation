---
title: TMS Database FAQ - Schema, Design, & Common Questions
doc-type: Learning / FAQ
author: TMS Support Team
status: Active
version: 1.0
last-updated: 2026-04-12
classification: Internal – Support / Learning
---

# 📊 TMS Database FAQ - Common Questions

**This document covers:**
- Database schema overview (table relationships, purposes)
- Migration & setup questions
- Performance & indexing
- Design decision explanations
- Data integrity & constraints

---

## Schema & Tables Overview

### Q: What are the core tables in TMS?

**A:** 5 main tables:

| Table | Purpose | Key Relationships |
|-------|---------|------------------|
| **users** | Customer accounts | Auth via Keycloak UID |
| **groups** | Task groups/projects | Created by user (owner) |
| **group_members** | Team assignments | user + group + role (owner/staff) |
| **tasks** | Todo items | Belong to user OR group |
| **unassigned_tasks** | Temp storage | For approval queue |

**Data Flow:**
```
users (1) ──── (many) groups (owner_id = user.id)
              ├─ (many) group_members (user_id + group_id)
              └─ (many) tasks (group_id = group.id)
              └─ (many) unassigned_tasks (group_id = group.id)

users (1) ──── (many) tasks (user_id = user.id) [personal tasks]
```

---

### Q: Why are there two task tables (tasks + unassigned_tasks)?

**A:** Different workflow states:

**tasks table:**
- Contains tasks already assigned to users
- Belongs to personal user (user_id) OR group (group_id)
- In workflow: `todo` → `processing` → `completed`

**unassigned_tasks table:**
- Temporary storage for new group tasks
- Waiting for group leader approval
- Once approved → moves to tasks table
- Design: Keeps validation separate during approval

**Workflow:**
```
Staff creates: → unassigned_tasks (pending)
                ↓
Leader reviews: → Approve → tasks table (assigned)
                → Reject → deleted from queue
```

---

### Q: What happens to a subtask when main task is completed?

**A:** Subtasks inherit parent status

**Rules:**
- When parent task → `completed`: all subtasks auto-complete
- When parent task → `processing`: subtasks can stay independent
- When parent deleted: all subtasks deleted (cascade)

**Why:** Completed task = all work done, no open subtasks allowed

---

## User & Authentication

### Q: Are users stored in TMS database or only in Keycloak?

**A:** **Both, but different purposes:**

| Storage | Purpose | Data |
|---------|---------|------|
| **Keycloak** | Authentication | Username, password, roles (tms-admin, tms-user, tms-operator) |
| **TMS Database** | Application | Email, phone, profile, display_name, created_at |

**Flow:**
```
User login → Keycloak verifies password → Returns JWT
           → backend calls /auth/profile → Gets email/phone from TMS DB
```

**Why split:** Keycloak handles auth (scalable), TMS DB handles profile (app-specific)

---

### Q: How do I link Keycloak users to TMS database?

**A:** Use **Keycloak UID (sub claim)**

```sql
-- users table
CREATE TABLE users (
    id UUID PRIMARY KEY,  -- Must match Keycloak 'sub' claim
    keycloak_uid VARCHAR NOT NULL UNIQUE,
    email VARCHAR NOT NULL UNIQUE,
    phone VARCHAR,
    full_name VARCHAR
);

-- When user logs in:
-- 1. JWT decode → extract 'sub' claim (UID)
-- 2. Query: SELECT * FROM users WHERE keycloak_uid = 'sub'
-- 3. If not found → create new user row
```

**Key rule:** Never use username as primary key (username can change). Always use Keycloak UID.

---

### Q: What if user's Keycloak account is deleted?

**A:** Application behavior (you choose):

**Option 1: Soft Delete (recommended)**
```sql
ALTER TABLE users ADD COLUMN deleted_at TIMESTAMP DEFAULT NULL;

-- On Keycloak deletion → Update in TMS:
UPDATE users SET deleted_at = NOW() WHERE keycloak_uid = 'XXX';

-- App filters: WHERE deleted_at IS NULL
-- User's tasks remain (historical record)
```

**Option 2: Cascade Delete (dangerous)**
```sql
-- Delete user → all tasks deleted
-- Risk: 
-- - Loss of historical data
-- - Breaking group task audit trail
```

**Recommendation:** Use soft delete for compliance & audit trail

---

## Groups & Team Structure

### Q: What's the difference between group_owner and group_members with role='owner'?

**A:** Same thing, different layers:

```sql
-- groups table
CREATE TABLE groups (
    id UUID PRIMARY KEY,
    owner_id UUID NOT NULL,  -- How group.owner_id is stored
    FOREIGN KEY (owner_id) REFERENCES users(id)
);

-- group_members table
CREATE TABLE group_members (
    id UUID PRIMARY KEY,
    group_id UUID NOT NULL,
    user_id UUID NOT NULL,
    role VARCHAR DEFAULT 'staff',  -- 'owner' OR 'staff'
    FOREIGN KEY (group_id) REFERENCES groups(id),
    FOREIGN KEY (user_id) REFERENCES users(id)
);
```

**Data integrity rule:**
- groups.owner_id MUST equal ONE row in group_members where role='owner'
- Application should enforce: `owner_id = (SELECT user_id FROM group_members WHERE group_id=X AND role='owner')`

---

### Q: Can a group have multiple owners?

**A:** **No, by design:**

```sql
-- Add constraint:
ALTER TABLE groups ADD CONSTRAINT one_owner_per_group
CHECK (owner_id IN (
    SELECT user_id FROM group_members 
    WHERE group_id = groups.id AND role = 'owner'
));
```

**Why:** One person responsible, clear decision-making  
**If you need co-owners:** Add `role='co-owner'` in group_members + update business logic

---

### Q: How do I add a user to a group?

**A:** Insert into group_members:

```sql
INSERT INTO group_members (id, group_id, user_id, role, created_at)
VALUES (
    gen_random_uuid(),
    'group-uuid-123',
    'user-uuid-456',
    'staff',  -- or 'owner'
    NOW()
);
```

**Validation:**
- User must exist (foreign key check)
- Group must exist (foreign key check)
- User not already member (unique constraint on group_id + user_id)

---

## Tasks & Workflow

### Q: What are valid task states?

**A:** 3 states:

| State | Meaning | Can Transition To | Who Can Change |
|-------|---------|-------------------|-----------------|
| `todo` | Not started | processing | Task owner or group leader |
| `processing` | In progress | todo, completed | Task owner or group leader |
| `completed` | Done | none | Group leader only (for group tasks) |

**Rules:**
- Personal task: only owner can change state
- Group task: owner OR group leader can change
- Completed tasks are read-only (can't transition back)

---

### Q: Why is there an unassigned_tasks table for group tasks?

**A:** Approval workflow:

```
Staff create task
    ↓
INSERT INTO unassigned_tasks (title, description, group_id, created_by)
    ↓
Leader reviews (sees pending list)
    ↓
Leader approves:
    ├─ Move to tasks table
    ├─ Assign to staff member
    ├─ Send notification
    └─ Delete from unassigned_tasks
    
    OR Leader rejects:
    ├─ Send feedback to staff
    └─ Delete from unassigned_tasks
```

---

### Q: Can a user have both personal and group tasks?

**A:** **Yes, completely separate:**

**Personal tasks** (user_id only):
```sql
SELECT * FROM tasks 
WHERE user_id = 'user-123' AND group_id IS NULL
```

**Group tasks** (group_id only):
```sql
SELECT * FROM tasks 
WHERE group_id = 'group-456' AND user_id IS NULL
```

**Each user sees:**
- Their personal tasks (any group permission)
- Group tasks from groups they're member of
- Unassigned group tasks (if leader)

---

### Q: What happens if I delete a user who owns group tasks?

**A:** Foreign key constraint prevents deletion:

```
ERROR: UPDATE or DELETE of user {id} violates FK constraint
KEY (user_id) REFERENCES users(id)
```

**Solutions:**
1. **Reassign tasks first:** UPDATE tasks SET user_id = new_owner WHERE user_id = old_user
2. **Soft delete user:** Add deleted_at, don't delete row
3. **Archive tasks:** Add archived_at before deleting user

**Recommendation:** Always use soft delete for users with active tasks

---

## Subtasks & Approval

### Q: Where are subtasks stored?

**A:** In **tasks table** with parent_task_id:

```sql
CREATE TABLE tasks (
    id UUID PRIMARY KEY,
    parent_task_id UUID,  -- NULL for main tasks
    user_id UUID,
    group_id UUID,
    title VARCHAR NOT NULL,
    state VARCHAR DEFAULT 'todo',
    approval_status VARCHAR DEFAULT 'pending',  -- For subtasks
    feedback TEXT,
    FOREIGN KEY (parent_task_id) REFERENCES tasks(id) ON DELETE CASCADE
);
```

---

### Q: What's the approval_status field?

**A:** Tracks subtask review workflow:

| Status | Meaning | Transitions |
|--------|---------|------------|
| `pending` | Submitted, awaiting review | approved, rejected |
| `approved` | Leader approved | (none - task can proceed) |
| `rejected` | Leader rejected | resubmit (back to pending) |

**Approval flow:**
```
Subtask created → approval_status = 'pending'
                  ↓
Leader reviews   → approval_status = 'approved' + feedback = NULL
                → approval_status = 'rejected' + feedback = 'reason'
                  ↓
If approved     → Staff marks complete
If rejected     → Staff fixes + resubmits (back to 'pending')
```

---

### Q: Can I cascade-delete a main task with subtasks?

**A:** Yes, setup CASCADE:

```sql
ALTER TABLE tasks 
ADD CONSTRAINT fk_parent_task
FOREIGN KEY (parent_task_id) 
REFERENCES tasks(id) 
ON DELETE CASCADE;
```

**Effect:**
```
DELETE FROM tasks WHERE id = 'main-task-123'
→ Automatically deletes all subtasks (parent_task_id = 'main-task-123')
```

**Warning:** Non-recoverable. Consider soft delete instead:
```sql
UPDATE tasks SET deleted_at = NOW() 
WHERE id = 'main-task-123' OR parent_task_id = 'main-task-123';
```

---

## Performance & Queries

### Q: Which columns should be indexed?

**A:** Essential indexes:

```sql
-- users
CREATE INDEX idx_users_keycloak_uid ON users(keycloak_uid);
CREATE INDEX idx_users_email ON users(email);

-- groups  
CREATE INDEX idx_groups_owner_id ON groups(owner_id);

-- group_members
CREATE INDEX idx_group_members_group_id ON group_members(group_id);
CREATE INDEX idx_group_members_user_id ON group_members(user_id);
CREATE UNIQUE INDEX idx_group_members_unique ON group_members(group_id, user_id);

-- tasks
CREATE INDEX idx_tasks_user_id ON tasks(user_id);
CREATE INDEX idx_tasks_group_id ON tasks(group_id);
CREATE INDEX idx_tasks_parent_task_id ON tasks(parent_task_id);
CREATE INDEX idx_tasks_state ON tasks(state);  -- For filtering by state

-- unassigned_tasks
CREATE INDEX idx_unassigned_tasks_group_id ON unassigned_tasks(group_id);

-- queries
CREATE INDEX idx_queries_user_id ON queries(user_id);
```

**Why these:** Fast lookups for common queries (user's tasks, group members, family relationships)

---

### Q: How do I query a user's tasks (personal + group)?

**A:** UNION query:

```sql
-- All tasks for user (personal + from groups user is member of)
SELECT t.* 
FROM tasks t
WHERE 
    -- Personal tasks
    t.user_id = $1
    OR
    -- Group tasks from groups user belongs to
    t.group_id IN (
        SELECT group_id FROM group_members 
        WHERE user_id = $1
    );
```

**With filtering:**
```sql
-- User's tasks, only 'active' ones (not completed)
SELECT t.* 
FROM tasks t
WHERE 
    (t.user_id = $1 OR t.group_id IN (
        SELECT group_id FROM group_members WHERE user_id = $1
    ))
    AND t.state != 'completed'
    AND t.deleted_at IS NULL
ORDER BY t.created_at DESC;
```

---

### Q: How do I list pending (unassigned) group tasks for a leader?

**A:** Query with group membership:

```sql
-- Unassigned group tasks for user's leadership
SELECT ut.* 
FROM unassigned_tasks ut
WHERE ut.group_id IN (
    SELECT group_id FROM group_members 
    WHERE user_id = $1 AND role = 'owner'
)
ORDER BY ut.created_at DESC;
```

---

## Migrations & Versioning

### Q: How do I add a new column safely?

**A:** Use migration steps:

```sql
-- Migration: 003_add_priority_to_tasks.sql
-- Step 1: Add column with default (won't lock table long)
ALTER TABLE tasks ADD COLUMN priority INT DEFAULT 3;  -- 1=high, 3=normal, 5=low

-- Step 2: Set values for existing rows
UPDATE tasks SET priority = 3 WHERE priority IS NULL;

-- Step 3: Add constraint
ALTER TABLE tasks ADD CONSTRAINT priority_valid CHECK (priority BETWEEN 1 AND 5);

-- Step 4: Make NOT NULL
ALTER TABLE tasks ALTER COLUMN priority SET NOT NULL;
```

**Why steps:** Prevents long locks, allows gradual rollout

---

### Q: What if a migration fails halfway?

**A:** Use transaction rollback:

```sql
BEGIN TRANSACTION;

-- Migration code here
ALTER TABLE tasks ADD COLUMN ...;
UPDATE tasks SET ...;

-- If something fails, ROLLBACK happens automatically
-- If all succeeds, COMMIT manually:
COMMIT;

-- To check status:
SELECT * FROM pg_stat_activity;  -- See active transactions
ROLLBACK;  -- If needed to abandon failed migration
```

---

## Data Integrity & Constraints

### Q: What constraints protect data integrity?

**A:** Key constraints:

| Constraint | Protects | Example |
|------------|----------|---------|
| Primary Key | Row uniqueness | users(id) |
| Foreign Key | Relationship validity | tasks.user_id → users.id |
| Unique | No duplicates | users(email), group_members(group_id, user_id) |
| NOT NULL | Required fields | tasks.title, tasks.state |
| CHECK | Valid values | state IN ('todo', 'processing', 'completed') |

---

### Q: Can I add a constraint to an existing table?

**A:** Yes, if data is already valid:

```sql
-- Check current data doesn't violate
SELECT * FROM tasks WHERE state NOT IN ('todo', 'processing', 'completed');
-- If result empty, safe to add:

ALTER TABLE tasks 
ADD CONSTRAINT state_valid 
CHECK (state IN ('todo', 'processing', 'completed'));
```

**If data invalid:**
```sql
-- First fix data
UPDATE tasks SET state = 'todo' WHERE state NOT IN ('todo', 'processing', 'completed');

-- Then add constraint
ALTER TABLE tasks 
ADD CONSTRAINT state_valid 
CHECK (state IN ('todo', 'processing', 'completed'));
```

---

## Troubleshooting

### Q: Error "deadlock detected"

**Problem:** Two transactions locked each other
```
ERROR: deadlock detected
```

**Solution:**
```bash
# 1. Identify long-running queries
SELECT * FROM pg_stat_activity WHERE state = 'active';

# 2. Kill blocking query (if safe)
SELECT pg_terminate_backend(pid) FROM pg_stat_activity 
WHERE state = 'active' AND query LIKE '%UPDATE tasks%';  # example

# 3. Application should retry with exponential backoff
```

**Prevention:** 
- Keep transactions short
- Always lock in same order (alphabetically)
- Use READ COMMITTED isolation level

---

### Q: Error "Constraint violation - duplicate key"

**Problem:** INSERT/UPDATE violates unique constraint
```
ERROR: duplicate key value violates unique constraint "users_email_key"
```

**Solution:**
```sql
-- Check existing values
SELECT email, COUNT(*) FROM users GROUP BY email HAVING COUNT(*) > 1;

-- If duplicates exist, keep one, delete others (if safe)
DELETE FROM users WHERE id IN (
    SELECT id FROM users 
    WHERE email = (SELECT email FROM users GROUP BY email HAVING COUNT(*) > 1)
    ORDER BY created_at DESC OFFSET 1  -- Keep first, delete rest
);

-- Then retry INSERT
```

---

### Q: Error "Foreign key violation"

**Problem:** Referenced record doesn't exist
```
ERROR: insert or update on table "tasks" violates foreign key constraint "fk_user_id"
KEY (user_id) = (id) REFERENCES users
```

**Solution:**
```sql
-- Check if user exists
SELECT * FROM users WHERE id = 'user-uuid-that-failed';

-- If not found, either:
-- 1. Create the user first
-- 2. Use correct user ID

-- Or if deleting, must delete child first
DELETE FROM tasks WHERE user_id = 'user-uuid-to-delete';
DELETE FROM users WHERE id = 'user-uuid-to-delete';
```

---

## Design Questions

### Q: Why not use auto-incrementing IDs instead of UUIDs?

**A:** UUIDs are better for distributed systems:

| Aspect | Auto-increment | UUID |
|--------|----------|------|
| Distribution | Issues (coordination needed) | Works across databases |
| Security | Sequential (guessable) | Random (secure) |
| Merge databases | Can collision | No collision |
| Performance | Slightly faster | Negligible difference |

**TMS uses UUID because:**
- Future: might shard across multiple DB servers
- Security: ID shouldn't reveal order of creation
- Simplicity: no coordination needed

---

### Q: Why soft delete instead of hard delete?

**A:** Keep audit trail:

**Hard delete pros:**
- Smaller database size
- Data actually gone

**Hard delete cons:**
- No audit trail (who deleted what when?)
- Can't restore accidentally deleted tasks
- Breaks foreign key references

**Soft delete pros:**
- Full audit trail (created_at, deleted_at, deleted_by)
- Reversible (can restore)
- Comply with auditing requirements

**TMS uses soft delete for:**
- Users (keep task history)
- Tasks (keep group task records)
- Groups (keep task association)

---

**Last Updated:** 2026-04-12  
**Status:** Complete Reference  
**See Also:** [Database Schema Reference](../../architecture/reference/Database-Schema-Reference.md) | [Task Management FAQ](./Task-Management-FAQ.md)
