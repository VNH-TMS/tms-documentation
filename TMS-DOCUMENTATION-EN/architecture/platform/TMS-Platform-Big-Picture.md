---
title: Task Management System - Big Picture Architecture
doc-type: Architecture Overview
author: TMS Architecture Team
status: Active
version: 2.0
last-updated: 2026-04-06
classification: Internal - Platform / Architecture
---

# Task Management System - Big Picture Architecture

This document provides a 10,000-foot, end-to-end overview of the Task Management System (TMS).

It is intentionally conceptual. Detailed implementation, technology, lifecycle, and governance rules live in the specialized documents that follow this overview.

## 1. Purpose

This document gives readers a shared mental model of the TMS platform so they can understand how the system fits together before reading deeper references.

## 2. Scope

In scope:

- Major system areas and their relationships
- High-level data and control flows
- Trust boundaries and access paths
- Environment separation and operational concerns

Out of scope:

- Code-level implementation details
- Installation steps
- Per-service configuration values
- Database schema definitions

## 3. Platform Design Principles

TMS is built on the following principles:

- Clear separation between user experience, service orchestration, and data storage
- Simple, explicit ownership boundaries
- Realtime collaboration where it adds value
- Background processing for slow or non-interactive work
- Auditability and recoverability over convenience

## 4. High-Level System Layers

TMS is composed of five logical layers.

### 4.1 Human and Access Layer

**Actors:**
- Team members
- Leaders
- Administrators

**Access channels:**
- Web application
- Admin interface
- External integrations

**Key characteristics:**
- Centralized authentication and authorization
- No direct access to runtime infrastructure from end users
- Different roles see different capabilities

### 4.2 Application Experience Layer

**Responsibilities:**
- Task creation and tracking
- Group collaboration and approvals
- Realtime notifications and chat
- Administrative workflows

**Key characteristics:**
- Interfaces are role-aware
- Realtime updates are used only where they improve collaboration
- UI state should reflect the current system state, not replace it

### 4.3 Service Orchestration Layer

**Responsibilities:**
- Validate requests and enforce business rules
- Coordinate task, group, and notification workflows
- Broadcast changes to connected clients
- Trigger asynchronous work when needed

**Key characteristics:**
- Business rules are enforced centrally
- Realtime events are derived from validated actions
- Slow work is delegated to asynchronous processing

### 4.4 Data and Async Layer

**Responsibilities:**
- Persistent storage for system records
- Shared state for caching and coordination
- Queue-based background work

**Key characteristics:**
- The database is the source of truth for durable data
- Cache and queue layers support performance and scalability
- Long-running work must not block interactive requests

### 4.5 Runtime and Operations Layer

**Responsibilities:**
- Hosting and promoting environments
- Observability and incident response
- Backups, scaling, and recovery

**Key characteristics:**
- Environments are controlled and promoted deliberately
- Runtime changes should be observable and traceable
- Operational guidance lives outside the core architecture overview

## 5. End-to-End Flow

1. A user interacts with the system.
2. The application sends a request to the service layer.
3. The service layer validates the request and applies business rules.
4. The data layer persists the change and may enqueue follow-up work.
5. The service layer returns the updated state to the application.
6. Connected clients receive updates when shared state changes.

## 6. Security and Trust Boundaries

Key trust boundaries:

- Human access versus system runtime
- Interactive requests versus background processing
- Stable business state versus transient cache state

Security controls:

- Role-based access control
- Centralized identity and permission checks
- Restricted operational access
- Traceable changes through Git and runtime logs

## 7. Environment Separation Model

Each environment has isolated runtime resources and a clear promotion path.

| Environment | Role |
|-------------|------|
| dev | Development baseline and integration validation |
| prod | Live traffic and controlled release |

Promotion should preserve the same conceptual system shape while allowing configuration to vary by environment.

## 8. External Platform Dependencies

These are platform dependencies, not application features.

- **Keycloak** - central identity provider for authentication, registration, and RBAC
- **Cloudflare Tunnel / DNS** - public ingress, TLS edge, and domain routing
- **Nginx** - reverse proxy and simple load balancing at the Ubuntu host edge
- **Ubuntu Server** - runtime hosting platform for the TMS environments

## 9. Intended Audience Mapping

- Developers: system shape and workflow boundaries
- Architects: design principles and layer relationships
- Operators: runtime responsibilities and trust boundaries
- Security and audit: access paths and control points

## 10. Related Documents

- [Architecture Index](../README.md)
- [Repository Architecture](../foundation/TMS-Repository-Architecture.md)
- [Software Architecture Overview](../foundation/TMS-Software-Architecture-Overview.md)
- [Technology Stack Standard](../foundation/TMS-Technology-Stack-Standard.md)
- [Task Domain Spec](./TMS-Task-Domain-Spec.md)
