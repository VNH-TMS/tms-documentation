---
title: TMS Complete Database Design & Migration Guide
doc-type: Database / Architecture
author: TMS Database Team
status: Active
version: 2.0
last-updated: 2026-04-12
classification: Internal – Database / Architecture
---

# 1. Purpose

Complete database schema for TMS task management system supporting:
- Personal tasks (user-only)
- Group tasks with individual subtasks
- Group membership with owner/staff roles
- Approval workflow with feedback
- Unassigned task backup pool (when staff leaves)
- Full audit trail

This is the **canonical database specification** - all team members must follow this schema.

---

# 2. Database Setup

## 2.1 Prerequisites

```sql
-- Use PostgreSQL 15+ (required for UUID, JSONB, etc.)
-- Ensure extensions are enabled:
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pgcrypto";
```

## 2.2 Database Initialization

```bash
# Create database
createdb tms_db

# Set timezone to UTC for consistency
psql tms_db -c "ALTER DATABASE tms_db SET timezone = 'UTC';"
```

---

# 3. Core Schema - Users (from Keycloak)

## 3.1 Users Table

Users are created in Keycloak. Local database mirrors them:

```sql
CREATE TABLE users (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  keycloak_id VARCHAR(255) UNIQUE NOT NULL,  -- Keycloak UUID
  email VARCHAR(255) UNIQUE NOT NULL,
  full_name VARCHAR(255) NOT NULL,
  keycloak_role VARCHAR(50),  -- 'tms-admin' | 'tms-user' | 'tms-operator'
  
  -- Profile
  avatar_url TEXT,
  bio TEXT,
  phone VARCHAR(20),
  
  -- Status
  is_active BOOLEAN DEFAULT true,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  last_login_at TIMESTAMP,
  
  CONSTRAINT email_not_empty CHECK (email != ''),
  CONSTRAINT valid_role CHECK (keycloak_role IN ('tms-admin', 'tms-user', 'tms-operator'))
);

CREATE INDEX idx_users_keycloak_id ON users(keycloak_id);
CREATE INDEX idx_users_email ON users(email);
CREATE INDEX idx_users_keycloak_role ON users(keycloak_role);
CREATE INDEX idx_users_created_at ON users(created_at DESC);
```

---

# 4. Core Schema - Groups & Membership

## 4.1 Groups Table

```sql
CREATE TABLE groups (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name VARCHAR(255) NOT NULL,
  description TEXT,
  owner_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  
  -- Metadata
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  deleted_at TIMESTAMP,  -- Soft delete for audit trail
  
  CONSTRAINT name_not_empty CHECK (name != ''),
  CONSTRAINT owner_exists CHECK (owner_id IS NOT NULL)
);

CREATE INDEX idx_groups_owner_id ON groups(owner_id);
CREATE INDEX idx_groups_created_at ON groups(created_at DESC);
CREATE INDEX idx_groups_deleted_at ON groups(deleted_at);  -- Query active groups
```

## 4.2 Group Members Table

```sql
CREATE TABLE group_members (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  group_id UUID NOT NULL REFERENCES groups(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  role VARCHAR(50) NOT NULL DEFAULT 'staff',  -- 'owner' | 'staff'
  
  -- Metadata
  joined_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  left_at TIMESTAMP,  -- NULL if still member, timestamp if left/removed
  
  -- Constraints
  UNIQUE(group_id, user_id),
  CONSTRAINT valid_role CHECK (role IN ('owner', 'staff')),
  CONSTRAINT left_time_valid CHECK (left_at IS NULL OR left_at >= joined_at)
);

CREATE INDEX idx_group_members_group_id ON group_members(group_id);
CREATE INDEX idx_group_members_user_id ON group_members(user_id);
CREATE INDEX idx_group_members_role ON group_members(role);
CREATE INDEX idx_group_members_active ON group_members(left_at);  -- Find active members
```

---

# 5. Core Schema - Tasks

## 5.1 Tasks Table (Personal & Group)

```sql
CREATE TABLE tasks (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  
  -- Basic Information
  title VARCHAR(255) NOT NULL,
  description TEXT,
  
  -- Context & Type
  context VARCHAR(50) NOT NULL,  -- 'personal' | 'group'
  task_type VARCHAR(50) NOT NULL,  -- 'group' | 'individual'
  
  -- Ownership & Assignment
  owner_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  group_id UUID REFERENCES groups(id) ON DELETE SET NULL,  -- NULL if personal
  parent_task_id UUID REFERENCES tasks(id) ON DELETE CASCADE,  -- NULL if group task
  assigned_to UUID REFERENCES users(id) ON DELETE SET NULL,  -- NULL if unassigned
  
  -- Execution Status
  execution_status VARCHAR(50) NOT NULL DEFAULT 'todo',  -- 'todo' | 'processing' | 'done'
  
  -- Approval (only for individual tasks)
  approval_status VARCHAR(50),  -- NULL if personal, 'pending'|'approved'|'rejected' if individual
  approval_feedback TEXT,  -- Why was it rejected?
  approval_reviewed_by UUID REFERENCES users(id) ON DELETE SET NULL,  -- Who approved?
  approval_reviewed_at TIMESTAMP,  -- When did leader review?
  
  -- Metadata
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  created_by UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_by UUID REFERENCES users(id) ON DELETE SET NULL,
  
  -- Constraints
  CONSTRAINT valid_context CHECK (context IN ('personal', 'group')),
  CONSTRAINT valid_task_type CHECK (task_type IN ('group', 'individual')),
  CONSTRAINT valid_execution CHECK (execution_status IN ('todo', 'processing', 'done')),
  CONSTRAINT valid_approval CHECK (
    approval_status IS NULL OR 
    approval_status IN ('pending', 'approved', 'rejected')
  ),
  CONSTRAINT personal_no_approval CHECK (
    -- Personal tasks should not have approval_status
    (context = 'personal' AND approval_status IS NULL) OR
    (context = 'group' AND approval_status IS NOT NULL)
  ),
  CONSTRAINT group_task_has_group CHECK (
    (context = 'group' AND group_id IS NOT NULL) OR
    (context = 'personal' AND group_id IS NULL)
  )
);

-- Indexes for common queries
CREATE INDEX idx_tasks_owner_id ON tasks(owner_id);
CREATE INDEX idx_tasks_context ON tasks(context);
CREATE INDEX idx_tasks_group_id ON tasks(group_id);
CREATE INDEX idx_tasks_parent_task_id ON tasks(parent_task_id);
CREATE INDEX idx_tasks_assigned_to ON tasks(assigned_to);
CREATE INDEX idx_tasks_status ON tasks(execution_status);
CREATE INDEX idx_tasks_approval ON tasks(approval_status);
CREATE INDEX idx_tasks_created_at ON tasks(created_at DESC);

-- Composite indexes for common queries
CREATE INDEX idx_tasks_group_status ON tasks(group_id, execution_status);
CREATE INDEX idx_tasks_assigned_status ON tasks(assigned_to, execution_status);
CREATE INDEX idx_tasks_context_owner ON tasks(context, owner_id);
```

---

# 6. Supportive Schema - Unassigned Tasks

## 6.1 Unassigned Tasks Table

When a staff leaves or is removed, their tasks go to unassigned pool:

```sql
CREATE TABLE unassigned_tasks (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  task_id UUID NOT NULL REFERENCES tasks(id) ON DELETE CASCADE,
  group_id UUID NOT NULL REFERENCES groups(id) ON DELETE CASCADE,
  
  -- Why was it moved here?
  reason VARCHAR(50) NOT NULL,  -- 'staff_left' | 'staff_removed'
  
  -- Who was it assigned to before?
  previous_assignee_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  
  -- Reassignment tracking
  reassigned_to UUID REFERENCES users(id) ON DELETE SET NULL,
  reassigned_at TIMESTAMP,
  reassigned_by UUID REFERENCES users(id) ON DELETE SET NULL,  -- Which leader?
  
  -- Metadata
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  
  CONSTRAINT valid_reason CHECK (reason IN ('staff_left', 'staff_removed')),
  CONSTRAINT reassignment_valid CHECK (
    (reassigned_to IS NOT NULL AND reassigned_at IS NOT NULL) OR
    (reassigned_to IS NULL AND reassigned_at IS NULL)
  )
);

CREATE INDEX idx_unassigned_group_id ON unassigned_tasks(group_id);
CREATE INDEX idx_unassigned_previous_assignee ON unassigned_tasks(previous_assignee_id);
CREATE INDEX idx_unassigned_reassigned_to ON unassigned_tasks(reassigned_to);
CREATE INDEX idx_unassigned_created_at ON unassigned_tasks(created_at DESC);
```

---

# 7. Audit Schema - Approval Audit Log

## 7.1 Approval History (Optional but Recommended)

For compliance and troubleshooting:

```sql
CREATE TABLE approval_audit_log (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  task_id UUID NOT NULL REFERENCES tasks(id) ON DELETE CASCADE,
  
  -- What happened
  action VARCHAR(50) NOT NULL,  -- 'submitted' | 'approved' | 'rejected' | 'reworked'
  previous_status VARCHAR(50),  -- What was it before?
  new_status VARCHAR(50),  -- What is it now?
  feedback TEXT,  -- Approval feedback if rejected
  
  -- Who did it
  performed_by UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  performed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  
  CONSTRAINT valid_action CHECK (action IN ('submitted', 'approved', 'rejected', 'reworked'))
);

CREATE INDEX idx_approval_log_task_id ON approval_audit_log(task_id);
CREATE INDEX idx_approval_log_performed_by ON approval_audit_log(performed_by);
CREATE INDEX idx_approval_log_performed_at ON approval_audit_log(performed_at DESC);
```

---

# 8. Required SQL Migrations

## 8.1 Initial Setup Migration (001_init_schema.sql)

```sql
-- Run all CREATE TABLE statements from sections 3-7 above
-- Ensure all FK references are correct
-- Apply constraints
-- Create all indexes
```

## 8.2 Migration Best Practices

```sql
-- Always use transactions
BEGIN;

-- Check constraints before changes
SELECT COUNT(*) FROM tasks WHERE execution_status NOT IN ('todo', 'processing', 'done');

-- Make changes
ALTER TABLE tasks ADD COLUMN new_field VARCHAR(50);

-- Verify
SELECT COUNT(*) FROM tasks;

-- Rollback if needed
COMMIT;
-- OR: ROLLBACK;
```

---

# 9. Data Integrity Rules

## 9.1 Task Validation

### Personal Tasks
```sql
-- Personal tasks must have:
-- - context = 'personal'
-- - group_id IS NULL
-- - approval_status IS NULL
-- - owner_id = created_by

SELECT id FROM tasks 
WHERE context = 'personal' 
  AND (group_id IS NOT NULL OR approval_status IS NOT NULL);
-- Should return 0 rows
```

### Group Tasks (Parent)
```sql
-- Group tasks must have:
-- - context = 'group'
-- - task_type = 'group'
-- - group_id IS NOT NULL
-- - parent_task_id IS NULL
-- - assigned_to IS NULL (group, not individual)

SELECT id FROM tasks 
WHERE task_type = 'group' 
  AND (group_id IS NULL OR assigned_to IS NOT NULL);
-- Should return 0 rows
```

### Individual Tasks (Subtask)
```sql
-- Individual tasks must have:
-- - context = 'group'
-- - task_type = 'individual'
-- - parent_task_id IS NOT NULL
-- - assigned_to IS NOT NULL
-- - approval_status IS NOT NULL

SELECT id FROM tasks 
WHERE task_type = 'individual' 
  AND (parent_task_id IS NULL OR assigned_to IS NULL);
-- Should return 0 rows
```

## 9.2 Group Membership Consistency

```sql
-- Owner must be in group_members with role = 'owner'
SELECT g.id FROM groups g
WHERE NOT EXISTS (
  SELECT 1 FROM group_members gm
  WHERE gm.group_id = g.id 
    AND gm.user_id = g.owner_id
    AND gm.role = 'owner'
);
-- Should return 0 rows
```

## 9.3 Orphan Prevention

```sql
-- Check for tasks with deleted assigned_to users
SELECT t.id FROM tasks t
WHERE t.assigned_to IS NOT NULL
  AND NOT EXISTS (SELECT 1 FROM users u WHERE u.id = t.assigned_to);
-- Should return 0 rows (FK constraint should prevent this)
```

---

# 10. Common Queries

## 10.1 Get User's Personal Tasks

```sql
SELECT * FROM tasks
WHERE context = 'personal'
  AND owner_id = $1
ORDER BY created_at DESC;
```

## 10.2 Get Group Tasks for User (as Staff)

```sql
SELECT t.* FROM tasks t
JOIN group_members gm ON t.group_id = gm.group_id
WHERE gm.user_id = $1  -- Current user
  AND gm.left_at IS NULL  -- Still member
  AND t.context = 'group'
  AND t.task_type = 'group'
ORDER BY t.created_at DESC;
```

## 10.3 Get Individual Tasks for Staff

```sql
SELECT * FROM tasks
WHERE context = 'group'
  AND task_type = 'individual'
  AND assigned_to = $1  -- Current user
ORDER BY execution_status, created_at DESC;
```

## 10.4 Get Pending Approval Tasks for Leader

```sql
SELECT t.* FROM tasks t
JOIN groups g ON t.group_id = g.id
WHERE g.owner_id = $1  -- Current leader
  AND t.task_type = 'individual'
  AND t.approval_status = 'pending'
  AND t.execution_status = 'done'
ORDER BY t.updated_at DESC;
```

## 10.5 Get Active Group Members

```sql
SELECT gm.*, u.full_name FROM group_members gm
JOIN users u ON gm.user_id = u.id
WHERE gm.group_id = $1
  AND gm.left_at IS NULL
ORDER BY gm.joined_at DESC;
```

## 10.6 Get Unassigned Tasks in Group

```sql
SELECT ut.*, t.title FROM unassigned_tasks ut
JOIN tasks t ON ut.task_id = t.id
WHERE ut.group_id = $1
  AND ut.reassigned_to IS NULL
ORDER BY ut.created_at DESC;
```

---

# 11. Performance Tuning

## 11.1 Query Optimization

```sql
-- Use EXPLAIN ANALYZE to check performance
EXPLAIN ANALYZE
SELECT * FROM tasks
WHERE context = 'group'
  AND group_id = $1
  AND execution_status = 'processing';

-- Should use idx_tasks_group_status index
-- Sequential scan = bad, index scan = good
```

## 11.2 Maintenance Commands

```sql
-- Reindex if slow queries detected
REINDEX INDEX idx_tasks_group_status;

-- Analyze table statistics (for query optimizer)
ANALYZE tasks;

-- Vacuum (remove dead rows)
VACUUM ANALYZE tasks;
```

---

# 12. Backup & Recovery

## 12.1 Full Database Backup

```bash
# Full backup with schema and data
pg_dump tms_db > tms_db_backup_$(date +%Y%m%d_%H%M%S).sql

# Backup with compression
pg_dump --format=custom tms_db > tms_db_backup_$(date +%Y%m%d_%H%M%S).dump
```

## 12.2 Restore from Backup

```bash
# Restore from SQL dump
psql tms_db < tms_db_backup_20260412_100000.sql

# Restore from compressed dump
pg_restore -d tms_db tms_db_backup_20260412_100000.dump
```

---

# 13. Migration Checklist

- [ ] PostgreSQL 15+ installed
- [ ] Database `tms_db` created
- [ ] Extensions: uuid-ossp, pgcrypto enabled
- [ ] All tables created (users, groups, group_members, tasks, unassigned_tasks, approval_audit_log)
- [ ] All indexes created
- [ ] All constraints applied
- [ ] Data integrity checks passed
- [ ] Backup created
- [ ] Team notified of schema version

---

**Version:** 2.0  
**Last Updated:** 2026-04-12  
**Status:** Ready for Implementation
