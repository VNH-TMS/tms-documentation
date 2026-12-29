---
title: Task Management System – Database Design & Migration Guide
doc-type: Database Architecture
author: TMS Database Team
status: Active
version: 1.0
last-updated: 2026-04-03
classification: Internal – Database / Architecture
---

# 1. Purpose

This document defines the **database schema, design principles, and migration strategies** for TMS.

**Purpose:**
- Establish database schema design patterns
- Document migration procedures
- Enable safe schema changes
- Support data consistency and integrity

---

# 2. Database Architecture

## 2.1 Design Principles

- **ACID Compliance** – Data integrity over performance
- **Normalization** – Reduce data redundancy (3NF)
- **Indexing Strategy** – Index for common queries
- **Partitioning** – Split large tables for scalability
- **Auditability** – Track all changes

---

# 3. Core Schema

## 3.1 Users Table

```sql
CREATE TABLE users (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  email VARCHAR(255) UNIQUE NOT NULL,
  name VARCHAR(255) NOT NULL,
  password_hash VARCHAR(255) NOT NULL,
  avatar_url TEXT,
  bio TEXT,
  status VARCHAR(50) DEFAULT 'active',
  
  -- Metadata
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  deleted_at TIMESTAMP,  -- Soft delete
  
  -- Indexes
  CONSTRAINT email_not_empty CHECK (email != ''),
  CONSTRAINT valid_status CHECK (status IN ('active', 'inactive', 'banned'))
);

CREATE INDEX idx_users_email ON users(email);
CREATE INDEX idx_users_status ON users(status);
CREATE INDEX idx_users_created_at ON users(created_at DESC);
```

---

## 3.2 Teams Table

```sql
CREATE TABLE teams (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name VARCHAR(255) NOT NULL,
  description TEXT,
  owner_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  
  -- Metadata
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  deleted_at TIMESTAMP,
  
  CONSTRAINT name_not_empty CHECK (name != '')
);

CREATE INDEX idx_teams_owner_id ON teams(owner_id);
CREATE INDEX idx_teams_created_at ON teams(created_at DESC);
```

---

## 3.3 Group Members Table (`team_members`)

```sql
CREATE TABLE team_members (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  team_id UUID NOT NULL REFERENCES teams(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  role VARCHAR(50) NOT NULL DEFAULT 'staff',
  
  -- Metadata
  joined_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  
  -- Unique constraint: one membership row per user per group
  UNIQUE(team_id, user_id),
  CONSTRAINT valid_role CHECK (role IN ('leader', 'staff'))
);

CREATE INDEX idx_team_members_user_id ON team_members(user_id);
CREATE INDEX idx_team_members_role ON team_members(role);
```

---

## 3.4 Projects Table

```sql
CREATE TABLE projects (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  team_id UUID NOT NULL REFERENCES teams(id) ON DELETE CASCADE,
  name VARCHAR(255) NOT NULL,
  description TEXT,
  status VARCHAR(50) DEFAULT 'active',
  
  -- Project metadata
  color VARCHAR(7),  -- Hex color code
  icon VARCHAR(100),
  
  -- Created and managed by
  created_by UUID NOT NULL REFERENCES users(id),
  
  -- Timestamps
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  deleted_at TIMESTAMP,
  archived_at TIMESTAMP,
  
  CONSTRAINT name_not_empty CHECK (name != ''),
  CONSTRAINT valid_status CHECK (status IN ('active', 'archived', 'deleted'))
);

CREATE INDEX idx_projects_team_id ON projects(team_id);
CREATE INDEX idx_projects_status ON projects(status);
CREATE INDEX idx_projects_created_by ON projects(created_by);
CREATE INDEX idx_projects_created_at ON projects(created_at DESC);
```

---

## 3.5 Tasks Table

```sql
CREATE TABLE tasks (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  project_id UUID NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
  parent_task_id UUID REFERENCES tasks(id) ON DELETE CASCADE,
  task_type VARCHAR(50) NOT NULL,
  title VARCHAR(500) NOT NULL,
  description TEXT,

  -- Domain status fields
  execution_status VARCHAR(50) NOT NULL DEFAULT 'TODO',
  review_status VARCHAR(50),
  assignment_status VARCHAR(50),
  approval_status VARCHAR(50),

  -- Task metadata
  priority VARCHAR(50) DEFAULT 'medium',

  -- Assignment / ownership
  assignee_id UUID REFERENCES users(id) ON DELETE SET NULL,
  created_by UUID NOT NULL REFERENCES users(id),

  -- Timeline
  deadline TIMESTAMP NOT NULL,
  started_at TIMESTAMP,
  completed_at TIMESTAMP,

  -- Versioning / ordering
  version INTEGER NOT NULL DEFAULT 0,
  order_index INTEGER DEFAULT 0,

  -- Additional metadata
  tags JSONB DEFAULT '[]'::jsonb,
  metadata JSONB DEFAULT '{}'::jsonb,

  -- Timestamps
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  deleted_at TIMESTAMP,

  CONSTRAINT title_not_empty CHECK (title != ''),
  CONSTRAINT valid_task_type CHECK (task_type IN ('INDIVIDUAL', 'PARENT', 'SUB_TASK')),
  CONSTRAINT valid_priority CHECK (priority IN ('low', 'medium', 'high', 'urgent')),
  CONSTRAINT valid_execution_status CHECK (execution_status IN ('TODO', 'PROCESSING', 'DONE')),
  CONSTRAINT valid_review_status CHECK (review_status IS NULL OR review_status IN ('NONE', 'PENDING', 'APPROVED', 'REJECTED')),
  CONSTRAINT valid_assignment_status CHECK (assignment_status IS NULL OR assignment_status IN ('ACTIVE', 'OUT_OF_GROUP')),
  CONSTRAINT valid_approval_status CHECK (approval_status IS NULL OR approval_status IN ('PENDING', 'APPROVED')),
  CONSTRAINT valid_deadline CHECK (deadline IS NOT NULL),
  CONSTRAINT unique_sub_task_assignee UNIQUE(parent_task_id, assignee_id),
  CONSTRAINT task_type_consistency CHECK (
    (
      task_type = 'INDIVIDUAL'
      AND parent_task_id IS NULL
      AND review_status IS NULL
      AND assignment_status IS NULL
      AND approval_status IS NULL
    ) OR (
      task_type = 'PARENT'
      AND parent_task_id IS NULL
      AND review_status IS NULL
      AND assignment_status IS NULL
      AND approval_status IS NOT NULL
    ) OR (
      task_type = 'SUB_TASK'
      AND parent_task_id IS NOT NULL
      AND review_status IS NOT NULL
      AND assignment_status IS NOT NULL
      AND approval_status IS NULL
    )
  )
);

-- Composite indexes for common queries
CREATE INDEX idx_tasks_project_type ON tasks(project_id, task_type);
CREATE INDEX idx_tasks_parent_task_id ON tasks(parent_task_id);
CREATE INDEX idx_tasks_assignee_id ON tasks(assignee_id);
CREATE INDEX idx_tasks_execution_status ON tasks(execution_status);
CREATE INDEX idx_tasks_review_assignment ON tasks(review_status, assignment_status);
CREATE INDEX idx_tasks_deadline ON tasks(deadline);
CREATE INDEX idx_tasks_version ON tasks(version);
CREATE INDEX idx_tasks_created_at ON tasks(created_at DESC);
CREATE INDEX idx_tasks_order_index ON tasks(project_id, order_index);
CREATE INDEX idx_tasks_search ON tasks USING GIN(to_tsvector('english', title || ' ' || COALESCE(description, '')));
```

---

## 3.6 Task Comments Table

```sql
CREATE TABLE task_comments (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  task_id UUID NOT NULL REFERENCES tasks(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  
  content TEXT NOT NULL,
  
  -- Mentions
  mentioned_users UUID[] DEFAULT ARRAY[]::UUID[],
  
  -- Threading
  parent_comment_id UUID REFERENCES task_comments(id) ON DELETE CASCADE,
  
  -- Metadata
  is_edited BOOLEAN DEFAULT FALSE,
  edited_at TIMESTAMP,
  
  -- Timestamps
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  
  CONSTRAINT content_not_empty CHECK (content != '')
);

CREATE INDEX idx_task_comments_task_id ON task_comments(task_id);
CREATE INDEX idx_task_comments_user_id ON task_comments(user_id);
CREATE INDEX idx_task_comments_parent_id ON task_comments(parent_comment_id);
CREATE INDEX idx_task_comments_created_at ON task_comments(created_at DESC);
```

---

## 3.7 Activity Log Table (Audit Trail)

```sql
CREATE TABLE activity_logs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES users(id) ON DELETE SET NULL,
  
  -- Entity being modified
  entity_type VARCHAR(50) NOT NULL,  -- task, project, etc.
  entity_id UUID NOT NULL,
  
  -- What changed
  action VARCHAR(50) NOT NULL,  -- create, update, delete, assign
  changes JSONB,  -- Before/after values
  
  -- Metadata
  ip_address INET,
  user_agent TEXT,
  
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  
  CONSTRAINT valid_action CHECK (action IN ('create', 'update', 'delete', 'assign', 'comment', 'move'))
);

CREATE INDEX idx_activity_logs_user_id ON activity_logs(user_id);
CREATE INDEX idx_activity_logs_entity_id ON activity_logs(entity_id);
CREATE INDEX idx_activity_logs_created_at ON activity_logs(created_at DESC);
CREATE INDEX idx_activity_logs_entity ON activity_logs(entity_type, entity_id);
```

---

## 3.8 Notifications Table

```sql
CREATE TABLE notifications (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,

  -- Notification details
  trigger_type VARCHAR(50) NOT NULL,
  recipient_scope VARCHAR(50) NOT NULL,
  title VARCHAR(255),
  message TEXT,
  link TEXT,

  -- Related entity
  entity_type VARCHAR(50),
  entity_id UUID,
  actor_id UUID REFERENCES users(id) ON DELETE SET NULL,

  -- Status
  is_read BOOLEAN DEFAULT FALSE,
  read_at TIMESTAMP,

  -- Delivery status
  email_sent BOOLEAN DEFAULT FALSE,
  in_app_sent BOOLEAN DEFAULT FALSE,

  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

  CONSTRAINT valid_trigger_type CHECK (trigger_type IN (
    'create', 'update', 'delete', 'assign', 'unassign',
    'approve', 'reject', 'update_sub_task', 'mention', 'chat'
  )),
  CONSTRAINT valid_recipient_scope CHECK (recipient_scope IN (
    'leader', 'related_users', 'mentioned_user', 'chat_members'
  ))
);

CREATE INDEX idx_notifications_user_id ON notifications(user_id);
CREATE INDEX idx_notifications_trigger_type ON notifications(trigger_type);
CREATE INDEX idx_notifications_is_read ON notifications(is_read);
CREATE INDEX idx_notifications_created_at ON notifications(created_at DESC);
```

---

# 4. Data Constraints & Integrity

## 4.1 Foreign Keys

All tables use CASCADE deletes for related data cleanup:

```sql
-- Example: Deleting project deletes all its tasks
DELETE FROM projects WHERE id = 'proj_123';
-- Automatically deletes:
-- - All tasks in that project
-- - All comments on those tasks
-- - All activity logs for those tasks
```

---

## 4.2 Unique Constraints

```sql
-- Users: one email per account
ALTER TABLE users ADD CONSTRAINT unique_email UNIQUE(email);

-- Group Members: prevent duplicate memberships
ALTER TABLE team_members ADD CONSTRAINT unique_team_user UNIQUE(team_id, user_id);

-- Projects: unique name per team
ALTER TABLE projects ADD CONSTRAINT unique_project_name_per_team 
  UNIQUE(team_id, name) WHERE deleted_at IS NULL;

-- Tasks: prevent duplicate sub-tasks for the same assignee under one parent
ALTER TABLE tasks ADD CONSTRAINT unique_sub_task_assignee UNIQUE(parent_task_id, assignee_id);
```

---

## 4.3 Check Constraints

```sql
-- Execution status
ALTER TABLE tasks ADD CONSTRAINT valid_execution_status 
  CHECK (execution_status IN ('TODO', 'PROCESSING', 'DONE'));

-- Review status
ALTER TABLE tasks ADD CONSTRAINT valid_review_status 
  CHECK (review_status IS NULL OR review_status IN ('NONE', 'PENDING', 'APPROVED', 'REJECTED'));

-- Assignment status
ALTER TABLE tasks ADD CONSTRAINT valid_assignment_status 
  CHECK (assignment_status IS NULL OR assignment_status IN ('ACTIVE', 'OUT_OF_GROUP'));

-- Approval status
ALTER TABLE tasks ADD CONSTRAINT valid_approval_status 
  CHECK (approval_status IS NULL OR approval_status IN ('PENDING', 'APPROVED'));

-- Task type consistency
ALTER TABLE tasks ADD CONSTRAINT task_type_consistency 
  CHECK (
    (task_type = 'INDIVIDUAL' AND parent_task_id IS NULL AND review_status IS NULL AND assignment_status IS NULL AND approval_status IS NULL) OR
    (task_type = 'PARENT' AND parent_task_id IS NULL AND review_status IS NULL AND assignment_status IS NULL AND approval_status IS NOT NULL) OR
    (task_type = 'SUB_TASK' AND parent_task_id IS NOT NULL AND review_status IS NOT NULL AND assignment_status IS NOT NULL AND approval_status IS NULL)
  );

-- Deadline validation is done in the service layer and import pipeline
```

---

# 5. Migrations

## 5.1 Migration Philosophy

- **Backwards compatible** – Old code works during transition
- **Tested in dev** – Always test before prod promotion
- **Automated rollback** – Each migration has down() function
- **Versioned** – Sequential numbering prevents conflicts

---

## 5.2 Migration Pattern (Prisma)

### 5.2.1 New Table Migration

```prisma
// prisma/migrations/001_init/migration.sql

CREATE TABLE users (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  email VARCHAR(255) UNIQUE NOT NULL,
  name VARCHAR(255) NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_users_email ON users(email);
```

**Execute:**
```bash
npx prisma migrate dev --name init
```

---

### 5.2.2 Adding Column (No Downtime)

```sql
-- migration: add_description_to_tasks

-- Step 1: Add column with default
ALTER TABLE tasks ADD COLUMN description TEXT DEFAULT '';

-- Step 2: Add constraint after data is updated
ALTER TABLE tasks ALTER COLUMN description DROP DEFAULT;

-- Step 3: Index if needed
CREATE INDEX idx_tasks_description ON tasks(description);
```

**Execution Plan:**
1. Deploy code that accepts description (optional)
2. Run migration during low traffic
3. Backfill existing data
4. Deploy code that requires description

---

### 5.2.3 Removing Column (Safe Deletion)

```sql
-- migration: remove_old_status_column

-- Step 1: Stop writing to column (update app code)
-- Step 2: Monitor column doesn't get used (1 week)
-- Step 3: Backup data (optional)

ALTER TABLE tasks DROP COLUMN old_status CASCADE;
```

---

### 5.2.4 Renaming Column (Zero Downtime)

```sql
-- migration: rename_description_to_notes

-- Step 1: Add new column
ALTER TABLE tasks ADD COLUMN notes TEXT;

-- Step 2: Deploy code that reads/writes to both columns
-- Queries:
--   SELECT COALESCE(notes, description) FROM tasks;
--   UPDATE both columns

-- Step 3: After 1 week, drop old column
ALTER TABLE tasks DROP COLUMN description;

-- Step 4: Rename new column
ALTER TABLE tasks RENAME COLUMN notes TO description;
```

---

## 5.3 Data Migration Example

```sql
-- migration: backfill_task_order_index

-- Step 1: Add column
ALTER TABLE tasks ADD COLUMN order_index INTEGER DEFAULT 0;

-- Step 2: Backfill data (ordered by creation time)
WITH ranked_tasks AS (
  SELECT 
    id,
    ROW_NUMBER() OVER (PARTITION BY project_id ORDER BY created_at) as idx
  FROM tasks
)
UPDATE tasks
SET order_index = ranked_tasks.idx
FROM ranked_tasks
WHERE tasks.id = ranked_tasks.id;

-- Step 3: Add constraint
ALTER TABLE tasks ALTER COLUMN order_index SET NOT NULL;
CREATE INDEX idx_tasks_order_index ON tasks(project_id, order_index);
```

---

# 6. Query Patterns

## 6.1 Efficient Task Tree Query

```sql
-- Get all tasks grouped by execution status
SELECT 
  execution_status,
  json_agg(
    json_build_object(
      'id', id,
      'title', title,
      'taskType', task_type,
      'parentTaskId', parent_task_id,
      'assigneeId', assignee_id,
      'reviewStatus', review_status,
      'assignmentStatus', assignment_status,
      'approvalStatus', approval_status,
      'priority', priority
    ) ORDER BY order_index
  ) as tasks
FROM tasks
WHERE project_id = $1
  AND deleted_at IS NULL
GROUP BY execution_status
ORDER BY 
  CASE execution_status
    WHEN 'TODO' THEN 1
    WHEN 'PROCESSING' THEN 2
    WHEN 'DONE' THEN 3
  END;
```

---

## 6.2 User Dashboard Query

```sql
-- Get user's recent tasks
SELECT 
  t.id,
  t.title,
  p.name as project_name,
  t.execution_status,
  t.review_status,
  t.assignment_status,
  t.deadline,
  COUNT(c.id) as comment_count
FROM tasks t
LEFT JOIN projects p ON t.project_id = p.id
LEFT JOIN task_comments c ON t.id = c.task_id
WHERE (t.assignee_id = $1 AND t.assignment_status = 'ACTIVE')
  AND t.deleted_at IS NULL
GROUP BY t.id, p.id
ORDER BY CASE 
  WHEN t.execution_status != 'DONE' THEN 1 
  ELSE 2 
END,
t.deadline ASC,
t.created_at DESC
LIMIT 50;
```

---

## 6.3 Team Analytics Query

```sql
-- Team productivity metrics (ACTIVE sub-tasks only)
SELECT 
  u.id,
  u.name,
  COUNT(CASE WHEN t.execution_status = 'DONE' AND t.review_status = 'APPROVED' THEN 1 END) as tasks_completed,
  COUNT(CASE WHEN t.execution_status IN ('TODO', 'PROCESSING') AND t.assignment_status = 'ACTIVE' THEN 1 END) as tasks_open,
  AVG(EXTRACT(EPOCH FROM (t.completed_at - t.created_at))) as avg_completion_time
FROM team_members tm
JOIN users u ON tm.user_id = u.id
LEFT JOIN tasks t ON t.assignee_id = u.id 
  AND t.project_id IN (
    SELECT id FROM projects WHERE team_id = $1
  )
  AND t.task_type = 'SUB_TASK'
  AND t.assignment_status = 'ACTIVE'
  AND t.created_at > NOW() - INTERVAL '30 days'
WHERE tm.team_id = $1
GROUP BY u.id, u.name
ORDER BY tasks_completed DESC;
```

---

# 7. Backup & Recovery

## 7.1 Backup Schedule

```bash
# Full backup daily
0 2 * * * pg_dump tms_prod > /backup/tms_$(date +%Y%m%d).sql

# Incremental backups every 6 hours
0 */6 * * * pg_basebackup -D /backup/incremental_$(date +%s)

# Upload to S3 every 24 hours
0 3 * * * aws s3 sync /backup s3://tms-backups/postgres/
```

---

## 7.2 Point-in-Time Recovery

```bash
#!/bin/bash
# recover-to-time.sh

YEAR=2026
MONTH=04
DAY=01
HOUR=10
MINUTE=30

# Restore from backup file
pg_restore -d tms_prod /backup/tms_20260401.sql

# Apply WAL archives up to specific time
pg_wal_recover --database tms_prod \
  --target-time "$YEAR-$MONTH-$DAY $HOUR:$MINUTE:00"

echo "✓ Database recovered to $YEAR-$MONTH-$DAY $HOUR:$MINUTE:00"
```

---

# 8. Performance Optimization

## 8.1 Index Maintenance

```sql
-- Reindex if fragmented
REINDEX INDEX idx_tasks_created_at;

-- Analyze statistics
ANALYZE tasks;

-- Check index size
SELECT 
  indexname,
  pg_size_pretty(pg_relation_size(indexrelid)) as size
FROM pg_indexes
WHERE schemaname = 'public'
ORDER BY pg_relation_size(indexrelid) DESC;
```

---

## 8.2 Query Optimization

```sql
-- Use EXPLAIN ANALYZE to find bottlenecks
EXPLAIN ANALYZE
SELECT * FROM tasks 
WHERE project_id = $1 AND execution_status = 'TODO'
ORDER BY order_index;

-- Look for: Sequential Scan, high cost
-- Solution: Add index on (project_id, execution_status)
```

---

# 9. Schema Versioning

All schema changes tracked in Prisma migrations:

```
prisma/migrations/
├── 001_init/
│   ├── migration.sql
│   └── migration_lock.toml
├── 002_add_team_support/
├── 003_add_comments/
├── 004_add_activity_log/
└── 005_add_notifications/
```

**Always:**
- Test migrations in replicated backup first
- Have rollback plan
- Run during maintenance window
- Monitor for issues post-deployment

---

**Document Version:** 1.0  
**Last Updated:** April 3, 2026  
**Status:** Active
