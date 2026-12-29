# 📦 TMS Deployment Information & Reference

**Project**: Task Management System (TMS)  
**Reference Updated**: April 18, 2026  
**Environment**: Ubuntu 22.04 LTS (192.168.21.129)  
**Status**: ✅ Reference Updated for Microservices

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
│ <dockerhub_user>/tms-gateway:develop            │
│ <dockerhub_user>/tms-user:develop               │
│ <dockerhub_user>/tms-task:develop               │
│ <dockerhub_user>/tms-group:develop              │
│ <dockerhub_user>/tms-chat:develop               │
│ <dockerhub_user>/tms-notification:develop       │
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
│ API: api.clound.io.vn (Gateway)                 │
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
    ├─ 127.0.0.1:3001 (API Gateway)
    └─ [Internal] Domain services (Docker network)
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
tms-gateway-prod     Up (healthy)
tms-user-prod        Up (healthy)
tms-task-prod        Up (healthy)
tms-group-prod       Up (healthy)
tms-chat-prod        Up (healthy)
tms-notification-prod Up (healthy)
watchtower          Up
```

### Service Details

| Service | Image | Port | Role |
|---------|-------|------|------|
| **tms-client-prod** | <dockerhub_user>/tms-client:latest | 127.0.0.1:3000 | User-facing frontend (Next.js) |
| **tms-admin-prod** | <dockerhub_user>/tms-admin:latest | 127.0.0.1:3000 | Admin dashboard frontend (Next.js, separate instance) |
| **tms-gateway-prod** | <dockerhub_user>/tms-gateway:latest | 127.0.0.1:3001 | Public API entrypoint (routing/auth) |
| **tms-user-prod** | <dockerhub_user>/tms-user:latest | Internal | User domain service |
| **tms-task-prod** | <dockerhub_user>/tms-task:latest | Internal | Task domain service |
| **tms-group-prod** | <dockerhub_user>/tms-group:latest | Internal | Group domain service |
| **tms-chat-prod** | <dockerhub_user>/tms-chat:latest | Internal | Chat / realtime collaboration service |
| **tms-notification-prod** | <dockerhub_user>/tms-notification:latest | Internal | Notification dispatch service |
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
Event: Push detected to a service repository (example: tms-task)
Workflow: service-ci.yml triggers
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
New image available: <dockerhub_user>/tms-task:develop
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
URL: https://api.clound.io.vn
User hits link → Cloudflare forwards to 127.0.0.1:3001
→ New container serving updated code
Status: ✅ LIVE
```

---

## 📊 Deployment Timeline Example

**Scenario:** Developer updates tms-task API endpoint

```
Time    Event
----    -----
00:00   $ git push origin develop
    (API change committed)

00:05   [GitHub] service-ci.yml workflow starts
00:07   [GitHub] Build successful ✅
00:08   [GitHub] Docker image pushed: <dockerhub_user>/tms-task:develop

00:13   [Watchtower] Detects new image available
00:14   [Watchtower] Pulls image from Docker Hub
00:15   [Docker] Stops old container (tms-task-prod)
00:16   [Docker] Starts new container with new image
00:17   [Nginx] Ready to serve requests

00:18   User calls API: https://api.clound.io.vn
    → 🎉 Sees updated behavior!

Total deployment time: ~18 minutes from commit
```

---

## 🔄 Auto-Recovery & Restart Policies

### Container Restart Policy
All app containers have `restart: always`

```yaml
services:
    tms-gateway:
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
sudo docker kill tms-gateway-prod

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
         - tms-gateway-prod: UP
         - tms-user-prod: UP
         - tms-task-prod: UP
         - tms-group-prod: UP
         - tms-chat-prod: UP
         - tms-notification-prod: UP
         - watchtower: UP

00:YY+20 Systemd service cloudflared-tunnel starts
         - Tunnel connection established
         - Routes: api.clound.io.vn → 127.0.0.1:3001 (tms-gateway)

00:YY+25 API accessible via https://api.clound.io.vn ✅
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
| api.clound.io.vn | /* | tms-gateway | 127.0.0.1:3001 |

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
curl -s http://127.0.0.1:3001/health > /dev/null && echo "Gateway: UP" || echo "Gateway: DOWN"

echo ""
echo "=== Public Access ==="
curl -s -o /dev/null -w "API: %{http_code}\n" https://api.clound.io.vn
```

---

## 🛠️ Common Operations

### View Real-Time Logs (All Services)
```bash
cd ~/tms-deploy
sudo docker-compose logs -f

# Or specific service:
sudo docker-compose logs -f tms-gateway-prod
```

### Restart All Services
```bash
cd ~/tms-deploy
sudo docker-compose restart

# Or specific service:
sudo docker-compose restart tms-task-prod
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
curl http://127.0.0.1:3001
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
sudo docker-compose logs tms-gateway-prod --tail=100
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

- [ ] All microservice containers in `docker-compose ps` show UP
- [ ] Cloudflare Tunnel status: ACTIVE
- [ ] `curl http://127.0.0.1:3001` responds (Gateway)
- [ ] `https://api.clound.io.vn` responds
- [ ] Watchtower monitoring (docker logs watchtower)
- [ ] Services auto-restart after kill test
- [ ] Services auto-start after server reboot

---

**Last Updated**: April 18, 2026  
**System Status**: ✅ Reference Updated for Microservices  
**Next Review**: Re-validate when deployment topology changes
