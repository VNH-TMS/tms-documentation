---
title: TMS Glossary - Terms & Definitions
doc-type: Knowledge / Canonical
author: TMS Architecture Team
status: Active
version: 1.0
last-updated: 2026-04-12
classification: Internal – Knowledge Reference
---

# 📚 TMS Glossary - Key Terms & Definitions

**Use this when:** someone uses TMS term and you're not sure what it means.

---

## Core Concepts

### Task
**Definition:** A unit of work that needs to be done.

**Types:**
- **Personal Task:** Work owned by one user. Only that user sees it.
- **Group Task:** Work owned by a group/team. All group members see it.
- **Subtask (Individual Task):** A breakdown of a group task assigned to specific person. Requires leader approval.

**Example:** "Write Q4 report" is a task (could be personal, group, or part of bigger task).

**See Also:** [Task States](#task-states), [Task Contexts](#task-contexts)

---

### Group
**Definition:** A team or project that contains multiple members and tasks.

**Structure:**
```
Group "Marketing Q4"
├─ Owner: Alice (1 owner)
├─ Members: Bob, Carol, Dave (multiple staff)
└─ Tasks: 10 group tasks + subtasks
```

**Key Rules:**
- Every group has exactly ONE owner
- Group owner creates tasks, assigns work, approves completion
- Staff members see assigned tasks, submit work for approval
- Groups are where collaboration happens

**Example:** "Marketing Q4 Campaign" team = a group

**See Also:** [Owner](#owner), [Staff](#staff), [Group Member](#group-member)

---

### Task Context / Task Type
**Definition:** The category that determines ownership, visibility, and workflow.

**The Three Contexts:**
1. **Personal** (user_id set) → "My personal to-do"
2. **Group** (group_id set) → "Team project"
3. **Individual/Subtask** (parent_task_id set) → "My part of team project"

**Key Difference:** Each context has different visibility rules & approval requirements.

**Example:**  
- Alice's personal: "Buy office supplies" (only Alice sees, no approval)
- Alice's group task: "Q4 Campaign" (all Marketing sees, leader approves)
- Bob's subtask: "Design mockups" (part of Q4 Campaign, Bob does it, Alice approves)

**See Also:** [ADR-003](../decisions/ADR-003-Task-Contexts.md)

---

## Role-Related Terms

### Owner (Group Role)
**Definition:** A user who leads a specific group.

**Responsibilities:**
- Create group tasks
- Break down tasks into subtasks
- Assign work to staff members
- Review & approve staff's completed work
- Manage group membership (add/remove members)

**In TMS:** Stored in `group_members` table as `role = 'owner'`

**Authentication:** Must have `tms-user` Keycloak role (at minimum)

**Example:** Alice is owner of "Marketing" group → can create/assign all Marketing tasks

**Contrast:** [Staff](#staff)

**See Also:** [Keycloak Role](#keycloak-role), [Group Role](#group-role)

---

### Staff (Group Role)
**Definition:** A team member who works on group tasks assigned by the owner.

**Capabilities:**
- See all group tasks (read-only)
- Claim/work on assigned tasks
- Submit completed work for leader's approval
- Suggest new tasks (owner reviews)
- Can't create/assign/approve

**In TMS:** Stored in `group_members` table as `role = 'staff'`

**Example:** Bob is staff of "Marketing" group → can only work on tasks Alice assigns

**Contrast:** [Owner](#owner)

**See Also:** [Group Member](#group-member)

---

### Keycloak Role
**Definition:** Global application roles that determine who can access TMS at all.

**The Three Keycloak Roles:**
1. **tms-admin** → Full system access (admins only)
2. **tms-user** → Access client app (all employees)
3. **tms-operator** → Monitoring/support access (ops team)

**What it controls:** Can user launch TMS? (Yes/No)

**In TMS:** Stored in JWT token from Keycloak, checked on login

**Example:** John has `tms-user` → can login to client app

**Contrast:** [Group Role](#group-role) (controls what they can DO within groups)

**See Also:** [Group Role](#group-role), [Permission](#permission)

---

### Group Role
**Definition:** Local role determining what user can do within a specific group.

**The Two Group Roles:**
1. **owner** → Full control within group
2. **staff** → Limited control within group

**What it controls:** What can user do in THIS GROUP? (create tasks, approve work, etc.)

**In TMS:** Stored in database `group_members` table, separate per group

**Example:** Alice is `owner` in "Marketing", `staff` in "Sales" → different power in each

**Contrast:** [Keycloak Role](#keycloak-role) (controls initial access to TMS)

**See Also:** [Owner](#owner), [Staff](#staff)

---

### Permission / Authorization
**Definition:** Whether a specific user can perform a specific action.

**Examples:**
- Can Bob create group tasks? (No, he's staff)
- Can Alice approve Bob's work? (Yes, she's owner)
- Can John see Carol's personal tasks? (No, personal tasks are private)

**How TMS checks permissions:**
1. Check Keycloak role (can they access TMS?)
2. Check database group role (can they do this in this group?)
3. Check data ownership (do they own this task?)

**See Also:** [Keycloak Role](#keycloak-role), [Group Role](#group-role)

---

## Task States & Status

### Task States
**Definition:** The workflow status of a task (what stage is it in?).

**Valid States:**
1. **todo** (not started yet)
2. **processing** (work in progress)
3. **completed** (work finished)

**Transitions:**
```
todo ←→ processing → completed
         ↑          (locked after)
         └─ can revert to todo
```

**Example:**
- John creates task → state = `todo`
- John starts work → state = `processing`
- John finishes → state = `completed`

**Note:** Once `completed`, can't change back (except if owner reverts for group tasks)

**See Also:** [State Transition](#state-transition), [Task](#task)

---

### Approval Status
**Definition:** Special status for subtasks showing whether leader has reviewed the completed work.

**Valid Status Values:**
- **pending:** Subtask submitted, waiting for leader review
- **approved:** Leader reviewed and approved the work
- **rejected:** Leader said work needs revision, provided feedback

**Workflow:**
```
Staff submits work:
   ↓
approval_status = 'pending'
   ↓
Leader reviews:
   ├─ Approves: approval_status = 'approved' (work complete)
   └─ Rejects: approval_status = 'rejected' + feedback given
      ↓
      Staff fixes & resubmits: approval_status = 'pending' again
```

**Only For:** Subtasks (individual/breakdown work)

**See Also:** [Subtask](#subtask), [Feedback](#feedback)

---

### State Transition
**Definition:** Moving a task from one state to another (todo → processing).

**Valid Transitions:**
```
In TMS:
├─ todo → processing ✅
├─ processing → todo ✅ (revert)
├─ processing → completed ✅
└─ completed → ??? ❌ (can't go back)
```

**Who can transition?**
- **Personal task:** Only owner
- **Group task:** Owner OR staff (if assigned)
- **Subtask:** Owner or assigned staff

**Example:** Bob marks assigned task "in progress" = state transition from `todo` to `processing`

**See Also:** [Task States](#task-states)

---

## Work & Collaboration Terms

### Subtask / Individual Task
**Definition:** A breakdown of a group task assigned to one specific person.

**Characteristics:**
- Belongs to a parent group task (can't exist alone)
- Assigned to one person
- Requires leader approval to complete
- Has formal approval workflow (pending → approved/rejected)

**Example:**
```
Parent Task: "Q4 Campaign Design"
├─ Subtask 1: "Design mockups" (assigned to Bob)
├─ Subtask 2: "Create brand guide" (assigned to Carol)
└─ Subtask 3: "Schedule review" (assigned to Dave)

Each subtask:
├─ Bob works alone on mockups
├─ Submits for Alice's approval
├─ Alice approves or requests revisions
└─ Bob resubmits if rejected
```

**Contrast:** [Group Task](#group-task) (no assigned individual, all can see)

**See Also:** [Parent Task](#parent-task), [Approval Status](#approval-status)

---

### Parent Task
**Definition:** A group task that has been broken down into subtasks.

**Relationship:**
```
Parent Task (group-level)
├─ Subtask 1 (individual)
├─ Subtask 2 (individual)
└─ Subtask 3 (individual)
```

**Rules:**
- Parent = group task (visible to all group members)
- Subtasks = individual assignments (work breakdown)
- When parent completed → all subtasks marked completed
- If parent deleted → all subtasks deleted (cascade)

**Example:** "Q4 Campaign" = parent task, "Design mockups" = subtask

**Contrast:** [Subtask](#subtask)

**See Also:** [Task Breakdown](#task-breakdown)

---

### Unassigned Tasks / Approval Queue
**Definition:** Tasks suggested by staff that need owner approval before becoming real tasks.

**Workflow:**
```
Staff suggests: "We should update social media"
   ↓
Stored in: unassigned_tasks table (not real task yet)
   ↓
Owner sees in approval queue
   ↓
Owner reviews, then:
├─ "Good idea" → Creates real task in tasks table
└─ "Not priority" → Rejects, staff gets feedback
```

**Why use this?** Prevents scope creep, keeps owner informed of staff ideas

**Example:** Bob suggests task, Alice reviews, approves, it becomes real

**Contrast:** [Task](#task) (real task that definitely exists)

---

### Task Breakdown / Work Breakdown Structure
**Definition:** Dividing a large group task into smaller subtasks.

**Example:**
```
Large Task: "Website Redesign"
Breakdown:
├─ Subtask: "Design homepage" (assign to Alice)
├─ Subtask: "Build backend API" (assign to Bob)
├─ Subtask: "Test all flows" (assign to Carol)
└─ Subtask: "Deploy to production" (assign to Dave)
```

**Purpose:** 
- Divide work among team members
- Track progress of each piece
- Enable formal approvals

**In TMS:** Done via creating parent task + multiple subtasks

**Contrast:** [Single Task](#task)

---

## Approval & Feedback Terms

### Feedback
**Definition:** Text message provided by approver (leader) when rejecting subtask work.

**When Used:**
```
Bob submits subtask: "Design mockups" (state = completed, approval_status = pending)
   ↓
Alice reviews work
   ↓
Alice rejects with feedback: "Revise: Need darker colors, more whitespace"
   ↓
approval_status = 'rejected'
feedback = "Revise: Need darker colors, more whitespace"
   ↓
Bob sees feedback, fixes designs, resubmits
```

**Storage:** In database `tasks` table, `feedback` column

**Example:** "Approved - great work!" or "Rejected: Missing Q4 data analysis"

**See Also:** [Rejection](#rejection), [Approval](#approval)

---

### Approval / Approved
**Definition:** Leader's decision that submitted work is acceptable and complete.

**Process:**
```
Staff submits: approval_status = 'pending'
   ↓
Leader reviews
   ↓
Leader clicks "Approve"
   ↓
approval_status = 'approved'
feedback = NULL (no feedback needed)
```

**Result:** Work is marked complete, feedback loop ended

**Example:** Alice approves Bob's mockup design → "Design" task marked complete

**Only For:** Subtasks

**Contrast:** [Rejection](#rejection)

**See Also:** [Rejection](#rejection), [Approval Status](#approval-status)

---

### Rejection (of subtask)
**Definition:** Leader's decision that submitted work needs revision.

**Process:**
```
Staff submits: approval_status = 'pending'
   ↓
Leader reviews, sees issues
   ↓
Leader clicks "Reject" + provides feedback
   ↓
approval_status = 'rejected'
feedback = "[reason for rejection]"
```

**Result:** 
- Staff sees feedback
- Staff goes back to fix work (task state = processing)
- Staff resubmits (approval_status = pending again)

**Example:** Alice rejects Bob's mockup with feedback → Bob fixes and resubmits

**Not Permanent:** Staff can ask for clarification, make corrections, resubmit

**Contrast:** [Approval](#approval)

**See Also:** [Feedback](#feedback), [Resubmit](#resubmit)

---

### Resubmit / Resubmission
**Definition:** Submitting work again for approval after rejection and fixes.

**Workflow:**
```
1. Submit → pending
2. Reject → rejected (with feedback)
3. Fix work...
4. Resubmit → pending (again for review)
5. Approve → approved (done)
```

**Example:**
- Bob submits mockup → Alice rejects (feedback: "needs darker colors")
- Bob fixes mockup → Bob resubmits
- Alice reviews again → approves

**In TMS:** Resubmit = change `approval_status` from `rejected` back to `pending`

**See Also:** [Rejection](#rejection), [Feedback](#feedback)

---

## System & Technical Terms

### Keycloak
**Definition:** External authentication system that TMS uses for login & user management.

**What it does:**
- Stores user login credentials (password)
- Issues JWT tokens after successful login
- Manages Keycloak roles (tms-admin, tms-user, tms-operator)
- Handles password resets, account recovery
- Provides login portal

**What it doesn't do:**
- Doesn't manage group roles (that's TMS database)
- Doesn't store task data
- Doesn't handle task permissions

**Access:** http://192.168.21.129:8081/admin (admin portal)

**See Also:** [JWT Token](#jwt-token), [Authentication](#authentication)

---

### JWT Token
**Definition:** JSON Web Token - encrypted security credential proving user is logged in.

**What it contains:**
```
{
  "sub": "user-uuid-123",           // User ID
  "email": "john@example.com",      // Email
  "roles": ["tms-user"],             // Keycloak roles
  "exp": 1234567890                 // Expiration time
}
```

**How it works:**
1. User logs in to Keycloak
2. Keycloak issues JWT
3. Frontend stores JWT (localStorage/cookie)
4. Frontend sends JWT with each API request
5. Backend verifies token signature
6. Backend allows request if valid

**Expiry:** Tokens expire (usually 12 hours), then user must re-login

**See Also:** [Keycloak](#keycloak), [Authentication](#authentication)

---

### Authentication
**Definition:** Process of verifying "I am who I claim to be" (login).

**In TMS:**
1. User enters email + password
2. Keycloak verifies password correct
3. Keycloak issues JWT
4. User is "authenticated" (logged in)

**Contrast:** [Authorization](#authorization) (can I do X?)

**See Also:** [Keycloak](#keycloak), [JWT Token](#jwt-token)

---

### Authorization
**Definition:** Process of determining "Can this user perform this action?" (permissions).

**In TMS:**
1. User is authenticated (logged in)
2. User tries to create group task
3. System checks: "Is user in this group? Is user owner?"
4. Allow or deny the action

**Contrast:** [Authentication](#authentication) (are you who you claim?)

**See Also:** [Permission](#permission), [Group Role](#group-role)

---

### Role
**Definition:** A named set of permissions. Answers: "What can this user do?"

**TMS has:**
- **Keycloak Roles** (tms-admin, tms-user, tms-operator) → app access level
- **Group Roles** (owner, staff) → what they can do in each group

**Example:** Alice has:
- Keycloak: `tms-user` (can access TMS)
- Groups: `owner` in Marketing, `staff` in Sales (different powers in each)

**See Also:** [Keycloak Role](#keycloak-role), [Group Role](#group-role)

---

### Database (TMS Database)
**Definition:** PostgreSQL system that stores all TMS data (users, groups, tasks, etc.).

**Contains:**
- `users` table (email, name, linked to Keycloak)
- `groups` table (team names, owners)
- `group_members` table (who's in each group, what role)
- `tasks` table (personal, group, subtasks)
- `unassigned_tasks` table (approval queue)

**Does NOT contain:**
- Passwords (Keycloak stores those)
- Login history (Keycloak logs those)

**Managed By:** DevOps team, backed up automatically

**See Also:** [Keycloak](#keycloak)

---

## User Types

### Administrator (tms-admin)
**Definition:** Person with full system access.

**Keycloak Role:** `tms-admin`

**Can Do:**
- Manage users
- Access admin portal
- View all data
- Change system settings

**Example:** IT manager, system owner

---

### User / Employee (tms-user)
**Definition:** Regular person using TMS for actual work.

**Keycloak Role:** `tms-user`

**Can Do:**
- Create personal tasks
- Join groups
- Work on assigned group tasks
- See group members & tasks

**Example:** Employee, customer, contributor

---

### Operator / Support (tms-operator)
**Definition:** Person who monitors system health & supports users.

**Keycloak Role:** `tms-operator`

**Can Do:**
- View system logs
- Reset user passwords
- Check system status
- Troubleshoot issues

**Example:** Support team, DevOps engineer, SRE

---

## Business & Workflow Terms

### Group Member / Team Member
**Definition:** A user who belongs to a group.

**Properties:**
- Has a role in that group (owner or staff)
- Can see group tasks
- Can see group members list
- Can work on assigned tasks

**Example:** Alice is member of "Marketing" group → can see Marketing tasks

**See Also:** [Group](#group), [Owner](#owner), [Staff](#staff)

---

### Leader / Group Leader
**Definition:** The owner of a group (same as [Owner](#owner)).

**Alternate Name:** "Owner" and "Leader" are used interchangeably

**Responsibility:** Lead team's work, assign tasks, approve completion

**Example:** Alice is leader of Marketing → creates tasks, assigns to Bob/Carol, approves their work

---

### Assignee / Assigned
**Definition:** The person a task is assigned to.

**In TMS:**
- **Group tasks:** Not pre-assigned (anyone in group can work on)
- **Subtasks:** Always assigned to one person (explicit assignment)

**Example:**
- Bob is assignee of "Design mockups" subtask
- Bob works on it, Bob submits for approval

**See Also:** [Subtask](#subtask)

---

### Scope / Scope Creep
**Definition:** Definition of what work is included (scope) + unplanned additions (creep).

**In TMS:**
```
Original scope: "Design mockups for Q4 campaign"
Creep: "Oh, also make social media version"
Creep: "And email template version too"
Creep: "And PDF version"

Result: Original task expands beyond planned work
```

**How TMS Helps:** 
- Owner controls scope (defines subtasks)
- Staff can suggest additions (unassigned_tasks for approval)
- Prevents secret scope creep mid-project

**Related Concept:** [Task Breakdown](#task-breakdown)

---

## Common Abbreviations

| Abbreviation | Meaning | Example |
|---|---|---|
| **JWT** | JSON Web Token | Token sent with API requests |
| **FK** | Foreign Key | Database constraint |
| **UUID** | Unique Identifier | Task ID: 9c4d5e1a-2f3b-4c6d |
| **DB** | Database | TMS DB stores tasks |
| **API** | Application Programming Interface | Backend endpoints |
| **ETA** | Estimated Time of Arrival | When task will complete |
| **RBAC** | Role-Based Access Control | Keycloak handles this |
| **OAuth2** | Authentication protocol | What Keycloak uses |

---

**Last Updated:** 2026-04-12  
**Status:** Canonical Reference  
**See Also:** [FAQ Documents](../../learning/faq/) | [Architecture Decisions](../decisions/)
