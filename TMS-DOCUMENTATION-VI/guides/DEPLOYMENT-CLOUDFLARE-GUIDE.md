# 🌐 Cloudflare Tunnel Deployment Guide

**For**: TMS Application Deployment via Cloudflare Tunnel  
**Domain**: clound.io.vn  
**Status**: ✅ Active and Running

---

## 📋 Table of Contents
1. [What is Cloudflare Tunnel?](#what-is-cloudflare-tunnel)
2. [Prerequisites](#prerequisites)
3. [Step-by-Step Setup](#step-by-step-setup)
4. [Service Configuration](#service-configuration)
5. [Testing & Verification](#testing--verification)
6. [Troubleshooting](#troubleshooting)
7. [Maintenance](#maintenance)

---

## 🔑 What is Cloudflare Tunnel?

Cloudflare Tunnel provides **secure public access** to your local application without exposing servers on the internet or requiring port forwarding.

### Benefits
✅ No port forwarding needed  
✅ No firewall configuration  
✅ SSL/TLS encryption automatically  
✅ DDoS protection included  
✅ Works from anywhere (home, office, remote network)  

### How It Works
```
Your Server (Private)
    ↓
Cloudflare Tunnel (Secure Connection)
    ↓
Cloudflare Edge Network
    ↓
Internet Users → https://clound.io.vn
```

---

## 📋 Prerequisites

### 1. Cloudflare Account
- Signup: https://dash.cloudflare.com/sign-up
- Verify email
- Add domain or use existing: clound.io.vn

### 2. Cloudflare Domain Nameservers
Your domain should point to Cloudflare nameservers:
```
NS records:
- maria.ns.cloudflare.com
- nathan.ns.cloudflare.com
```

### 3. Server Access
- Ubuntu 22.04 LTS or similar
- SSH access
- Internet connection

---

## 🚀 Step-by-Step Setup

### Step 1: SSH Into Server
```bash
ssh haivinh557@192.168.21.129
```

### Step 2: Install cloudflared
```bash
# Download latest version
curl -L https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-amd64.deb -o cloudflared.deb

# Install
sudo dpkg -i cloudflared.deb

# Verify
cloudflared --version
```

### Step 3: Authenticate with Cloudflare
```bash
cloudflared tunnel login

# Output:
# Please open the following URL and log in with your Cloudflare account:
# https://dash.cloudflare.com/argotunnel?callback=https://...
```

**Do this:**
1. Open the printed URL in your browser
2. Login to Cloudflare
3. Select domain: `clound.io.vn`
4. Authorize tunnel access
5. Return to terminal (certificate auto-downloaded)

**Verify:**
```bash
ls -la ~/.cloudflared/cert.pem
# Should show the certificate file
```

### Step 4: Create Tunnel
```bash
cloudflared tunnel create my-tunnel

# Output:
# Tunnel credentials written to /home/haivinh557/.cloudflared/[TUNNEL_ID].json
# Created tunnel my-tunnel with id abc123def456
```

**Note the Tunnel ID** (example: `abc123def456`)

### Step 5: Configure Tunnel Routes

Create configuration file:
```bash
nano ~/.cloudflared/config.yml
```

Paste this content (replace TUNNEL_ID and paths as needed):
```yaml
tunnel: my-tunnel
credentials-file: /home/haivinh557/.cloudflared/[TUNNEL_ID].json
loglevel: info

ingress:
  - hostname: api.clound.io.vn
    service: http://127.0.0.1:80

  - hostname: app.clound.io.vn
    service: http://127.0.0.1:80

  - hostname: admin.clound.io.vn
    service: http://127.0.0.1:80

  - hostname: auth.clound.io.vn
    service: http://127.0.0.1:80

  - hostname: clound.io.vn
    service: http://127.0.0.1:80

  - service: http_status:404
```

**Important:**
- `credentials-file`: Full path to credentials JSON
- `service: http://127.0.0.1:XXXX`: Local IP and port (NOT 0.0.0.0)
- Last `service: http_status:404`: Catch-all for undefined routes

Save: `Ctrl+S`, `Ctrl+X`

### Step 6: Create Cloudflare DNS Records

In Cloudflare Dashboard:

1. Go to: **DNS** → **Records**

2. Add CNAME records for public entrypoints only:
```
Type    | Name          | Content                           | Proxy
--------|---|--------|---
CNAME   | api           | my-tunnel.cfargotunnel.com       | Proxied
CNAME   | app           | my-tunnel.cfargotunnel.com       | Proxied
CNAME   | admin         | my-tunnel.cfargotunnel.com       | Proxied
CNAME   | auth          | my-tunnel.cfargotunnel.com       | Proxied
CNAME   | @             | my-tunnel.cfargotunnel.com       | Proxied
```

**Find `my-tunnel.cfargotunnel.com`:**
```bash
cloudflared tunnel route dns my-tunnel api.clound.io.vn
cloudflared tunnel route dns my-tunnel app.clound.io.vn
cloudflared tunnel route dns my-tunnel admin.clound.io.vn
cloudflared tunnel route dns my-tunnel auth.clound.io.vn
cloudflared tunnel route dns my-tunnel clound.io.vn
```

This auto-creates DNS records.

**Do not add DNS records for internal microservices.**
The following services should stay private behind the gateway and Nginx: `tms-user`, `tms-task`, `tms-group`, `tms-chat`, `tms-notification`.

### Step 7: Setup Systemd Service (Auto-Start on Reboot)

Create service file:
```bash
sudo nano /etc/systemd/system/cloudflared-tunnel.service
```

Paste:
```ini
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
```

Save: `Ctrl+S`, `Ctrl+X`

Enable & start:
```bash
sudo systemctl daemon-reload
sudo systemctl enable cloudflared-tunnel
sudo systemctl start cloudflared-tunnel
```

Verify:
```bash
sudo systemctl status cloudflared-tunnel

# Should show: active (running)
```

---

## 🔧 Service Configuration

### Docker Compose Port Mappings

Your `docker-compose.yml` must bind to `127.0.0.1` (localhost only):

```yaml
services:
  # Public entrypoint (Cloudflare Tunnel should route to Nginx)
  nginx:
    ports:
      - "127.0.0.1:80:80"  # ✅ Correct (localhost only)
      # ❌ NOT: "0.0.0.0:80:80" (exposes to internet)

  # Domain services should normally NOT expose ports publicly.
  # They communicate over the Docker network and are proxied by Nginx.
```

### Why 127.0.0.1?
- **127.0.0.1** = Localhost only (only accessible from same machine)
- **0.0.0.0** = All interfaces (exposes to entire network)
- Cloudflare Tunnel connects to localhost ports internally = **secure**

---

## ✅ Testing & Verification

### 1. Check Tunnel Status
```bash
# Service running?
sudo systemctl status cloudflared-tunnel

# Logs
sudo journalctl -u cloudflared-tunnel -f

# Should show:
# INF  tunnel running
# INF  connindex [0] registered connection
```

### 2. Test Local Access
```bash
# API (Gateway)
curl -I http://127.0.0.1:3001
```

### 3. Test Public Access (via Cloudflare)
```bash
# From server
curl -I https://api.clound.io.vn

# Expected: 200, 301, or 304 (not 404)
```

### 4. Browser Test
```
Open browser → https://api.clound.io.vn
Should see: a response from the gateway (200/401 depending on auth)
```

### 5. DNS Check
```bash
nslookup api.clound.io.vn

# Should resolve to Cloudflare IPs
```

---

## 🚨 Troubleshooting

### Error: "connect: connection refused"

**Problem:** Local service not running

**Solution:**
```bash
# Check if ports are listening
lsof -i :3001

# Start Docker containers
cd ~/tms-deploy
sudo docker-compose up -d
```

### Error: "Tunnel Inactivated"

**Problem:** Tunnel service stopped

**Solution:**
```bash
# Check status
sudo systemctl status cloudflared-tunnel

# Restart
sudo systemctl restart cloudflared-tunnel

# Verify
sudo systemctl status cloudflared-tunnel
```

### Error: "404 Not Found"

**Problem:** Cloudflare can't route to service

**Check:**
1. Is local port listening? `lsof -i :3001`
2. Is config.yml correct? `cat ~/.cloudflared/config.yml`
3. Is DNS record created? Cloudflare Dashboard → DNS
4. Is service in ingress rule? `hostname: xxx.clound.io.vn`

### Domain Shows Cloudflare Page

**Check:**
1. Nameservers point to Cloudflare?
   ```bash
   dig clound.io.vn ns
   ```
2. DNS records created?
   - Cloudflare Dashboard → DNS
   - Should have auto-created CNAME records

### Tunnel Connection Drops

**Check logs:**
```bash
sudo journalctl -u cloudflared-tunnel -n 100

# Look for errors like "connection reset"
# These are normal during updates
```

**Solution:**
- Restart service: `sudo systemctl restart cloudflared-tunnel`
- Check network: `ping 8.8.8.8` (internet connectivity)
- Check firewall: May be blocking tunnel endpoint

---

## 🔄 Maintenance

### View Tunnel Activity
```bash
# Live logs
sudo journalctl -u cloudflared-tunnel -f

# Watch for:
# - Active connections
# - Errors or disconnects
```

### Update cloudflared
```bash
# Check version
cloudflared --version

# Update (if available)
curl -L https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-amd64.deb -o cloudflared.deb
sudo dpkg -i cloudflared.deb

# Restart service
sudo systemctl restart cloudflared-tunnel
```

### Monitor Tunnel Health
```bash
# Cloudflare Dashboard
https://dash.cloudflare.com/
→ Access → Tunnels
→ View tunnel status

Green status = connected ✅
Red status = disconnected ⚠️
```

### Backup Tunnel Credentials
```bash
# These are IMPORTANT - keep safe!
~/.cloudflared/cert.pem           # Admin certificate
~/.cloudflared/[TUNNEL_ID].json   # Tunnel credentials

# Backup to safe location
cp -r ~/.cloudflared ~/tms-deploy/backup-cloudflared
```

---

## 🔒 Security Notes

### DO ✅
- Keep tunnel on localhost (127.0.0.1) only
- Enable 2FA on Cloudflare account
- Monitor tunnel logs regularly
- Keep cloudflared updated
- Use strong passwords

### DON'T ❌
- Expose ports to 0.0.0.0 (defeats tunnel purpose)
- Share credentials files publicly
- Store credentials in version control
- Disable SSL/TLS in Cloudflare
- Run tunnel as root user

---

## 📞 Quick Reference

```bash
# Check if tunnel running
sudo systemctl status cloudflared-tunnel

# View real-time logs  
sudo journalctl -u cloudflared-tunnel -f

# Restart tunnel
sudo systemctl restart cloudflared-tunnel

# Manual tunnel test (background)
cloudflared tunnel run my-tunnel &

# Kill background process
pkill -f "cloudflared tunnel"

# View config
cat ~/.cloudflared/config.yml

# Test route
curl -I https://api.clound.io.vn

# View Cloudflare tunnel status
https://dash.cloudflare.com/ → Access → Tunnels
```

---

**Status**: ✅ Ready for Production  
**Domain**: clound.io.vn (via Cloudflare Tunnel)  
**Services**: api.clound.io.vn | admin.clound.io.vn | app.clound.io.vn  
**Last Updated**: April 7, 2026
