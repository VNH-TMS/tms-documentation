---
title: TMS Task Domain Specification (REVISED)
doc-type: Architecture / Domain Spec
author: TMS Architecture Team
status: Active
version: 2.0
last-updated: 2026-04-12
classification: Internal – Platform / Architecture
---

# 1. Purpose

This document defines the **canonical technical specification** for the TMS task management domain.

It covers:
- Task types and their lifecycle (Personal, Group, Individual)
- State transitions for tasks
- Approval workflow with feedback
- Assignment and group membership logic
- Database schema requirements
- Business rules and validation

This is the single source of truth for backend implementation.

---

# 2. Domain Model Overview

## 2.1 Task Contexts (Context-Based Access Control)

Users work in **three distinct contexts**:

### Context 1: Personal Tasks
- **Owner:** Only the creator
- **Visibility:** Private (other group members cannot see)
- **Approvals:** None (owner has full control)
- **Use Case:** Personal planning, home tasks, individual goals
- **States:** Todo → Processing → Done (simple workflow)

### Context 2: Group Owner (Leader Context)
- **Role:** User who created/owns the group
- **Permissions:** 
  - Create group tasks
  - Assign individual subtasks to staff
  - **Approve/Reject submissions from staff** (with feedback)
  - Remove staff from group
  - Delete group
- **Visibility:** See all tasks in group

### Context 3: Group Member (Staff Context)
- **Role:** User invited to group as staff
- **Permissions:**
  - View assigned tasks only
  - Move task: Todo → Processing
  - Submit completed work (move to Done)
  - **Leave group** (anytime)
- **Restrictions:**
  - Cannot create group tasks
  - Cannot approve other staff work
  - Cannot modify group
  - Cannot change task status in group

---

## 2.2 Task Types

| Type | Owner | Approval | Created By | Visibility |
|------|-------|----------|-----------|-----------|
| **Personal Task** | User | None | User | User only |
| **Group Task** | Leader | Leader only | Leader | All group members |
| **Individual Task** | Staff | Leader approval | Leader (assigned) | Staff + Leader |

### Personal Task Definition
- Private task created by user for themselves
- No group association
- Full CRUD by owner
- Three states: Todo, Processing, Done
- No approval workflow

### Group Task Definition
- Top-level task created by group leader
- Represents work item for entire group
- Associated with multiple individual tasks (one per staff member)
- Status auto-computed from individual tasks
- Leader must approve completion

### Individual Task Definition
- Subtask of a group task
- Assigned to specific staff member
- Staff submits work, leader reviews
- Can be rejected with feedback → staff redo

---

## 2.3 Canonical Enums

```
EXECUTION_STATUS = ['todo', 'processing', 'done']
APPROVAL_STATUS = ['pending', 'approved', 'rejected']
CONTEXT = ['personal', 'group']
TASK_TYPE = ['group', 'individual']
GROUP_MEMBER_ROLE = ['owner', 'staff']
```

### Important Rules
- Use enum values exactly as shown (lowercase)
- No custom string values for status
- Invalid transitions must fail with clear error

---

# 3. State Machine (Workflows)

## 3.1 Personal Task Workflow

**Simplest case: No approval needed**

```
┌────────┐     Todo → Processing     ┌────────────┐
│  Todo  │  ──────────────────────→  │ Processing │
└────────┘  (owner starts work)      └────────────┘
                                              │
                                              │ Processing → Done
                                              │ (owner marks complete)
                                              ↓
                                          ┌────────┐
                                          │  Done  │
                                          └────────┘
```

**State Transitions:**
| From | To | Allowed By | Condition |
|------|----|------------|-----------|
| Todo | Processing | Owner | Owner clicks "Start" |
| Processing | Done | Owner | Owner clicks "Complete" |
| Done | Processing | Owner | Owner clicks "Reopen" |
| Processing | Todo | Owner | Owner clicks "Reset to Todo" |

**No approval_status field needed for personal tasks.**

---

## 3.2 Individual Task Workflow (Inside Group Task)

**Staff submits, leader approves or rejects with feedback**

```
┌────────┐       Todo → Processing       ┌────────────┐
│  Todo  │  ◄─────────────────────────►  │ Processing │
└────────┘  (staff picks up work)        └────────────┘
   ↑                                              │
   │                                              │ Processing → Done
   │        (staff mark complete, wait review)   │
   │                                              ↓
   │                                       ┌────────────────┐
   │                                       │ Done (Pending  │
   │                                       │   Approval)    │
   │                                       └────────────────┘
   │                                              │
   │                          ┌───────────────────┼──────────────────┐
   │                          │                   │                  │
   │                     (Leader Reviews)   (Leader approve)    (Leader reject)
   │                          │                   │                  │
   │                          ↓                   ↓                  ↓
   │                        ┌─────────────┐  ┌────────────┐  ┌────────────────┐
   │                        │    Done     │  │    Done    │  │    Done        │
   │                        │  Rejected   │  │  Approved  │  │  Rejected      │
   │                        │             │  │            │  │  + Feedback    │
   │                        │ (staff redo)│  │ (complete) │  │  (staff redo)  │
   │                        └─────────────┘  └────────────┘  └────────────────┘
   │                            │                    ✅                  │
   └────────────────────────────┘                             │
         (auto-reset by system)              (marked as       │
                                              complete)        │
                                                            (Show message
                                                             & keep status
                                                             for re-work)
```

**Execution Status Transitions:**
| From | To | Allowed By | Condition |
|------|----|------------|-----------|
| Todo | Processing | Staff | Staff clicks "Start" |
| Processing | Done | Staff | Staff clicks "Complete submit" |
| Done | Processing | Leader | Leader clicks "Reject" (with feedback) |

**Approval Status Transitions:**
| From | To | Allowed By | Condition |
|------|----|------------|-----------|
| Pending | Approved | Leader | Leader reviews & approves |
| Pending | Rejected | Leader | Leader reviews & rejects + feedback |
| Rejected | Pending | System | After staff resubmits (Done again) |

**Key Rules:**
- When staff moves task to Done → `approval_status = 'pending'` (auto)
- Leader can see: "Done (Pending Review)"
- If rejected: stays `execution_status = Done`, `approval_status = 'rejected'`, show feedback message
- Staff sees rejected feedback and must click "Reopen" → back to Processing
- No auto-reset on reject; staff must manually reopen and rework

---

## 3.3 Group Task Workflow (Parent)

**Aggregates individual task statuses**

```
┌────────┐                                  ┌────────────┐
│  Todo  │───(ANY individual task starts)──→│ Processing │
└────────┘                                  └────────────┘
                                                   │
                                (ALL individual    │
                                tasks approved)    │
                                                   ↓
                                            ┌────────────────┐
                                            │ Done (Pending  │
                                            │  Leader Approval
                                            └────────────────┘
                                                   │
                                (Leader approves)  │
                                                   ↓
                                            ┌────────────┐
                                            │  Done      │
                                            │ Approved   │
                                            └────────────┘
```

**Group Task Status Rules (AUTO-COMPUTED):**

| Condition | Group Task Status | Approval Status |
|-----------|------------------|-----------------|
| No individual tasks yet | Todo | - |
| At least 1 individual in Processing | Processing | - |
| All individuals approved OR Done/Approved | Done (Pending) | Pending |
| Leader approves group | Done | Approved |
| Any individual rejected | Processing | Pending (re-work) |

---

## 3.4 Assignment Changes (Group Membership)

### Staff Added to Group
```sql
-- What happens when leader adds staff to group
1. Create new individual task for this group task
2. Set execution_status = 'todo'
3. Set approval_status = 'pending'  -- placeholder, will be 'pending' when submitted
4. Assign to new staff member
5. Group task status recomputed (might still be Processing)
```

### Staff Removed/Leaves Group
```sql
-- What happens when staff leaves or is removed
1. Find all individual tasks where assignee = leaving_staff
2. Move to 'unassigned_tasks' table (backup pool)
3. Set reason = 'staff_left' or 'staff_removed'
4. Leader must reassign to another staff or complete manually
5. Group task recomputed without this staff's contribution
```

---

# 4. Database Schema Requirements

## 4.1 Tasks Table

```sql
CREATE TABLE tasks (
  id UUID PRIMARY KEY,
  
  -- Basic info
  title VARCHAR(255) NOT NULL,
  description TEXT,
  context VARCHAR(50) NOT NULL,  -- 'personal' | 'group'
  task_type VARCHAR(50) NOT NULL, -- 'group' | 'individual'
  
  -- Ownership
  owner_id UUID NOT NULL,  -- User who created
  group_id UUID,           -- NULL if personal, UUID if group task
  parent_task_id UUID,     -- NULL if group task, UUID if individual
  assigned_to UUID,        -- NULL if not assigned yet
  
  -- Status
  execution_status VARCHAR(50) NOT NULL, -- 'todo' | 'processing' | 'done'
  approval_status VARCHAR(50),            -- NULL if personal, 'pending'|'approved'|'rejected' if individual
  
  -- Approval feedback
  approval_feedback TEXT,  -- Why rejected? What to fix?
  approval_reviewed_by UUID, -- Who approved/rejected? (staff for audit)
  approval_reviewed_at TIMESTAMP,
  
  -- Timestamps
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW(),
  
  CONSTRAINT valid_context CHECK (context IN ('personal', 'group')),
  CONSTRAINT valid_task_type CHECK (task_type IN ('group', 'individual')),
  CONSTRAINT valid_execution CHECK (execution_status IN ('todo', 'processing', 'done')),
  CONSTRAINT valid_approval CHECK (approval_status IS NULL OR approval_status IN ('pending', 'approved', 'rejected'))
);

-- Indexes for common queries
CREATE INDEX idx_tasks_owner_id ON tasks(owner_id);
CREATE INDEX idx_tasks_context ON tasks(context);
CREATE INDEX idx_tasks_group_id ON tasks(group_id);
CREATE INDEX idx_tasks_assigned_to ON tasks(assigned_to);
CREATE INDEX idx_tasks_status ON tasks(execution_status, approval_status);
```

## 4.2 Groups Table

```sql
CREATE TABLE groups (
  id UUID PRIMARY KEY,
  name VARCHAR(255) NOT NULL,
  description TEXT,
  owner_id UUID NOT NULL REFERENCES users(id),
  
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW(),
  deleted_at TIMESTAMP,  -- Soft delete
  
  CONSTRAINT name_not_empty CHECK (name != '')
);

CREATE INDEX idx_groups_owner_id ON groups(owner_id);
CREATE INDEX idx_groups_created_at ON groups(created_at DESC);
```

## 4.3 Group Members Table

```sql
CREATE TABLE group_members (
  id UUID PRIMARY KEY,
  group_id UUID NOT NULL REFERENCES groups(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  role VARCHAR(50) NOT NULL, -- 'owner' | 'staff'
  
  joined_at TIMESTAMP DEFAULT NOW(),
  left_at TIMESTAMP,  -- NULL if still member, timestamp if left/removed
  
  UNIQUE(group_id, user_id),
  CONSTRAINT valid_role CHECK (role IN ('owner', 'staff'))
);

CREATE INDEX idx_group_members_user_id ON group_members(user_id);
CREATE INDEX idx_group_members_role ON group_members(role);
```

## 4.4 Unassigned Tasks Table (Backup Pool)

```sql
CREATE TABLE unassigned_tasks (
  id UUID PRIMARY KEY,
  task_id UUID NOT NULL REFERENCES tasks(id),
  group_id UUID NOT NULL REFERENCES groups(id),
  
  -- Why was it moved here?
  reason VARCHAR(50), -- 'staff_left' | 'staff_removed'
  
  -- Who was it assigned to?
  previous_assignee_id UUID,
  
  -- Reassignment
  reassigned_to UUID REFERENCES users(id),
  reassigned_at TIMESTAMP,
  
  created_at TIMESTAMP DEFAULT NOW(),
  
  CONSTRAINT valid_reason CHECK (reason IN ('staff_left', 'staff_removed'))
);

CREATE INDEX idx_unassigned_tasks_group_id ON unassigned_tasks(group_id);
CREATE INDEX idx_unassigned_tasks_reassigned_to ON unassigned_tasks(reassigned_to);
```

---

# 5. Approval Workflow - Detailed Flow

## 5.1 Submit for Review (Staff Action)

```
Staff clicks "Complete & Submit for Review" on individual task:

1. Check: execution_status = 'processing'
2. Update: execution_status = 'done'
3. Set: approval_status = 'pending'
4. Set: approval_reviewed_by = NULL (not reviewed yet)
5. Return message: "Task submitted for review. Waiting for leader..."

Frontend: Show "Done (Pending Review)" badge
```

## 5.2 Approve Submission (Leader Action)

```
Leader clicks "Approve" on pending individual task:

1. Check: execution_status = 'done' AND approval_status = 'pending'
2. Update: approval_status = 'approved'
3. Set: approval_reviewed_by = leader_id
4. Set: approval_reviewed_at = NOW()
5. Recompute parent group task status
6. Send notification: "Task approved!"

Frontend: Mark as "Done ✅" (fully complete)
```

## 5.3 Reject with Feedback (Leader Action)

```
Leader clicks "Reject + Feedback" on pending individual task:

1. Check: execution_status = 'done' AND approval_status = 'pending'
2. Update: approval_status = 'rejected'
3. Set: approval_reviewed_by = leader_id
4. Set: approval_reviewed_at = NOW()
5. Set: approval_feedback = "Your message here..." (required)
6. **Keep: execution_status = 'done'** (stay at Done)
7. Do NOT reset status to Processing
8. Send notification: "Task rejected. Please see feedback."

Frontend: Show badge "Done (Rejected)" with feedback message
Staff action: Click "Reopen & Rework" → moves back to Processing
```

## 5.4 Reopen & Rework (Staff Action, After Rejection)

```
Staff clicks "Reopen & Rework" on rejected task:

1. Check: execution_status = 'done' AND approval_status = 'rejected'
2. Update: execution_status = 'processing'
3. Update: approval_status = 'pending'  (reset to pending for re-review)
4. Clear: approval_feedback (or keep for reference)
5. Return message: "Reopened. Now working on fixes..."

Frontend: Back to "processing" view
Staff picks up, fixes work, submits again
```

---

# 6. Implementation Checklist

## Database Layer
- [ ] Create tasks table with all fields + constraints
- [ ] Create groups table with owner_id
- [ ] Create group_members with role tracking
- [ ] Create unassigned_tasks backup table
- [ ] Add indexes for query performance
- [ ] Add audit triggers for approval history

## API Endpoints (Backend)
- [ ] POST /tasks (create personal or group)
- [ ] PATCH /tasks/:id/status (state transitions)
- [ ] PATCH /tasks/:id/approve (leader approve)
- [ ] PATCH /tasks/:id/reject (leader reject + feedback)
- [ ] POST /groups (create group)
- [ ] POST /groups/:id/members (add staff)
- [ ] DELETE /groups/:id/members/:userId (remove staff)
- [ ] GET /tasks/personal (user's personal tasks)
- [ ] GET /groups/:id/tasks (group tasks)

## Frontend Components
- [ ] Personal task list + states
- [ ] Group task board + individual tasks
- [ ] Approval modal (with feedback textarea)
- [ ] Rejection feedback display
- [ ] Reopen dialog
- [ ] Group members management

---

# 7. Edge Cases & Validation

## Case 1: Staff Leaves During Active Work
- Task moves to unassigned pool
- Leader reassigns or completes manually
- Staff loses access immediately

## Case 2: Reject Multiple Times
- Same individual task can be rejected → reworked → resubmitted repeatedly
- Each rejection shows new feedback
- No limit on number of rejects

## Case 3: Leader Removes Staff
- Same as staff leaves
- All their active tasks → unassigned pool
- Unassigned reason = 'staff_removed'

## Case 4: Group Task with No Active Staff
- All staff members removed/left
- Group task status = Processing (shows as stalled)
- Leader must reassign tasks or mark group complete manually

---

# 8. Keycloak + Database Roles

### Keycloak Roles (System-Level)
- `tms-admin` - system administrator
- `tms-user` - regular user
- `tms-operator` - future (support, moderator)

### Database Roles (Context-Level)
- `owner` in group_members - leader of the group
- `staff` in group_members - member of the group
- Personal context - owner is always the creator

**Key:** Group leader/staff roles are managed in database, NOT in Keycloak. This enables flexibility (user can be leader of Group A, staff of Group B).

---

**Version:** 2.0  
**Last Updated:** 2026-04-12  
**Status:** Ready for Implementation
