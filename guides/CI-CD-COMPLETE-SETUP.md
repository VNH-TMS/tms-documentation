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
GitHub Repository
    ↓ GitHub Actions (Build)
Docker Hub Registry
    ↓ Watchtower (Watch)
Ubuntu Server (192.168.21.129)
    ├─ Docker Containers (TMS-Backend, TMS-Admin, TMS-Client)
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
git clone https://github.com/[username]/[repo].git
cd "Project CV/todo pj"
```

### 2. Configure Each Project

#### TMS-BACKEND (NestJS)
```bash
cd TMS-BACKEND

# Check tsconfig.json
# ✅ Must have:
# - "module": "Node16"
# - "moduleResolution": "node16"
# - "target": "ES2023"

# Install & build
npm ci
npm run build

# Test
npm run start
# Check: http://localhost:3001
```

#### TMS-ADMIN (Angular)
```bash
cd TMS-ADMIN

# Check tsconfig.json & nginx.conf
# ✅ Must have:
# - "module": "ES2022"
# - "moduleResolution": "bundler"
# - "target": "ES2023"
# - nginx.conf: root /usr/share/nginx/html/tms-admin/browser

# Install & build
npm ci
npm run build

# Verify dist output
ls dist/
```

#### TMS-CLIENT (Next.js)
```bash
cd TMS-CLIENT

# Check tsconfig.json
# ✅ Must have:
# - "module": "esnext"
# - "moduleResolution": "bundler"
# - "target": "ES2023"

# Install & build
npm ci
npm run build

# Test
npm run dev
# Check: http://localhost:3000
```

---

## 🔄 GitHub Actions Setup

### 1. Create Workflows

#### `.github/workflows/backend-ci.yml`
```yaml
name: TMS Backend CI

on:
  push:
    branches: [develop, main]
    paths:
      - 'TMS-BACKEND/**'
  pull_request:
    branches: [develop, main]

env:
  REGISTRY: docker.io
  IMAGE_NAME: haivinh9051/tms-backend

jobs:
  build-and-push:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
      
      - name: Set up Node
        uses: actions/setup-node@v3
        with:
          node-version: '24'
      
      - name: Lint and Test
        run: |
          cd TMS-BACKEND
          npm ci
          npm run lint --if-present
          npm run test --if-present
      
      - name: Build Docker image
        run: |
          cd TMS-BACKEND
          docker build -t ${{ env.REGISTRY }}/${{ env.IMAGE_NAME }}:develop .
      
      - name: Login to Docker Hub
        uses: docker/login-action@v2
        with:
          username: ${{ secrets.DOCKER_USERNAME }}
          password: ${{ secrets.DOCKER_PASSWORD }}
      
      - name: Push image
        run: |
          docker push ${{ env.REGISTRY }}/${{ env.IMAGE_NAME }}:develop
```

#### `.github/workflows/admin-ci.yml` (Similar for TMS-ADMIN)
```yaml
name: TMS Admin CI

on:
  push:
    branches: [develop, main]
    paths:
      - 'TMS-ADMIN/**'

env:
  REGISTRY: docker.io
  IMAGE_NAME: haivinh9051/tms-admin

jobs:
  build-and-push:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
      
      - name: Set up Node
        uses: actions/setup-node@v3
        with:
          node-version: '24'
      
      - name: Lint and Test
        run: |
          cd TMS-ADMIN
          npm ci
          npm run lint --if-present
      
      - name: Build Docker image
        run: |
          cd TMS-ADMIN
          docker build -t ${{ env.REGISTRY }}/${{ env.IMAGE_NAME }}:develop .
      
      - name: Login to Docker Hub
        uses: docker/login-action@v2
        with:
          username: ${{ secrets.DOCKER_USERNAME }}
          password: ${{ secrets.DOCKER_PASSWORD }}
      
      - name: Push image
        run: |
          docker push ${{ env.REGISTRY }}/${{ env.IMAGE_NAME }}:develop
```

#### `.github/workflows/client-ci.yml` (Similar for TMS-CLIENT)
```yaml
name: TMS Client CI

on:
  push:
    branches: [develop, main]
    paths:
      - 'TMS-CLIENT/**'

env:
  REGISTRY: docker.io
  IMAGE_NAME: haivinh9051/tms-client

jobs:
  build-and-push:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
      
      - name: Set up Node
        uses: actions/setup-node@v3
        with:
          node-version: '24'
      
      - name: Build Docker image
        run: |
          cd TMS-CLIENT
          docker build -t ${{ env.REGISTRY }}/${{ env.IMAGE_NAME }}:develop .
      
      - name: Login to Docker Hub
        uses: docker/login-action@v2
        with:
          username: ${{ secrets.DOCKER_USERNAME }}
          password: ${{ secrets.DOCKER_PASSWORD }}
      
      - name: Push image
        run: |
          docker push ${{ env.REGISTRY }}/${{ env.IMAGE_NAME }}:develop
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
# Create 3 public repositories:
- haivinh9051/tms-backend
- haivinh9051/tms-admin
- haivinh9051/tms-client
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
  tms-backend:
    image: docker.io/haivinh9051/tms-backend:develop
    container_name: tms-backend-prod
    ports:
      - "127.0.0.1:3001:3001"
    environment:
      NODE_ENV: production
    restart: always

  tms-admin:
    image: docker.io/haivinh9051/tms-admin:develop
    container_name: tms-admin-prod
    ports:
      - "127.0.0.1:8080:8080"
    user: "root"
    tmpfs:
      - /var/cache/nginx
      - /var/run
    restart: always

  tms-client:
    image: docker.io/haivinh9051/tms-client:develop
    container_name: tms-client-prod
    ports:
      - "127.0.0.1:3000:3000"
    environment:
      NEXT_PUBLIC_API_URL: https://api.clound.io.vn
    restart: always

  watchtower:
    image: containrrr/watchtower
    container_name: watchtower
    volumes:
      - /var/run/docker.sock:/var/run/docker.sock
    command: --interval 300 --cleanup tms-backend-prod tms-admin-prod tms-client-prod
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

  - hostname: app.clound.io.vn
    service: http://localhost:3000

  - hostname: admin.clound.io.vn
    service: http://localhost:8080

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
# Example: Edit TMS-ADMIN
cd "Project CV/todo pj/TMS-ADMIN"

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

curl http://127.0.0.1:8080

# Test via Cloudflare Tunnel (public)
curl https://admin.clound.io.vn

# Open browser
# https://admin.clound.io.vn
# https://api.clound.io.vn/api/health
# https://app.clound.io.vn
```

---

## 🔧 Quick Reference

### Check Status Commands

#### Local Development
```bash
# Check Node version
node -v

# Next.js dev
cd TMS-CLIENT && npm run dev

# Angular build
cd TMS-ADMIN && npm run build

# NestJS run
cd TMS-BACKEND && npm run start
```

#### Docker Local
```bash
# Build locally
docker build -t haivinh9051/tms-admin:develop ./TMS-ADMIN

# Test locally
docker run -p 8080:8080 haivinh9051/tms-admin:develop
```

#### GitHub Actions
```
https://github.com/[repo]/actions
Watch workflows: admin-ci, backend-ci, client-ci
```

#### Docker Hub
```
https://hub.docker.com/r/haivinh9051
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
docker pull haivinh9051/tms-admin:develop
```

### Tunnel Connection Issues
```bash
# Check tunnel logs
sudo journalctl -u cloudflared-tunnel -n 50

# Test local access
curl http://localhost:8080

# Verify Cloudflare DNS
nslookup admin.clound.io.vn
```

### Container Won't Start
```bash
# Check logs
sudo docker logs tms-admin-prod

# Check ports
sudo lsof -i :8080

# Restart
cd ~/tms-deploy && sudo docker-compose restart tms-admin-prod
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
- [ ] Docker images on Docker Hub tagged `develop`
- [ ] Ubuntu Server: Docker containers UP
- [ ] Ubuntu Server: Tunnel status ACTIVE
- [ ] Local test: `curl http://localhost:8080` → 200 OK
- [ ] Public test: `https://admin.clound.io.vn` → Accessible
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

**Last Updated**: April 7, 2026  
**System Status**: ✅ Production Ready - Fully Automated
