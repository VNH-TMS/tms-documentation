---
title: TMS Task Domain Specification
doc-type: Architecture / Domain Spec
author: TMS Architecture Team
status: Active
version: 1.0
last-updated: 2026-04-04
classification: Internal – Platform / Architecture
---

# 1. Purpose

This document is the canonical technical specification for the TMS task domain.

It defines the implementation rules for:
- Individual Task
- Group Task
- Parent Task
- Sub-task
- State transitions
- Assignment changes
- Deadline validation
- KPI calculation
- Notification routing
- Concurrency and consistency

This document is the technical source of truth for dev implementation.

---

# 2. Domain Model

## 2.1 Task Types

- **Individual Task**: personal task, no sub-task, no review, no approval, no assignment status.
- **Group Task**: task created for a group, represented by 1 Parent Task and 1..N Sub-task rows.
- **Parent Task**: aggregate task for a group task; state is auto-computed from active sub-tasks and later approved by Leader.
- **Sub-task**: task owned by one assignee inside a group task.

## 2.2 Canonical Enums

- **Execution Status**: `Todo`, `Processing`, `Done`
- **Review Status**: `None`, `Pending`, `Approved`, `Rejected`
- **Assignment Status**: `ACTIVE`, `OUT_OF_GROUP`
- **Approval Status**: `Pending`, `Approved`
- **Task Type**: `INDIVIDUAL`, `PARENT`, `SUB_TASK`

Rules:
- Do not use free text for states.
- Do not add extra hidden states.
- State changes must follow the transition tables below.

---

# 3. State Machine Rules

## 3.1 Sub-task Execution Status

| From | To | Allowed By | Condition |
|------|----|------------|-----------|
| Todo | Processing | Assignee | Assignee starts work |
| Processing | Done | Assignee | Assignee finishes work |
| Done | Processing | Leader | Leader rejects this sub-task |

Invalid transitions:
- Todo → Done
- Processing → Todo
- Done → Todo
- Done → Processing without Leader reject

When a Sub-task transitions to `Done`:
- `reviewStatus` must be set to `Pending`

## 3.2 Sub-task Review Status

| From | To | Allowed By | Condition |
|------|----|------------|-----------|
| None | Pending | System | Sub-task transitions to `Done` |
| Pending | Approved | Leader | Leader approves the sub-task |
| Pending | Rejected | Leader | Leader rejects the sub-task |
| Rejected | Pending | System | Sub-task is reworked and transitions to `Done` again |
| Approved | Pending | Not allowed | Reject must be explicit and valid |

Rules:
- `reviewStatus` applies only to Sub-task.
- `reviewStatus = Rejected` means the last review failed.
- A Sub-task is only considered truly complete when:
  - `executionStatus = Done`
  - `reviewStatus = Approved`
  - `assignmentStatus = ACTIVE`

## 3.3 Parent Task

Parent Task is never updated manually.
Its status is recomputed from active sub-tasks.

| From | To | Computed By | Condition |
|------|----|-------------|-----------|
| Todo | Processing | System | At least 1 ACTIVE sub-task leaves `Todo` |
| Processing | Done | System | All ACTIVE sub-tasks satisfy completion rule |
| Done | Processing | Leader | Leader rejects Parent Task |

Parent completion rule:
- Active set = Sub-tasks where `assignmentStatus = ACTIVE`
- Parent Task becomes `Done` only when every ACTIVE sub-task is complete.
- Parent Task approval remains `Pending` until Leader approves.

Invalid transitions:
- Todo → Done
- Done → Todo
- Manual update of Parent Task status

## 3.4 Parent Approval Status

| From | To | Allowed By | Condition |
|------|----|------------|-----------|
| Pending | Approved | Leader | Parent Task is already `Done` |
| Approved | Pending | Leader | Valid reject exists for at least 1 sub-task |

Invalid transitions:
- Approved → Pending without a valid reject
- Pending → Approved when Parent Task is not `Done`

## 3.5 Reject Flow

When Leader rejects a Parent Task:
- Parent Task moves `Done → Processing`
- `approvalStatus` becomes `Pending`
- Only the explicitly rejected Sub-tasks move `Done → Processing`
- Only the rejected Sub-tasks get `reviewStatus = Rejected`
- Non-rejected Sub-tasks keep their current state

Multiple rejects are allowed if each rejected Sub-task is explicitly identified.

---

# 4. Assignment Logic

## 4.1 Add Assignee

When a new assignee is added to a group task:
- Create a new Sub-task row
- Set:
  - `executionStatus = Todo`
  - `reviewStatus = None`
  - `assignmentStatus = ACTIVE`
- Do not reset unrelated Sub-tasks
- Do not reset the Parent Task globally

## 4.2 Remove Assignee

When an assignee is removed from the group:
- Do not delete the Sub-task row
- Set `assignmentStatus = OUT_OF_GROUP`
- The Sub-task becomes hidden from that user
- The Sub-task cannot be updated anymore
- The Sub-task does not count for Parent completion or KPI

## 4.3 Re-assign Sub-task

When a Sub-task is reassigned to a new user:
- Update the assignee to the new user
- Reset the Sub-task to:
  - `executionStatus = Todo`
  - `reviewStatus = None`
  - `assignmentStatus = ACTIVE`
- The old user loses access immediately
- The Parent Task is recomputed only from ACTIVE sub-tasks

## 4.4 Orphan Prevention

A Sub-task must always satisfy one of these conditions:
- assigned to a valid user and `assignmentStatus = ACTIVE`
- or `assignmentStatus = OUT_OF_GROUP`

A Sub-task without an assignee and without `OUT_OF_GROUP` is invalid.

---

# 5. Deadline Validation

## 5.1 Validation Rule

The deadline rule is:

$$
ParentDeadline \ge max(SubTaskDeadline) + 30\ minutes
$$

If the rule is not satisfied, the request must be rejected.

## 5.2 Enforcement Points

The same validation must run at:
- API request validation
- Service layer before database write
- Excel import validation

## 5.3 Update Conflict Handling

If deadlines are edited concurrently:
- Re-read Parent Task and its ACTIVE Sub-tasks inside a transaction
- Recompute the max Sub-task deadline
- Reject the update if the rule fails after recompute

## 5.4 Late Definition

- A Sub-task is late if `executionStatus = Done` after its deadline.
- A Parent Task is late if it is not `Approved` before `ParentDeadline`.

---

# 6. KPI Logic

## 6.1 What Counts

KPI counts only:
- Individual Task
- Sub-task with `assignmentStatus = ACTIVE`

KPI does not count Parent Task directly.

## 6.2 Completion Rule

A counted unit is completed only when:
- `executionStatus = Done`
- `reviewStatus = Approved`
- `assignmentStatus = ACTIVE`

## 6.3 Reject Reset Rule

If a task is rejected:
- KPI time must be reset from the latest `Done` timestamp after rework
- The earlier rejected `Done` timestamp must not be used as completion time

## 6.4 KPI Metrics

Per user and per group reporting should support:
- completion rate
- late count
- average completion time
- overdue count at report time

## 6.5 Parent Task KPI

Parent Task can be used for group-level reporting only.
It must not be counted as a direct KPI item.

---

# 7. Notification Rules

## 7.1 Channel Rules

- **Email** and **in-app notification** are separate systems.
- All listed actions must send both channels unless noted otherwise.
- Chat messages are in-app only.
- @mention sends both email and in-app.

## 7.2 Trigger Matrix

| Trigger | Email | In-app | Recipient Scope |
|---------|-------|--------|------------------|
| Create | Yes | Yes | Leader + affected users |
| Update | Yes | Yes | Leader + affected users |
| Delete | Yes | Yes | Leader + affected users |
| Assign | Yes | Yes | Old assignee + new assignee + Leader |
| Unassign | Yes | Yes | Affected assignee + Leader |
| Approve | Yes | Yes | Leader + related users |
| Reject | Yes | Yes | Leader + rejected assignee(s) |
| Update sub-task | Yes | Yes | Leader + assignee(s) involved |
| @mention | Yes | Yes | Mentioned user |
| Chat | No | Yes | Group members only |

## 7.3 Delivery Scope

- Leader receives all group notifications.
- Staff receives notifications only when:
  - the task/sub-task is related to them, or
  - they are mentioned.
- Staff must not receive notifications for unrelated activity from other staff.

---

# 8. Concurrency & Consistency

## 8.1 Optimistic Locking

Every mutable task record must have a `version` field.

Rule:
- If the incoming version does not match the stored version, reject the update.
- Use HTTP 409 or a domain conflict error.

## 8.2 Transaction Boundary

All task-tree changes must run in a single transaction:
- status updates
- review updates
- assignment changes
- parent recompute
- notification enqueue metadata

## 8.3 Parent Consistency

Parent Task state is stored, but it must be recomputed after every sub-task change.
Do not allow manual drift between child state and parent state.

## 8.4 Lock Strategy

Use one of these strategies consistently:
- optimistic locking with version fields, or
- transaction row locks on the task tree

Do not mix ad hoc partial updates.

---

# 9. Pseudocode Reference

## 9.1 updateSubTaskStatus()

```text
if subTask.assignmentStatus != ACTIVE: reject
if currentVersion != payload.version: reject
if payload.nextStatus == Processing and currentStatus == Todo: allow
if payload.nextStatus == Done and currentStatus == Processing: allow
if payload.nextStatus == Done:
  set reviewStatus = Pending
recompute parent in same transaction
```

## 9.2 approveSubTask()

```text
if subTask.executionStatus != Done: reject
if subTask.reviewStatus != Pending: reject
set reviewStatus = Approved
recompute parent in same transaction
```

## 9.3 rejectParentTask()

```text
if parent.status != Done: reject
if parent.approvalStatus != Approved: reject
mark selected subTask(s) as Rejected
move selected subTask(s) to Processing
set parent.status = Processing
set parent.approvalStatus = Pending
recompute parent in same transaction
```

## 9.4 calculateParentStatus()

```text
activeSubTasks = subTasks where assignmentStatus == ACTIVE
if activeSubTasks is empty:
  parent.status = Done
else if any activeSubTask.executionStatus == Processing:
  parent.status = Processing
else if any activeSubTask.reviewStatus == Rejected:
  parent.status = Processing
else if all activeSubTasks are Done + Approved:
  parent.status = Done
else:
  parent.status = Todo
```

---

# 10. Edge Cases

- All sub-tasks are `OUT_OF_GROUP`
- A sub-task is rejected multiple times
- Re-assignment happens while the sub-task is `Processing` or `Done`
- Parent deadline update conflicts with sub-task deadlines
- Import contains a mix of valid and invalid rows
- Concurrent update causes version mismatch
- Parent approval is pending while all sub-tasks are already complete
- Multiple rejected sub-tasks in one review action

---

# 11. Implementation Notes

- Use explicit enum types in the database and shared types package.
- Keep Parent Task status recomputation inside the same transaction as child updates.
- Never let UI state be the source of truth for task transitions.
- Emit events only after the transaction commits successfully.

---

**Document Version:** 1.0
**Last Updated:** April 4, 2026
**Status:** Active
