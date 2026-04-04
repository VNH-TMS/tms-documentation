---
title: Task Management System – Software Architecture Overview
doc-type: Architecture Overview
author: TMS Architecture Team
status: Active
version: 1.0
last-updated: 2026-04-03
classification: Internal – Platform / Architecture
---

# 1. Purpose

This document defines the **official software architecture overview and architectural decisions** for the **Task Management System (TMS)** – a real-time collaborative task and project management platform.

Its purpose is to:
- Declare the **approved technology stack and architecture patterns**
- Explicitly state **architectural boundaries and responsibilities**
- Provide a **single source of truth** for architectural direction
- Serve as the **baseline reference** for implementation, deployment, and operational excellence

This document is **normative**, establishing mandatory standards and constraints.

---

# 2. Scope

This architecture applies to:
- **Backend services** – NestJS microservices and APIs
- **Frontend applications** – Next.js client and Angular admin portal
- **Data persistence** – PostgreSQL / Supabase infrastructure
- **Async processing** – Redis + BullMQ job queue
- **Real-time communication** – Socket.IO event streaming
- **Infrastructure** – Docker containerization and orchestration

Out of scope:
- Environment-specific configurations (dev, uat, pro)
- Detailed DevOps and CI/CD pipelines
- Database optimization and tuning
- Low-level coding style guides

---

# 3. TMS Architectural Principles (Mandatory)

The following principles are **mandatory** across all TMS components:

### 3.1 Core Principles

| Principle | Description |
|-----------|-------------|
| **Separation of Concerns (SoC)** | Clear boundaries between presentation, business logic, and data layers |
| **Single Responsibility** | Each service has one reason to change |
| **Explicit Contracts** | Defined API contracts and event schemas |
| **Real-time First** | Socket.IO as primary communication for collaborative features |
| **Async by Default** | Non-blocking operations via BullMQ for heavy workloads |
| **Least Privilege** | Role-based access control (RBAC) for all operations |
| **Fail Fast, Recover Gracefully** | Circuit breakers and graceful degradation |
| **Auditability & Traceability** | Event logging for user actions and system changes |

---

# 4. TMS Approved Architecture Style Stack

## 4.1 Primary Architecture Styles

| Style | Usage | Justification |
|-------|-------|---------------|
| **Clean Architecture** | Backend services (NestJS) | Testability, maintainability, domain clarity |
| **Layered Architecture** | Frontend (Next.js / Angular) | Clear separation of concerns, routing, state |
| **Microservices (Modular Monolith)** | Initial phase | Single deployable with service boundaries prepared |
| **Event-Driven Architecture** | Real-time updates, notifications | Socket.IO broadcasts and BullMQ events |
| **CQRS Pattern** | Analytics, reporting | Separate read/write models for performance |

These styles are **complementary and used in combination**.

### 4.2 Architectural Boundaries

```
┌─────────────────────────────────────────────────────────────────┐
│                          CLIENT LAYER                           │
│  ┌──────────────────────┬─────────────────────────────────────┐ │
│  │   Next.js (Client)   │   Angular Admin (Admin Portal)     │ │
│  │ - User Projects      │ - System Analytics                │ │
│  │ - Tasks & Kanban     │ - User Management                │ │
│  │ - Real-time Sync     │ - Performance Monitoring          │ │
│  └──────────────────────┴─────────────────────────────────────┘ │
└───────────────────┬─────────────────────────────────────────────┘
                    │ HTTP / WebSocket
                    ↓
┌─────────────────────────────────────────────────────────────────┐
│                        API LAYER (NestJS)                       │
│  ┌────────────────────────────────────────────────────────────┐ │
│  │            REST APIs + Socket.IO Gateway                   │ │
│  │  - /api/tasks, /api/projects, /api/users                 │ │
│  │  - /socket/events (real-time notifications)              │ │
│  └────────────────────────────────────────────────────────────┘ │
└───────────────────┬─────────────────────────────────────────────┘
                    │
      ┌─────────────┼──────────────────┬──────────────┐
      ↓             ↓                  ↓              ↓
┌──────────┐  ┌──────────┐  ┌─────────────────┐  ┌────────┐
│  SERVICE │  │  SERVICE │  │ ASYNC JOBS QUEUE│  │ CACHE  │
│  LAYER   │  │  LAYER   │  │   (BullMQ)      │  │(Redis) │
│(Business)│  │(Domain)  │  │                 │  │        │
└───┬──────┘  └────┬─────┘  └────────┬────────┘  └────────┘
    │              │                 │
    └──────────────┼─────────────────┘
                   │
                   ↓
        ┌─────────────────────┐
        │  PostgreSQL/Supabase│
        │   (Data Storage)    │
        └─────────────────────┘
```

---

# 5. Technology Stack – Approved Components

## 5.1 Backend Stack

| Component | Technology | Purpose | Justification |
|-----------|-----------|---------|---------------|
| **API Framework** | NestJS | REST APIs, type-safe controllers | TypeScript support, modular architecture |
| **Language** | TypeScript | Type safety, maintainability | Compile-time error detection |
| **Database** | PostgreSQL / Supabase | Primary data store | ACID compliance, relational data, JSON support |
| **Cache** | Redis | In-memory caching, sessions | High performance, atomic operations |
| **Job Queue** | BullMQ | Async job processing | Reliability, retries, scheduling |
| **Real-time** | Socket.IO | WebSocket communication | Broadcasting, room management, fallbacks |
| **ORM** | Prisma | Database abstraction | Type-safe queries, migrations, schema |
| **API Documentation** | Swagger/OpenAPI | API contracts | Auto-generated, interactive docs |

### 5.2 Frontend Stack – Client (Next.js)

| Component | Technology | Purpose |
|-----------|-----------|---------|
| **Framework** | Next.js 14+ | SSR, API routes, file-based routing |
| **State Management** | TanStack Query / Zustand | Data fetching, global state |
| **Real-time Sync** | Socket.IO Client | Live task updates |
| **UI Components** | Shadcn/ui or Material-UI | Reusable, accessible components |
| **Styling** | TailwindCSS | Utility-first styling |
| **Forms** | React Hook Form | Type-safe form handling |
| **Drag & Drop** | React Beautiful DND / dnd-kit | Kanban board functionality |

### 5.3 Frontend Stack – Admin (Angular)

| Component | Technology | Purpose |
|-----------|-----------|---------|
| **Framework** | Angular 17+ | Enterprise-grade SPA |
| **State Management** | NgRx | Centralized, predictable state |
| **HTTP Client** | HttpClient (RxJS) | Reactive data handling |
| **UI Library** | Angular Material | Material Design components |
| **Forms** | Reactive Forms | Type-safe, scalable forms |
| **Routing** | Angular Router | Protected routes, lazy loading |

### 5.4 Infrastructure

| Component | Technology | Purpose |
|-----------|-----------|---------|
| **Containerization** | Docker | Consistent environments |
| **Orchestration** | Docker Compose (Dev), Kubernetes (Prod) | Container management |
| **Database Hosting** | Supabase | Managed PostgreSQL |
| **Real-time Events** | Socket.IO | WebSocket layer |

---

# 6. Data Flow and Communication Patterns

## 6.1 Synchronous Communication

```
Client Request
    ↓
Next.js / Angular
    ↓
NestJS API Endpoint (Guard → Controller → Service)
    ↓
Database Query (Prisma ORM)
    ↓
Response (JSON / Error)
    ↓
Client State Update
```

## 6.2 Asynchronous Communication

```
User Action (Create Task, Assign, Comment)
    ↓
API Endpoint Queues Job (BullMQ)
    ↓
Immediate response to client with optimistic update
    ↓
Background Worker processes job
    ↓
Socket.IO broadcast to all connected clients
    ↓
Real-time UI refresh
```

## 6.3 Real-time Collaboration

```
User A edits task → Socket.IO event
    ↓
Server broadcasts to all in task room
    ↓
User B receives update → UI updates reactively
    ↓
Changes persisted to database (via API or async job)
```

---

# 7. Service Layer Architecture

## 7.1 NestJS Service Organization

```
src/
├── modules/
│   ├── tasks/
│   │   ├── controllers/
│   │   ├── services/
│   │   ├── dto/
│   │   ├── entities/
│   │   └── tasks.module.ts
│   ├── projects/
│   ├── users/
│   ├── auth/
│   └── notifications/
├── common/
│   ├── guards/
│   ├── interceptors/
│   ├── decorators/
│   └── exceptions/
├── gateway/
│   └── socket.io gateway
└── app.module.ts
```

**Mandatory Structure Rules:**
- One module = one business domain
- Services contain business logic
- Controllers handle HTTP requests
- Guards enforce authorization
- DTOs validate input/output
- Entities represent database models

**Task Domain Rules:**
- The task module must enforce sub-task execution, review, assignment status, and Parent Task recomputation.
- Parent Task is never manually edited; all state changes come from sub-task updates or Leader approval/rejection.
- Version checks are required on any mutable task-tree update.
- The canonical task rules are documented in [TMS Task Domain Spec](./platform/TMS-Task-Domain-Spec.md).

---

# 8. Security Architecture

### 8.1 Authentication

- **JWT tokens** for API authentication
- **Refresh token rotation** for session security
- **WebSocket authentication** via Socket.IO middleware

### 8.2 Authorization

- **RBAC (Role-Based Access Control)** – Admin, Leader, Staff, Individual User
- **Resource-level permissions** – Users can only access their own tasks or their group's tasks
- **Task scope permissions** – Staff can update only ACTIVE sub-tasks assigned to them; Leader can edit group tasks, approve/reject Parent Tasks, and manage assignments; Parent Tasks are not manually edited
- **Explicit strategy guards** on all protected endpoints

The exact task-state rules are enforced at the service layer and documented in [TMS Task Domain Spec](./platform/TMS-Task-Domain-Spec.md).

### 8.3 Data Protection

- **Encrypted passwords** (bcrypt)
- **Rate limiting** on sensitive endpoints
- **Audit logging** for critical operations
- **CORS configuration** – whitelist trusted origins

---

# 9. Performance & Scalability Constraints

| Constraint | Requirement | Implementation |
|-----------|-------------|----------------|
| **API Response Time** | < 500ms (p95) | Caching, query optimization, indexing |
| **Real-time Updates** | < 100ms propagation | Socket.IO rooms, efficient serialization |
| **Concurrent Users** | 1000+ per instance | Redis for sessions, connection pooling |
| **Job Processing** | 99.9% success | BullMQ retries, dead-letter queue |
| **Database Connections** | Pooled (20-50) | Prisma connection management |

---

# 10. Code Quality & Testing Standards

| Layer | Testing Strategy | Coverage Target |
|-------|------------------|-----------------|
| **Unit Tests** | Jest, service/utility logic | 80%+ |
| **Integration Tests** | Supertest, API endpoints | 70%+ |
| **E2E Tests** | Cypress, critical user flows | Key paths only |
| **Test Doubles** | Mocks for external services | Database, Redis, Socket.IO |

**Mandatory Standards:**
- All business logic must have unit tests
- All public APIs must have integration tests
- Pull requests require 80%+ coverage for new code

---

# 11. Error Handling & Observability

### 11.1 Error Strategy

- **Consistent error responses** – Use standardized error format
- **Meaningful error messages** – Users and developers
- **Error codes** – Versioned, documented error catalog
- **Graceful degradation** – Real-time optional, API fallback

### 11.2 Logging & Monitoring

- **Structured logging** – JSON format with context
- **Log levels** – DEBUG, INFO, WARN, ERROR, FATAL
- **Trace correlation** – Request IDs across services
- **Metrics** – Response times, error rates, queue depth
- **Alerts** – Database down, queue delays, error rate spikes

---

# 12. Deployment & Environment Management

### 12.1 Environment Strategy

| Environment | Purpose | Database | Cache |
|------------|---------|----------|-------|
| **dev** | Local development and implementation | Local PG | Local Redis |
| **uat** | Release candidate validation | Supabase uat | Redis cluster |
| **pro** | Live service | Supabase pro | Redis cluster |

### 12.2 Container Strategy

- **One Docker image per service**
- **Multi-stage builds** for optimization
- **Health checks** on all containers
- **Environment variable injection** at runtime

---

# 13. Deviation & Architectural Review

Any deviation from this architecture requires:
1. Written justification
2. Architectural review approval
3. Documentation update
4. Team communication

**Approved deviations must be documented** in an Architecture Decision Record (ADR).

---

# 14. References & Related Documents

- [TMS Platform Big Picture](./TMS-Platform-Big-Picture.md)
- [TMS Technology Stack Standard](./TMS-Technology-Stack-Standard.md)
- [TMS Repository Architecture](./TMS-Repository-Architecture.md)
- [TMS Enterprise Overview](./learning/overview/TMS-Enterprise-Overview.md)

---

**Document Version:** 1.0  
**Last Updated:** April 3, 2026  
**Status:** Active
