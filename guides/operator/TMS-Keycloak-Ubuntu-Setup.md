---
title: Keycloak Setup Guide for TMS on Ubuntu VMware
doc-type: Operations / Setup Guide
author: TMS Operations Team
status: Active
version: 1.0
last-updated: 2026-04-10
classification: Internal – Operations / Deployment
---

# Keycloak Setup Guide for TMS on Ubuntu VMware

This guide provides step-by-step instructions for deploying and configuring Keycloak as the centralized identity provider for the Task Management System on a VMware-hosted Ubuntu Linux machine.

---

## 📋 Prerequisites

- **Ubuntu 20.04 LTS or 22.04 LTS** running on VMware
- **Docker & Docker Compose** installed
- **2GB+ RAM** available for Keycloak container
- **5GB+ disk space** for Keycloak data
- **Network access** to all TMS services (backend, frontend, admin)
- **Domain name or static IP** for Keycloak (e.g., `keycloak.internal` or VM IP)

---

## 1. System Preparation

### 1.1 Update System Packages

```bash
sudo apt update
sudo apt upgrade -y
sudo apt install -y curl wget git
```

### 1.2 Install Docker and Docker Compose

If not already installed:

```bash
# Install Docker
curl -fsSL https://get.docker.com -o get-docker.sh
sudo sh get-docker.sh
sudo usermod -aG docker $USER
newgrp docker

# Install Docker Compose
sudo curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
sudo chmod +x /usr/local/bin/docker-compose

# Verify installation
docker --version
docker-compose --version
```

### 1.3 Create Directory Structure

```bash
# Create TMS Keycloak deployment directory
mkdir -p /opt/tms-keycloak
cd /opt/tms-keycloak

# Create subdirectories
mkdir -p data/postgres data/keycloak config/keycloak-config
chmod 755 data/postgres data/keycloak
```

---

## 2. Docker Compose Configuration

### 2.1 Create docker-compose.yml

Create `/opt/tms-keycloak/docker-compose.yml`:

```yaml
version: '3.8'

services:
  # PostgreSQL Database for Keycloak
  postgres:
    image: postgres:15-alpine
    container_name: keycloak-postgres
    environment:
      POSTGRES_DB: keycloak
      POSTGRES_USER: keycloak
      POSTGRES_PASSWORD: ${KC_DB_PASSWORD:-keycloak_secure_password_change_me}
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

  # Keycloak Identity Provider
  keycloak:
    image: quay.io/keycloak/keycloak:latest
    container_name: keycloak-server
    environment:
      KC_DB: postgres
      KC_DB_URL: jdbc:postgresql://postgres:5432/keycloak
      KC_DB_USERNAME: keycloak
      KC_DB_PASSWORD: ${KC_DB_PASSWORD:-keycloak_secure_password_change_me}
      KC_PROXY: edge
      
      # Admin credentials - CHANGE THESE IMMEDIATELY!
      KEYCLOAK_ADMIN: ${KC_ADMIN_USER:-admin}
      KEYCLOAK_ADMIN_PASSWORD: ${KC_ADMIN_PASSWORD:-change_me_immediately}
      
      # Hostname configuration (update with your domain/IP)
      KC_HOSTNAME: ${KC_HOSTNAME:-keycloak.internal}
      KC_HOSTNAME_STRICT: "false"
      KC_HTTP_ENABLED: "true"
      
      # TLS settings (configure if using HTTPS)
      KC_HTTPS_PROTOCOLS: TLSv1.3,TLSv1.2
      
      # Logging
      KC_LOG_LEVEL: INFO
      
      # Cache settings
      KC_CACHE: ispn
      KC_CACHE_STACK: kubernetes
      
    ports:
      - "8080:8080"
      - "8443:8443"  # HTTPS port (if TLS configured)
    
    volumes:
      - ./data/keycloak:/opt/keycloak/data
      - ./config/keycloak-config:/opt/keycloak/config:ro
    
    networks:
      - keycloak-network
    
    depends_on:
      postgres:
        condition: service_healthy
    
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

### 2.2 Create .env File

Create `/opt/tms-keycloak/.env`:

```bash
# Database Configuration
KC_DB_PASSWORD=keycloak_secure_password_change_me  # Change this!

# Keycloak Admin
KC_ADMIN_USER=admin
KC_ADMIN_PASSWORD=your_secure_admin_password_here  # Change this!

# Hostname Configuration
# For local development:
KC_HOSTNAME=keycloak.local

# For Ubuntu VMware (update with actual IP or domain):
# KC_HOSTNAME=192.168.x.x  (or keycloak.yourdomain.io)
# KC_HOSTNAME=keycloak.tms.internal

# Database Backup Location
BACKUP_DIR=/opt/tms-keycloak/backups
```

---

## 3. Start Keycloak

### 3.1 Initialize and Start Services

```bash
cd /opt/tms-keycloak

# Pull latest images
docker-compose pull

# Start services (will build if needed)
docker-compose up -d

# View logs
docker-compose logs -f keycloak
```

### 3.2 Verify Keycloak is Running

```bash
# Wait for services to be healthy (1-2 minutes)
docker-compose ps

# Check logs for startup completion
docker-compose logs keycloak | grep "Keycloak.*started"

# Test health endpoint
curl http://localhost:8080/auth/realms/master
```

### 3.3 Access Keycloak Admin Console

1. **Local/Development:**
   - URL: `http://localhost:8080`
   - Admin Console: `http://localhost:8080/admin`
   - Username: `admin` (or value from KC_ADMIN_USER)
   - Password: Value from KC_ADMIN_PASSWORD

2. **VMware/Production:**
   - URL: `http://<vm-ip>:8080` or `https://<domain>:8443`
   - Update `/etc/hosts` on local machine to add:
     ```
     192.168.x.x keycloak.local
     ```

---

## 4. Configure TMS Realm and Client

### 4.1 Create TMS Realm

1. **Login to Admin Console**
   - Go to `http://localhost:8080/admin`
   - Login with admin credentials

2. **Create Realm**
   - Click "Create Realm" button (top-left)
   - Name: `tms`
   - Click "Create"

3. **Configure Realm Settings**
   - Go to Realm Settings
   - Front End URL: `http://localhost:8080` (or your domain)
   - Email: `noreply@tms.io`
   - Set other security policies as needed

### 4.2 Create TMS Backend Client

1. **Create Client**
   - Left sidebar: Clients → Create
   - Client ID: `tms-backend`
   - Client Protocol: `openid-connect`
   - Click "Save"

2. **Configure Client Settings**
   - **Access Type:** Confidential
   - **Standard Flow Enabled:** ON
   - **Direct Access Grants Enabled:** ON
   - **Implicit Flow Enabled:** OFF
   - **Service Accounts Enabled:** ON
   - Click "Save"

3. **Configure Valid Redirect URIs**
   - Go to "Settings" tab
   - Valid Redirect URIs:
     ```
     http://localhost:3000/*
     http://localhost:3001/*
     https://yourdomain.io/*
     http://backend-service:3000/*
     ```
   - Click "Save"

4. **Get Client Secret**
   - Go to "Credentials" tab
   - Copy the "Secret" value
   - **Save this value** - needed for backend .env file

### 4.3 Create TMS Frontend Client (Public)

1. **Create Client**
   - Clients → Create
   - Client ID: `tms-frontend`
   - Client Protocol: `openid-connect`
   - Click "Save"

2. **Configure as Public Client**
   - Access Type: `Public`
   - Standard Flow Enabled: ON
   - Implicit Flow Enabled: ON
   - Direct Access Grants Enabled: ON
   - Click "Save"

3. **Configure Redirect URIs**
   - Valid Redirect URIs:
     ```
     http://localhost:5173/*
     http://localhost:3000/*
     https://yourdomain.io/*
     http://frontend-service:5173/*
     ```
   - Click "Save"

### 4.4 Create Admin Client (Machine-to-Machine)

1. **Create Service Account Client**
   - Clients → Create
   - Client ID: `tms-admin`
   - Client Protocol: `openid-connect`

2. **Configure**
   - Service Accounts Enabled: ON
   - Valid Redirect URIs: (leave empty for M2M)
   - Click "Save"

3. **Get Service Account Credentials**
   - Credentials tab → Copy Secret
   - Save for admin integration scripts

---

## 5. Configure Users and Roles

### 5.1 Create Default Roles

1. **Create Realm Roles**
   - Left sidebar: Roles → Create Role
   - Create these roles:
     - `tms-admin` - System administrators
     - `tms-leader` - Group/Team leaders
     - `tms-staff` - Regular staff members
     - `tms-user` - Individual users

2. **Configure Role Permissions**
   - For each role, add description:
     - `tms-admin`: Full system access, user management
     - `tms-leader`: Create groups, approve tasks
     - `tms-staff`: Execute assigned tasks
     - `tms-user`: Personal task management only

### 5.2 Create Test User

1. **Create User**
   - Left sidebar: Users → Add user
   - Username: `testuser`
   - Email: `test@example.com`
   - First Name: `Test`
   - Last Name: `User`
   - Click "Save"

2. **Set Password**
   - Go to "Credentials" tab
   - Set a temporary password
   - Disable "Temporary" toggle
   - Click "Set Password"

3. **Assign Roles**
   - Go to "Role Mappings" tab
   - Available Roles → Select `tms-staff`
   - Click "Add Selected"

### 5.3 Create Admin User

1. **Create User**
   - Username: `tmsadmin`
   - Email: `admin@tms-internal.io`

2. **Assign Admin Role**
   - Role Mappings: Add `tms-admin`

---

## 6. Configure User Attributes

### 6.1 Create Custom User Attributes (Optional)

1. **Go to User Attributes**
   - Realm Settings → User Profile
   - Create attributes like:
     - `department` - Department name
     - `team` - Team assignment
     - `employee_id` - Employee number

2. **Create Mappers for Token**
   - For each TMS client:
   - Mappers → Create Mapper
   - Type: User Attribute
   - Token Claim Name: (map to custom attributes)

---

## 7. Configure SMTP for Email

### 7.1 Setup Email Provider

1. **Configure Email Settings**
   - Realm Settings → Email
   - From: `noreply@tms.io`
   - From Display Name: `TMS System`
   - Reply To: (leave empty)
   - SMTP Server: `smtp.gmail.com` (or your provider)
   - SMTP Port: `587`
   - Enable TLS: ON
   - Enable Authentication: ON
   - Username: `your-email@gmail.com`
   - Password: `your-app-specific-password`

2. **Test Connection**
   - Click "Test Connection"
   - Should see success message

---

## 8. Network Configuration

### 8.1 Configure Network Access (VMware)

If Keycloak is running on a different VM from your local machine:

```bash
# On Keycloak VM
# 1. Get VM IP address
ip addr show

# 2. Update /etc/hosts (if using domain names)
sudo nano /etc/hosts
# Add:
# 127.0.0.1 keycloak.local
# 127.0.0.1 tms-backend.local
```

### 8.2 Configure Firewall

```bash
# Open ports for external access
sudo ufw allow 8080/tcp    # Keycloak HTTP
sudo ufw allow 8443/tcp    # Keycloak HTTPS
sudo ufw allow 5432/tcp    # PostgreSQL (internal only recommended)
```

### 8.3 Update Backend Service Configuration

For backend service running on same/different VM:

```bash
# In TMS Backend .env:
KEYCLOAK_AUTH_SERVER_URL=http://192.168.x.x:8080/auth
# OR (if using Docker Compose network)
KEYCLOAK_AUTH_SERVER_URL=http://keycloak:8080/auth
```

---

## 9. Backend Integration

### 9.1 Update Backend .env for Keycloak

```bash
# .env file in tms-backend directory

# Keycloak Configuration
KEYCLOAK_ENABLED=true
KEYCLOAK_REALM=tms
KEYCLOAK_AUTH_SERVER_URL=http://keycloak:8080/auth  # Docker network
# OR for separate VM:
# KEYCLOAK_AUTH_SERVER_URL=http://192.168.x.x:8080/auth

KEYCLOAK_CLIENT_ID=tms-backend
KEYCLOAK_CLIENT_SECRET=<copy-from-keycloak-credentials-tab>
KEYCLOAK_PUBLIC_CLIENT=false
```

### 9.2 Install Keycloak Dependencies

For NestJS backend:

```bash
cd tms-backend

# Install Keycloak adapter
npm install keycloak-connect passport-keycloak

# OR for modern approach (JWT validation)
npm install jwks-rsa jsonwebtoken
```

---

## 10. SSL/TLS Configuration (Production)

### 10.1 Generate Self-Signed Certificate (Testing)

```bash
cd /opt/tms-keycloak

# Generate private key
openssl genrsa -out keycloak.key 2048

# Generate certificate
openssl req -new -x509 -key keycloak.key -out keycloak.crt -days 365 \
  -subj "/C=VN/ST=State/L=City/O=TMS/CN=keycloak.yourdomain.io"

# Create PKCS12 keystore
openssl pkcs12 -export -in keycloak.crt -inkey keycloak.key \
  -out keycloak.p12 -name keycloak -passout pass:keycloak
```

### 10.2 Configure Keycloak for TLS

Update `docker-compose.yml`:

```yaml
keycloak:
  environment:
    KC_HTTPS_CERTIFICATE_FILE: /opt/keycloak/config/keycloak.crt
    KC_HTTPS_CERTIFICATE_KEY_FILE: /opt/keycloak/config/keycloak.key
  volumes:
    - ./keycloak.crt:/opt/keycloak/config/keycloak.crt:ro
    - ./keycloak.key:/opt/keycloak/config/keycloak.key:ro
```

### 10.3 Configure with Let's Encrypt (Recommended)

Use reverse proxy (nginx):

```nginx
server {
    listen 443 ssl http2;
    server_name keycloak.yourdomain.io;

    ssl_certificate /etc/letsencrypt/live/keycloak.yourdomain.io/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/keycloak.yourdomain.io/privkey.pem;

    location / {
        proxy_pass http://localhost:8080;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}
```

---

## 11. Monitoring and Maintenance

### 11.1 View Logs

```bash
cd /opt/tms-keycloak

# Real-time logs
docker-compose logs -f keycloak

# Historical logs
docker-compose logs keycloak

# PostgreSQL logs
docker-compose logs -f postgres
```

### 11.2 Database Backup

```bash
# Create backup directory
mkdir -p backups

# Backup PostgreSQL database
docker-compose exec postgres pg_dump -U keycloak keycloak > backups/keycloak-$(date +%Y%m%d-%H%M%S).sql

# Restore backup (if needed)
docker-compose exec -T postgres psql -U keycloak keycloak < backups/keycloak-20260410-120000.sql
```

### 11.3 Container Maintenance

```bash
# Update Keycloak image
docker-compose pull keycloak
docker-compose up -d keycloak

# Check container status
docker-compose ps

# Restart services
docker-compose restart keycloak

# Stop all services (keep data)
docker-compose stop

# Remove containers (keep data)
docker-compose down

# Full cleanup (removes everything including data - CAREFUL!)
docker-compose down -v
```

### 11.4 Monitor Resource Usage

```bash
# Check container resource usage
docker stats keycloak-server keycloak-postgres

# Check disk usage
du -sh /opt/tms-keycloak/data/*
```

---

## 12. Troubleshooting

### 12.1 Keycloak Health Issues

| Issue | Solution |
|-------|----------|
| **Container won't start** | Check logs: `docker-compose logs keycloak` |
| **Password changed needed** | Use password reset via admin console or reset via CLI |
| **Connection refused to DB** | Ensure PostgreSQL is healthy: `docker-compose logs postgres` |
| **Port 8080 already in use** | Change port in docker-compose.yml or kill process: `lsof -i :8080` |
| **Slow startup** | Check VM resources (RAM/CPU); Keycloak needs min 512MB |

### 12.2 Network Issues

| Issue | Solution |
|-------|----------|
| **Can't access from another VM** | Check firewall: `sudo ufw status` |
| **Backend can't connect to Keycloak** | Verify KEYCLOAK_AUTH_SERVER_URL; test with `curl http://keycloak:8080/auth` |
| **Frontend CORS errors** | Add frontend URL to "Valid Redirect URIs" in client settings |

### 12.3 Common Errors

```
# Error: "FATAL: remaining connection slots are reserved..."
Solution: Increase max_connections in PostgreSQL config

# Error: "Client not found"
Solution: Create client in Keycloak admin console

# Error: "Invalid client secret"
Solution: Copy exact secret from Keycloak credentials tab
```

---

## 13. Security Hardening

### 13.1 Post-Deployment Security

```bash
# 1. Change admin password immediately
# Via admin console: Realm Settings → Admin → Edit

# 2. Change database password in .env
KC_DB_PASSWORD=your_very_secure_password_here

# 3. Enable HTTPS/TLS (see section 10)

# 4. Configure firewall to restrict access
sudo ufw default deny incoming
sudo ufw allow ssh
sudo ufw allow http
sudo ufw allow https
sudo ufw enable

# 5. Set up log rotation
sudo nano /etc/logrotate.d/keycloak
```

### 13.2 Regular Maintenance

- **Weekly:** Review audit logs in Keycloak console
- **Monthly:** Update Docker image to latest version
- **Monthly:** Rotate client secrets
- **Quarterly:** Backup PostgreSQL database to external storage

---

## 14. Advanced: Production Setup Checklist

### Production Pre-Deployment

- [ ] SSL/TLS certificate configured
- [ ] SMTP email working (test with confirmation email)
- [ ] Database backup strategy in place
- [ ] User authentication tested end-to-end
- [ ] Role-based access control configured
- [ ] Admin credentials stored securely (not in code)
- [ ] Firewall rules configured
- [ ] Monitoring and alerting setup
- [ ] Docker resource limits configured
- [ ] Log aggregation configured

### Production Monitoring

- [ ] Set up Prometheus metrics export
- [ ] Configure health check dashboards
- [ ] Alert on CPU/memory threshold
- [ ] Alert on authentication failure rate
- [ ] Monitor token validation response time

---

## 15. Reference Links

- [Keycloak Official Documentation](https://www.keycloak.org/documentation)
- [Keycloak Docker Image](https://quay.io/keycloak/keycloak)
- [Keycloak Community Help](https://github.com/keycloak/keycloak/discussions)
- [OIDC Specification](https://openid.net/connect/)
- [OAuth 2.0 Best Practices](https://datatracker.ietf.org/doc/html/rfc6819)

---

## 16. Related Documents

- Backend Integration: [TMS-Keycloak-Backend-Integration.md](TMS-Keycloak-Backend-Integration.md)
- Security & RBAC: [TMS-Keycloak-Security-RBAC.md](TMS-Keycloak-Security-RBAC.md)
- Troubleshooting: [TMS-Troubleshooting-Monitoring.md](../TMS-Troubleshooting-Monitoring.md)

---

**Last Updated:** 2026-04-10  
**Maintainer:** TMS Operations Team
