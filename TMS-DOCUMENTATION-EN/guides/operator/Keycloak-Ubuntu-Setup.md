---
title: Keycloak Setup on Ubuntu 20.04 (Clean Guide)
doc-type: Guide / Operator
author: TMS DevOps Team
status: Active
version: 1.0
last-updated: 2026-04-18
classification: Internal – Operational Guide
target-audience: DevOps/infrastructure team
---

# 🔐 Keycloak Setup on Ubuntu 20.04 - Quick Start

**Time Required:** 45 minutes  
**Difficulty:** Intermediate (Docker + network knowledge)  
**Target:** VMware Ubuntu VM or Linux server

---

## Prerequisites

✅ **Before starting, verify you have:**

```bash
# 1. Check Docker installed
docker --version
# Expected: Docker version 20.10+ 

# 2. Check Docker Compose installed  
docker-compose --version
# Expected: Docker Compose version 5.0+ (must be v2 syntax support)

# 3. Check internet connectivity
curl -I https://hub.docker.com
# Expected: HTTP 200

# 4. Check available system resources
free -h
# Need: At least 2GB RAM free

# 5. Check disk space
df -h /
# Need: At least 5GB free space

# 6. Check network access to Docker Hub
ping hub.docker.com
# Expected: Responsive

# 7. Check you can write to /opt
ls -ld /opt
# Should show: drwxr-xr-x (writable)
```

---

## Step 1: Prepare System

### 1.1 Create Directory Structure
```bash
# Create Keycloak data directory
sudo mkdir -p /opt/tms-keycloak/data/postgres
sudo mkdir -p /opt/tms-keycloak/data/keycloak

# Set correct permissions (Docker containers can write)
sudo chown -R 1000:1000 /opt/tms-keycloak/data/
sudo chmod -R 755 /opt/tms-keycloak/data/

# Verify
ls -la /opt/tms-keycloak/
# Expected: postgres/ and keycloak/ subdirectories exist
```

### 1.2 Create Environment File
```bash
# Create .env file for Docker Compose
sudo nano /opt/tms-keycloak/.env
```

Paste this content:
```env
# Keycloak Configuration
KEYCLOAK_ADMIN=admin
KC_BOOTSTRAP_ADMIN_USERNAME=admin
KC_BOOTSTRAP_ADMIN_PASSWORD=CHANGE_ME_ADMIN_PASSWORD

# Database Configuration
POSTGRES_DB=keycloak
POSTGRES_USER=keycloak
POSTGRES_PASSWORD=CHANGE_ME_DB_PASSWORD

# Services
KEYCLOAK_HOSTNAME=192.168.21.129
KEYCLOAK_HOSTNAME_PORT=8081

# Logging
KEYCLOAK_LOGLEVEL=INFO
```

**Security Note:** Change `KC_BOOTSTRAP_ADMIN_PASSWORD` to something secure for production.

Save file: <kbd>Ctrl+X</kbd>, <kbd>Y</kbd>, <kbd>Enter</kbd>

---

## Step 2: Create Docker Compose File

### 2.1 Create docker-compose.yml
```bash
sudo nano /opt/tms-keycloak/docker-compose.yml
```

Paste this content:
```yaml
version: '3.8'

services:
  postgres:
    image: postgres:14-alpine
    container_name: keycloak-postgres
    environment:
      POSTGRES_DB: ${POSTGRES_DB}
      POSTGRES_USER: ${POSTGRES_USER}
      POSTGRES_PASSWORD: ${POSTGRES_PASSWORD}
    volumes:
      - ./data/postgres:/var/lib/postgresql/data
    ports:
      - "5432:5432"
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U ${POSTGRES_USER}"]
      interval: 10s
      timeout: 5s
      retries: 5
      start_period: 30s
    restart: unless-stopped

  keycloak:
    image: keycloak/keycloak:latest
    container_name: keycloak-server
    environment:
      KC_BOOTSTRAP_ADMIN_USERNAME: ${KC_BOOTSTRAP_ADMIN_USERNAME}
      KC_BOOTSTRAP_ADMIN_PASSWORD: ${KC_BOOTSTRAP_ADMIN_PASSWORD}
      KC_DB: postgres
      KC_DB_URL: jdbc:postgresql://postgres:5432/${POSTGRES_DB}
      KC_DB_USERNAME: ${POSTGRES_USER}
      KC_DB_PASSWORD: ${POSTGRES_PASSWORD}
      KC_HOSTNAME: ${KEYCLOAK_HOSTNAME}
      KC_HOSTNAME_PORT: ${KEYCLOAK_HOSTNAME_PORT}
      KC_PROXY: edge
      KEYCLOAK_LOGLEVEL: ${KEYCLOAK_LOGLEVEL}
      KC_LOG_LEVEL: ${KEYCLOAK_LOGLEVEL}
    command: start
    ports:
      - "8081:8080"
    depends_on:
      postgres:
        condition: service_healthy
    healthcheck:
      test: ["CMD", "curl", "-f", "http://localhost:8080/health/live"]
      interval: 30s
      timeout: 10s
      retries: 5
      start_period: 60s
    volumes:
      - ./data/keycloak:/opt/keycloak/data
    restart: unless-stopped
```

Save file: <kbd>Ctrl+X</kbd>, <kbd>Y</kbd>, <kbd>Enter</kbd>

---

## Step 3: Start Services

### 3.1 Launch Containers
```bash
# Navigate to directory
cd /opt/tms-keycloak

# Load environment variables
export $(cat .env | xargs)

# Start services in background
docker-compose up -d

# Expected output:
# Creating keycloak-postgres ... done
# Creating keycloak-server ... done
```

### 3.2 Wait for Startup
```bash
# Watch startup logs
docker-compose logs -f keycloak

# Look for this message:
# "Listening on: http://0.0.0.0:8080"

# Once you see "Listening on", press Ctrl+C to exit logs
# Wait 60+ seconds total for full JVM warmup
```

### 3.3 Verify Services Running
```bash
# Check container status
docker-compose ps

# Expected:
# NAME                STATUS              PORTS
# keycloak-postgres   Up (healthy)       5432/tcp
# keycloak-server     Up (healthy)       0.0.0.0:8081->8080/tcp

# If either shows "Restarting", check logs:
docker-compose logs postgres
docker-compose logs keycloak
```

---

## Step 4: Initial Configuration

### 4.1 Access Admin Console
Open browser: `http://192.168.21.129:8081/admin`

Login with:
- **Username:** admin
- **Password:** (the one you set in `/opt/tms-keycloak/.env`)

You should see Keycloak admin dashboard.

### 4.2 Create Realm "tms"

1. Click **Master** dropdown (top-left)
2. Click **Create Realm** button
3. **Name:** tms
4. **Display name:** TMS Application
5. Click **Create**

You're now in realm "tms" (see "tms" in top-left)

### 4.3 Create Three Clients

#### Client 1: tms-gateway (Confidential - API Gateway)

1. Left menu → **Clients**
2. Click **Create Client**
3. **Client ID:** tms-gateway
4. **Client Protocol:** openid-connect
5. Click **Next**
6. **Authentication flow**: ON (Standard & Implicit)
7. **Service account roles**: ON
8. Click **Save**

Configure:
1. **Access Type:** Confidential
2. **Root URL:** http://localhost:3001
3. **Valid Redirect URIs:** http://localhost:3001/*
4. Click **Save**

Get secret:
1. **Credentials** tab
2. Copy **Secret** value (save somewhere safe)
3. This goes in `tms-gateway/.env` as `KEYCLOAK_CLIENT_SECRET`

#### Client 2: tms-admin (Public - Angular)

1. **Clients** → **Create Client**
2. **Client ID:** tms-admin
3. **Client Protocol:** openid-connect
4. Click **Next**
5. **Authentication flow**: ON (Standard, Implicit, Hybrid)
6. Click **Save**

Configure:
1. **Access Type:** Public
2. **Root URL:** http://admin.clound.io.vn
3. **Valid Redirect URIs:** 
  - http://admin.clound.io.vn/*
  - http://localhost:3000/*
4. **Valid Post Logout Redirect URIs:** http://admin.clound.io.vn/
5. **Web Origins:** http://admin.clound.io.vn
6. Click **Save**

#### Client 3: tms-client (Public - Next.js)

1. **Clients** → **Create Client**
2. **Client ID:** tms-client
3. **Client Protocol:** openid-connect
4. Click **Next**
5. **Authentication flow**: ON (Standard, Implicit, Hybrid)
6. Click **Save**

Configure:
1. **Access Type:** Public
2. **Root URL:** http://app.clound.io.vn
3. **Valid Redirect URIs:** 
  - http://app.clound.io.vn/*
  - http://localhost:3000/*
   - https://app.clound.io.vn/*
4. **Valid Post Logout Redirect URIs:** http://app.clound.io.vn/
5. **Web Origins:** 
  - http://app.clound.io.vn
   - https://app.clound.io.vn
6. Click **Save**

### 4.4 Create Three Roles

1. Left menu → **Realm Roles**
2. Click **Create Role**
3. Create these three roles:
   - **Name:** tms-admin
   - **Name:** tms-user
   - **Name:** tms-operator

Each time:
- Enter name
- Click **Create**

### 4.5 Create Initial User

1. Left menu → **Users**
2. Click **Add User**
3. **Username:** testuser
4. **Email:** test@example.com
5. **First Name:** Test
6. **Last Name:** User
7. Click **Create**

Set password:
1. **Credentials** tab
2. Click **Set password**
3. **Password:** <TEMP_PASSWORD>
4. **Temporary:** OFF (not temporary)
5. Click **Set Password**

Assign roles:
1. **Role mapping** tab
2. **Assign role** 
3. Select `tms-user`
4. Click **Assign**

---

## Step 5: Verification

### 5.1 Test Admin Console Access
✅ Can login to http://192.168.21.129:8081/admin

### 5.2 Test Client Configuration
```bash
# Test backend client connection
curl -X POST http://192.168.21.129:8081/auth/realms/tms/protocol/openid-connect/token \
  -d "grant_type=client_credentials" \
  -d "client_id=tms-gateway" \
  -d "client_secret=YOUR_SECRET_HERE" \
  -d "client_assertion_type=urn:ietf:params:oauth:client-assertion-type:jwt-bearer"

# Expected: JSON response with access_token
```

### 5.3 Test User Login
1. Logout from admin console
2. Go to: http://192.168.21.129:8081/realms/tms/account
3. Login with testuser / <TEMP_PASSWORD>
4. Should see account management page

---

## Step 6: Basic Operations

### Start Services
```bash
cd /opt/tms-keycloak
docker-compose up -d
```

### Stop Services
```bash
cd /opt/tms-keycloak
docker-compose down
```

### View Logs
```bash
cd /opt/tms-keycloak
docker-compose logs -f keycloak    # Keycloak logs
docker-compose logs -f postgres    # Database logs
```

### Restart Services
```bash
cd /opt/tms-keycloak
docker-compose restart
```

---

## Configuration Summary

| Component | Location | Port | Credentials |
|---|---|---|---|
| Keycloak Admin | http://192.168.21.129:8081/admin | 8081 | admin / (set in `/opt/tms-keycloak/.env`) |
| PostgreSQL | localhost | 5432 | keycloak / (set in `/opt/tms-keycloak/.env`) |
| Realm | tms | - | - |

| Client | Type | Access | Purpose |
|---|---|---|---|
| tms-gateway | Confidential | API | Public API gateway |
| tms-admin | Public | Web | Angular admin portal |
| tms-client | Public | Web | Next.js client app |

| User | Password | Roles |
|---|---|---|
| admin | (set in `/opt/tms-keycloak/.env`) | - (master admin) |
| testuser | <TEMP_PASSWORD> | tms-user |

---

## Troubleshooting

### Issue: Container won't start
```bash
# Check logs for errors
docker-compose logs keycloak | tail -20

# If permission denied:
sudo chown -R 1000:1000 /opt/tms-keycloak/data/

# If port conflict:
lsof -i :8081
# Kill the process, then restart
```

### Issue: Can't access admin console
```bash
# Wait longer (first startup takes 60+ seconds)
docker-compose logs keycloak | grep "Listening"

# Check network connectivity
ping 192.168.21.129
curl http://192.168.21.129:8081
```

### Issue: Database won't connect
```bash
# Check postgres is healthy
docker-compose ps postgres
# Should show: Up (healthy)

# Check postgres logs
docker-compose logs postgres | tail -20
# Look for: "ready to accept connections"
```

**For detailed troubleshooting:** See [Keycloak FAQ](../../learning/faq/Keycloak-FAQ.md)

---

## Next Steps

1. ✅ Keycloak is running
2. → Configure TMS backend to use Keycloak
3. → Deploy admin portal (Angular)
4. → Deploy client app (Next.js)
5. → Test full login flow

See: [Backend Integration Guide](../developer/Keycloak-Backend-Integration.md) (TBD)

---

## Maintenance

### Daily
- Monitor: `docker-compose ps` (all containers up?)
- Monitor: `docker stats` (resource usage normal?)

### Weekly
- Check logs for errors: `docker-compose logs keycloak | grep ERROR`
- Verify backups (if configured)

### Monthly
- Review Keycloak events log (Users → Events)
- Update TMS applications if new versions available
- Test backup/restore procedure

### Yearly
- Review security settings
- Audit user accounts
- Test disaster recovery plan

---

## Quick Reference

```bash
# Navigate to Keycloak directory
cd /opt/tms-keycloak

# Start everything
docker-compose up -d

# Stop everything
docker-compose down

# View status
docker-compose ps

# View logs (follow)
docker-compose logs -f

# Restart a service
docker-compose restart keycloak

# Rebuild containers
docker-compose down -v
docker-compose up -d
```

---

**Status:** ✅ For Production Setup  
**Last Updated:** 2026-04-12  
**See Also:** [Keycloak FAQ](../../learning/faq/Keycloak-FAQ.md) | [ADR-001: Keycloak OAuth2](../decisions/ADR-001-Keycloak-OAuth2.md)
