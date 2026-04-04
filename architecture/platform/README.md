---
title: Task Management System – Architecture Overview
doc-type: Architecture Overview
status: Active
last-updated: 2026-04-03
---

# Task Management System – Architecture Overview

This document explains the **minimum architecture** needed for the dev team to build and maintain the Task Management System (TMS).

It focuses on:
- Kanban tasks (**Todo → Processing → Done**)
- Group tasks with Parent Task and Sub-task hierarchy
- Performance tracking and approvals
- Realtime chat, notifications
- Excel import

For the exact task-domain state machine, assignment rules, deadline validation, KPI logic, notification routing, and concurrency rules, see [TMS Task Domain Spec](./TMS-Task-Domain-Spec.md).

---

# 1. System Overview

TMS is a web-based system to create, assign, and track tasks for individuals and teams with realtime collaboration.

## Main Components

- **Frontend (Client):** Next.js web app for end users (personal + team work)
- **Frontend (Admin):** Angular web app for system administration
- **Backend:** NestJS API (REST) + Socket.IO gateway (realtime)
- **Database:** PostgreSQL (Supabase) for persistent data
- **Redis:** caching + realtime presence helpers + queue backend
- **Queue:** BullMQ for background jobs (notifications, Excel import, performance aggregation)
- **Storage:** object storage for uploads (Excel files, attachments) (e.g., Supabase Storage or S3)

---

# 2. High-Level Architecture

## Component Interaction (Simple)

```
						(HTTPS)                         (WSS)
[Next.js Client] --------------------> [NestJS API]
			|                                   |  \
			|                                   |   \--> [Socket.IO Gateway]
			|                                   |             |
			|                                   |             v
[Angular Admin] ----------------------> (same backend)  (Broadcast to rooms)

												 |\
												 | \--> [Redis] (cache/session/presence)
												 |
												 | ----> [PostgreSQL (Supabase)]
												 |
												 \ ----> [BullMQ Queue] ---> [Workers]
																					 |             |
																					 |             \--> Notifications
																					 \-----------------> Excel import processing

Uploads (Excel / attachments) ---> [Object Storage]
```

Notes:
- REST APIs are used for CRUD and queries.
- Socket.IO is used for Kanban realtime updates + chat.
- BullMQ workers run separately from the API to keep requests fast.

---

# 3. Key Flows (Very Important)

The following flows show the main paths using the format:

**User → API → DB → Response**

## 3.1 Task Creation Flow

- **User → API:** Create task request (HTTP) (e.g. `POST /tasks`) with `taskType`, `title`, optional `groupId`, optional `assigneeIds`, optional `deadline`
- **API → DB:** validate input; create Individual Task with `executionStatus = Todo`, or create Parent Task + Sub-tasks for a Group Task
- **DB → API:** return created Task + assignments
- **API → Response:** return `201` + Task payload; emit realtime events to the relevant room; enqueue notification jobs if needed

## 3.2 Task Assignment Flow (Leader → Staff)

- **User (Leader) → API:** Assign task request (HTTP) (e.g. `POST /tasks/{taskId}/assign`) with `assigneeIds[]`
- **API → DB:** verify Leader permission in the task’s group; add Sub-tasks for new assignees or update Sub-task ownership on re-assign
- **DB → API:** return updated assignments
- **API → Response:** return `200` + updated task/assignees; enqueue notification jobs; emit realtime events (e.g. `task:assigned`, `task:updated`) to the group room

## 3.3 Realtime Update Flow (Drag & Drop Kanban)

- **User → API:** Socket.IO event (e.g. `task:move`) with `{ taskId, toExecutionStatus, toOrderIndex }`
- **API → DB:** validate permission + validate transition (see the task-domain spec); update Sub-task status/order in PostgreSQL
- **DB → API:** return updated task state
- **API → Response:** Socket.IO broadcast (e.g. `task:updated`) to all clients in the task’s group room; ack to sender

(Realtime chat is the same pattern: `message:send` → insert Message → broadcast `message:new`.)

---

# 4. Data Model (High-level Only)

## Entities

- **User**: account, profile, system role
- **Group**: team/workspace owned by a Leader
- **Member**: links User ↔ Group and stores the group role (Leader/Staff)
- **Task**: Individual Task or Parent Task
- **Sub-task**: task owned by a single assignee inside a group task
- **Message**: chat message in a group (or task chat, if enabled)
- **Notification**: in-app notification for a user (assignment, mentions, due soon, import result)

## Relationships

- **Group 1 → N Member** (a group has many members)
- **User 1 → N Member** (a user can join many groups)
- **Group 1 → N Task** (group tasks + parent tasks)
- **User 1 → N Task** (personal tasks)
- **Task 1 → N Sub-task** (group task hierarchy)
- **Group 1 → N Message**; **User 1 → N Message**
- **User 1 → N Notification**

---

# 5. Roles & Permissions (RBAC)

Keep this simple and enforce it in the backend (guards/policies).

## Admin

Can:
- Manage users and groups (create/disable, force role changes)
- View and edit any group/task if required for support
- Access system-wide analytics

Cannot:
- (No functional restrictions; admin is system-level)

## Leader (per Group)

Can:
- Create/edit/delete tasks within their group
- Assign tasks to Staff (one or many assignees)
- Invite/remove Staff from the group
- View group performance tracking
- Import tasks via Excel for their group

Cannot:
- Manually edit Parent Task state outside the domain rules

## Staff (per Group)

Can:
- View tasks in the group
- Update **ACTIVE sub-tasks assigned to them** (status changes, comments/chat)
- Participate in realtime chat

Cannot:
- Assign tasks to other users (unless explicitly allowed)
- Modify tasks they are not assigned to
- Manage group membership or group settings

## Individual User

Can:
- Create/edit/delete their **personal tasks**
- Use Kanban workflow for personal tasks

Cannot:
- Access group tasks unless they are a member
- Use admin functions

---

# 6. Business Rules (Important)

These rules are enforced in the backend and should be mirrored in the UI.

- **Task types:** Individual Task has only `executionStatus`; Group Task uses Parent Task + Sub-task.
- **Status progression:** Sub-tasks cannot skip Processing. Individual Tasks use **Todo → Processing → Done**.
- **Review flow:** Sub-task transitions to Done set `reviewStatus = Pending`; Leader approve/reject is separate.
- **Deadlines:** if a deadline is set or updated, it must satisfy the BRD deadline rule and must not conflict with the Parent/Sub-task tree.
- **Staff scope:** Staff cannot modify tasks they are not assigned to, and cannot touch OUT_OF_GROUP sub-tasks.
- **Assignment authority:** only Leader (or Admin) can assign/unassign other users.
- **Excel import:** imported tasks are created in Todo; large imports must run via queue (no long API requests).

See the [Task Domain Spec](./TMS-Task-Domain-Spec.md) for exact transition and validation rules.

---

# 7. Technology Decisions (Why)

- **Why Redis:** fast shared cache and shared state (sessions/presence), and it is the backend for BullMQ.
- **Why Queue (BullMQ):** move slow work (Excel import, notifications, performance aggregation) off the request path with retries.
- **Why WebSocket (Socket.IO):** realtime Kanban + chat updates without polling, so collaboration feels instant.

