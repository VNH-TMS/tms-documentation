---
title: DevOps Operator Onboarding - TMS Operations First Steps
doc-type: Guide / Onboarding
author: TMS DevOps Team
status: Active
version: 1.0
last-updated: 2026-04-18
classification: Internal – Onboarding
target-audience: DevOps/infrastructure team
---

# 🔧 DevOps Operator Onboarding - TMS Operations First Steps

**Time:** 2-3 hours  
**Goal:** Understand TMS infrastructure + first operational task  
**Prerequisites:** Docker, Linux basics, basic networking knowledge

---

## Day 1: Understanding the System

### 1.1 Architecture Overview (20 mins)

TMS has 2 frontend applications + 1 backend API:
```
┌──────────────────────────────────────────────────┐
│ Users (via browsers)                             │
└──────┬───────────────────────────────────────────┘
       │
       ▼
  ┌──────────────────┐
  │ Keycloak         │  ← Auth gateway
  │ (Port 8081)      │     (Login/tokens)
  └────────┬─────────┘
           │
    ┌──────┴──────────┐
    │                 │
    ▼                 ▼
 ┌────────┐     ┌──────────┐
 │ Admin  │     │ Client   │  ← Frontend Apps (Next.js)
 │(3000)  │     │ (3000)   │     (Separate instances)
 └────┬───┘     └─────┬────┘
      │               │
      └───────┬───────┘  ← Both call API
              │
              ▼
        ┌──────────────┐
        │ Backend API  │  ← API only (no UI)
        │ (3000)       │     (Business logic)
        └──────┬───────┘
               │
               ▼
        ┌──────────────┐
        │ PostgreSQL   │  ← Database
        │ (5432)       │
        └──────────────┘
```

**Key services:**
- **Keycloak:** Authentication provider (runs on 8081)
- **Admin Portal:** Next.js web app (runs on 3000, separate instance) - for administrators
- **Client App:** Next.js web app (runs on 3000, separate instance) - for end-users
- **API Gateway:** NestJS REST gateway (runs on 3001) - routes to microservices
- **Domain Services:** NestJS microservices (user, task, group, chat, notification) - internal
- **PostgreSQL:** Database (runs on 5432) - stores all data

**How users interact:**
1. User opens browser → goes to Admin (admin.clound.io.vn) or Client (app.clound.io.vn)
2. Redirected to Keycloak login
3. After login, Keycloak returns JWT token
4. Frontend stores token, user sees app UI
5. Frontend calls Backend API with token
6. Backend validates token, queries database
7. Backend returns data to frontend
8. User sees results in UI

### 1.2 Read These (30 mins)

1. [Keycloak Ubuntu Setup](../../guides/operator/Keycloak-Ubuntu-Setup.md) - Understand setup
2. [Keycloak FAQ](../../learning/faq/Keycloak-FAQ.md) - Common issues
3. [Task Management FAQ](../../learning/faq/Task-Management-FAQ.md) - What's the app do?

### 1.3 Know Your Responsibilities (15 mins)

You handle:
- ✅ Keep services running (uptime monitoring)
- ✅ Handle user lockouts (reset password, unlock account)
- ✅ Monitor logs (find errors, bugs)
- ✅ System health (CPU, memory, disk)
- ✅ Backups (daily, tested recovery)
- ✅ Troubleshoot (when things break)

You don't handle:
- ❌ Code changes (backend team)
- ❌ Keycloak admin console (ask team lead)
- ❌ Feature implementation (backend/frontend teams)

---

## Day 2: Hands-On Operations

### 2.1 Access Production Servers (20 mins)

```bash
# SSH to production
ssh ops@192.168.21.129

# Check system health
free -h           # Memory
df -h /            # Disk space
top -b -n 1        # CPU usage

# Expected:
# ├─ Memory: >50% free
# ├─ Disk: >20% free
# └─ CPU: <80% usage
```

### 2.2 Check Services Status (20 mins)

```bash
cd /opt/tms-keycloak

# View container status
docker-compose ps

# Expected all "Up (healthy)":
# NAME              STATUS
# keycloak-postgres Up (healthy)
# keycloak-server   Up (healthy)

# If not healthy, check logs:
docker-compose logs keycloak | tail -50
docker-compose logs postgres | tail -50

# Restart if needed
docker-compose restart keycloak
```

### 2.3 Test User Access (15 mins)

```bash
# Test Keycloak is accessible
curl http://192.168.21.129:8081/admin
# Expected: HTML page returned

# Test gateway API
curl http://192.168.21.129:3001/health
# Expected: { "status": "ok" }

# Test database connection
docker exec keycloak-postgres psql -U keycloak -d keycloak -c "SELECT 1"
# Expected: 1 (meaning connection works)
```

### 2.4 View Keycloak Events (20 mins)

1. Go to http://192.168.21.129:8081/admin
2. Login: admin / <ADMIN_PASSWORD>
3. Left menu → **Events** 
4. See:
   - Who logged in
   - When they logged in
   - If login failed

**What to look for:**
- ❌ Many "LOGIN_ERROR" for same user? Possible brute force
- ❌ Many errors at same time? System problem
- ✅ Normal logins at business hours? Expected

---

## Week 1: Monitoring & Support

### 3.1 Daily Tasks (15 mins/day)

```bash
cd /opt/tms-keycloak

# Check health
docker-compose ps
# All should show "Up (healthy)"

# Check logs for errors
docker-compose logs --tail=20 keycloak | grep ERROR
docker-compose logs --tail=20 postgres | grep ERROR
# Should be none

# Check disk space
df -h /opt/tms-keycloak
# Should be >20% free

# Backup database (if automated: verify it ran)
ls -lh /backups/tms-db-*.sql.gz
# Should have today's backup
```

### 3.2 Support Requests (30 mins)

**When user says: "I can't login"**
```bash
1. Try logging in yourself:
   curl -X POST http://192.168.21.129:8081/auth/realms/tms/protocol/openid-connect/token \
       -d "username=testuser&password=<USER_PASSWORD>" ...
   # Expected: Error message showing what's wrong

2. Check Keycloak events (admin console → Events)
   # See if user account locked?

3. If locked after N attempts:
   # Admin console → Users → [user] → Credentials → Unlock

4. If password wrong:
   # Admin console → Users → [user] → Credentials → Set password
```

**When user says: "The app is slow"**
```bash
1. Check CPU/memory/disk:
   top -b -n 1 | head -15
   free -h
   
2. If high CPU:
   # Check what process: top (interactive)
   
3. If high memory:
   # Check which container: docker stats
   
4. If low disk:
   # Check what's using: du -sh /opt/tms-keycloak/*
   # Remove old logs if needed: docker-compose logs > /dev/null
```

**When service is down**:
```bash
# Restart the service
docker-compose restart keycloak
# or
docker-compose restart postgres
# or restart all
docker-compose restart

# Monitor restart
docker-compose logs -f keycloak
# Wait for "Listening on: http://0.0.0.0:8080"

# Verify it's back
curl http://192.168.21.129:8081 -I
# Expected: HTTP 200 or redirect
```

### 3.3 Learn Common Problems (1 hour)

Read: [Keycloak FAQ](../../learning/faq/Keycloak-FAQ.md) - all 16 errors

For each error, know:
- What causes it
- How to fix it
- How to prevent it

---

## Quick Reference

### Service Control
```bash
cd /opt/tms-keycloak

# Start all
docker-compose up -d

# Stop all
docker-compose down

# Restart specific
docker-compose restart keycloak
docker-compose restart postgres

# View logs
docker-compose logs -f keycloak
docker-compose logs postgres

# Rebuild containers
docker-compose down -v
rm -rf data/
docker-compose up -d
```

### User Management
```bash
# Reset password
# Go to: http://192.168.21.129:8081/admin
# Users → [name] → Credentials → Set password

# Unlock account
# Go to: http://192.168.21.129:8081/admin
# Users → [name] → Credentials → Unlock

# View login history
# Go to: http://192.168.21.129:8081/admin
# Events tab
```

### System Checks
```bash
# Space check
df -h /opt/tms-keycloak

# Memory check
free -h

# CPU check
top -b -n 1 | head -15

# Network check
ping 8.8.8.8
curl https://google.com

# DNS check
nslookup google.com

# Container health
docker ps
docker ps -a  # including stopped
```

### Database
```bash
# Backup manually
docker exec keycloak-postgres pg_dump -U keycloak -d keycloak > backup.sql

# Restore from backup
docker exec -i keycloak-postgres psql -U keycloak -d keycloak < backup.sql

# Check DB size
docker exec keycloak-postgres psql -U keycloak -d keycloak -c "\l+"
```

---

## When You're Stuck

**Service won't start**
→ Check logs: `docker-compose logs keycloak | tail -50`
→ See [Keycloak FAQ](../../learning/faq/Keycloak-FAQ.md)

**Database connection error**
→ Check postgres health: `docker-compose ps postgres`
→ Should show "Up (healthy)"

**High disk usage**
→ Check where: `du -sh /opt/tms-keycloak/*`
→ Remove old backups or logs as needed

**Can't access admin console**
→ Check Keycloak running: `docker-compose ps keycloak`
→ Wait 60+ seconds for startup if just restarted

**Passwords not working anywhere**
→ Check PostgreSQL is up: `docker-compose ps postgres`
→ Restart: `docker-compose restart postgres keycloak`

---

## Checklist: First Month

- [ ] Understand TMS 3-app architecture
- [ ] Read Keycloak setup guide
- [ ] Access production servers
- [ ] View Keycloak admin console
- [ ] Check services running
- [ ] Monitor logs daily
- [ ] Handle 2+ support requests
- [ ] Know how to reset user password
- [ ] Know how to unlock locked account
- [ ] Know how to restart services
- [ ] View user login history
- [ ] Know all 16 common Keycloak errors

---

## Escalation Path

When you can't fix:

1. **Check docs first:**
   - [Keycloak FAQ](../../learning/faq/Keycloak-FAQ.md)
   - [Database FAQ](../../learning/faq/Database-FAQ.md)

2. **Ask backend team:**
   - "Backend queries are slow"
   - "API returning 500 errors"

3. **Ask database team:**
   - "Database disconnects"
   - "Backup failing"

4. **Ask Keycloak admin:**
   - "Need to create new role"
   - "Need to change Keycloak settings"

---

**Welcome to TMS Operations! 🎉**

You keep TMS running. Thank you for that.

**Questions?** Ask team lead  
**Problem?** See [Keycloak FAQ](../../learning/faq/Keycloak-FAQ.md) first
