---
title: Task Management System – Big Picture Architecture
doc-type: Architecture Overview
author: TMS Architecture Team
status: Active
version: 1.0
last-updated: 2026-04-03
classification: Internal – Platform / Architecture
---

# 1. Purpose

This document provides a **10,000-foot, end-to-end architectural overview** of the Task Management System (TMS).

Its purpose is to:
- Help **new engineers** quickly understand how TMS fits together
- Give **Architects and Tech Leads** a shared mental model of the system
- Enable **Ops and Security teams** to identify trust boundaries and data flows
- Serve as a **north-star reference** when evolving or refactoring

> This document intentionally avoids low-level implementation details. Those are covered in referenced architecture, development, and operations documents.

---

# 2. Scope

In scope:
- System layers and component responsibilities
- Major components and their interactions
- High-level data and control flows
- User roles and access patterns
- Real-time synchronization architecture
- Async job processing

Out of scope:
- Code-level implementation details
- Environment-specific configurations
- Database schema details
- Low-level configuration files

---

# 3. Platform Design Principles

The TMS is built on the following core principles:

- **User-Centric Real-time Collaboration** – Instant updates across all participants
- **Reliable Async Processing** – Background jobs are resilient and auditable
- **Clear Role-Based Boundaries** – Admin, Leader, Staff, Individual User roles with explicit permissions
- **Data-Driven Insights** – Analytics and reporting for performance tracking
- **Fail-Safe Operations** – Graceful degradation when real-time fails
- **Auditability & Traceability** – All changes logged for accountability

---

# 4. High-Level System Layers

TMS is composed of five logical layers:

## 4.1 User Access Layer

**Actors:**
- Teams and individual users
- Administrators and platform managers
- External integrations (webhooks, API clients)

**Access channels:**
- Web browser (Next.js client application)
- Admin portal (Angular dashboard)
- Mobile browser (responsive web)
- Real-time WebSocket (Socket.IO)

**Key characteristics:**
- Multiple client types with different UI/UX
- Real-time synchronization with WebSocket fallback
- Session and JWT token-based authentication

---

## 4.2 Presentation Layer

### 4.2.1 Next.js Client Application

**Responsibilities:**
- Task management dashboard (Kanban board, list view, calendar)
- Project browse and team collaboration
- Real-time notifications and activity feeds
- User profile and workspace management

**Features:**
- Server-side rendering for initial page load
- Client-side hydration for interactivity
- Real-time Socket.IO integration
- Optimistic UI updates
- Offline support (limited)

**Data Flow:**
- HTTP requests to `/api/*` endpoints
- WebSocket connection to Socket.IO gateway
- Local state management (TanStack Query + Zustand)
- Cache invalidation on real-time events

### 4.2.2 Angular Admin Portal

**Responsibilities:**
- System administration dashboard
- User and team management
- Analytics and reporting
- System health monitoring
- Configuration management

**Features:**
- Enterprise-grade UI with Angular Material
- NgRx for centralized state management
- Admin-only routes with guard protection
- Real-time metrics and alerts

**Data Flow:**
- HTTP requests to `/api/admin/*` endpoints
- RxJS observables for reactive data
- CanActivate guards for authorization
- Regular polling for analytics (15-30s intervals)

---

## 4.3 API Gateway & Orchestration Layer

### 4.3.1 NestJS API Server

**Responsibilities:**
- REST API endpoints for all client operations
- Request validation and authorization
- Business logic orchestration
- Real-time event gateway (Socket.IO)
- Error handling and logging
- Rate limiting and security

**Core API Routes:**

```
/api/auth                 → Authentication (login, register, verify)
/api/users                → User profiles and preferences
/api/tasks                → Individual task CRUD and queries
/api/projects             → Project management and access
/api/teams                → Team organization and roles
/api/comments             → Task comments and discussions
/api/attachments          → File uploads and management
/api/analytics            → Aggregated data for dashboards
/api/admin/*              → System administration endpoints
/socket/events            → Real-time event broadcasting
```

**Request Pipeline:**
```
Client Request
    ↓
CORS & Security Headers
    ↓
Authentication Guard (JWT)
    ↓
Authorization Guard (RBAC)
    ↓
Input Validation (DTO)
    ↓
Controller (Route handler)
    ↓
Service Layer (Business logic)
    ↓
Repository/Prisma (Database)
    ↓
Response Formatting
    ↓
Error Handler (if thrown)
    ↓
HTTP Response
```

---

## 4.4 Business Logic & Service Layer

**Responsibilities:**
- Task and project orchestration
- User and team management
- Notification and activity tracking
- Analytics and metric aggregation

**Key Services:**

| Service | Purpose | Examples |
|---------|---------|----------|
| **TaskService** | Task CRUD, task-tree orchestration | Create, update, move, delete tasks |
| **TaskDomainService** | Task state machine, assignment changes, review/approval rules | Sub-task transitions, reject flow, deadline checks |
| **GroupService** | Group lifecycle, members, access control | Create group, invite members, archive |
| **UserService** | User profiles, preferences, authentication | Register, update profile, manage API keys |
| **NotificationService** | Alerts, digests, real-time events | Task assigned, deadline approaching, comment |
| **AnalyticsService** | Metrics, statistics, reporting | Task completion rate, team velocity, burndown |
| **CommentService** | Task discussions, mentions, threading | Add comment, @ notifications, history |

**Real-time Coordination:**

When a user performs an action (e.g., moves task), the flow is:

```
1. User drags task in UI
2. Client sends WebSocket event: "task:moved"
3. NestJS Gateway validates authorization
4. Service processes business logic
5. Async job queued for heavy operations (if needed)
6. Socket.IO broadcast to entire project room
7. All connected clients receive "task:updated"
8. UI state updates (optimistic + real)
```

---

## 4.5 Data Persistence Layer

### 4.5.1 PostgreSQL / Supabase

**Responsibilities:**
- Primary data storage for all entities
- Transactional consistency
- Data integrity and constraints
- Query optimization and indexing

**Primary Tables:**

```
users                    → User accounts, authentication
teams                    → Team organization
team_members             → User-team relationships (roles)
projects                 → Project containers
project_members          → Project access and permissions
tasks                    → Individual tasks
task_assignments         → User task assignments
task_comments            → Discussions and feedback
task_attachments         → Files and uploads
task_activity_log        → Audit trail
notifications            → User notifications
```

**Key Features:**
- **JSONB columns** for flexible metadata
- **Row-level security** for multi-tenancy (future)
- **Audit timestamps** (created_at, updated_at)
- **Indexes** on frequently queried columns (user_id, project_id, status)
- **Foreign keys** for referential integrity

### 4.5.2 Redis Cache

**Responsibilities:**
- Session storage (JWT tokens, OAuth state)
- Rate limiting counters
- Real-time feature flags
- Temporary job data
- User presence tracking (who's online)

**Data Types Used:**
- STRING: Session tokens, feature flags
- HASH: User presence (user_id → socket_id, last_seen)
- SET: Active users in a project
- SORTED SET: Leaderboards, rankings
- LIST: Activity feeds

### 4.5.3 BullMQ Queue

**Responsibilities:**
- Async job processing
- Scheduled tasks (cron jobs)
- Email notifications
- Report generation
- Data export
- Webhook delivery

**Example Job Flows:**

```
Event: Task assigned to user
  ├─ Queue Job: "send_notification"
  ├─ Queue Job: "update_analytics"
  └─ Queue Job: "trigger_webhook"

Event: Project daily deadline
  ├─ Queue Job: "send_deadline_reminder"
  ├─ Queue Job: "generate_daily_report"
  └─ Queue Job: "update_burndown_metrics"
```

---

# 5. Component Interaction Diagram

```
┌─────────────────────────────────────────────────────────────────────┐
│                       USER CLIENTS                                  │
│  ┌──────────────────────┬────────────────────────────────────────┐  │
│  │   Next.js Client     │   Angular Admin Portal                │  │
│  │  (Team Members)      │   (System Admins)                      │  │
│  └──────────────────────┴────────────────────────────────────────┘  │
└───────────┬──────────────────────────────────────────────────────────┘
            │
      HTTP + WebSocket
            │
     ┌──────────────────────────────────────┐
     │       NestJS API Server              │
     │  ┌────────────────────────────────┐  │
     │  │  Express + Socket.IO Gateway   │  │
     │  │  Authentication & CORS         │  │
     │  ├────────────────────────────────┤  │
     │  │  Controllers (HTTP Routes)     │  │
     │  │  - /api/tasks, /api/projects.. │  │
     │  ├────────────────────────────────┤  │
     │  │  Services (Business Logic)     │  │
     │  │  - TaskService                 │  │
     │  │  - ProjectService              │  │
     │  │  - NotificationService         │  │
     │  └────────────────────────────────┘  │
     └──────┬──────────────────────┬────────┘
            │                      │
      ┌─────┴─────────────┐       │
      │                   │       │
      ↓                   ↓       ↓
  PostgreSQL          Redis    BullMQ
  Database            Cache    Job Queue
  (Primary            (Session, (Async
   Storage)           Rate limits) Jobs)
                               └─→ Queue
                                   Processor
                                   (Workers)
                               ┌───↓────┐
                               │ Sends   │
                               │Emails,  │
                               │Reports  │
                               └─────────┘
```

---

# 6. Real-time Synchronization Flow

### 6.1 Live Kanban Board Update

**Scenario:** Staff member moves sub-task to "Processing"

```
Step 1: User Action
  └─ User drags task in Kanban board

Step 2: Optimistic UI Update
  └─ Next.js immediately updates local state
  └─ UI shows task in new column
  └─ Disabled further interactions (pending)

Step 3: WebSocket Emission
  └─ Socket.IO emits: { type: "task:moved", taskId, newStatus }

Step 4: Server Validation
  └─ NestJS authenticates socket connection
  └─ Guards verify user has project access
  └─ Guards verify user can edit task
  └─ TaskService updates database

Step 5: Real-time Broadcast
    └─ Server broadcasts to all in group room:
     { event: "task:updated", task: {...}, updatedBy: user_id }

Step 6: UI Sync Across Clients
  └─ All other connected clients receive update
  └─ Angular admin portal also receives update
  └─ Pessimistic UI updates in other sessions

Step 7: Background Jobs (Async)
  └─ Notification job queued (if deadline upcoming)
  └─ Analytics job queued (velocity tracking)
  └─ Activity log job queued (audit trail)
```

---

# 7. User Access & Authorization Model

### 7.1 Role Hierarchy

```
┌──────────────┐
│  Admin       │  (System management, all permissions)
└──────────────┘
       │
    └─→ Can manage users and groups
    └─→ Can view all groups and tasks
       └─→ Can access analytics

┌──────────────┐
│ Leader       │  (Create group tasks, manage group, approve/reject)
└──────────────┘
       │
    └─→ Can create/edit/delete group tasks
    └─→ Can invite/remove Staff
    └─→ Can assign and re-assign sub-tasks
    └─→ Can view group analytics

┌──────────────┐
│ Staff        │  (Execute, collaborate, update own sub-tasks)
└──────────────┘
       │
    └─→ Can view assigned ACTIVE sub-tasks
    └─→ Can update own sub-tasks only
       └─→ Can add comments
    └─→ Can view group dashboard

┌──────────────┐
│ Individual   │  (Personal task owner)
└──────────────┘
    │
    └─→ Can create and manage personal tasks
    └─→ Cannot access group-only workflow unless a group member
```

### 7.2 Resource Access Control

```
User can access Task if:
    ├─ User owns the personal task, OR
    ├─ User is assignee of an ACTIVE sub-task, OR
    ├─ User is in the group, OR
  └─ User is Admin

Resource checks happen at:
  ├─ Route Guard (authorize user)
  ├─ Service Layer (authorize operation)
  └─ Database (row-level in future)
```

---

# 8. Data Flow Examples

### 8.1 Creating a New Task

```
User fills form in Next.js
    ↓
Form validation (React Hook Form)
    ↓
POST /api/tasks { title, description, projectId }
    ↓
NestJS validates JWT token
    ↓
Guard checks user is in project
    ↓
DTO validates input
    ↓
TaskService.createTask() saves to database
    ↓
Response includes task ID and timestamps
    ↓
Socket.IO broadcasts "task:created" to project room
    ↓
All connected clients receive real-time update
    ↓
BullMQ queues jobs:
  ├─ Send notification to notifications
  └─ Update analytics
```

### 8.2 Sending Task Reminder Email

```
Task deadline approaches (BullMQ scheduled job)
    ↓
Cron triggers daily at 09:00 AM
    ↓
Query database: tasks due today
    ↓
For each task + assignee:
  ├─ Queue email job with recipient, task details
  └─ Increment email counter

BullMQ Worker processes email jobs
    ↓
For each job:
  ├─ Render email template
  ├─ Send via SMTP provider
  ├─ Mark job complete or retry on failure
  └─ Log delivery status

Email delivery
    ↓
User receives reminder notification
```

---

# 9. Technology Stack Summary

| Layer | Technology | Purpose |
|-------|-----------|---------|
| **Frontend (Client)** | Next.js 14+, React, TailwindCSS | User task management |
| **Frontend (Admin)** | Angular 17+, NgRx, Material | System administration |
| **Backend** | NestJS, TypeScript, Express | API, business logic |
| **Database** | PostgreSQL / Supabase | Data storage |
| **Cache** | Redis | Sessions, rate limiting |
| **Job Queue** | BullMQ | Async processing |
| **Real-time** | Socket.IO | WebSocket communication |
| **Containerization** | Docker | Consistent environments |
| **ORM** | Prisma | Type-safe database access |

---

# 10. Security Boundaries

```
┌─────────────────────────────────────────┐
│         Public Internet / Users          │
└────────────────────┬────────────────────┘
                     │
         ┌───────────┴───────────┐
         │ TLS 1.3 (HTTPS/WSS)   │
         └───────────┬───────────┘
                     │
    ┌────────────────┴────────────────┐
    │                                 │
┌───┴─────────────────────┐   ┌──────┴──────────────────┐
│   Next.js              │   │  Angular Admin          │
│   Client Firewall      │   │  Port 443 / CORS        │
│   (CORS restricted)    │   │  (Admin-only routes)    │
└───┬─────────────────────┘   └──────┬──────────────────┘
    │                                 │
    └─────────────┬───────────────────┘
                  │
        ┌─────────┴─────────┐
        │   NestJS Firewall │
        │ - Auth middleware │
        │ - RBAC guards     │
        │ - Rate limiting   │
        └─────────┬─────────┘
                  │
    ┌─────────────┼──────────────────┐
    │             │                  │
┌───┴─────┐  ┌────┴────┐  ┌─────────┴────┐
│PostgreSQL│  │  Redis  │  │   BullMQ     │
│  (Private)  │(Private)│  │   (Private)  │
│Internal VPC │Network  │  │   Network    │
└────────────┴──────────┴─────────────────┘
```

---

# 11. Scalability Roadmap

### Phase 1 (Current): Single Service
- NestJS monolith with service boundaries
- PostgreSQL managed instance
- Redis standalone
- BullMQ single queue

### Phase 2 (Future): Service Separation
- Extract analytics service
- Extract notifications service
- Extract file upload service
- Event bus for inter-service communication

### Phase 3 (Future): Multi-region
- Database read replicas
- Redis cluster
- Global load balancing

---

# 12. Disaster Recovery & Reliability

| Scenario | Strategy |
|----------|----------|
| **Database downtime** | Connection pooling + circuit breaker, offline queue |
| **Redis downtime** | Graceful degradation, database fallback for sessions |
| **API crash** | Horizontal scaling, load balancer, automatic restart |
| **Real-time loss** | Fallback to polling, queue recovery |
| **Job queue overflow** | Dead-letter queue, monitoring alerts |

---

# 13. References & Related Documents

- [TMS Software Architecture Overview](./TMS-Software-Architecture-Overview.md)
- [TMS Technology Stack Standard](./TMS-Technology-Stack-Standard.md)
- [TMS Repository Architecture](./TMS-Repository-Architecture.md)
- [TMS Enterprise Overview](./learning/overview/TMS-Enterprise-Overview.md)

---

**Document Version:** 1.0  
**Last Updated:** April 3, 2026  
**Status:** Active
