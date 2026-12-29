---
title: TMS Operations Architecture
doc-type: Architecture Overview
author: TMS Architecture Team
status: Active
version: 1.0
last-updated: 2026-04-09
classification: Internal – Operations / Architecture
---

# 1. Purpose

## 1.1 Objective

Define the **architecture and design principles** for operational management of the Task Management System.

The TMS operates on a containerized Ubuntu production host:
- **Availability:** System remains accessible and responsive
- **Reliability:** Services recover gracefully from failures
┌──────────────────────────────────────────────────────┐
│               Cloudflare Tunnel                      │
│          Secure public ingress + DNS routing         │
└────────────────────┬─────────────────────────────────┘
                     ↓
┌──────────────────────────────────────────────────────┐
│           Nginx Reverse Proxy / Load Balancer        │
│      TLS termination, host routing, simple LB        │
└────────────────────┬─────────────────────────────────┘
                     ↓
┌──────────────────────────────────────────────────────┐
│                Docker / Docker Compose               │
│  tms-client  tms-admin  tms-gateway  Keycloak        │
│  tms-user    tms-task   tms-group   tms-chat         │
│  tms-notification  PostgreSQL  Redis/BullMQ          │
└────────────────────┬─────────────────────────────────┘
                     ↓
┌──────────────────────────────────────────────────────┐
│                 Ubuntu Server Host                   │
│  storage, logs, backups, health checks, runtime      │
└──────────────────────────────────────────────────────┘
---

# 2. Core Principle
- **Nginx:** Routes public hostnames to the correct Docker service and can distribute traffic when needed
- **Cloudflare Tunnel:** Exposes only the approved public entrypoints
- **Docker / Docker Compose:** Runs the entire stack on the Ubuntu host
- **PostgreSQL:** Primary datastore for durable data
- **Redis:** Cache, locks, and transient coordination where required
- **BullMQ:** Asynchronous job queue for background work
- **Keycloak:** Authentication, registration, and role management
- **Local volumes / backups:** Store application data and backup artifacts on the host or attached storage
The system RECOVERS from failures
The system operates at PREDICTABLE performance
```

---

┌──────────────────────────────┐
│  Public Endpoint Checks      │
│  (Uptime Kuma)               │
└────────────┬─────────────────┘
             ↓
┌──────────────────────────────┐
│  Host / Container Metrics    │
│  (Prometheus + exporters)    │
└────────────┬─────────────────┘
             ↓
┌──────────────────────────────┐
│  Dashboards & Alerts         │
│  (Grafana / notifications)   │
└──────────────────────────────┘
    │   Storage (S3/GCS)   │
    └──────────────────────┘
```
- **Metrics:** Application and infrastructure performance indicators
- **Logging:** Docker logs, journald, and application log files
- **Availability checks:** Uptime Kuma for public endpoints and critical services
- **Alerting:** Automated alerts on threshold violations
- **Redis:** Session storage, real-time locks, caching layer
- **BullMQ:** Asynchronous job queue (emails, analytics, webhooks)
- **Object Storage:** File uploads, backups, logs

---

## 3.2 Monitoring Architecture

```
┌─────────────────────────┐
│  Application Metrics    │
│  (Prometheus exporters) │
└────────────┬────────────┘
             ↓
┌─────────────────────────┐
│  Metrics Collection     │
│  (Prometheus server)    │
└────────────┬────────────┘
             ↓
   ┌─────────┴──────────┐
   ↓                    ↓
┌────────────┐   ┌────────────┐
│  Grafana   │   │  Analytics │
│ (Dashboards)  │ (Time-series)
└────────────┘   └────────────┘
   ↑                    ↑
   │                    │
   └────────┬───────────┘
            ↓
   ┌────────────────────┐
   │  Alerting Engine   │
   │  (Alert Manager)   │
   └─────────┬──────────┘
             ↓
   ┌────────────────────┐
   │  Notifications     │
   │  (Email, Slack)    │
   └────────────────────┘
```

**Monitoring Pillars:**
- **Metrics:** Application and infrastructure performance indicators
- **Logging:** Centralized log aggregation (ELK Stack)
- **Tracing:** Distributed tracing for request flows
- **Alerting:** Automated alerts on threshold violations

---

## 3.3 Maintenance Architecture

**Maintenance is organized into cycles:**

| Cycle | Frequency | Examples |
|-------|-----------|----------|
| **Daily** | Every 8 AM | Health checks, log review, queue monitoring |
| **Weekly** | Every Monday | Database maintenance, cache cleanup |
| **Monthly** | 1st of month | Backup verification, security audits |
| **Quarterly** | Every 3 months | Infrastructure upgrades, capacity planning |

---

## 3.4 Incident Response Architecture

**Incident Handling Flow:**

```
┌──────────────────────────────────────┐
│  1. Detection (Monitoring)           │
│  - Alerting system triggers          │
│  - Threshold violation detected      │
└──────────────┬───────────────────────┘
               ↓
┌──────────────────────────────────────┐
│  2. Triage (On-call Engineer)        │
│  - Assess severity                   │
│  - Gather context                    │
│  - Route to correct team             │
└──────────────┬───────────────────────┘
               ↓
┌──────────────────────────────────────┐
│  3. Response (Response Team)         │
│  - Execute runbook procedure         │
│  - Implement temporary mitigation    │
│  - Communicate status                │
└──────────────┬───────────────────────┘
               ↓
┌──────────────────────────────────────┐
│  4. Recovery (Engineering Team)      │
│  - Identify root cause               │
│  - Implement permanent fix           │
│  - Deploy fix to production          │
└──────────────┬───────────────────────┘
               ↓
┌──────────────────────────────────────┐
│  5. Post-Mortem (Team Lead)          │
│  - Document what happened            │
│  - Record lessons learned            │
│  - Prevent recurrence                │
└──────────────────────────────────────┘
```

---

# 4. Key Operational Metrics

## 4.1 Availability Metrics

- **Uptime:** % of time system is available (target: 99.5%)
- **MTTR:** Mean Time To Recover (target: < 15 min)
- **MTTD:** Mean Time To Detect (target: < 5 min)

## 4.2 Performance Metrics

- **Request Latency:** p50, p95, p99 response times
- **Throughput:** Requests per second at each tier
- **Error Rate:** % of requests resulting in errors

## 4.3 Resource Metrics

- **CPU Utilization:** Per instance and cluster-wide
- **Memory Usage:** Application and OS level
- **Disk Space:** Free space on database and storage volumes
- **Database Connections:** Active connections vs pool size

---

# 5. Operational Roles

| Role | Responsibility |
|------|-----------------|
| **Platform Engineer** | API server deployment, scaling, runtime management |
| **Database Engineer** | PostgreSQL maintenance, replication, backups |
| **Infrastructure Engineer** | Load balancer, network, storage management |
| **SRE / On-Call** | Incident detection, triage, first response |
| **Security Engineer** | Key rotation, access control, audit logs |

---

# 6. For Implementation Details

Detailed operational procedures, runbooks, and configuration specifics are documented in the **Lifecycle > Operations** section:

- **[TMS-Operations-Maintenance.md](../../lifecycle/operations/TMS-Operations-Maintenance.md)** — Daily procedures, schedules, scripts
- **[TMS-Troubleshooting-Monitoring.md](../../lifecycle/operations/TMS-Troubleshooting-Monitoring.md)** — Monitoring setup, troubleshooting steps

---

**Next Steps:**
- Review specific systems in [Platform Architecture](../platform/)
- See operational procedures in [Lifecycle > Operations](../../lifecycle/operations/)
