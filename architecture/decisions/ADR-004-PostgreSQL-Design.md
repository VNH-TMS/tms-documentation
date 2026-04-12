---
title: ADR-004 - PostgreSQL Schema Design Choices
doc-type: Architecture / Decision Record
author: TMS Architecture Team
status: Active
version: 1.0
last-updated: 2026-04-12
classification: Internal – Architecture
---

# ADR-004: PostgreSQL Schema Design & Type Choices

**Status:** Accepted (Decision Made)  
**Date:** 2026-04-12  
**Participants:** Architecture Team, Database Lead, Backend Lead

---

## 1. Decision Statement

**Use PostgreSQL with these design choices:**
- **Primary keys:** UUID (not auto-incrementing integers)
- **Soft deletes:** Track `deleted_at` (don't hard delete)
- **Timestamps:** `created_at`, `updated_at` on every table
- **Constraints:** Foreign keys with ON CASCADE/ON SET NULL as appropriate
- **Indexing:** Create indexes on foreign keys + frequently queried columns

---

## 2. Context & Problem

After deciding on three task contexts (ADR-003) and two-tier roles (ADR-002), we needed database design for:

- Users (linked to Keycloak)
- Groups (with members and roles)
- Tasks (personal, group, subtasks)
- Audit trail

### Key Decisions to Make

1. **Primary Key Type:** Auto-increment (1, 2, 3...) vs. UUID?
2. **Delete Strategy:** Hard delete (actually remove row) vs. soft delete (mark as deleted)?
3. **Relationship Handling:** Cascade, restrict, or set-null when deleting?
4. **Data Integrity:** What constraints to enforce?

---

## 3. Design Choices & Rationale

### Choice 1: UUID Primary Keys (Not Auto-Increment)

#### Decision: Use UUID instead of auto-incrementing integers

**Comparison:**

| Aspect | Auto-Increment | UUID |
|--------|---|---|
| **Size** | 4 bytes (int) | 16 bytes |
| **Speed** | Slightly faster | Negligible difference |
| **Guessable** | Easy (1, 2, 3...) | No (random) |
| **Distribution** | Sequential order | Random |
| **Merge** | Collisions risk | No collision |
| **API** | Leaks info (user #1 = first) | Doesn't leak info |

#### Rationale: UUID is Better for TMS

**1. Security**
```
Auto-increment:
/api/tasks/1 → user 1's tasks
/api/tasks/2 → user 2's tasks
/api/tasks/3 → user 3's tasks

Attacker can guess: /api/tasks/1, /api/tasks/2, /api/tasks/3
Result: Info leak (how many tasks exist?)

UUID:
/api/tasks/9c4d5e1a-2f3b-4c6d-8e9f-0a1b2c3d4e5f → specific task
/api/tasks/f0a1b2c3-d4e5-6f7a-8b9c-0d1e2f3a4b5c → another task

Hard to guess: Can't enumerate users by sequentially trying IDs
```

**2. Distributed Systems**
```
If TMS scales to multiple databases (sharding later):
├─ Auto-increment: Database 1 uses 1..N, Database 2 uses N+1..2N
│  → Complex coordination, chance of collisions
├─ UUID: Both databases generate random UUIDs
│  → No coordination needed, no collisions

TMS might scale:
- Database 1: US users
- Database 2: EU users
- Database 3: Asia users

Without UUIDs → must coordinate ID ranges
With UUIDs → just generate, no coordination
```

**3. Consistent API**
```
All endpoints use UUID:
├─ /api/users/{user-id}
├─ /api/groups/{group-id}
├─ /api/tasks/{task-id}
└─ /api/subtasks/{subtask-id}

All can be UUIDs, consistent pattern.
```

**4. Kanban Efficiency**
```
Personal tasks: Don't need to be in order
Group tasks: Don't need to be in order (sorted by state, date)
Subtasks: Don't need to be in order

Auto-increment IDs suggest sequence (1, 2, 3 = first, second, third)
But TMS tasks are unordered → UUID better represents this
```

#### Decision
✅ **Use UUID for all primary keys**

```sql
-- Pattern used throughout
CREATE TABLE users (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  -- ...
);

CREATE TABLE groups (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  -- ...
);

CREATE TABLE tasks (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  -- ...
);
```

---

### Choice 2: Soft Delete Strategy

#### Decision: Add `deleted_at` timestamp instead of hard delete

**Comparison:**

| Aspect | Hard Delete | Soft Delete |
|--------|---|---|
| **Storage** | Row actually gone | Row marked deleted |
| **Recovery** | Impossible (data lost) | Easy (restore from backup or query deleted_at IS NULL) |
| **Audit Trail** | Lost (Who deleted? When?) | Preserved (deleted_at + deleted_by) |
| **Performance** | Slightly faster | Negligible difference |
| **Referential Integrity** | Row gone, FK breaks | Row exists, FK still valid |
| **Compliance** | No history | Full history retained |

#### Rationale: Soft Delete is Better for TMS

**1. Audit Requirement**
```
Compliance question: "Who deleted the Marketing Campaign on April 10?"

Hard delete:
→ DELETE FROM tasks WHERE id = 'xyz'
→ Row gone
→ No way to answer question
→ Compliance failure

Soft delete:
→ UPDATE tasks SET deleted_at = NOW(), deleted_by = 'admin-id' WHERE id = 'xyz'
→ Row still exists with deleted_at = 2024-04-10 14:30:00
→ Can answer question: "Alice deleted it at 2:30 PM on April 10"
→ Compliance success
```

**2. Task Undetectable by Staff**
```
Scenario: Accidental deletion

Hard delete:
Alice deletes task "Q4 Marketing" by mistake
    ↓
Data gone forever
    ↓
Must restore from backup (downtime?)
    ↓
Or recreate manually (hours of work)

Soft delete:
Alice deletes task
    ↓
Bob: "Wait, where's Q4 Marketing?"
    ↓
Admin sees: deleted_at timestamp
    ↓
Admin: UPDATE tasks SET deleted_at = NULL WHERE id = 'xyz'
    ↓
Task restored in 1 second
```

**3. Preserve Group History**
```
Group "Marketing" had 50 tasks
Group deleted
    ↓
Hard delete: All 50 tasks gone
            → Can't show "Marketing group history"
            → Can't answer "How productive was Marketing?"

Soft delete: Group still exists (deleted_at set)
           → Can show "Marketing group history" to ex-members
           → Can analyze "How productive was Marketing?"
           → Maintains historical records
```

**4. Maintain Foreign Key Referential Integrity**
```
Parent exists:
├─ tasks(id=parent-123, title='Campaign')
└─ tasks(id=subtask-456, parent_task_id=parent-123)

If you hard delete parent:
→ DELETE FROM tasks WHERE id = 'parent-123'
→ Subtask now has invalid FK (parent doesn't exist)
→ Constraint broken
→ Data inconsistent

If you soft delete parent:
→ UPDATE tasks SET deleted_at = NOW() WHERE id = 'parent-123'
→ Subtask still has valid FK
→ Parent exists but marked deleted
→ Data remains consistent
```

#### Decision
✅ **Use soft delete with `deleted_at` timestamp**

```sql
-- Pattern used throughout
CREATE TABLE users (
  id UUID PRIMARY KEY,
  email VARCHAR NOT NULL,
  deleted_at TIMESTAMP DEFAULT NULL,
  deleted_by UUID,
  -- ...
);

-- When deleting
UPDATE users SET deleted_at = NOW(), deleted_by = current_user_id 
WHERE id = 'user-to-delete';

-- When querying (always filter soft-deleted)
SELECT * FROM users WHERE deleted_at IS NULL;
```

**Rule:** Every table gets `deleted_at TIMESTAMP DEFAULT NULL` and `deleted_by UUID` columns.

---

### Choice 3: Relationship Handling

#### Decision: Use Appropriate CASCADE/RESTRICT/SET NULL per relationship

**Types of Relationships:**

| Relationship | Example | Strategy | Rationale |
|---|---|---|---|
| **Owns (parent owns child)** | Group owns tasks | CASCADE | If group deleted, tasks should too |
| **Assigned (person assigned work)** | User assigned to task | SET NULL | If user deleted, task remains but unassigned |
| **References (lookup)** | Task references user | RESTRICT | Don't delete if task depends on it |

#### Decision
✅ **Different strategies by relationship type**

```sql
-- Group owns tasks (CASCADE)
-- If group deleted → all its tasks deleted
ALTER TABLE tasks 
ADD CONSTRAINT fk_group_tasks
FOREIGN KEY (group_id) REFERENCES groups(id)
ON DELETE CASCADE;

-- User owns group (RESTRICT)
-- Can't delete user if they own groups
ALTER TABLE groups
ADD CONSTRAINT fk_group_owner
FOREIGN KEY (owner_id) REFERENCES users(id)
ON DELETE RESTRICT;
-- Instead: must transfer ownership first

-- Parent task (CASCADE)
-- If main task deleted → subtasks deleted
ALTER TABLE tasks
ADD CONSTRAINT fk_parent_task
FOREIGN KEY (parent_task_id) REFERENCES tasks(id)
ON DELETE CASCADE;
```

**Rule:** Document each FK constraint's delete strategy.

---

### Choice 4: Timestamps on Every Table

#### Decision: Track `created_at` and `updated_at` on all tables

```sql
-- Pattern
CREATE TABLE users (
  id UUID PRIMARY KEY,
  created_at TIMESTAMP NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMP NOT NULL DEFAULT NOW(),
  -- ... other columns
);

-- Trigger to auto-update updated_at
CREATE TRIGGER update_users_updated_at
BEFORE UPDATE ON users
FOR EACH ROW
EXECUTE FUNCTION update_modified_column();
```

**Benefits:**
- Audit trail (when was this row last changed?)
- Sorting (newest first)
- Data quality (is row stale?)
- Debugging (when did problem start?)

---

## 4. Schema Summary

### Core Tables Structure

```sql
-- Users (from Keycloak)
CREATE TABLE users (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  keycloak_uid VARCHAR NOT NULL UNIQUE,
  email VARCHAR NOT NULL UNIQUE,
  phone VARCHAR,
  full_name VARCHAR,
  created_at TIMESTAMP NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMP NOT NULL DEFAULT NOW(),
  deleted_at TIMESTAMP DEFAULT NULL,
  deleted_by UUID
);

-- Groups (team/project containers)
CREATE TABLE groups (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  owner_id UUID NOT NULL,
  name VARCHAR NOT NULL,
  description TEXT,
  created_at TIMESTAMP NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMP NOT NULL DEFAULT NOW(),
  deleted_at TIMESTAMP DEFAULT NULL,
  deleted_by UUID,
  FOREIGN KEY (owner_id) REFERENCES users(id) ON DELETE RESTRICT
);

-- Group Members (who's in what group + role)
CREATE TABLE group_members (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  group_id UUID NOT NULL,
  user_id UUID NOT NULL,
  role VARCHAR NOT NULL,  -- 'owner' or 'staff'
  created_at TIMESTAMP NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMP NOT NULL DEFAULT NOW(),
  UNIQUE(group_id, user_id),  -- Can't add same user twice
  FOREIGN KEY (group_id) REFERENCES groups(id) ON DELETE CASCADE,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

-- Tasks (personal + group + subtasks)
CREATE TABLE tasks (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID,  -- IF set: personal task
  group_id UUID,  -- IF set: group task
  parent_task_id UUID,  -- IF set: subtask
  title VARCHAR NOT NULL,
  description TEXT,
  state VARCHAR DEFAULT 'todo',  -- 'todo', 'processing', 'completed'
  approval_status VARCHAR,  -- For subtasks: 'pending', 'approved', 'rejected'
  feedback TEXT,  -- Rejection feedback
  created_at TIMESTAMP NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMP NOT NULL DEFAULT NOW(),
  deleted_at TIMESTAMP DEFAULT NULL,
  deleted_by UUID,
  -- Constraint: exactly one owner
  CONSTRAINT exactly_one_owner CHECK (
    (user_id IS NOT NULL AND group_id IS NULL AND parent_task_id IS NULL)
    OR (user_id IS NULL AND group_id IS NOT NULL AND parent_task_id IS NULL)
    OR (user_id IS NULL AND group_id IS NULL AND parent_task_id IS NOT NULL)
  ),
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  FOREIGN KEY (group_id) REFERENCES groups(id) ON DELETE CASCADE,
  FOREIGN KEY (parent_task_id) REFERENCES tasks(id) ON DELETE CASCADE
);

-- Unassigned Tasks (approval queue)
CREATE TABLE unassigned_tasks (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  group_id UUID NOT NULL,
  created_by UUID NOT NULL,
  title VARCHAR NOT NULL,
  description TEXT,
  created_at TIMESTAMP NOT NULL DEFAULT NOW(),
  FOREIGN KEY (group_id) REFERENCES groups(id) ON DELETE CASCADE,
  FOREIGN KEY (created_by) REFERENCES users(id) ON DELETE SET NULL
);
```

---

## 5. Consequences

### Positive ✅
- **Security:** UUIDs prevent ID guessing attacks
- **Scalability:** UUIDs enable future sharding
- **Data Integrity:** Soft deletes preserve referential integrity
- **Auditability:** Soft deletes + timestamps = full audit trail
- **Compliance:** Can defend against "Where did the data go?" questions
- **Recoverability:** Soft deletes allow easy restoration
- **Consistency:** Every table has same design patterns

### Negative ❌
- **Storage:** UUIDs take 16 bytes vs 4 for int (4x larger)
- **Performance:** UUID generation is slower than auto-increment
- **Complexity:** Soft deletes require always filtering `deleted_at IS NULL`
- **Cleanup:** Soft-deleted rows stay in DB forever (need archive strategy)

### Mitigations
```
Storage overhead?
 → 16 bytes × millions of rows = not huge (~160MB for 10M rows)
 → Acceptable for security benefit

UUID generation?
 → PostgreSQL's gen_random_uuid() is fast enough
 → Negligible compared to network latency

Soft-delete filtering?
 → Create views or helper methods to auto-include WHERE deleted_at IS NULL
 → Reduces repetition

Cleanup?
 → Archive old soft-deleted rows to archive table periodically
 → Delete from archive after retention period (e.g., 7 years for compliance)
```

---

## 6. Implementation Patterns

### Audit Logging Pattern

```sql
-- When user deletes a group task
UPDATE tasks 
SET deleted_at = NOW(), 
    deleted_by = 'current-user-id'
WHERE id = 'task-id';

-- Admin can later query:
SELECT * FROM tasks WHERE deleted_at IS NOT NULL 
ORDER BY deleted_at DESC;
-- Shows deletion history

-- Can also track in audit_log table if needed:
INSERT INTO audit_logs (entity_type, entity_id, action, user_id, timestamp)
VALUES ('task', 'task-id', 'DELETE', 'current-user-id', NOW());
```

### Always-Filter Pattern

```typescript
// WRONG: Returns soft-deleted rows too
const tasks = await db.query(`SELECT * FROM tasks`);

// RIGHT: Filter out soft-deleted
const tasks = await db.query(`SELECT * FROM tasks WHERE deleted_at IS NULL`);

// HELPER: Create reusable
async function getAllActiveTasks() {
  return db.query(`SELECT * FROM tasks WHERE deleted_at IS NULL`);
}

// BETTER: Use view in database
CREATE VIEW active_tasks AS
  SELECT * FROM tasks WHERE deleted_at IS NULL;

-- Then just:
const tasks = await db.query(`SELECT * FROM active_tasks`);
```

---

## 7. Alternatives Rejected

### ❌ Alternative A: Auto-Increment IDs + Hard Delete
- Leaks information (sequential IDs)
- Can't scale to multiple databases
- No audit trail
- Irreversible deletions

### ❌ Alternative B: Hard Delete Only
- Data loss on accidental deletion
- Can't answer compliance questions
- Referential integrity can break
- No audit trail

---

## 8. Related Decisions

- **ADR-003:** Task Contexts (drove table structure)
- **ADR-002:** 3-Tier Roles (determined group_members table)

---

## 9. Validation Criteria

How will we know this decision was right?

- ✅ No accidental ID leakage via sequential IDs
- ✅ Soft-deleted data can be recovered easily
- ✅ Audit trail answers "Who deleted this when?"
- ✅ Referential integrity maintained (no orphaned rows)
- ✅ Future sharding possible (UUIDs support it)
- ✅ Compliance questions answerable (audit logs present)

---

**Status:** ✅ Accepted & Implemented  
**Last Review:** 2026-04-12  
**Next Review:** 2027-04-12 (annual)

**See Also:** [Database Schema Reference](../../architecture/reference/Database-Schema-Reference.md) | [Database FAQ](../../learning/faq/Database-FAQ.md) | [ADR-003: Task Contexts](./ADR-003-Task-Contexts.md)
