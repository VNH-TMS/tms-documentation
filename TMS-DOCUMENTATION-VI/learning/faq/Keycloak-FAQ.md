---
title: TMS Keycloak FAQ - Frequently Asked Questions & Troubleshooting
doc-type: Learning / FAQ
author: TMS Support Team
status: Active
version: 1.0
last-updated: 2026-04-18
classification: Internal – Support / Learning
---

# 🔐 Keycloak FAQ - Common Questions & Problems

**This document contains:**
- Common questions about Keycloak setup & configuration
- Troubleshooting 16 errors encountered during deployment
- Q&A format for easy searching
- Solutions tested on Ubuntu VMware with Docker

---

## Setup & Installation

### Q: When should I use port 8080 vs 8081 for Keycloak?

**A:** Use **8081 for production/shared VMs**
- Port 8080 is commonly used by other services (Angular Admin, old configs)
- Always check: `lsof -i :8080` before deploying
- Change in docker-compose.yml: `ports: - "8081:8080"`

---

### Q: What's the difference between KEYCLOAK_ADMIN and KC_BOOTSTRAP_ADMIN_USERNAME?

**A:** **Use KC_BOOTSTRAP_ADMIN_USERNAME** (Keycloak 20+)
- `KEYCLOAK_ADMIN` is deprecated (Keycloak 17 and older)
- `KC_BOOTSTRAP_ADMIN_USERNAME` is current standard
- Check your Keycloak version: `docker inspect keycloak-server | grep "KEYCLOAK_VERSION"`

---

### Q: Do I need to wait after Keycloak starts?

**A:** Yes, **wait 60+ seconds** for full startup
- Healthcheck starts after 30 seconds (start_period)
- Actual startup may take 60+ seconds for JVM warmup, DB initialization
- Look for: "Listening on: http://0.0.0.0:8080" in logs
- Command: `docker-compose logs keycloak | grep "Listening"`

---

## Docker & Docker Compose

### Q: Error "Permission denied while trying to connect to Docker daemon"

**Problem:** Cannot run docker commands
```
docker ps
# Error: permission denied while trying to connect
```

**Solution:**
```bash
# Add user to docker group
sudo usermod -aG docker $USER

# CRITICAL: Reload group membership
newgrp docker

# Test
docker ps  # Should work now
```

**Why this happens:** User not in docker group  
**Prevention:** Always run `newgrp docker` after adding user

---

### Q: Error "docker-compose version 1.29.2 - ContainerConfig error"

**Problem:** Docker Compose v1 can't understand v3.8 syntax
```
ERROR: Version in "./docker-compose.yml" is unsupported
```

**Solution:**
```bash
# Check old version
docker-compose --version
# Output: Docker Compose version 1.29.2 (BAD)

# Remove & upgrade
sudo rm /usr/local/bin/docker-compose
sudo curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" \
  -o /usr/local/bin/docker-compose
sudo chmod +x /usr/local/bin/docker-compose

# Verify new version
docker-compose --version
# Output: Docker Compose version 5.1.2+ (GOOD)
```

**Why this happens:** Old v1.29 predates v3.8 syntax support  
**Prevention:** Always use Docker Compose 5+

---

### Q: Error "Failed to bind host port 0.0.0.0:8080"

**Problem:** Port 8080 already in use
```
failed to bind host port for 0.0.0.0:8080
```

**Solution Option 1 - Kill Other Service:**
```bash
# Find what's using port
lsof -i :8080
# Example: COMMAND "node" PID 1234 using port

# Kill it
kill -9 1234

# Restart Keycloak
docker-compose up -d
```

**Solution Option 2 - Change Keycloak Port:**
```bash
# Edit docker-compose.yml
nano docker-compose.yml
# Change: ports: - "8080:8080" → - "8081:8080"

# Restart
docker-compose down
sleep 3
docker-compose up -d

# Access at: http://192.168.21.129:8081
```

**Prevention:** Check before deploying: `lsof -i :8080`

---

### Q: Error "Bind mount failed: No such file or directory"

**Problem:** Data directories don't exist
```
ERROR: bind mount failed: file not found
```

**Solution:**
```bash
# Create required directories
mkdir -p /opt/tms-keycloak/data/postgres
mkdir -p /opt/tms-keycloak/data/keycloak

# Verify
ls -la /opt/tms-keycloak/data/
# Expected: postgres/ and keycloak/ directories

# Restart
docker-compose down
docker-compose up -d
```

**Prevention:** Create all directories BEFORE `docker-compose up`

---

## Network & Connectivity

### Q: Error "ens33: Device not found" or "ens33 DOWN"

**Problem:** VM network interface not active
```
ip link show
# Output: ens33: <BROADCAST,MULTICAST> ... (DOWN)

ping google.com
# NETWORK UNREACHABLE
```

**Solution:**
```bash
# Bring interface UP
sudo ip link set ens33 up

# Restart networking
sudo systemctl restart networking

# Apply netplan
sudo netplan apply

# Verify
ip addr show ens33
# Expected: inet 192.168.21.129/24 ... state UP

# Test
ping -c 4 8.8.8.8
# Expected: 4 packets transmitted/received
```

**Why this happens:** VMware VM network misconfiguration  
**Prevention:** Check network on every VM boot: `ip addr show`

---

### Q: Error "DNS resolution failed - SERVFAIL"

**Problem:** DNS broken (using 127.0.0.53 loopback)
```
nslookup google.com
# Server: 127.0.0.1
# ** server can't find google.com: SERVFAIL

ping google.com
# temporary failure in name resolution
```

**Solution:**
```bash
# Check current DNS
cat /etc/resolv.conf

# Change to Google DNS
sudo nano /etc/resolv.conf
# Replace:
# nameserver 127.0.0.53  (OLD)
# With:
# nameserver 8.8.8.8      (NEW)
# nameserver 8.8.4.4      (BACKUP)

# Make permanent (systemd-resolved override)
sudo tee /etc/resolv.conf > /dev/null << EOF
nameserver 8.8.8.8
nameserver 8.8.4.4
EOF

# Test
nslookup google.com
# Expected: 142.250.80.46
```

**Why this happens:** systemd-resolved broken in VMs  
**Prevention:** Test DNS early: `nslookup google.com` after OS install

---

### Q: Error "Cloudflare Tunnel - network unreachable to 1.0.0.1:53"

**Problem:** Tunnel can't reach Cloudflare API (DNS issue)
```
FATAL error: Couldn't reach the Cloudflare API
dial tcp 1.0.0.1:53: i/o timeout
```

**Solution:**
```bash
# First, fix DNS (see previous question)
nslookup api.cloudflare.com
# Should resolve to IP

# Then test tunnel
cloudflared tunnel run my-tunnel

# If still fails, restart with explicit settings
cloudflared tunnel run my-tunnel --edge-ip-version ipv4
```

**Why this happens:** DNS broken → can't reach external services  
**Prevention:** Fix DNS before starting tunnel

---

## Database Errors

### Q: Error "PostgreSQL connection refused"

**Problem:** Database not running or not ready
```
ERROR: unable to connect to server:
Connection refused ... Is the server running?
```

**Solution:**
```bash
# Check postgres status
docker-compose ps postgres
# Expected: postgres ... Up (healthy)

# If not healthy, check logs
docker-compose logs postgres
# Look for: "ready to accept connections"

# If stuck, restart
docker-compose restart postgres
docker-compose logs postgres -f

# Wait for "ready to accept" message
```

**If restart doesn't fix:**
```bash
# Reset postgres data (WARNING: deletes everything)
docker-compose down
rm -rf /opt/tms-keycloak/data/postgres/*
docker-compose up -d postgres
docker-compose logs postgres -f  # Wait for ready
```

**Prevention:** Check database is healthy BEFORE starting Keycloak

---

### Q: Error "Keycloak admin credentials not working"

**Problem:** Login fails with correct credentials
```
Login page: "Invalid username or password"
(trying: admin / <ADMIN_PASSWORD>)
```

**Solution:**
```bash
# Verify .env has correct values
cat /opt/tms-keycloak/.env
# Check:
# KC_BOOTSTRAP_ADMIN_USERNAME=admin
# KC_BOOTSTRAP_ADMIN_PASSWORD=<ADMIN_PASSWORD>

# Check container received env vars
docker inspect keycloak-server | grep -A 5 "KC_BOOTSTRAP"
# Should show KC_BOOTSTRAP_ADMIN_USERNAME and PASSWORD

# If missing, restart with correct .env
docker-compose down
docker-compose up -d

# Check logs for "admin" mention
docker-compose logs keycloak | grep -i "admin\|bootstrap"
```

**Common mistake:** Using old env var names
```bash
# WRONG (deprecated):
KEYCLOAK_ADMIN=admin
KEYCLOAK_ADMIN_PASSWORD=<ADMIN_PASSWORD>

# RIGHT (Keycloak 20+):
KC_BOOTSTRAP_ADMIN_USERNAME=admin
KC_BOOTSTRAP_ADMIN_PASSWORD=<ADMIN_PASSWORD>
```

**Prevention:** Always use KC_BOOTSTRAP_ADMIN_* for Keycloak 20+

---

## Keycloak Configuration

### Q: Error "Realm 'tms' not found"

**Problem:** Realm hasn't been created
```
404 in admin console
ERROR: Realm "tms" not found
```

**Solution:**
```bash
# Access admin console
http://192.168.21.129:8081/admin

# Login with the admin credentials you set
# Click "Master" dropdown (top-left)
# Click "Create Realm" button
# Enter: Name = "tms"
# Click "Create"

# Verify realm was created:
# Admin Console → Realm Settings (should show "tms" in top-left)
```

**Prevention:** Create realm immediately after first login

---

### Q: Error "Invalid client secret"

**Problem:** Backend .env has wrong client secret
```
GET /token:
error_description: "Invalid client credentials"
```

**Solution:**
```bash
# Get correct secret from Keycloak:
1. Admin Console  → Realm "tms" → Clients → "tms-gateway"
2. Click "Credentials" tab
3. Copy "Secret" value (long string)

# Update backend .env
nano /path/to/tms-gateway/.env
# Paste:
KEYCLOAK_CLIENT_SECRET=<PASTED_VALUE>

# Restart backend
npm run start:dev

# Test
curl -X POST http://localhost:8080/auth/realms/tms/protocol/openid-connect/token \
  -d "client_secret=<SECRET>" \
  ...  # Should succeed
```

**Prevention:** Copy secret immediately when creating client, don't estimate

---

### Q: Error "CORS error on login redirect"

**Problem:** Frontend blocked by CORS policy
```javascript
Access to XMLHttpRequest at 'http://keycloak/...' 
from origin 'http://localhost:3000' has been blocked by CORS policy
```

**Solution:**
```bash
# Add redirect URIs in Keycloak admin console:
1. Admin Console → Realm "tms" → Clients → "tms-client"
2. Tab: "Settings"
3. Scroll to: "Valid Redirect URIs"
4. Add entries:
   - https://app.clound.io.vn/*
  - http://app.clound.io.vn/*
  - http://localhost:3000/*
5. Click "Save"

# Also add Web Origins:
1. Tab: "Settings" (same place)
2. Scroll to: "Web Origins"
3. Add:
   - https://app.clound.io.vn
  - http://app.clound.io.vn
  - http://localhost:3000
4. Click "Save"
```

**Prevention:** Add ALL expected URLs when creating client (dev IPs + domains + localhost)

---

## Performance & Startup

### Q: Error "Healthcheck timeout - Keycloak not responding"

**Problem:** Keycloak takes > 30 seconds to start
```
docker-compose ps
# keycloak-server ... Restarting
```

**Solution:**
```bash
# Just wait longer - 60+ seconds normal
docker-compose logs keycloak -f
# Wait for: "Listening on: http://0.0.0.0:8080"
# Don't judge by healthcheck - it's conservative

# If you must increase timeout:
nano docker-compose.yml
# Find healthcheck → start_period: 30s → 60s
# Find healthcheck → timeout: 10s → 20s

# Restart
docker-compose restart keycloak
```

**Why this happens:** JVM warmup + database initialization slow  
**Prevention:** Allow 60+ seconds minimum for startup

---

### Q: Error "Token validation fails - JWKS endpoint timeout"

**Problem:** Backend can't fetch public keys from Keycloak
```
Failed to fetch JWKS from http://keycloak:8080/auth/realms/tms/protocol/openid-connect/certs
timeout after 5s
```

**Solution:**
```bash
# Test connectivity from backend container
docker exec tms-gateway curl http://keycloak:8080/auth/realms/tms/protocol/openid-connect/certs
# Should return JSON with keys

# Check backend .env
cat /path/to/tms-gateway/.env | grep AUTH_TOKEN_JWKS_URI
# Should show: http://keycloak:8080/auth/realms/tms/protocol/openid-connect/certs
# NOT: https://auth.clound.io.vn/... (backend can't access Cloudflare tunnel!)

# Fix if needed
nano tms-gateway/.env
# Change to internal Docker hostname
AUTH_TOKEN_JWKS_URI=http://keycloak:8080/auth/realms/tms/protocol/openid-connect/certs

# Restart backend
npm run start:dev
```

**Key rule:** Backend uses internal Docker network (keycloak:8080), NOT external domain

---

## Authentication & Tokens

### Q: Error "Frontend can't verify JWT token"

**Problem:** Token verification fails
```javascript
jwt.verify(...) → Error: Unexpected token or Invalid signature
```

**Solution:**
```bash
# 1. Verify token is valid using jwt.io
# Copy token from login response
# Paste at: https://jwt.io/
# Check: Algorithm = RS256, kid (key ID) present

# 2. Check JWKS is accessible
# Browser Network tab → should see request to:
# /auth/realms/tms/protocol/openid-connect/certs

# 3. Verify Keycloak JWKS endpoint works
curl http://192.168.21.129:8081/auth/realms/tms/protocol/openid-connect/certs
# Should return JSON with "keys" array

# 4. Check frontend config
# Should specify correct JWKS URI
# Should verify with public key from JWKS
```

**Prevention:** Use library (keycloak-js) that handles JWKS automatically

---

### Q: Error "Login redirects to Keycloak but doesn't return"

**Problem:** User stuck in login loop
```
Click Login
→ Redirected to Keycloak login (http://192.168.21.129:8081/...)
→ Enter credentials
→ (stuck, never comes back)
```

**Solution:**
```bash
# 1. Check if Keycloak login actually works
# Open in separate tab: http://192.168.21.129:8081/realms/tms/account
# Can you login? If not → Keycloak problem

# 2. Check browser console for errors
# F12 → Console tab → Look for API error messages

# 3. Check redirect URI registered
# Admin Console → Clients → "tms-client"
# Settings → "Valid Redirect URIs"
# Must include EXACT URL you're redirecting FROM:
#   http://localhost:3000/*
#   https://app.clound.io.vn/*
# (NOT both at same time - browser must match)

# 4. Check CORS
# Admin Console → Clients → "tms-client"  
# Settings → "Web Origins"
# Add: http://localhost:3000
#      https://app.clound.io.vn
```

**Prevention:** Test CORS: `curl -H "Origin: http://localhost:3000" ...`

---

## Quick Diagnostic Checklist

Use this to diagnose issues fast:

```bash
# 1. Is Keycloak running?
docker-compose ps
# Expected: keycloak-server ... Up (healthy)

# 2. Can you access admin console?
curl http://localhost:8081/admin
# Expected: HTTP 200 (OK)

# 3. Is database ready?
docker-compose logs postgres | grep "ready to accept"
# Should see this message

# 4. Is DNS working?
nslookup google.com
# Should resolve to IP (not SERVFAIL)

# 5. Is network UP?
ip addr show ens33
# Should show "state UP" and "inet 192.168..."

# 6. Can backend reach Keycloak?
docker exec tms-gateway curl http://keycloak:8080/auth/realms/tms
# Should return JSON

# 7. Is client secret correct?
# Check Keycloak admin console:
# Clients → "tms-gateway" → Credentials → copy Secret
# Compare with KEYCLOAK_CLIENT_SECRET in .env
```

---

## When All Else Fails

**Nuclear option (WARNING: deletes all data):**
```bash
cd /opt/tms-keycloak

# Stop everything
docker-compose down -v

# Delete data
rm -rf data/postgres/*
rm -rf data/keycloak/*

# Recreate from scratch
docker-compose up -d

# Wait 60+ seconds
docker-compose logs keycloak -f
# Look for "Listening on"

# Create realm again via admin console
```

---

**Last Updated:** 2026-04-18  
**Status:** Complete Reference  
**See Also:** [Keycloak Ubuntu Setup](../../guides/operator/Keycloak-Ubuntu-Setup.md)
