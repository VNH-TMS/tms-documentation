---
title: TMS Documentation Hub  
doc-type: Documentation Index
author: TMS Architecture Team
status: Active
version: 1.0
last-updated: 2026-04-03
classification: Internal – Documentation Navigation
---

# 🧭 TMS Documentation Hub

**Project:** Task Management System (TMS)  
**Audience:** Developers, Infrastructure Engineers, Operators, Architects  
**Purpose:** Central navigation hub for TMS architecture, governance, guides, and operations

---

## ⚠️ SECURITY NOTICE

**This documentation follows security best practices:**
- ❌ **NO hardcoded credentials** in any markdown file
- ❌ **NO database passwords** in documentation
- ❌ **NO API keys or secrets** in version control
- ✅ Use `.env.example` templates for environment variables
- ✅ Sensitive values stored in GitHub Secrets / .env files (not tracked)

**If you see credentials in any file, report it immediately!**

---

# 📚 Documentation Structure

## 1. Learning & Overview

| Document | Purpose | Audience | Read Time |
|----------|---------|----------|-----------|
| [TMS Enterprise Overview](./learning/overview/TMS-Enterprise-Overview.md) | High-level business and technical context | All team members | 30 min |

---

## 2. Architecture & Design (Start Here for Technical Understanding)

### 2.1 Architecture Overviews

| Document | Purpose | For Whom | Priority |
|----------|---------|----------|----------|
| **[TMS-Platform-Big-Picture.md](./TMS-Platform-Big-Picture.md)** | 10,000-foot system overview, layers, flows | New engineers, Tech leads | 🔴 **READ FIRST** |
| **[TMS-Software-Architecture-Overview.md](./TMS-Software-Architecture-Overview.md)** | Detailed architecture, approved patterns, principles | Architects, Senior devs | 🔴 **READ SECOND** |
| **[TMS-Task-Domain-Spec.md](./architecture/platform/TMS-Task-Domain-Spec.md)** | State machine, assignment logic, deadline, KPI, notification, concurrency | Backend devs, Tech leads | 🔴 **READ THIRD** |

**Quick Path:** 
1. Read Big Picture (30 min) → Get system overview
2. Read Software Architecture (45 min) → Understand design decisions

---

### 2.2 Technical Standards & Patterns

| Document | Purpose | For Whom |
|----------|---------|----------|
| [TMS-Technology-Stack-Standard.md](./TMS-Technology-Stack-Standard.md) | Approved tech, versions, usage guidelines | All developers |
| [TMS-Repository-Architecture.md](./TMS-Repository-Architecture.md) | Folder structure, naming conventions, patterns | Developers, Code reviewers |
| [TMS-Database-Design-Migration.md](./TMS-Database-Design-Migration.md) | Schema design, migrations, query patterns | Backend devs, DBAs |

### 2.3 Environment Model

TMS uses a three-environment promotion standard.

| Environment | Purpose | Work Allowed |
|-------------|---------|--------------|
| **dev** | Development baseline | Implementation, code review, local verification |
| **uat** | User acceptance baseline | Business testing, regression checks, release sign-off |
| **pro** | Production baseline | Live traffic, controlled releases, incident response |

The full promotion rule is documented in [TMS-Environment-Promotion.md](./governance/policies/TMS-Environment-Promotion.md).

---

## 3. Operations & Lifecycle (Controlled Runtime and Release Oversight)

### 3.1 Deployment & Infrastructure

| Document | Purpose | For Whom |
|----------|---------|----------|
| [TMS-Deployment-CI-CD.md](./TMS-Deployment-CI-CD.md) | CI/CD pipelines, Docker, Kubernetes, releases | DevOps, Backend leads |

**Quick Start:** Copy workflows from GitHub Actions section → Customize for your repos

---

### 3.2 Running & Maintaining

| Document | Purpose | For Whom | Frequency |
|----------|---------|----------|-----------|
| [TMS-Operations-Maintenance.md](./TMS-Operations-Maintenance.md) | Daily/weekly/monthly tasks, incident runbooks | SREs, Ops team | Daily reference |
| [TMS-Troubleshooting-Monitoring.md](./TMS-Troubleshooting-Monitoring.md) | Diagnosis flowcharts, log analysis, alerts | Support, Ops, On-call | When issues occur |
| [TMS-Scalability-Performance.md](./TMS-Scalability-Performance.md) | Scaling strategies, optimization techniques | Architects, DevOps | Planning phase |

---

# 🎯 Quick Navigation by Role

## For a New Developer Joining TMS

**Week 1:**
1. Read [TMS-Platform-Big-Picture.md](./TMS-Platform-Big-Picture.md) (30 min)
2. Read [TMS-Repository-Architecture.md](./TMS-Repository-Architecture.md) (20 min)
3. Read [TMS-Technology-Stack-Standard.md](./TMS-Technology-Stack-Standard.md) - sections for your stack

**Week 2:**
- Read [TMS-Software-Architecture-Overview.md](./TMS-Software-Architecture-Overview.md) (45 min)
- Read the [Environment Promotion Standard](./governance/policies/TMS-Environment-Promotion.md)
- Make first PR using repository patterns

---

## For a DevOps/SRE Engineer

**Priority 1 (Week 1):**
1. [TMS-Platform-Big-Picture.md](./TMS-Platform-Big-Picture.md) - System overview
2. [TMS-Environment-Promotion.md](./governance/policies/TMS-Environment-Promotion.md) - dev / uat / pro model
3. [TMS-Operations-Maintenance.md](./TMS-Operations-Maintenance.md) - Daily ops

**Priority 2 (Week 2):**
1. [TMS-Scalability-Performance.md](./TMS-Scalability-Performance.md)
2. [TMS-Troubleshooting-Monitoring.md](./TMS-Troubleshooting-Monitoring.md)
3. Set up monitoring dashboards

---

## For a Tech Lead/Architect

**Required Reading:**
1. [TMS-Software-Architecture-Overview.md](./TMS-Software-Architecture-Overview.md)
2. [TMS-Technology-Stack-Standard.md](./TMS-Technology-Stack-Standard.md)
3. [TMS-Task-Domain-Spec.md](./architecture/platform/TMS-Task-Domain-Spec.md)
4. [TMS-Scalability-Performance.md](./TMS-Scalability-Performance.md)
5. [TMS-Database-Design-Migration.md](./TMS-Database-Design-Migration.md)

**Reference as Needed:**
- All other documents for specific domains

---

## For an On-Call Engineer (Incident Response)

**Bookmark These:**
1. [TMS-Troubleshooting-Monitoring.md](./TMS-Troubleshooting-Monitoring.md) - Flowcharts section
2. [TMS-Operations-Maintenance.md](./TMS-Operations-Maintenance.md) - Incident response section
3. [TMS-Platform-Big-Picture.md](./TMS-Platform-Big-Picture.md) - System overview (for context)

**During Incident:**
- Follow flowchart in Troubleshooting guide
- Use diagnostic commands provided
- Reference common issues section

---

# 🔍 Finding Specific Information

## Architecture Questions

- "What layers does TMS have?" → [TMS-Platform-Big-Picture.md § 4](./TMS-Platform-Big-Picture.md#4.-high-level-system-layers)
- "What technologies are used?" → [TMS-Technology-Stack-Standard.md § 3-5](./TMS-Technology-Stack-Standard.md#3.-backend-stack)
- "What's the approved design pattern?" → [TMS-Software-Architecture-Overview.md § 4](./TMS-Software-Architecture-Overview.md#4.-tms-approved-architecture-style-stack)

## Development Questions

- "Where do I put my component?" → [TMS-Repository-Architecture.md § 5](./TMS-Repository-Architecture.md#5.-frontend-project-structure-(next.js))
- "What testing is required?" → [TMS-Software-Architecture-Overview.md § 10](./TMS-Software-Architecture-Overview.md#10.-code-quality-&-testing-standards)
- "How do I write a database migration?" → [TMS-Database-Design-Migration.md § 5](./TMS-Database-Design-Migration.md#5.-migrations)

## Operations Questions

- "API is slow, what do I check?" → [TMS-Troubleshooting-Monitoring.md § 3.1](./TMS-Troubleshooting-Monitoring.md#3.1-"-api-slow"-flowchart)
- "How do I add a new server?" → [TMS-Scalability-Performance.md § 2.4](./TMS-Scalability-Performance.md#2.4-phase-3:-horizontal-api-scaling-(5k-20k-users))
- "Database backup failed, what's the recovery?" → [TMS-Operations-Maintenance.md § 9.1](./TMS-Operations-Maintenance.md#9.1-database-restore-procedure)

## Deployment Questions

- "Setup CI/CD from scratch" → [TMS-Deployment-CI-CD.md § 2](./TMS-Deployment-CI-CD.md#2.-deployment-pipeline)
- "How do I release v2.0.0?" → [TMS-Deployment-CI-CD.md § 6](./TMS-Deployment-CI-CD.md#6.-release-management)
- "Rollback procedure?" → [TMS-Deployment-CI-CD.md § 7](./TMS-Deployment-CI-CD.md#7.-rollback-procedures)

---

# 🚀 Common Workflows

## I need to add a new feature

1. **Plan architecture** → [TMS-Software-Architecture-Overview.md § 7](./TMS-Software-Architecture-Overview.md#7.-service-layer-architecture)
2. **Setup backend** → [TMS-Repository-Architecture.md § 4](./TMS-Repository-Architecture.md#4.-backend-project-structure-(nestjs))
3. **Make DB changes** → [TMS-Database-Design-Migration.md § 5](./TMS-Database-Design-Migration.md#5.-migrations)
4. **Build frontend** → [TMS-Repository-Architecture.md § 5](./TMS-Repository-Architecture.md#5.-frontend-project-structure-(next.js))
5. **Test** → [TMS-Technology-Stack-Standard.md § 3.11](./TMS-Technology-Stack-Standard.md#3.11-testing)
6. **Deploy** → [TMS-Deployment-CI-CD.md § 2](./TMS-Deployment-CI-CD.md#2.-deployment-pipeline)

---

## System is slow, diagnose it

1. **Understand architecture** → [TMS-Platform-Big-Picture.md § 6](./TMS-Platform-Big-Picture.md#6.-real-time-synchronization-flow)
2. **Identify bottleneck** → [TMS-Troubleshooting-Monitoring.md § 3](./TMS-Troubleshooting-Monitoring.md#3.-troubleshooting-flowcharts)
3. **Measure performance** → [TMS-Troubleshooting-Monitoring.md § 6](./TMS-Troubleshooting-Monitoring.md#6.-performance-profiling)
4. **Optimize** → [TMS-Scalability-Performance.md § 4](./TMS-Scalability-Performance.md#4.-performance-optimization)
5. **Monitor** → [TMS-Troubleshooting-Monitoring.md § 2](./TMS-Troubleshooting-Monitoring.md#2.-monitoring-infrastructure)

---

## Moving from 1K to 10K users

1. **Assess current state** → [TMS-Scalability-Performance.md § 2.1](./TMS-Scalability-Performance.md#2.1-current-state-(single-instance))
2. **Plan phases** → [TMS-Scalability-Performance.md § 2.2-2.4](./TMS-Scalability-Performance.md#2.2-phase-1:-database-optimization-(500-2k-users))
3. **Execute Phase 1-3** → Follow phases in scalability guide
4. **Setup monitoring** → [TMS-Troubleshooting-Monitoring.md § 2-3](./TMS-Troubleshooting-Monitoring.md#2.-monitoring-infrastructure)
5. **Document changes** → Update this documentation

---

# 📋 Documentation Maintenance Checklist

- [ ] Update all docs when architecture changes
- [ ] Add new runbooks to Operations guide when new procedures created
- [ ] Update scaling guide when hitting new bottleneck thresholds
- [ ] Review all docs quarterly for accuracy
- [ ] Update version numbers and dates
- [ ] Keep internal links working
- [ ] Add examples from real deployments

---

# 🔗 External References

- [PostgreSQL Documentation](https://www.postgresql.org/docs/)
- [NestJS Documentation](https://docs.nestjs.com/)
- [Next.js Documentation](https://nextjs.org/docs)
- [Angular Documentation](https://angular.io/docs)
- [Socket.IO Documentation](https://socket.io/docs/)
- [BullMQ Documentation](https://docs.bullmq.io/)
- [Kubernetes Documentation](https://kubernetes.io/docs/)
- [Prometheus Documentation](https://prometheus.io/docs/)

---

# 📝 Document Metadata

| Aspect | Details |
|--------|---------|
| **Total Documents** | 8 comprehensive guides |
| **Total Pages** | ~150+ pages of content |
| **Last Updated** | April 3, 2026 |
| **Maintenance Cycle** | Quarterly reviews |
| **Version** | 1.0 (Stable) |

---

# 💡 Tips for Using This Documentation

1. **Use Ctrl+F** to search within documents
2. **Follow links** to related sections
3. **Check diagrams** for visual understanding
4. **Copy code examples** and adapt to your use case
5. **Run commands** in your environment
6. **Document your deviations** in a project README
7. **Share learnings** with the team

---

# 🆘 Need Help?

| If you need... | Look at... | Time |
|---|---|---|
| System overview | Big Picture architecture | 30 min |
| Setup instructions | Repository architecture + Tech stack | 1 hour |
| To fix an issue | Troubleshooting flowchart | 15 min |
| To scale system | Scalability guide § 2 | 2 hours |
| To deploy code | CI/CD guide § 2-5 | 1 hour |
| To maintain system | Operations guide | Ongoing |

---

**Documentation Version:** 1.0  
**Last Updated:** April 3, 2026  
**Maintained By:** TMS Documentation Team  
**Next Review:** July 3, 2026  
**Status:** 🟢 Active & Current
