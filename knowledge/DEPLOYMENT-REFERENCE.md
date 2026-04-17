# 📦 TMS Deployment Information & Reference

**Project**: Task Management System (TMS)  
**Deployment Date**: April 7, 2026  
**Environment**: Ubuntu 22.04 LTS (192.168.21.129)  
**Status**: ✅ Production Live

---

## 🎯 System Overview

### Services Architecture
```
┌─────────────────────────────────────────────────┐
│         GitHub Actions CI/CD Pipeline            │
├─────────────────────────────────────────────────┤
│ Trigger: Code push → Build & test → Docker push │
└─────────────────────────────────────────────────┘
                        ↓
┌─────────────────────────────────────────────────┐
│          Docker Hub Registry                     │
├─────────────────────────────────────────────────┤
│ haivinh9051/tms-backend:develop                 │
│ haivinh9051/tms-admin:develop                   │
│ haivinh9051/tms-client:develop                  │
└─────────────────────────────────────────────────┘
                        ↓
┌─────────────────────────────────────────────────┐
│       Ubuntu Server 192.168.21.129              │
├─────────────────────────────────────────────────┤
│ ✓ Docker daemon (containerized services)        │
│ ✓ Watchtower (auto-updates containers)          │
│ ✓ Cloudflare Tunnel (secure public access)      │
│ ✓ Systemd services (auto-restart)               │
│ ✓ Cron jobs (scheduled tasks)                   │
└─────────────────────────────────────────────────┘
                        ↓
┌─────────────────────────────────────────────────┐
│       Public via Cloudflare Tunnel              │
├─────────────────────────────────────────────────┤
│ Domain: clound.io.vn (HTTPS encrypted)          │
│ API: api.clound.io.vn (Backend)                 │
│ Admin: admin.clound.io.vn (UI)                  │
│ App: app.clound.io.vn (Client)                  │
└─────────────────────────────────────────────────┘
```

---

## 🔌 Network & Port Configuration

### Ubuntu Server Network
```
Internet
    ↓ (via Cloudflare Tunnel)
Cloudflare Edge
    ↓ (encrypted tunnel)
192.168.21.129 (Ubuntu Server)
    ↓
Docker Containers (localhost only = 127.0.0.1)
    ├─ 127.0.0.1:3001 (Backend API)
    ├─ 127.0.0.1:4173 (Admin Portal)
    ├─ 127.0.0.1:3000 (Client Next.js)
    └─ [Internal] (Watchtower monitoring)
```

### Key Points
- **All containers on localhost** (127.0.0.1) = Not exposed to internet
- **Cloudflare Tunnel** connects securely from inside network
- **No port forwarding** needed on firewall/router
- **HTTPS/SSL** handled automatically by Cloudflare

---

## 📋 Running Services

### Docker Containers (via docker-compose)

**Status Check:**
```bash
ssh haivinh557@192.168.21.129
cd ~/tms-deploy
sudo docker-compose ps
```

**Expected Output:**
```
NAME                 STATUS
tms-backend-prod     Up (healthy)
tms-admin-prod       Up (healthy)
tms-client-prod      Up (healthy)
watchtower          Up
```

### Service Details

| Service | Image | Port | Role |
|---------|-------|------|------|
| **tms-backend-prod** | haivinh9051/tms-backend:develop | 127.0.0.1:3001 | NestJS API Server |
| **tms-admin-prod** | haivinh9051/tms-admin:develop | 127.0.0.1:4173 | Angular Admin UI (via Nginx) |
| **tms-client-prod** | haivinh9051/tms-client:develop | 127.0.0.1:3000 | Next.js Frontend |
| **watchtower** | containrrr/watchtower | Internal | Auto-update monitor (checks every 5 min) |

### Systemd Services

**Cloudflare Tunnel Service:**
```bash
# Status
sudo systemctl status cloudflared-tunnel

# Restart
sudo systemctl restart cloudflared-tunnel

# Logs
sudo journalctl -u cloudflared-tunnel -f
```

**Expected:**
- Status: `active (running)`
- Logs: `tunnel running`, `registered connection`

---

## 🚀 Deployment Workflow

### Phase 1: Code Commit (Developer)
```
Developer commits code → git push origin develop
```

### Phase 2: GitHub Actions (Automatic)
```
Event: Push detected to TMS-ADMIN/** (example)
Workflow: admin-ci.yml triggers
Steps:
  1. Checkout code (5 sec)
  2. Setup Node 24 (10 sec)
  3. Lint/build (30 sec)
  4. Docker build (60 sec)
  5. Login Docker Hub (5 sec)
  6. Push to registry (30 sec)
Total: ~2-3 minutes
Status: ✅ PASS (shown on GitHub)
```

### Phase 3: Image in Registry (Docker Hub)
```
New image available: haivinh9051/tms-admin:develop
Timestamp of push: [GitHub Actions logged time]
```

### Phase 4: Watchtower Auto-Update (Ubuntu Server)
```
Interval: Every 5 minutes
Check: "Is new image available?"
  → YES: Pull image, stop old container, start new container
  → NO: Continue monitoring

Result: Automatic deployment! 🎉
```

### Phase 5: Live on Production
```
URL: https://admin.clound.io.vn
User hits link → Cloudflare forwards to 127.0.0.1:4173
→ New container serving updated code
Status: ✅ LIVE
```

---

## 📊 Deployment Timeline Example

**Scenario:** Developer updates TMS-ADMIN home page

```
Time    Event
----    -----
00:00   $ git push origin develop
        (home page HTML change committed)

00:05   [GitHub] admin-ci.yml workflow starts
00:07   [GitHub] Build successful ✅
00:08   [GitHub] Docker image pushed: haivinh9051/tms-admin:develop

00:13   [Watchtower] Detects new image available
00:14   [Watchtower] Pulls image from Docker Hub
00:15   [Docker] Stops old container (tms-admin-prod)
00:16   [Docker] Starts new container with new image
00:17   [Nginx] Ready to serve requests

00:18   User refreshes browser: https://admin.clound.io.vn
        → 🎉 Sees new homepage!

Total deployment time: ~18 minutes from commit
```

---

## 🔄 Auto-Recovery & Restart Policies

### Container Restart Policy
All app containers have `restart: always`

```yaml
services:
  tms-admin:
    restart: always  # Auto-restart on crash
```

### Behavior
```
Container crashes (error/OOM)
    ↓ (immediately)
Docker daemon detects crash
    ↓ (restarts policy kicks in)
Container auto-restarts
    ↓ (within 1-2 seconds)
Service available again ✅
```

### Example: Force Test
```bash
# Kill a container (test auto-restart)
sudo docker kill tms-admin-prod

# Check status
sudo docker-compose ps

# After 1-2 sec: Container shows "Up"
```

---

## 🔄 Server Reboot Behavior

### Timeline on Ubuntu Reboot

```
Time    Event
----    -----
00:00   $ sudo reboot
        (server shuts down)

00:XX   (Server boots up)
        Kernel loads → Services start

00:YY   Cron job @reboot triggers
        ↓ sleep 15 seconds (wait for networking)
        ↓ cd ~/tms-deploy && docker-compose up -d

00:YY+15 Docker Compose starts:
         - tms-backend-prod: UP
         - tms-admin-prod: UP
         - tms-client-prod: UP
         - watchtower: UP

00:YY+20 Systemd service cloudflared-tunnel starts
         - Tunnel connection established
         - Routes: api.clound.io.vn → 127.0.0.1:3001

00:YY+25 Website accessible via https://admin.clound.io.vn ✅
         (without any manual intervention!)
```

### Critical Files for Auto-Start

1. **Cron Job:**
   ```bash
   sudo crontab -l | grep -i "@reboot"
   
   # Output:
   # @reboot sleep 15 && cd /home/haivinh557/tms-deploy && /usr/bin/docker-compose up -d
   ```

2. **Systemd Service:**
   ```bash
   sudo systemctl list-unit-files | grep cloudflared-tunnel
   
   # Output:
   # cloudflared-tunnel.service  enabled
   ```

---

## 📡 Cloudflare Tunnel Configuration

### Current Setup

| Domain | Route | Local Service | Port |
|--------|-------|---------------|------|
| api.clound.io.vn | /api/* | tms-backend | 127.0.0.1:3001 |
| admin.clound.io.vn | / | tms-admin (Nginx) | 127.0.0.1:4173 |
| app.clound.io.vn | / | tms-client | 127.0.0.1:3000 |
| clound.io.vn | / | tms-client | 127.0.0.1:3000 |

### Editing Routes

To add/modify routes:

```bash
# Edit config
nano ~/.cloudflared/config.yml

# Modify ingress rules
# Example: Add new service
#   - hostname: dashboard.clound.io.vn
#     service: http://127.0.0.1:5000

# Save and restart tunnel
sudo systemctl restart cloudflared-tunnel
```

---

## 🔒 Security & Access

### Who Has Access?

**Server Access:**
- SSH User: `haivinh557`
- SSH Host: `192.168.21.129`
- Network: Local network only (NOT internet-facing)

**Docker Hub Access:**
- Username: `haivinh9051`
- Credentials: Stored in GitHub Secrets (encrypted)

**Cloudflare Tunnel:**
- Account: [Cloudflare Dashboard]
- Domain: clound.io.vn
- Status: ✅ Active

### Changing Secrets

If credentials compromised:

```bash
# 1. GitHub: Add new DOCKER_PASSWORD
GitHub Repo → Settings → Secrets and variables → Actions
  → Edit DOCKER_PASSWORD

# 2. Docker Hub: Regenerate token
Docker Hub → Account Settings → Security → New Access Token

# 3. Update GitHub Secrets with new token
# (Next GitHub Actions run will use new credentials)
```

---

## 📊 Monitoring & Health Checks

### Quick Health Check Script
```bash
#!/bin/bash
# Health check all services

echo "=== Docker Containers ==="
sudo docker-compose -f ~/tms-deploy/docker-compose.yml ps

echo ""
echo "=== Cloudflare Tunnel ==="
sudo systemctl status cloudflared-tunnel | grep Active

echo ""
echo "=== Local Service Ports ==="
curl -s http://127.0.0.1:3001/api/health || echo "Backend: DOWN"
curl -s http://127.0.0.1:4173 > /dev/null && echo "Admin: UP"
curl -s http://127.0.0.1:3000 > /dev/null && echo "Client: UP"

echo ""
echo "=== Public Access ==="
curl -s -o /dev/null -w "Admin: %{http_code}\n" https://admin.clound.io.vn
curl -s -o /dev/null -w "API: %{http_code}\n" https://api.clound.io.vn
curl -s -o /dev/null -w "App: %{http_code}\n" https://app.clound.io.vn
```

---

## 🛠️ Common Operations

### View Real-Time Logs (All Services)
```bash
cd ~/tms-deploy
sudo docker-compose logs -f

# Or specific service:
sudo docker-compose logs -f tms-backend-prod
```

### Restart All Services
```bash
cd ~/tms-deploy
sudo docker-compose restart

# Or specific service:
sudo docker-compose restart tms-admin-prod
```

### Update All Images Manually
```bash
cd ~/tms-deploy
sudo docker-compose pull
sudo docker-compose up -d
```

### Force Watchtower Check (no waiting 5 min)
```bash
sudo docker exec watchtower /watchtower --run-once --debug
```

### View Tunnel Connections
```bash
sudo journalctl -u cloudflared-tunnel -n 20
# Look for "registered connection"
```

---

## 📞 Emergency Procedures

### If Website Down

```bash
# 1. SSH to server
ssh haivinh557@192.168.21.129

# 2. Check container status
cd ~/tms-deploy
sudo docker-compose ps

# 3. If containers down: restart
sudo docker-compose up -d

# 4. If tunnel down: restart
sudo systemctl restart cloudflared-tunnel

# 5. Check logs
sudo docker-compose logs
sudo journalctl -u cloudflared-tunnel -f

# 6. Test local access
curl http://127.0.0.1:8080
```

### If Images Won't Pull

```bash
# 1. Check Docker demon running
sudo systemctl status docker

# 2. Check network
ping 8.8.8.8

# 3. Manual pull & restart
cd ~/tms-deploy
sudo docker-compose pull --no-parallel

# 4. Start containers
sudo docker-compose up -d
```

### If Tunnel Disconnected

```bash
# Restart tunnel service
sudo systemctl restart cloudflared-tunnel

# Monitor logs
sudo journalctl -u cloudflared-tunnel -f

# Wait for "registered connection" message
```

---

## 📝 Logs & Debugging

### GitHub Actions Logs
```
https://github.com/[repo]/actions
→ Click workflow → View logs
```

### Docker Container Logs
```bash
sudo docker-compose logs tms-admin-prod --tail=100
```

### Tunnel Logs
```bash
sudo journalctl -u cloudflared-tunnel -n 50
sudo journalctl -u cloudflared-tunnel -f  # Real-time
```

### Docker Daemon Logs
```bash
sudo journalctl -u docker -f
```

---

## 📚 File Locations Reference

```
Server: 192.168.21.129

/home/haivinh557/
├── tms-deploy/
│   ├── docker-compose.yml
│   ├── .env (if needed)
│   └── [logs directory]
│
└── .cloudflared/
    ├── cert.pem
    ├── [TUNNEL_ID].json
    └── config.yml
```

---

## 🎯 Success Criteria

- [ ] All 4 Docker containers in `docker-compose ps` show UP
- [ ] Cloudflare Tunnel status: ACTIVE
- [ ] `curl http://127.0.0.1:3001` responds (Backend)
- [ ] `curl http://127.0.0.1:4173` responds (Admin)
- [ ] `curl http://127.0.0.1:3000` responds (Client)
- [ ] `https://admin.clound.io.vn` loads in browser
- [ ] `https://api.clound.io.vn/api/health` returns 200
- [ ] Watchtower monitoring (docker logs watchtower)
- [ ] Services auto-restart after kill test
- [ ] Services auto-start after server reboot

---

**Last Updated**: April 7, 2026  
**System Status**: ✅ Production Live  
**Next Review**: Monitor for 1 week, then schedule monthly health check
