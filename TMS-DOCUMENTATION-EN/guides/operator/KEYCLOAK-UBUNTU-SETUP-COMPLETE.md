---
title: Keycloak Complete Ubuntu VMware Setup Guide
doc-type: Deployment / Operations Guide
author: TMS Infrastructure Team
status: Active
version: 1.0
last-updated: 2026-04-18
classification: Internal – Deployment
---

# Keycloak Complete Ubuntu VMware Setup Guide

Complete step-by-step guide to deploy Keycloak 26.6.0 on Ubuntu 22.04 LTS with Docker, including real errors encountered and solutions.

---

## 📋 Quick Checklist

- [ ] Ubuntu 22.04 LTS on VMware 
- [ ] 2GB+ RAM, 5GB+ disk space
- [ ] Network connectivity (ens33 UP)
- [ ] Docker 24+ and Docker Compose 5+
- [ ] Keycloak running on port 8081
- [ ] Admin console accessible
- [ ] PostgreSQL database initialized

---

## Phase 1: System Preparation

### Step 1.1: Verify VM Resources

```bash
# Check Ubuntu version
lsb_release -a
# Expected: Ubuntu 22.04 LTS

# Check RAM (need ≥ 2GB)
free -h
# Output example: Mem: 3.9Gi

# Check disk space (need ≥ 5GB free)
df -h /
# Output: / partition with 5G+ available

# Check network
ip addr show
# Should see an interface (usually ens33) with IP address
```

### Step 1.2: Update System

```bash
# Update package lists
sudo apt update

# Upgrade packages
sudo apt upgrade -y

# Install basic tools
sudo apt install -y curl wget git vim nano net-tools
```

### Step 1.3: Create Directory Structure

```bash
# Create Keycloak directory
mkdir -p /opt/tms-keycloak
cd /opt/tms-keycloak

# Create subdirectories
mkdir -p data/postgres data/keycloak config backups

# Verify structure
ls -la
# Expected: data/, config/, backups/ directories
```

---

## Phase 2: Docker Installation

### Step 2.1: Install Docker

```bash
# Download Docker installation script
curl -fsSL https://get.docker.com -o get-docker.sh

# Run installer
sudo sh get-docker.sh

# Start Docker daemon
sudo systemctl start docker

# Enable auto-start on boot
sudo systemctl enable docker

# Verify installation
docker --version
# Expected: Docker version 24.0.0+

# Test Docker
docker ps
# Should show: CONTAINER ID   IMAGE   COMMAND   CREATED   STATUS   PORTS   NAMES
```

**⚠️ Common Error #1: Permission Denied**

```bash
# Error: "docker: permission denied while trying to connect"
# Solution:

# Add current user to docker group
sudo usermod -aG docker $USER

# CRITICAL: Reload group membership
newgrp docker

# Test without sudo
docker ps
# Should work now!
```

### Step 2.2: Install Docker Compose

```bash
# Download latest Docker Compose
sudo curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" \
  -o /usr/local/bin/docker-compose

# Make executable
sudo chmod +x /usr/local/bin/docker-compose

# Verify
docker-compose --version
# Expected: Docker Compose version 5.1.2+ (NOT 1.29.2)
```

**⚠️ Common Error #2: Old Docker Compose Version**

```bash
# Error: "docker-compose version 1.29.2 - ContainerConfig error"
# Solution: Upgrade to 5.1.2+

# Remove old version
sudo rm /usr/local/bin/docker-compose

# Download latest
sudo curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-Linux-x86_64" \
  -o /usr/local/bin/docker-compose

sudo chmod +x /usr/local/bin/docker-compose

# Verify
docker-compose --version  # Should be v5.1.2+
```

---

## Phase 3: Keycloak Configuration

### Step 3.1: Create docker-compose.yml

**⚠️ Important:** Use exact syntax below (avoid old v1 compose errors)

```bash
cd /opt/tms-keycloak
nano docker-compose.yml
```

**Paste this content:**

```yaml
version: '3.8'

services:
  postgres:
    image: postgres:15-alpine
    container_name: keycloak-postgres
    environment:
      POSTGRES_DB: keycloak
      POSTGRES_USER: keycloak
      POSTGRES_PASSWORD: ${KC_DB_PASSWORD:-change_me}
      PGDATA: /var/lib/postgresql/data/pgdata
    volumes:
      - ./data/postgres:/var/lib/postgresql/data
    ports:
      - "5432:5432"
    networks:
      - keycloak-network
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U keycloak"]
      interval: 10s
      timeout: 5s
      retries: 5
    restart: unless-stopped

  keycloak:
    image: quay.io/keycloak/keycloak:latest
    container_name: keycloak-server
    environment:
      KC_DB: postgres
      KC_DB_URL: jdbc:postgresql://postgres:5432/keycloak
      KC_DB_USERNAME: keycloak
      KC_DB_PASSWORD: ${KC_DB_PASSWORD:-change_me}
      KC_PROXY: edge
      
      # Admin credentials - MUST CHANGE
      KC_BOOTSTRAP_ADMIN_USERNAME: ${KC_ADMIN_USER:-admin}
      KC_BOOTSTRAP_ADMIN_PASSWORD: ${KC_ADMIN_PASSWORD:-change_me}
      
      # Hostname
      KC_HOSTNAME: ${KC_HOSTNAME:-keycloak.local}
      KC_HOSTNAME_STRICT: "false"
      KC_HTTP_ENABLED: "true"
      
      # TLS & Logging
      KC_HTTPS_PROTOCOLS: TLSv1.3,TLSv1.2
      KC_LOG_LEVEL: INFO
      
    ports:
      - "8081:8080"  # External port 8081 → Internal 8080 (avoid conflicts)
    
    volumes:
      - ./data/keycloak:/opt/keycloak/data
    
    networks:
      - keycloak-network
    
    depends_on:
      postgres:
        condition: service_healthy
    
    entrypoint: /opt/keycloak/bin/kc.sh
    command: start-dev
    
    healthcheck:
      test: ["CMD", "curl", "-f", "http://localhost:8080/auth/realms/master"]
      interval: 30s
      timeout: 10s
      retries: 5
      start_period: 30s
    
    restart: unless-stopped

networks:
  keycloak-network:
    driver: bridge
```

**Save:** Ctrl+X → Y → Enter

### Step 3.2: Create .env File

```bash
nano .env
```

**Paste:**

```
# Database Password (MUST CHANGE)
KC_DB_PASSWORD=CHANGE_ME_DB_PASSWORD

# Keycloak Admin (MUST CHANGE)
KC_ADMIN_USER=admin
KC_ADMIN_PASSWORD=CHANGE_ME_ADMIN_PASSWORD

# Hostname (change to your VM IP)
# Local: 192.168.21.129
# Or: keycloak.local (if you configured DNS)
KC_HOSTNAME=192.168.21.129
```

**Save:** Ctrl+X → Y → Enter

### Step 3.3: Start Services

```bash
# Go to keycloak directory
cd /opt/tms-keycloak

# Verify Docker is running
docker ps
# Should show no containers yet

# Start services
docker-compose up -d

# Watch logs (takes 30-60 seconds)
docker-compose logs -f keycloak
```

**Expected output:**

```
keycloak    | 2026-04-10 10:30:45,123 INFO  [...] KC-SERVICES0001: Keycloak ... started
keycloak    | 2026-04-10 10:30:50,456 INFO  [...] [...] Listening on: http://0.0.0.0:8080
```

**Press Ctrl+C to exit logs**

### Step 3.4: Verify Keycloak Running

```bash
# Check container health
docker-compose ps
# Expected: keycloak-server and keycloak-postgres both "Up (healthy)"

# Test health endpoint
curl http://localhost:8080/auth/realms/master
# Expected: JSON response (not HTML error)

# Check logs for errors
docker-compose logs keycloak | grep -i error
# Should have minimal errors
```

---

## Phase 4: Network Configuration (Critical for VMware)

### Step 4.1: Fix Network Interface (if needed)

```bash
# Check network status
ip link show

# If ens33 is DOWN:
sudo ip link set ens33 up

# If DHCP not working, restart networking
sudo systemctl restart networking

# Verify IP
ip addr show ens33
# Should show: inet 192.168.21.129/24 ...
```

### Step 4.2: Verify Connectivity

```bash
# Ping external host (Google)
ping -c 4 8.8.8.8
# Expected: 4 packets transmitted, 4 received

# Check DNS (critical for certificate validation)
nslookup google.com
# Should resolve correctly

# If DNS broken, edit /etc/resolv.conf
sudo nano /etc/resolv.conf
# Change from: nameserver 127.0.0.53
# To: nameserver 8.8.8.8
```

---

## Phase 5: Keycloak Access & Admin Console

### Step 5.1: Local Access (From VM Console)

```
URL: http://192.168.21.129:8081
Admin: admin / (set in `.env`)
```

### Step 5.2: Remote Access (From Host Machine)

```
URL: http://192.168.21.129:8081
(same credentials)
```

### Step 5.3: Login & Verify

1. Open browser → http://192.168.21.129:8081
2. Click "Administration Console"
3. Login with: admin / (set in `.env`)
4. Should see Keycloak dashboard

✅ **If successful, Keycloak is working!**

---

## ⚠️ Common Errors & Fixes

### Error: "Port 8080 already in use"

```bash
# Problem: Admin Angular or other service using port 8080
lsof -i :8080

# Solution 1: Kill other service
pkill -f "angular\|admin\|other-app"

# Solution 2: Change Keycloak port in docker-compose.yml
# OLD: ports: - "8080:8080"
# NEW: ports: - "8081:8080"
sed -i 's/- "8080:8080"/- "8081:8080"/' docker-compose.yml

# Restart
docker-compose down
sleep 3
docker-compose up -d
```

### Error: "KEYCLOAK_ADMIN not recognized"

```bash
# Problem: Using old env var name
# Wrong: KEYCLOAK_ADMIN=admin
# Right: KC_BOOTSTRAP_ADMIN_USERNAME=admin

# Fix in .env:
nano .env
# Change all KEYCLOAK_ADMIN → KC_BOOTSTRAP_ADMIN_USERNAME
# Change all KEYCLOAK_ADMIN_PASSWORD → KC_BOOTSTRAP_ADMIN_PASSWORD

# Restart
docker-compose restart keycloak
```

### Error: "Keycloak healthcheck timeout"

```bash
# Problem: Container takes > 30 seconds to start
# Solution: Increase startup wait time

# Quick: Just wait longer and check manually
docker-compose logs keycloak | tail -20
# Look for "Listening on" message

# Persistent: Edit docker-compose.yml healthcheck start_period
# start_period: 30s → 60s
```

### Error: "Database connection refused"

```bash
# Problem: PostgreSQL not ready
# Solution 1: Check if postgres is running
docker-compose ps postgres

# Solution 2: Check postgres logs
docker-compose logs postgres

# Solution 3: Rebuild from scratch
docker-compose down -v  # Warning: deletes all data!
docker-compose up -d

# Solution 4: Check credentials match
# .env: KC_DB_PASSWORD=(set in `.env`)
# docker-compose.yml: POSTGRES_PASSWORD matches
```

### Error: "ens33 DOWN" (Network not ready)

```bash
# Root cause: VMware network misconfiguration
sudo nano /etc/netplan/00-installer-config.yaml

# File should look like:
# network:
#   version: 2
#   ethernets:
#     ens33:
#       dhcp4: true
#       nameservers:
#         addresses: [8.8.8.8, 8.8.4.4]

# Apply changes
sudo netplan apply

# Bring interface up
sudo ip link set ens33 up

# Verify
ip addr show
```

---

## Phase 6: Auto-Start on System Reboot

### Step 6.1: Create Systemd Service

```bash
sudo nano /etc/systemd/system/tms-keycloak.service
```

**Paste:**

```ini
[Unit]
Description=TMS Keycloak Service
After=network.target docker.service
Requires=docker.service

[Service]
Type=simple
WorkingDirectory=/opt/tms-keycloak
ExecStart=/usr/local/bin/docker-compose up
ExecStop=/usr/local/bin/docker-compose down
Restart=on-failure
RestartSec=10

[Install]
WantedBy=multi-user.target
```

**Save:** Ctrl+X → Y → Enter

### Step 6.2: Enable Service

```bash
# Reload systemd daemon
sudo systemctl daemon-reload

# Enable auto-start
sudo systemctl enable tms-keycloak.service

# Start service
sudo systemctl start tms-keycloak.service

# Check status
sudo systemctl status tms-keycloak.service
# Expected: Active (running)

# Test reboot (optional)
sudo reboot
# After reboot, Keycloak should start automatically
```

---

## Phase 7: Cloudflare Tunnel Integration (Optional)

See: [KEYCLOAK-CLOUDFLARE-TUNNEL.md](KEYCLOAK-CLOUDFLARE-TUNNEL.md)

Quick setup:
```bash
# Install cloudflared
curl -L --output cloudflared.deb https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-amd64.deb
sudo dpkg -i cloudflared.deb

# Create tunnel
cloudflared tunnel create my-tunnel

# Configure routing
nano ~/.cloudflared/config.yml
# Add: hostname: auth.clound.io.vn → http://localhost:8081

# Start tunnel
cloudflared tunnel run my-tunnel
```

---

## Verification Checklist

- [ ] Docker running: `docker ps` shows containers
- [ ] Keycloak healthy: `docker-compose ps` shows "healthy"
- [ ] Admin console accessible: http://192.168.21.129:8081
- [ ] Login works: admin / (set in `.env`)
- [ ] Network UP: `ip addr show ens33` shows IP
- [ ] DNS working: `nslookup google.com` resolves
- [ ] Auto-start configured: `systemctl status tms-keycloak.service`

---

**Version:** 1.0  
**Last Updated:** 2026-04-18  
**Status:** Ready for Deployment
