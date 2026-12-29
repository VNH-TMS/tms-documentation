---
title: TMS Enterprise Overview
doc-type: Learning / Business Overview
status: Active
last-updated: 2026-04-03
---

# 🏢 TMS Enterprise Overview

High-level business and technical context for the Task Management System.

## 📌 What is TMS?

Task Management System (TMS) is a comprehensive platform for:
- Individual task management
- Group task management with Parent Task and Sub-task hierarchy
- Realtime collaboration and notifications
- Performance evaluation by task completion
- Excel import for batch task creation
- Internal group chat

## 🎯 Business Objectives

1. **Improve Task Visibility** – Clear task ownership and state tracking
2. **Reduce Manual Coordination** – Structured group task assignment and approval
3. **Increase Delivery Efficiency** – Automated notifications and deadline handling
4. **Scale Collaboration** – Support multiple users, groups, and concurrent task updates

## 👥 User Roles

| Role | Responsibilities | Key Features |
|------|------------------|--------------|
| **Individual User** | Manage personal tasks | Todo board, history, notifications |
| **Leader** | Manage group tasks and approve outcomes | Parent Task approval, assignee management |
| **Staff** | Execute assigned Sub-tasks | Status update, group chat, notifications |
| **Admin** | Manage system-wide users and groups | System monitoring, user administration |

## 🔑 Key Features

- **Individual Task Management** – Personal tasks with Todo / Processing / Done flow
- **Group Task Management** – Parent Task + Sub-task execution and approval flow
- **Realtime Notifications** – Email and in-app notifications for task activity
- **Group Chat** – Group-scoped collaboration only
- **Excel Import** – Batch creation with validation and partial row failures
- **Performance Evaluation** – KPI from Individual Tasks and ACTIVE Sub-tasks

## 🏗️ System Architecture Layers

```
┌─────────────────────────────────────────┐
│     Frontend (Next.js / Angular)       │  Task and admin UI
├─────────────────────────────────────────┤
│  API Gateway / REST + WebSocket         │
├─────────────────────────────────────────┤
│  Backend Services (NestJS)              │  Business logic
│  - Auth / User Service                  │
│  - Task Service                         │
│  - Group Service                        │
│  - Notification Service                │
│  - Import Service                       │
├─────────────────────────────────────────┤
│  Data Layer (PostgreSQL + Redis)        │
│  - PostgreSQL: Primary data store       │
│  - Redis: Caching, sessions, queues     │
└─────────────────────────────────────────┘
```

## 📊 Tech Stack at a Glance

| Layer | Technology | Why |
|-------|-----------|-----|
| Frontend | Next.js 14 (tms-client + tms-admin) | Separate user and admin interfaces with shared tech stack |
| Backend | NestJS | Modular architecture and validation |
| Database | PostgreSQL | Reliable, ACID transactions, great for complex queries |
| Cache | Redis | Fast in-memory caching, session management |
| Queue | BullMQ | Async job processing |
| Auth | Keycloak | Centralized identity provider with RBAC, SSO support |

## 📌 Canonical Domain Reference

Detailed business logic for state machine, assignment, deadline validation, KPI, notification, and concurrency is documented in [architecture/platform/TMS-Task-Domain-Spec.md](../../architecture/platform/TMS-Task-Domain-Spec.md).

## 🔄 Delivery Environments

TMS is governed by a three-environment model.

| Environment | Purpose | Notes |
|-------------|---------|-------|
| **dev** | Development and implementation | Change happens here first |
| **prod** | Live service and release validation | Approved releases run here |
| **pro** | Live service | Only approved releases reach this stage |

The detailed promotion rules live in [governance/policies/TMS-Environment-Promotion.md](../../governance/policies/TMS-Environment-Promotion.md).

## 🚀 Getting Started Paths

Choose your path based on your role:

- **👨‍💻 Developer:** See [guides/developer/](../../guides/developer/)
- **🔧 DevOps/SRE:** See [guides/operator/](../../guides/operator/)
- **👔 Architect:** See [architecture/](../../architecture/)

---

**Last Updated:** 2026-04-03
