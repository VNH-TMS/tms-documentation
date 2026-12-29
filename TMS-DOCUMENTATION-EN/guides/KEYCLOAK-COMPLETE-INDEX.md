---
title: TMS Keycloak Implementation - Complete Index & Navigation
doc-type: Implementation Guide / Index
author: TMS Implementation Team
status: Active
version: 2.0
last-updated: 2026-04-18
classification: Internal – Implementation
---

# 🔐 TMS Keycloak Implementation - Complete Guide Index

This document indexes all Keycloak-related guides for TMS implementation. Use this to navigate the correct documentation for your task.

---

## 📂 Documentation Structure

### **Phase 1: System Setup & Deployment**

For **DevOps/Operators** - Getting Keycloak running on Ubuntu VMware

| Guide | Purpose | Time | Audience |
|-------|---------|------|----------|
| [KEYCLOAK-UBUNTU-SETUP-COMPLETE.md](operator/KEYCLOAK-UBUNTU-SETUP-COMPLETE.md) | **START HERE** - Complete setup with all errors & fixes | 1-2 hrs | Operators |
| [KEYCLOAK-TROUBLESHOOTING.md](operator/KEYCLOAK-TROUBLESHOOTING.md) | Error reference with solutions for 16 common errors | Reference | Operators |
| [KEYCLOAK-IMPLEMENTATION-GUIDE.md](../../KEYCLOAK-IMPLEMENTATION-GUIDE.md) | Original detailed guide from project root | Reference | Everyone |

### **Phase 2: Configuration & Realm Setup**

For **Admins/Architects** - Creating realm, clients, roles, users

**Steps:**
1. Login to Admin Console: http://192.168.21.129:8081
2. Follow Phase 3 in [KEYCLOAK-IMPLEMENTATION-GUIDE.md](../../KEYCLOAK-IMPLEMENTATION-GUIDE.md)
3. Create:
   - ✅ Realm: `tms`
   - ✅ 3 Clients (see section below)
   - ✅ 3 Roles (see section below)
   - ✅ 2 Test Users (see section below)

### **Phase 3: Backend Integration**

For **Backend Developers** - NestJS integration with Keycloak

Coming soon: `TMS-Keycloak-Backend-Integration.md`  
Reference: Phase 4 in [KEYCLOAK-IMPLEMENTATION-GUIDE.md](../../KEYCLOAK-IMPLEMENTATION-GUIDE.md)

### **Phase 4: Frontend Integration**

For **Frontend Developers** - React/Next.js/Angular with Keycloak-JS

Coming soon: `TMS-Keycloak-Frontend-Integration.md`  
Reference: Phase 5 in [KEYCLOAK-IMPLEMENTATION-GUIDE.md](../../KEYCLOAK-IMPLEMENTATION-GUIDE.md)

---

## 🎯 Quick Start by Role

### **👨‍💻 I'm a Backend Developer**

1. Read: [TMS Task Domain Spec (Revised)](../architecture/platform/TMS-Task-Domain-Spec-REVISED.md)
2. Read: [TMS Database Design (Complete)](../architecture/platform/TMS-Database-Design-COMPLETE.md)
3. Setup Database (create schema)
4. Implement Auth module (waiting for integration guide)
5. Integrate with Keycloak (waiting for integration guide)

### **🎨 I'm a Frontend Developer**

1. Understand Keycloak OAuth2/OIDC flow
2. Install keycloak-js library
3. Create AuthContext/Provider
4. Implement login redirect
5. Handle token storage & refresh
6. Call backend with Authorization header

### **🏗️ I'm an Architect**

1. Review: [TMS Task Domain Spec (Revised)](../architecture/platform/TMS-Task-Domain-Spec-REVISED.md) - Business logic
2. Review: [TMS Database Design (Complete)](../architecture/platform/TMS-Database-Design-COMPLETE.md) - Schema
3. Review: [KEYCLOAK-IMPLEMENTATION-GUIDE.md](../../KEYCLOAK-IMPLEMENTATION-GUIDE.md) - Phase 3 (Keycloak config)
4. Understand: 3 Keycloak roles vs database group roles (see section below)

### **🔧 I'm a DevOps/Operator**

1. **START**: [KEYCLOAK-UBUNTU-SETUP-COMPLETE.md](operator/KEYCLOAK-UBUNTU-SETUP-COMPLETE.md)
2. If errors occur: [KEYCLOAK-TROUBLESHOOTING.md](operator/KEYCLOAK-TROUBLESHOOTING.md)
3. Set up auto-start systemd service
4. Configure Cloudflare Tunnel (optional)
5. Monitor health continuously

> Security note: Do not store credentials (Docker tokens, secrets) in documentation. Use GitHub Actions Secrets / a secret manager.

## 🔑 Keycloak Configuration Details

### Clients to Create (Phase 3.2)

| Client | Type | Domain | Dev Port | Redirect URIs |
|--------|------|--------|----------|---------------|
| **tms-gateway** | Confidential | api.clound.io.vn | 3001 | `https://api.clound.io.vn/*` + `http://192.168.21.129:3001/*` + `http://localhost:3001/*` |
| **tms-admin** | Public | admin.clound.io.vn | 3000 | `https://admin.clound.io.vn/*` + `http://192.168.21.129:3000/*` + `http://localhost:3000/*` |
| **tms-client** | Public | app.clound.io.vn | 3000 | `https://app.clound.io.vn/*` + `http://192.168.21.129:3000/*` + `http://localhost:3000/*` |

**Key Points:**
- **Confidential** clients have Client Secret (for backend)
- **Public** clients have NO Client Secret (for frontend SPA)
- Each client needs separate Web Origins configured

### Roles to Create (Phase 3.3)

⚠️ **IMPORTANT:** Only 3 Keycloak roles - Group roles are in database!

| Role | Keycloak | Database | Meaning |
|------|----------|----------|---------|
| **tms-admin** | ✅ | - | System administrator (quản lý toàn bộ hệ thống) |
| **tms-user** | ✅ | - | Regular user (có thể là group owner hoặc staff) |
| **tms-operator** | ✅ | - | Dự phòng cho future (moderator, support) |
| **owner** | - | ✅ | User tạo group (managed in group_members table) |
| **staff** | - | ✅ | Member của group (managed in group_members table) |

**Why separate?**
- Keycloak roles = system-level permissions (admin, user, etc.)
- Database roles = context-level permissions (group owner, staff, etc.)
- **Flexibility:** User can be `tms-user` + owner of Group A + staff of Group B

### Test Users to Create (Phase 3.4)

| Username | Password | Keycloak Role | Purpose |
|----------|----------|---|---------|
| **staffuser** | <TEMP_PASSWORD> | tms-user | Regular user (can be staff in groups) |
| **adminuser** | <TEMP_PASSWORD> | tms-admin | System administrator |

---

## 🗄️ Database Architecture

### Core Tables

| Table | Purpose |
|-------|---------|
| `users` | Mirror from Keycloak (id, email, keycloak_id, keycloak_role) |
| `groups` | Team/group definitions (id, name, owner_id) |
| `group_members` | Group membership (group_id, user_id, role: owner\|staff) |
| `tasks` | All tasks - personal and group (id, context, execution_status, approval_status, etc.) |
| `unassigned_tasks` | Backup pool when staff leaves group |

**See:** [TMS-Database-Design-COMPLETE.md](../architecture/platform/TMS-Database-Design-COMPLETE.md)

---

## 📋 Task Management Business Logic

### Personal Tasks
- **Owner:** User who created
- **Privacy:** Only creator sees
- **Approval:** None (direct ownership)
- **States:** Todo → Processing → Done

### Group Tasks
- **Owner:** Group leader
- **Members:** Can see all group tasks
- **Approval:** Leader must approve staff work
- **States:** Todo → Processing → Done (+ approval: pending/approved/rejected)

### Individual Tasks (Subtasks)
- **Assigned to:** One staff member
- **Approval Required:** Leader reviews and approves/rejects
- **Rejection Feedback:** Leader can add feedback message
- **Rework:** Staff can reopen rejected tasks and resubmit

**See:** [TMS-Task-Domain-Spec-REVISED.md](../architecture/platform/TMS-Task-Domain-Spec-REVISED.md)

---

## 🚀 Implementation Roadmap

### Week 1: Infrastructure
- [ ] Deploy Keycloak on Ubuntu VMware (Phase 1)
- [ ] Configure realm, clients, roles, users (Phase 2)
- [ ] Create database schema with migrations
- [ ] Set up auto-start systemd service

### Week 2: Backend
- [ ] Implement Keycloak Auth module
- [ ] Create CRUD endpoints for tasks/groups
- [ ] Implement approval workflow logic
- [ ] Add authorization guards for group owner/staff

### Week 3: Frontend
- [ ] Implement Keycloak login for both frontend apps (tms-admin & tms-client)
- [ ] Create task management UI
- [ ] Implement group management UI
- [ ] Add approval/rejection UI for leaders

### Week 4: E2E Testing & Hardening
- [ ] Test login flows for both frontend apps (tms-admin & tms-client)
- [ ] Test group creation/membership
- [ ] Test approval workflow (submit → approve/reject)
- [ ] Test staff leaving group (unassigned pool)
- [ ] Load testing & performance tuning

---

## 📞 Troubleshooting Quick Links

**Problem?** Find by symptom:

| Symptom | Error # | Solution |
|---------|---------|----------|
| Can't run `docker-compose` | #2 | Upgrade to v5.1.2+ |
| Permission denied running docker | #1 | Run `newgrp docker` |
| Port 8080 already in use | #3 | Change to port 8081 |
| Network ens33 DOWN | #5 | Run `sudo ip link set ens33 up` |
| DNS not resolving | #6 | Change to 8.8.8.8 in `/etc/resolv.conf` |
| Database won't connect | #8 | Check PostgreSQL logs, restart |
| Keycloak login fails | #9 | Verify KC_BOOTSTRAP_ADMIN_* env vars |
| Realm not found | #10 | Create realm via admin console |
| Login doesn't redirect back | #15 | Add URL to Valid Redirect URIs |

**Full reference:** [KEYCLOAK-TROUBLESHOOTING.md](operator/KEYCLOAK-TROUBLESHOOTING.md)

---

## ✅ Verification Checklist

### After Phase 1 (Deployment)
- [ ] `docker-compose ps` shows 2 healthy containers
- [ ] `curl http://localhost:8080/auth/realms/master` returns JSON
- [ ] Can access http://192.168.21.129:8081 in browser
- [ ] Can login to admin console with admin credentials

### After Phase 2 (Configuration)
- [ ] Realm "tms" exists
- [ ] 3 clients created with correct names
- [ ] 3 roles created: tms-admin, tms-user, tms-operator
- [ ] 2 test users created with correct roles
- [ ] Can login as staffuser / adminuser

### After Phase 3 (Database)
- [ ] Database schema created
- [ ] All tables exist with correct columns
- [ ] Foreign key constraints working
- [ ] Can insert test data

### After Phase 4-5 (Backend/Frontend)
- [ ] Backend reads Keycloak JWKS successfully
- [ ] Backend validates JWT tokens
- [ ] Frontend redirects to Keycloak login
- [ ] Frontend can call protected backend endpoints

---

## 📚 Related Architecture Documents

- [TMS-Task-Domain-Spec-REVISED.md](../architecture/platform/TMS-Task-Domain-Spec-REVISED.md) - Business logic
- [TMS-Database-Design-COMPLETE.md](../architecture/platform/TMS-Database-Design-COMPLETE.md) - Database schema
- [KEYCLOAK-IMPLEMENTATION-GUIDE.md](../../KEYCLOAK-IMPLEMENTATION-GUIDE.md) - Original comprehensive guide
- [KEYCLOAK-UBUNTU-SETUP-COMPLETE.md](operator/KEYCLOAK-UBUNTU-SETUP-COMPLETE.md) - Deployment steps with errors
- [KEYCLOAK-TROUBLESHOOTING.md](operator/KEYCLOAK-TROUBLESHOOTING.md) - Error reference

---

## 🎓 Learning Path

**New to Keycloak?**
1. Understand OAuth2/OIDC concepts (external resource)
2. Understand Keycloak architecture (realms, clients, roles, users)
3. Practice Phase 1-2 manually (don't try to automate yet)
4. Read business logic section (understand task states)
5. Dive into integration (backend/frontend)

**Have Keycloak experience?**
1. Skim Phase 1 (deployment section)
2. Review Phase 2 (realm/client/role config)
3. Review business logic (personal vs group tasks)
4. Jump to backend integration

---

## 🔄 Version History

| Version | Date | Changes |
|---------|------|---------|
| 2.0 | 2026-04-12 | Updated for 3 clients, 3 roles, business logic |
| 1.0 | 2026-04-10 | Initial version with 2 clients, 4 roles |

---

**Last Updated:** 2026-04-12  
**Status:** Complete & Ready for Implementation  
**Next Step:** [KEYCLOAK-UBUNTU-SETUP-COMPLETE.md](operator/KEYCLOAK-UBUNTU-SETUP-COMPLETE.md)
