---
title: Task Management System - Technology Stack Standard
doc-type: Technology Standard
author: TMS Architecture Team
status: Active
version: 2.0
last-updated: 2026-04-06
classification: Internal - Technical Standards
---

# Technology Stack Standard

This document defines the approved technology stack, versions, and usage standards for TMS.

It is a standards document, not a setup guide. The purpose is to clarify the approved technology direction and the rationale for each choice.

## 1. Technology Selection Criteria

Technologies are approved based on:

1. Maturity
2. Community support
3. Type safety
4. Performance
5. Development velocity
6. Operational simplicity

## 2. Approved Stack Categories

### 2.1 Application and Service Layer

| Category | Approved Technology | Purpose |
|----------|---------------------|---------|
| Backend service framework | NestJS | API and business logic services |
| Programming language | TypeScript | Type-safe application development |
| Frontend web application | Next.js 14 (tms-client) | User-facing application experience |
| Admin interface | Next.js 14 (tms-admin) | Administrative workflows and dashboards |

### 2.2 Data and Async Layer

| Category | Approved Technology | Purpose |
|----------|---------------------|---------|
| Primary database | PostgreSQL | Durable transactional data |
| Cache and shared state | Redis | Caching, coordination, and transient state |
| Job queue | BullMQ | Background processing and retries |
| ORM | Prisma | Type-safe data access and migrations |

### 2.3 Realtime and Communication

| Category | Approved Technology | Purpose |
|----------|---------------------|---------|
| Realtime communication | Socket.IO | Shared state and collaboration updates |
| API documentation | OpenAPI / Swagger | Contract visibility and API discovery |

### 2.4 Identity and Access

| Category | Approved Technology | Purpose |
|----------|---------------------|---------|
| Identity provider | Keycloak | Authentication, registration, SSO, and RBAC integration |

### 2.5 DNS and Edge

| Category | Approved Technology | Purpose |
|----------|---------------------|---------|
| DNS and domain management | Cloudflare | Domain control, DNS, and edge routing |
| Public ingress | Cloudflare Tunnel | Secure external access to the Ubuntu host |

### 2.6 Reverse Proxy and Load Balancing

| Category | Approved Technology | Purpose |
|----------|---------------------|---------|
| Reverse proxy | Nginx | TLS termination, host routing, and simple load balancing |

### 2.7 Observability

| Category | Approved Technology | Purpose |
|----------|---------------------|---------|
| Uptime and availability checks | Uptime Kuma | Lightweight free monitoring for public endpoints and service health |
| Metrics and dashboards | Prometheus / Grafana | Metrics collection and visualization when deeper observability is needed |

### 2.8 Delivery and Artifact Management

| Category | Approved Technology | Purpose |
|----------|---------------------|---------|
| CI orchestration | GitHub Actions | Build, test, and verification automation |
| Artifact registry | Docker Hub | Container image storage and distribution |

### 2.9 Hosting Platform

| Category | Approved Technology | Purpose |
|----------|---------------------|---------|
| Runtime host | Ubuntu Server 22.04 LTS | Controlled application runtime environment |

## 3. Usage Rules

- Use the approved stack unless an exception is reviewed and documented
- Do not introduce new technologies without architectural approval
- Prefer consistency across repositories over local convenience
- Keep technology choices aligned with the platform overview and repository architecture

## 4. Non-Goals

- Detailed installation steps
- Local development bootstrapping instructions
- Project scaffolding examples
- Per-repository package tutorials

## 5. Related Documents

- [Software Architecture Overview](TMS-Software-Architecture-Overview.md)
- [Repository Architecture](TMS-Repository-Architecture.md)
- [CI/CD Architecture](TMS-CI-CD.md)
- [Platform Big Picture](../platform/TMS-Platform-Big-Picture.md)
