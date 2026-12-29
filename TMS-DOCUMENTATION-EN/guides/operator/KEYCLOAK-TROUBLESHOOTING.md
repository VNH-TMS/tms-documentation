---
title: Keycloak Troubleshooting & Error Recovery Guide
doc-type: Operations / Troubleshooting
author: TMS Infrastructure Team
status: Active
version: 1.0
last-updated: 2026-04-18
classification: Internal – Operations / Support
---

# Keycloak Troubleshooting & Error Recovery Guide

Complete reference of all Keycloak deployment errors encountered, solutions, and prevention strategies.

---

## 🚨 Error Categories

1. **Docker & Compose Errors** - Container, version, permission issues
2. **Network & Connectivity** - VMware, DNS, firewall issues
3. **Database Errors** - PostgreSQL connection, auth failures
4. **Keycloak Configuration Errors** - Admin, realm, client issues
5. **Performance & Timeout Errors** - Slowness, healthcheck failures
6. **Integration Errors** - Token validation, CORS issues

---

## Docker & Docker Compose Errors

### Error #1: "Permission denied while trying to connect to Docker daemon"

**Symptoms:**
```
Error response from daemon: Get http://unix.sock/v1.40/containers/json: 
dial unix /var/run/docker.sock: permission denied
```

**Root Cause:** User not in docker group

**Solution:**
```bash
# Add user to docker group
sudo usermod -aG docker $USER

# **MUST RELOAD GROUP MEMBERSHIP**
newgrp docker

# Test
docker ps
# Should work now!
```

**Prevention:**
- Always run `newgrp docker` after adding user to group
- Don't use `sudo docker` commands (defeats group member advantage)
- Verify with: `docker ps` (no sudo)

---

### Error #2: "docker-compose version 1.29.2 - ContainerConfig error"

**Symptoms:**
```
ERROR: Version in "./docker-compose.yml" is unsupported. 
You might be seeing this error because you're using the wrong Compose file version.
```

**Root Cause:** Docker Compose v1 too old, doesn't support v3.8 syntax

**Solution:**
```bash
# Check current version
docker-compose --version
# Output: Docker Compose version 1.29.2 (BAD)

# Remove old version
sudo rm /usr/local/bin/docker-compose

# Download latest (v5+)
sudo curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" \
  -o /usr/local/bin/docker-compose

# Make executable
sudo chmod +x /usr/local/bin/docker-compose

# Verify
docker-compose --version
# Output: Docker Compose version 5.1.2 (GOOD)
```

**Prevention:**
- Always check docker-compose version: `docker-compose --version`
- Upgrade regularly: `curl -L` method above
- Use version 5+ for v3.8 compose files

---

### Error #3: "Port 8080 already in use"

**Symptoms:**
```
docker: Error response from daemon: 
failed to bind host port for 0.0.0.0:8080
```

**Root Cause:** Another service using port 8080

**Solution Option 1: Kill Other Service**
```bash
# Find what's using port 8080
lsof -i :8080
# Output: COMMAND PID USER FD TYPE DEVICE SIZE/OFF NODE NAME
#         node    1234 user 21u IPv4 12345 0t0 TCP *:http-alt

# Kill the process
kill -9 1234

# Restart Keycloak
docker-compose up -d
```

**Solution Option 2: Change Keycloak Port**
```bash
# Edit docker-compose.yml
nano docker-compose.yml

# Change:
# OLD: ports: - "8080:8080"
# NEW: ports: - "8081:8080"

# Or use sed:
sed -i 's/- "8080:8080"/- "8081:8080"/' docker-compose.yml

# Update .env or browser URL to use 8081
```

**Prevention:**
- Always check: `lsof -i :8080` before deploying
- Use non-standard port (8081) by default to avoid conflicts

---

### Error #4: "Bind mount failed - No such file or directory"

**Symptoms:**
```
ERROR: for keycloak-postgres:
ERROR: bind mount failed: file not found
```

**Root Cause:** Data directories don't exist

**Solution:**
```bash
# Create directories
mkdir -p /opt/tms-keycloak/data/postgres
mkdir -p /opt/tms-keycloak/data/keycloak

# Verify
ls -la /opt/tms-keycloak/data/
# Expected: drwx postgres and drwx keycloak

# Restart
docker-compose down
docker-compose up -d
```

**Prevention:**
- Always create directory structure before `docker-compose up`
- Use: `mkdir -p /opt/tms-keycloak/data/{postgres,keycloak}`

---

## Network & Connectivity Errors

### Error #5: "ens33: Device not found" or "ens33 DOWN"

**Symptoms:**
```bash
ip link show
# Output: ens33: <BROADCAST,MULTICAST> ... (DOWN, NOARP)

ping google.com
# NETWORK UNREACHABLE
```

**Root Cause:** VMware network interface not active or misconfigured

**Solution:**
```bash
# Bring interface UP
sudo ip link set ens33 up

# Restart networking
sudo systemctl restart networking

# Apply netplan config
sudo netplan apply

# Verify
ip addr show ens33
# Expected: inet 192.168.21.129/24 ... state UP

# Test connectivity
ping -c 4 8.8.8.8
# Expected: 4 packets transmitted, 4 received
```

**Check Netplan Config:**
```bash
# View current config
cat /etc/netplan/00-installer-config.yaml

# Should look like:
# network:
#   version: 2
#   ethernets:
#     ens33:
#       dhcp4: true

# If missing DHCP, edit and add it:
sudo nano /etc/netplan/00-installer-config.yaml
sudo netplan apply
```

**Prevention:**
- After VMware VM boot, always check: `ip addr show`
- If DOWN, immediately run: `sudo ip link set ens33 up`
- For persistent config, ensure netplan DHCP enabled

---

### Error #6: "DNS resolution failed - server 127.0.0.1#53: SERVFAIL"

**Symptoms:**
```bash
nslookup google.com
# Server: 127.0.0.1
# Address: 127.0.0.1#53
# ** server can't find google.com: SERVFAIL

ping google.com
# temporary failure in name resolution
```

**Root Cause:** systemd-resolved broken, using loopback DNS (127.0.0.53)

**Solution:**
```bash
# Check current DNS
cat /etc/resolv.conf
# If shows: nameserver 127.0.0.53 (BAD)

# Edit to use Google DNS
sudo nano /etc/resolv.conf
# Add:
# nameserver 8.8.8.8
# nameserver 8.8.4.4
# (remove 127.0.0.53 if present)

# Make permanent (systemd-resolved may override)
sudo tee /etc/resolv.conf > /dev/null << EOF
nameserver 8.8.8.8
nameserver 8.8.4.4
EOF

# Or disable systemd-resolved completely:
sudo systemctl stop systemd-resolved
sudo systemctl disable systemd-resolved

# Test
nslookup google.com
# Expected: 142.250.80.46
```

**Prevention:**
- Test DNS early: `nslookup google.com` after Ubuntu install
- Avoid loopback DNS in VMware environments
- Use public DNS: 8.8.8.8, 1.1.1.1

---

### Error #7: "Cloudflare Tunnel: Network is unreachable to 1.0.0.1:53"

**Symptoms:**
```
ERROR: failed with error: Get "http://api.cloudflare.com/...": 
dial tcp 1.0.0.1:53: i/o timeout
FATAL error: Couldn't reach the Cloudflare API.
```

**Root Cause:** Cloudflared tunnel can't connect to external DNS/Cloudflare API (DNS issue)

**Solution:**
```bash
# Check DNS is working first
nslookup api.cloudflare.com
# Should resolve to IP

# If DNS broken, use Solution from Error #6

# Restart tunnel with explicit DNS
cloudflared tunnel run my-tunnel --edge-ip-version auto

# Or specify Cloudflare DNS explicitly
cloudflared tunnel run my-tunnel \
  --edge-ip-version ipv4 \
  --http2-weight 1000
```

**Prevention:**
- Always fix DNS before starting tunnel (see Error #6)
- Test: `nslookup cloudflare.com` before tunnel
- Use public DNS, not loopback (127.0.0.53)

---

## Database Errors

### Error #8: "PostgreSQL connection refused"

**Symptoms:**
```
ERROR: unable to connect to server: 
Connection refused (0x0000274D/10061) 
Is the server running on host "postgres" (172.20.0.2) and accepting TCP connections on port 5432?
```

**Root Cause:** PostgreSQL container not running or not ready

**Solution:**
```bash
# Check postgres container status
docker-compose ps postgres
# Expected: postgres ... Up (healthy)

# If not running or not healthy, check logs
docker-compose logs postgres
# Look for error messages

# Restart postgres
docker-compose restart postgres
docker-compose logs postgres -f

# Wait for "ready to accept connections" message
```

**If still failing:**
```bash
# Nuclear option: Rebuild postgres from scratch
docker-compose down
rm -rf /opt/tms-keycloak/data/postgres/*
docker-compose up -d postgres

# Wait for health check
docker-compose logs postgres -f
```

**Prevention:**
- Check database health before Keycloak: `docker-compose logs postgres`
- Ensure `depends_on: ... condition: service_healthy` in compose file
- Never delete postgres data while running

---

### Error #9: "Keycloak admin credentials not working"

**Symptoms:**
```
Login page says: Invalid username or password
(but credentials are: admin / <ADMIN_PASSWORD>)
```

**Root Cause:** Environment variables wrong or not passed to container

**Solution:**
```bash
# Verify .env file
cat /opt/tms-keycloak/.env
# Should show:
# KC_BOOTSTRAP_ADMIN_USERNAME=admin
# KC_BOOTSTRAP_ADMIN_PASSWORD=<ADMIN_PASSWORD>

# Check container env vars
docker inspect keycloak-server | grep -A 20 "Env"
# Should show KC_BOOTSTRAP_ADMIN_USERNAME and PASSWORD

# If not, restart with correct .env
docker-compose down
docker-compose up -d
docker-compose logs keycloak | grep -i "admin\|bootstrap"
```

**⚠️ Common Mistake: Old env var names**
```bash
# WRONG (deprecated in Keycloak 17+):
KEYCLOAK_ADMIN=admin
KEYCLOAK_ADMIN_PASSWORD=<ADMIN_PASSWORD>

# RIGHT (use in Keycloak 20+):
KC_BOOTSTRAP_ADMIN_USERNAME=admin
KC_BOOTSTRAP_ADMIN_PASSWORD=<ADMIN_PASSWORD>

# Fix in .env and restart
```

**Prevention:**
- Always use KC_BOOTSTRAP_ADMIN_* for Keycloak 20+
- Test password immediately after first run
- Don't assume default admin/admin if using custom .env

---

## Keycloak Configuration Errors

### Error #10: "Realm not found"

**Symptoms:**
```
ERROR: Realm "tms" not found
404 in Keycloak admin console
```

**Root Cause:** Realm hasn't been created yet, or KC_HOSTNAME misconfigured

**Solution:**
```bash
# Create realm via Admin Console:
1. Login: http://192.168.21.129:8081
2. Click "Master" dropdown (top-left)
3. Click "Create Realm" button
4. Enter Name: tms
5. Click "Create"

# OR via API (if automation needed)
curl -X POST \
  http://192.168.21.129:8081/auth/realms \
  -H "Authorization: Bearer $(TOKEN)" \
  -H "Content-Type: application/json" \
  -d '{"realm":"tms","enabled":true}'
```

**Prevention:**
- Always create realm after first login
- Verify realm was created: Go to Admin Console → Realm Settings (should show "tms")

---

### Error #11: "Invalid client secret"

**Symptoms:**
```
GET /auth/realms/tms/protocol/openid-connect/token:
error_description: Invalid client credentials
```

**Root Cause:** Client secret in backend .env doesn't match Keycloak admin console

**Solution:**
```bash
# Get correct secret from admin console:
1. Login to http://192.168.21.129:8081
2. Go to: Realm "tms" → Clients → "tms-gateway"
3. Click "Credentials" tab
4. Copy the "Secret" value (long string)

# Update backend .env
nano /path/to/tms-gateway/.env
# Paste:
KEYCLOAK_CLIENT_SECRET=<PASTED_VALUE>

# Restart backend
npm run start:dev
```

**Prevention:**
- Copy secret immediately when creating client
- Don't estimate or make up secrets
- Verify by copying again and comparing

---

### Error #12: "CORS error on login redirect"

**Symptoms:**
```javascript
Access to XMLHttpRequest at 'http://keycloak/auth/realms/tms/...' 
from origin 'http://localhost:3000' has been blocked by CORS policy
```

**Root Cause:** Frontend URL not added to "Valid Redirect URIs" in Keycloak client

**Solution:**
```bash
# Add redirect URI in Keycloak admin console:
1. Admin Console → Clients → "tms-client" (or relevant client)
2. Tab: "Settings"
3. Scroll to: "Valid Redirect URIs"
4. Add entries:
   - https://app.clound.io.vn/*
   - http://app.clound.io.vn/*
   - http://localhost:3000/*
5. Click "Save"

# For all 3 clients, add their respective URLs:
# tms-gateway: https://api.clound.io.vn/*, http://192.168.21.129:3001/*, etc.
# tms-admin: https://admin.clound.io.vn/*, http://localhost:3000/*, etc.
# tms-client: https://app.clound.io.vn/*, http://localhost:3000/*, etc.
```

**Prevention:**
- Add all 3 clients upfront with all expected URLs
- Test login from each URL (dev IP, domain, localhost)
- Check error message - it tells you which URL was rejected

---

## Performance & Timeout Errors

### Error #13: "Healthcheck timeout - Keycloak not responding"

**Symptoms:**
```
docker-compose ps
# keycloak-server ... Restarting

docker-compose logs keycloak
# (no "Listening on" message after 30+ seconds)
```

**Root Cause:** Keycloak takes too long to start (DB slow, JVM warmup)

**Solution:**
```bash
# Option 1: Just wait longer
docker-compose logs keycloak -f
# Wait 60+ seconds for "Listening on" message
# Don't judge by healthcheck - it's conservative

# Option 2: Increase healthcheck timeout
nano docker-compose.yml
# Change: start_period: 30s → 60s
# Change: timeout: 10s → 20s
# Re-deploy

# Option 3: Disable healthcheck temporarily (dev only)
nano docker-compose.yml
# Comment out: healthcheck: section
# Do NOT do this in production!
```

**Prevention:**
- Allow 60 seconds minimum for Keycloak startup
- Check logs, not just container status
- In CI/CD, wait for "Listening on" string, not just container status

---

### Error #14: "Token validation fails - JWKS endpoint timeout"

**Symptoms:**
```
Backend error: Failed to fetch JWKS from http://keycloak:8080/auth/realms/tms/protocol/openid-connect/certs
timeout after 5s
```

**Root Cause:** 
- Keycloak not accessible from backend (network issue)
- JWKS URL wrong (KC_HOSTNAME mismatch)

**Solution:**
```bash
# Test connectivity from backend container
docker exec tms-gateway curl http://keycloak:8080/auth/realms/tms/protocol/openid-connect/certs
# Should return JSON with keys

# Check backend .env
cat /path/to/tms-gateway/.env | grep AUTH_TOKEN_JWKS_URI
# Should be: http://keycloak:8080/auth/realms/tms/protocol/openid-connect/certs

# If using external domain, must match KC_HOSTNAME
# DON'T use: https://auth.clound.io.vn/... (backend can't access Cloudflare)
# DO use: http://keycloak:8080/... (internal Docker network)
```

**Prevention:**
- Keep backend/keycloak on same Docker network
- Use internal service name for backend (keycloak:8080)
- Use external domain (HTTPS) only for frontend-facing endpoints

---

## Integration Errors

### Error #15: "Login redirects to Keycloak but doesn't return"

**Symptoms:**
```
User clicks "Login"
→ Redirected to Keycloak login
→ User enters credentials
→ (stuck, never comes back)
```

**Root Cause:** Redirect URI not matching, or network issue

**Solution:**
```bash
# 1. Check if Keycloak login actually succeeds
# Open Keycloak login in separate tab - does it work?
http://192.168.21.129:8081/realms/tms/account

# 2. Check browser console for error
# F12 → Console tab → Look for API error

# 3. Check redirect URI registered
# Admin Console → Clients → "tms-client"
# Settings → Valid Redirect URIs
# Must include the exact URL you're redirecting FROM:
#   http://localhost:3000/*
#   https://app.clound.io.vn/*

# 4. Check CORS origin
# Admin Console → Clients → "tms-client"
# Settings → Web Origins
# Add: http://localhost:3000
#     https://app.clound.io.vn
```

**Prevention:**
- Add ALL expected URLs upfront (dev IPs, domains, localhost)
- Test CORS: `curl -H "Origin: http://localhost:3000" ...`
- Monitor browser network tab during login (see actual redirect)

---

### Error #16: "Frontend can't verify JWT token"

**Symptoms:**
```javascript
Token verification failed: 
jwt.verify(...) → Error: Unexpected token or Invalid signature
```

**Root Cause:** Using wrong signing key, or JWKS not accessible

**Solution:**
```bash
# Verify token is valid first
# Copy token from login response
# Paste at: https://jwt.io/

# Check signature:
# - Algorithm should be: RS256
# - Key ID (kid) should match Keycloak public key

# On frontend, ensure JWKS is fetched:
# Check Network tab → should see request to:
# /auth/realms/tms/protocol/openid-connect/certs

# If JWKS fetch fails, check:
# 1. CORS origin configured in Keycloak
# 2. Frontend URL in Valid Redirect URIs
# 3. Network connectivity to Keycloak
```

**Prevention:**
- Use library (e.g., keycloak-js) that handles JWKS automatically
- Don't manually verify JWT without JWKS - error-prone
- Test token with jwt.io during development

---

## Systematic Troubleshooting Approach

1. **Gather Information**
   - Exact error message: `docker-compose logs keycloak | tail -50`
   - What changed recently? (Docker version, firewall, network)
   - What step failed? (startup, login, token validation)

2. **Check Connectivity**
   ```bash
   # From VM
   ping 8.8.8.8  # Internet
   nslookup google.com  # DNS
   curl http://localhost:8081  # Keycloak local
   ```

3. **Check Services**
   ```bash
   docker-compose ps  # All running?
   docker-compose logs postgres  # Any errors?
   docker-compose logs keycloak | grep -i error  # Look for ERROR
   ```

4. **Check Configuration**
   ```bash
   cat .env  # Verify credentials
   docker inspect keycloak-server | grep -i env  # Verify passed to container
   ```

5. **Restart Strategically**
   ```bash
   # Restart just keycloak
   docker-compose restart keycloak
   
   # If that fails, restart all
   docker-compose down
   docker-compose up -d
   ```

6. **Nuclear Option (last resort)**
   ```bash
   docker-compose down -v  # Delete ALL data!
   rm -rf data/postgres/*
   docker-compose up -d
   # Go through Phase 3.4 verification again
   ```

---

## Quick Reference: Error by Symptom

| Symptom | Most Likely Error |
|---------|------------------|
| "Permission denied" | No. 1 |
| "Port already in use" | No. 3 |
| "Can't reach Keycloak" | No. 5 or 6 |
| "Realm not found" | No. 10 |
| "Invalid credentials" | No. 9 |
| "Login doesn't work" | No. 12 or 15 |
| "Token can't verify" | No. 16 |
| "Container keeps restarting" | No. 13 |
| "Database connection failed" | No. 8 |

---

## Health Check Commands

Run these regularly to verify system is healthy:

```bash
# Complete health check script
#!/bin/bash
cd /opt/tms-keycloak

echo "=== Container Status ==="
docker-compose ps

echo -e "\n=== Keycloak Logs (last 20 lines) ==="
docker-compose logs keycloak | tail -20

echo -e "\n=== Network Status ==="
ip addr show ens33

echo -e "\n=== DNS Status ==="
nslookup google.com

echo -e "\n=== Keycloak Health Endpoint ==="
curl http://localhost:8080/auth/realms/master

echo -e "\n=== Keycloak Admin Console ==="
echo "http://192.168.21.129:8081"
```

---

**Version:** 1.0  
**Last Updated:** 2026-04-12  
**Status:** Production Ready Reference
