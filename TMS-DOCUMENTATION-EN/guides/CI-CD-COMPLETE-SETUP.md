# 🚀 TMS CI/CD Complete Setup Guide

**Created**: April 7, 2026  
**System**: GitHub Actions → Docker Hub → Cloudflare Tunnel → Ubuntu 22.04  
**Status**: ✅ Production Ready

---

## 📋 Table of Contents
1. [Architecture Overview](#architecture-overview)
2. [Local Development Setup](#local-development-setup)
3. [GitHub Actions Setup](#github-actions-setup)
4. [Docker Hub Setup](#docker-hub-setup)
5. [Ubuntu Server Setup](#ubuntu-server-setup)
6. [Deployment Workflow](#deployment-workflow)
7. [Quick Reference](#quick-reference)

---

## 🏗️ Architecture Overview

```
Developer (Local)
    ↓ git commit + push
GitHub Repositories (one per service)
    ↓ GitHub Actions (Build)
Docker Hub Registry
    ↓ Watchtower (Watch)
Ubuntu Server (192.168.21.129)
  ├─ Docker Containers (tms-gateway, tms-user, tms-task, tms-group, tms-chat, tms-notification)
    ├─ Cloudflare Tunnel (Secure public access)
    └─ Auto-restart on crash/reboot
    ↓ Public via clound.io.vn
End Users
```

---

## 💻 Local Development Setup

### Prerequisites
- Node.js v24.14.1 LTS
- Docker & Docker Compose
- Git
- GitHub account
- Docker Hub account

### 1. Clone Repository
```bash
# Example: clone one service repo
git clone https://github.com/VNH-TMS/tms-task.git
cd tms-task
```

### 2. Configure Each Project

TMS backend is split into microservice repositories. Each service follows the same basic workflow.

#### Any TMS Service (NestJS)
```bash
# Example: tms-task
cd tms-task

# Install
npm ci

# Optional quality checks
npm run lint --if-present
npm run test --if-present

# Build
npm run build

# Run
npm run start:dev
```

Repeat for the other service repositories:

- `tms-gateway`
- `tms-user`
- `tms-task`
- `tms-group`
- `tms-chat`
- `tms-notification`

---

## 🔄 GitHub Actions Setup

### 1. Create Workflows

Because each microservice is its own repository, each service repo should contain its own workflow file.

#### `.github/workflows/service-ci.yml` (place this inside each service repo)
```yaml
name: Service CI

on:
  push:
    branches: [develop, main]
  pull_request:
    branches: [develop, main]

env:
  REGISTRY: docker.io
  # Example: haivinh9051/tms-task
  IMAGE_NAME: <dockerhub_user>/<service_repo>

jobs:
  build-and-push:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4

      - name: Set up Node
        uses: actions/setup-node@v4
        with:
          node-version: '24'

      - name: Install, lint, test, build
        run: |
          npm ci
          npm run lint --if-present
          npm run test --if-present
          npm run build --if-present

      - name: Build Docker image
        run: |
          docker build -t ${{ env.REGISTRY }}/${{ env.IMAGE_NAME }}:${{ github.ref_name }} .

      - name: Login to Docker Hub
        uses: docker/login-action@v3
        with:
          username: ${{ secrets.DOCKER_USERNAME }}
          password: ${{ secrets.DOCKER_PASSWORD }}

      - name: Push image
        run: |
          docker push ${{ env.REGISTRY }}/${{ env.IMAGE_NAME }}:${{ github.ref_name }}
```

### 2. Add GitHub Secrets
```
Go to: GitHub Repo → Settings → Secrets and variables → Actions

Add:
- DOCKER_USERNAME: haivinh9051
- DOCKER_PASSWORD: [your Docker Hub token]
```

---

## 🐳 Docker Hub Setup

### 1. Create Account
- Visit: https://hub.docker.com
- Sign up / Login

### 2. Create Repositories
```bash
# Create Docker Hub repositories (one per service):
- <dockerhub_user>/tms-gateway
- <dockerhub_user>/tms-user
- <dockerhub_user>/tms-task
- <dockerhub_user>/tms-group
- <dockerhub_user>/tms-chat
- <dockerhub_user>/tms-notification
```

### 3. Generate Access Token
```
Docker Hub → Account Settings → Security → New Access Token

Scopes: Read, Write, Delete
Copy token → Add to GitHub Secrets as DOCKER_PASSWORD
```

---

## 🖥️ Ubuntu Server Setup (192.168.21.129)

### Prerequisites
```bash
# SSH into server
ssh haivinh557@192.168.21.129

# Update system
sudo apt update && sudo apt upgrade -y

# Install Docker
sudo apt install -y docker.io docker-compose

# Start Docker
sudo systemctl enable docker
sudo systemctl start docker

# Verify
docker --version
docker-compose --version
```

### 1. Create Deployment Directory
```bash
mkdir -p ~/tms-deploy
cd ~/tms-deploy
```

### 2. Create docker-compose.yml
```bash
cat > ~/tms-deploy/docker-compose.yml << 'EOF'
version: '3.8'

services:
  # Public entrypoint (Cloudflare Tunnel should point here)
  tms-gateway:
    image: docker.io/<dockerhub_user>/tms-gateway:develop
    container_name: tms-gateway-prod
    ports:
      # Example: gateway listens on 3001
      - "127.0.0.1:3001:3001"
    environment:
      NODE_ENV: production
    restart: always

  # Domain services (internal to Docker network)
  tms-user:
    image: docker.io/<dockerhub_user>/tms-user:develop
    container_name: tms-user-prod
    environment:
      NODE_ENV: production
    restart: always

  tms-task:
    image: docker.io/<dockerhub_user>/tms-task:develop
    container_name: tms-task-prod
    environment:
      NODE_ENV: production
    restart: always

  tms-group:
    image: docker.io/<dockerhub_user>/tms-group:develop
    container_name: tms-group-prod
    environment:
      NODE_ENV: production
    restart: always

  tms-chat:
    image: docker.io/<dockerhub_user>/tms-chat:develop
    container_name: tms-chat-prod
    environment:
      NODE_ENV: production
    restart: always

  tms-notification:
    image: docker.io/<dockerhub_user>/tms-notification:develop
    container_name: tms-notification-prod
    environment:
      NODE_ENV: production
    restart: always

  watchtower:
    image: containrrr/watchtower
    container_name: watchtower
    volumes:
      - /var/run/docker.sock:/var/run/docker.sock
    command: --interval 300 --cleanup tms-gateway-prod tms-user-prod tms-task-prod tms-group-prod tms-chat-prod tms-notification-prod
    restart: always
EOF
```

### 3. Setup Cloudflare Tunnel

#### A. Install cloudflared
```bash
curl -L https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-amd64.deb -o cloudflared.deb
sudo dpkg -i cloudflared.deb
```

#### B. Authenticate
```bash
cloudflared tunnel login

# This opens browser → authenticate with Cloudflare
# Credentials saved: ~/.cloudflared/cert.pem
```

#### C. Create Tunnel
```bash
cloudflared tunnel create my-tunnel

# Note tunnel ID printed out
# Credentials saved: ~/.cloudflared/[TUNNEL_ID].json
```

#### D. Configure Tunnel Routes
```bash
# Create config file
mkdir -p ~/.cloudflared

cat > ~/.cloudflared/config.yml << 'EOF'
tunnel: my-tunnel
credentials-file: /home/haivinh557/.cloudflared/[TUNNEL_ID].json

ingress:
  - hostname: api.clound.io.vn
    service: http://localhost:3001

  - service: http_status:404
EOF
```

#### E. Setup Systemd Service for Tunnel
```bash
# Get tunnel token (one-time)
cloudflared tunnel token my-tunnel
# Copy the token

# Create systemd service
sudo tee /etc/systemd/system/cloudflared-tunnel.service > /dev/null << 'EOF'
[Unit]
Description=Cloudflare Tunnel
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
User=haivinh557
WorkingDirectory=/home/haivinh557/.cloudflared
ExecStart=/usr/local/bin/cloudflared tunnel run my-tunnel
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
EOF

# Enable & start
sudo systemctl daemon-reload
sudo systemctl enable cloudflared-tunnel
sudo systemctl start cloudflared-tunnel

# Verify
sudo systemctl status cloudflared-tunnel
```

### 4. Setup Cron for Docker Auto-Start on Reboot
```bash
sudo crontab -e

# Add this line:
@reboot sleep 15 && cd /home/haivinh557/tms-deploy && /usr/bin/docker-compose up -d

# Save: Ctrl+X, Y, Enter

# Verify
sudo crontab -l
```

### 5. Start All Services
```bash
# Start Docker containers
cd ~/tms-deploy
sudo docker-compose up -d

# Verify
sudo docker-compose ps

# Check Tunnel
sudo systemctl status cloudflared-tunnel

# Monitor Watchtower
sudo docker logs watchtower --tail=20
```

---

## 📤 Deployment Workflow

### Step 1: Modify Code Locally
```bash
# Example: Edit tms-task
cd tms-task

# Make changes to src files
# Example: edit src/app/app.component.html
```

### Step 2: Commit & Push
```bash
# Stage changes
git add .

# Commit
git commit -m "feat: update admin UI content"

# Push to develop
git push origin develop
```

### Step 3: GitHub Actions Triggers (Automatic)
```
Timeline:
- T+0min: Push detected
- T+1min: Workflow starts (lint, test, build)
- T+3min: Docker image built & pushed to Docker Hub
- T+5min: Watchtower detects new image
- T+5.5min: Watchtower pulls & restarts container
- T+6min: 🎉 LIVE on production!
```

### Step 4: Verify on Production
```bash
# Test locally in container
ssh haivinh557@192.168.21.129

curl http://127.0.0.1:3001

# Test via Cloudflare Tunnel (public)
curl https://api.clound.io.vn

# Open browser
# https://api.clound.io.vn
```

---

## 🔧 Quick Reference

### Check Status Commands

#### Local Development
```bash
# Check Node version
node -v

# Run a service locally
cd tms-gateway && npm run start:dev
```

#### Docker Local
```bash
# Example: build and run tms-gateway locally
cd tms-gateway
docker build -t tms-gateway:local .
docker run -p 3001:3001 tms-gateway:local
```

#### GitHub Actions
```
https://github.com/VNH-TMS/<repo>/actions
Watch workflow: Service CI
```

#### Docker Hub
```
https://hub.docker.com/r/<dockerhub_user>
View build history for each service
```

#### Ubuntu Server
```bash
# SSH
ssh haivinh557@192.168.21.129

# Docker status
sudo docker-compose -f ~/tms-deploy/docker-compose.yml ps

# Tunnel status
sudo systemctl status cloudflared-tunnel
sudo journalctl -u cloudflared-tunnel -f

# Watchtower logs
sudo docker logs watchtower -f

# All containers logs
cd ~/tms-deploy && sudo docker-compose logs -f

# Restart all
cd ~/tms-deploy && sudo docker-compose restart
```

---

## 🚨 Troubleshooting

### GitHub Actions Failed
```bash
# Check logs
https://github.com/[repo]/actions/[run_id]

Common issues:
- Node version mismatch → use v24
- TypeScript target → use ES2023 max
- Docker credentials not set → add GitHub Secrets
```

### Watchtower Not Updating
```bash
# Force check immediately
sudo docker exec watchtower /watchtower --run-once --debug

# Check logs
sudo docker logs watchtower --tail=50

# Verify Docker Hub image exists
docker pull <dockerhub_user>/tms-gateway:develop
```

### Tunnel Connection Issues
```bash
# Check tunnel logs
sudo journalctl -u cloudflared-tunnel -n 50

# Test local access
curl http://localhost:3001

# Verify Cloudflare DNS
nslookup api.clound.io.vn
```

### Container Won't Start
```bash
# Check logs
sudo docker logs tms-gateway-prod

# Check ports
sudo lsof -i :3001

# Restart
cd ~/tms-deploy && sudo docker-compose restart tms-gateway-prod
```

---

## 📊 System Lifecycle

### On Server Reboot
```
Boot → Docker auto-start (cron) → Tunnel auto-start (systemd)
      → Watchtower monitors (docker-compose)
      → All services UP automatically
      → Website accessible via clound.io.vn
```

### On Code Change
```
Local → git push → GitHub Actions → Docker Hub → Watchtower
     → Container restart → Website updated (5-10 min total)
```

### On Container Crash
```
Container dies → restart: always policy → Auto-restart
              → Service recovers automatically
```

---

## ✅ Verification Checklist

- [ ] GitHub Actions workflows showing PASS
- [ ] Docker images on Docker Hub tagged `develop` / `main`
- [ ] Ubuntu Server: Docker containers UP
- [ ] Ubuntu Server: Tunnel status ACTIVE
- [ ] Local test: `curl http://localhost:3001` → 200 OK
- [ ] Public test: `https://api.clound.io.vn` → Accessible
- [ ] Watchtower running: `docker ps | grep watchtower`
- [ ] Auto-restart verified: Kill container → auto-restarts
- [ ] Reboot tested: Server restarts → all services UP automatically

---

## 📞 Support

**For errors:**
1. Check GitHub Actions logs
2. Check Watchtower logs: `sudo docker logs watchtower`
3. Check Tunnel logs: `sudo journalctl -u cloudflared-tunnel`
4. Check container logs: `sudo docker logs [container_name]`

**Emergency access:**
- SSH: `ssh haivinh557@192.168.21.129`
- Manual restart: `sudo docker-compose up -d`
- Tunnel manual: `cloudflared tunnel run my-tunnel`

---

**Last Updated**: April 18, 2026  
**System Status**: ✅ Reference Updated for Microservices
