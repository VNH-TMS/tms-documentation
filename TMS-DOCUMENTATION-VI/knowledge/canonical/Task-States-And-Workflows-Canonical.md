---
title: TMS Task States & Workflows - Canonical Reference
doc-type: Knowledge / Canonical
author: TMS Architecture Team
status: Active
version: 1.0
last-updated: 2026-04-12
classification: Internal – Knowledge Reference
---

# 🔄 TMS Task States & Workflows - Canonical Reference

**This is the source of truth for task state transitions and workflows.**

Use this when:
- Confused about task status (what does "processing" mean?)
- Checking if state transition is allowed  
- Understanding workflow differences between task types
- Designing new task-related features

---

## Overview: Three Task Types, Three Workflows

```
PERSONAL TASK (User-Owned)
├─ Workflow: Simple (user decides)
├─ States: todo → processing → completed
└─ No approval needed

GROUP TASK (Team-Owned by Leader)
├─ Workflow: Simple (leader coordinates)
├─ States: todo → processing → completed
└─ No approval needed (unless has subtasks)

SUBTASK (Individual Breakdown)
├─ Workflow: Formal (requires approval)
├─ States + Approvals: todo/processing → pending approval → approved/rejected
└─ Approval required (leader reviews submitted work)
```

---

## The Three Task States

### State: `todo`

**Meaning:** Task has not been started yet.

**What it means for each task type:**

**Personal Task:**
```
"Grocery shopping"
State: todo
├─ Not started
├─ Alice hasn't begun
└─ Waiting for action
```

**Group Task:**
```
"Q4 Campaign design"
State: todo
├─ Assigned to group
├─ Not started by team
├─ Waiting for someone to start
```

**Subtask:**
```
"Design mockups" (part of Q4 Campaign)
State: todo
├─ Assigned to Bob
├─ Bob hasn't started yet
├─ All parties aware of this item
└─ Waiting for Bob to begin
```

**Transitions:**
- `todo` → `processing` ✅ (someone starts work)
- `todo` → `completed` ❌ (can't skip processing)
- `todo` → `rejected` ❌ (rejection is only for subtasks with approval)

---

### State: `processing`

**Meaning:** Work is actively in progress.

**What it means for each task type:**

**Personal Task:**
```
"Grocery shopping"
State: processing
├─ Alice started the work
├─ Alice is actively shopping
└─ Not yet finished
```

**Group Task:**
```
"Q4 Campaign design"
State: processing
├─ Team is actively working
├─ Mockups being created, discussed
└─ Not yet delivered
```

**Subtask:**
```
"Design mockups" (part of Q4 Campaign)
State: processing
├─ Bob is actively designing
├─ Bob may be mid-work
└─ Not yet submitted for approval
```

**Transitions:**
- `processing` → `todo` ✅ (revert back if needed)
- `processing` → `completed` ✅ (mark done)
- `processing` → `processing` ✅ (no-op, stays processing)

**Important:** For subtasks, you must move to `processing` BEFORE submitting for approval.


---

### State: `completed`

**Meaning:** Work is finished, no more changes needed.

**What it means for each task type:**

**Personal Task:**
```
"Grocery shopping"
State: completed
├─ Alice finished shopping
├─ Task is done
└─ No further action needed
```

**Group Task:**
```
"Q4 Campaign design"
State: completed
├─ Team finished the work
├─ Delivered to stakeholders
└─ Project closed
```

**Subtask:**
```
"Design mockups" (part of Q4 Campaign)
State: completed
├─ Bob's work is approved and done
├─ Leader accepted the work
└─ Ready for next person to use
```

**Important for Subtasks:** Completion requires approval first.

**Transitions:**
- `completed` → `processing` ❌ **LOCKED** (can't undo)
- `completed` → `todo` ❌ **LOCKED** (can't restart)
- Once `completed`, state is read-only

**Exception:** Group owner can revert `completed` back to `processing` (for group tasks only)

---

## Approval Status (Subtasks Only)

### Overview

**Approval Status:** Controls whether a submitted subtask is accepted or needs revision.

```
APPROVAL WORKFLOW (Subtask Only):

Bob works on subtask
   ↓
Bob marks state = processing (work in progress)
   ↓
Bob marks state = completed (work done, ready for review)
   ↓
Simultaneously: Bob submits for approval
   → approval_status = 'pending' (waiting for Alice's decision)
   ↓
Alice (leader) reviews
   ├─ "Looks good" → approval_status = 'approved' (accepted)
   │                  Task complete, done
   └─ "Needs revision" → approval_status = 'rejected' (not accepted)
                          + feedback = "Revise colors to darker"
                          ↓
                          Bob goes back to work
                          Bob marks state = processing (working on fixes)
                          Bob fixes and resubmits
                          Bob marks state = completed again
                          approval_status = 'pending' (re-evaluation)
                          ↓
                          Alice reviews again...
```

---

### Approval Status: `pending`

**Meaning:** Subtask submitted for leader review, waiting for decision.

**When it happens:**
```
1. Bob finishes work on subtask
2. Bob changes state: todo or processing → (submits for review)
3. System sets: approval_status = 'pending'
4. Leader (Alice) notified: "Bob's work needs your review"
```

**What happens during pending:**
- Bob can't change the work (state is locked to completed)
- Alice can review the work
- Alice will approve or reject (next step)

**Transitions:**
- `pending` → `approved` ✅ (leader says yes)
- `pending` → `rejected` ✅ (leader says needs revision)
- Stays `pending` while awaiting review

**Duration:** Until leader reviews (usually within 1-3 days)

---

### Approval Status: `approved`

**Meaning:** Leader reviewed and accepted the work. Subtask is complete.

**When it happens:**
```
Alice reviews Bob's mockup
   ↓
Alice clicks "Approve"
   ↓
approval_status = 'approved'
feedback = NULL (no message needed)
   ↓
Bob sees: "Approved! Great work."
```

**What happens after approval:**
- Subtask is officially complete
- State = `completed` (read-only)
- Approval_status = `approved` (read-only)
- Bob's work considered done
- Group can move on to next item

**Transitions:**
- `approved` → ❌ (locked, can't change)

**Duration:** Final state, task done

---

### Approval Status: `rejected`

**Meaning:** Leader reviewed and found issues. Work needs revision.

**When it happens:**
```
Alice reviews Bob's mockup
   ↓
Alice sees: "Colors too light, spacing off"
   ↓
Alice clicks "Reject"
Alice adds feedback: "Use darker palette. Increase line spacing."
   ↓
approval_status = 'rejected'
feedback = "Use darker palette. Increase line spacing."
   ↓
Bob sees rejection + feedback
```

**What happens after rejection:**
- Bob's work is NOT accepted yet
- Bob must fix the issues identified
- Bob returns to work mode (state can go back to `processing`)
- Bob makes fixes based on feedback
- Bob resubmits (approval_status = `pending` again)

**Transitions:**
- `rejected` → `pending` ✅ (Bob resubmits after fixes)

**Duration:** Temporary state, waiting for fixes

---

## Complete State Diagrams

### Personal Task Workflow

```
      CREATE
        │
        ▼
    [todo] ──────────────┐
      │                  │
      │ start            │
      │                  │ revert
      ▼                  │
  [processing] ──────────┘
      │
      │ finish
      │
      ▼
  [completed]
      │
      └──→ LOCKED (can't change)
```

**Rules:**
- User controls transitions
- Can go back from processing to todo
- Once completed, locked forever

---

### Group Task Workflow

```
      CREATE
        │
        ▼
    [todo] ◄──────────────┐
      │                   │
      │ start             │
      │                   │ revert (only leader)
      ▼                   │
  [processing] ───────────┘
      │
      │ finish
      │
      ▼
  [completed]
      │
      └──→ LOCKED (can't change)
```

**Rules:**
- Leader or assigned staff can transition
- Anyone can mark as processing
- Only leader can revert from completed back to processing
- Once completed, locked for staff (only leader can revert)

---

### Subtask Workflow (With Approval)

```
      CREATE
        │
        ▼
    [todo] ◄──────────────┐
      │                   │
      │ start             │ fix (after rejection)
      │                   │
      ▼                   │
  [processing]            │
      │                   │
      │ done, submit      │
      │                   │
      ▼                   │
  [completed]             │
      │                   │
      ├─→ approval_status = 'pending'
      │
      ▼ (leader reviews)
      │
      ├─→ APPROVED
      │   ├─ [completed] + 'approved'
      │   └─ LOCKED (task complete)
      │
      └─→ REJECTED
          ├─ feedback provided
          ├─ approval_status = 'rejected'
          └─ go back to [todo/processing] for fixes
             └─→ Bob resubmits → approval_status = 'pending' again
```

**Rules:**
- Assigned person works on it
- Submits for leader approval
- Leader approves or rejects
- If rejected, return to processing, fix, resubmit

---

## Who Can Change State?

### Personal Task
```
State changes allowed for: OWNER ONLY

todo → processing: Owner can do this
processing → todo: Owner can do this
processing → completed: Owner can do this
completed → anything: LOCKED FOR EVERYONE
```

**Example:**
- Alice's personal task "Buy groceries"
- Only Alice can change states
- Bob can't see it, can't change anything

---

### Group Task

```
State changes allowed for: LEADER + ASSIGNED STAFF

todo → processing: 
  ├─ Leader can do
  ├─ Assigned staff can do
  └─ Non-assigned staff: NO

processing → todo:
  ├─ Leader can do
  ├─ Assigned staff can do
  └─ Leader can force revert: YES

processing → completed:
  ├─ Leader can do
  ├─ Assigned staff can do
  └─ If subtasks need approval: staff can only mark completed, not approved

completed → anything:
  ├─ LOCKED for staff
  └─ Leader can revert to processing if needed
```

**Example:**
- Group task "Q4 Campaign" assigned to Bob
- Bob can change it: todo → processing → completed
- Alice (leader) can also change states
- Carol (non-assigned group member) can't change, only view

---

### Subtask

```
State changes by assigned person:
├─ todo → processing: Assigned person can
├─ processing → completed: Assigned person can
├─ completed + submit for approval: approval_status = 'pending'
└─ completed (after rejection): Go back to processing for fixes

Approval changes by leader:
├─ pending → approved: Leader can
└─ pending → rejected: Leader can (+ provide feedback)
```

**Example:**
- Subtask "Design mockups" assigned to Bob
- Bob: todo → processing → completed (does the work)
- Bob submits for approval → approval_status = 'pending'
- Alice reviews:
  - Approves → completed + approved (done)
  - Rejects → rejected + feedback (Bob must fix)
- Bob resubmits → pending again (cycle repeats if more fixes needed)

---

## Edge Cases & Special Rules

### Q: Can a task be deleted after starting?
**A:** Soft delete yes (moved to trash), hard delete depends on user role.

```
Personal: Owner can soft-delete at any time
Group: Leader can soft-delete at any time
Subtask: Leader can soft-delete

Deleted tasks:
├─ Marked as deleted_at = NOW()
├─ Move to deleted_at IS NOT NULL view
└─ Can be undeleted by leader
```

---

### Q: What if someone changes task while approval is pending?
**A:** Depends on state vs approval_status.

```
Scenario 1: Change state while pending approval
├─ Task state = completed
├─ approval_status = pending (Alice reviewing)
├─ Bob tries: Mark as processing again
└─ Result: CONFLICT - can't change, locked until approval done

Scenario 2: Add comment/feedback while pending
├─ Alice can add feedback while reviewing (pending)
├─ Bob sees feedback progressively
└─ Doesn't work yet - TMS doesn't track comments
```

---

### Q: Can a group task auto-complete when all subtasks are approved?
**A:** Depends on implementation, TMS design doesn't require this.

```
Option 1: Auto-complete (recommended)
├─ When all subtasks = 'approved'
├─ System auto-sets: group_task.state = 'completed'
└─ Less manual work for leader

Option 2: Manual approval
├─ Group task independent of subtasks
├─ Leader must explicitly mark group task completed
└─ More control for leader
```

**Current TMS:** Manual (leader decides group task complete)

---

### Q: If parent task is completed, what happens to subtasks?
**A:** All subtasks auto-completed (cascade).

```
Scenario: Alice marks Q4 Campaign = completed

Before:
├─ Q4 Campaign: completed
├─ Design mockups: completed (approved)
├─ Write copy: processing (pending approval)
└─ Schedule review: todo

After Alice marks Q4 = completed:
├─ Q4 Campaign: completed
├─ Design mockups: completed (auto)
├─ Write copy: completed (auto) ← was still processing!
└─ Schedule review: completed (auto) ← was todo!

Effect: All child subtasks force-completed
```

**Rationale:** Parent complete = all work done, no half-done subtasks

---

### Q: Can you go from `todo` directly to `completed` (skip processing)?
**A:** No, TMS enforces processing as intermediate step.

```
WRONG:
todo → completed ❌ NOT ALLOWED

RIGHT:
todo → processing → completed ✅

Why: 
├─ Processing shows work has started
├─ Prevents accidental instant-complete
├─ Audit trail shows work was done
└─ For approval workflows, capturing intermediate state is important
```

---

## Common Mistakes & How to Fix

### Mistake 1: Task stuck in "todo" forever
**Problem:** Task never gets marked as processing.

**Fix:**
```
Check: Is task assigned to someone?
  ├─ Personal: Owner not started work? Contact owner
  ├─ Group: Staff not starting? Check assignment
  └─ Subtask: Assigned person not starting? Send reminder

Alternative: Leader can force-mark as processing
```

---

### Mistake 2: Subtask pending approval forever
**Problem:** Leader hasn't reviewed submitted work.

**Fix:**
```
1. Leader checks pending approvals queue
2. Estimates time for review
3. If overdue: Send reminder notification
4. If lost in queue: Re-notify leader
5. If leader unavailable: Escalate to another owner
```

---

### Mistake 3: Person tries to change completed task
**Problem:** "I need to modify this but it's locked."

**Solution:**
```
For personal task:
└─ Owner must accept, can revert self

For group task:
├─ Staff: Ask leader to revert to processing
├─ Leader: Click "Revert to processing", reopen task

For subtask:
├─ If approved: Leader must revert to processing first
├─ Then assigned person can modify
```

---

## State Transition Rules (Summary Table)

| From | To | Personal | Group | Subtask |
|---|---|---|---|---|
| todo | processing | ✅ | ✅ | ✅ |
| todo | completed | ❌ | ❌ | ❌ |
| todo | todo | ✅ | ✅ | ✅ |
| processing | todo | ✅ | ✅ | ✅ |
| processing | completed | ✅ | ✅ | ✅ |
| processing | processing | ✅ | ✅ | ✅ |
| completed | processing | ❌ | ✅* | ❌* |
| completed | todo | ❌ | ❌ | ❌ |

*Subtask: Only leader can revert
*Group: Only leader can revert

---

**Last Updated:** 2026-04-12  
**Status:** Canonical Reference  
**See Also:** [Task Management FAQ](../../learning/faq/Task-Management-FAQ.md) | [TMS Glossary](./TMS-Glossary-Canonical.md) | [ADR-003: Task Contexts](../decisions/ADR-003-Task-Contexts.md)
