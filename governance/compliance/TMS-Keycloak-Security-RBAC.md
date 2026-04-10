---
title: Keycloak Security & RBAC Configuration for TMS
doc-type: Architecture / Security
author: TMS Security Team
status: Active
version: 1.0
last-updated: 2026-04-10
classification: Internal – Security / Architecture
---

# Keycloak Security & RBAC Configuration for TMS

This document specifies the security architecture, role-based access control (RBAC), and permission model for the Task Management System using Keycloak.

---

## 1. Security Architecture Overview

### 1.1 Authentication Flow

```
┌─────────────────┐
│   Frontend      │
│  (Browser)      │
└────────┬────────┘
         │
         │ 1. User clicks "Login"
         │ 2. Redirects to Keycloak
         │
    ┌────▼──────────────┐
    │    Keycloak       │
    │  Login Page       │
    │  (HTTPS/TLS)      │
    └────┬──────────────┘
         │ 3. User enters credentials
         │ 4. Keycloak validates
         │ 5. Issues tokens
         │
    ┌────▼──────────────────┐
    │  Authorization Code   │
    │  (secure redirect)    │
    └────┬──────────────────┘
         │
    ┌────▼────────────────────┐
    │   Frontend               │
    │  - Stores tokens         │
    │  - Sets Auth header      │
    └────┬────────────────────┘
         │
    ┌────▼────────────────────┐
    │    Backend (NestJS)      │
    │  - Validates token       │
    │  - Checks roles          │
    │  - Returns data          │
    └──────────────────────────┘
```

### 1.2 Token Types

| Token | Purpose | Lifetime | Stored | Used For |
|-------|---------|----------|--------|----------|
| **Access Token** | API authentication | 15-30 min | Memory/Cookie | Each API request |
| **Refresh Token** | Get new access token | 7 days | Secure storage | Token renewal |
| **ID Token** | User info (OpenID) | 15-30 min | Memory | Frontend display |

### 1.3 Security Principles

1. **Zero Trust** - Every request validated; no implicit trust
2. **Least Privilege** - Users get minimum required permissions
3. **Defense in Depth** - Multiple validation layers
4. **Principle of Least Surprise** - Explicit, obvious rules
5. **Audit & Traceability** - All auth events logged

---

## 2. Role-Based Access Control (RBAC) Model

### 2.1 Defined Roles

#### System Roles (Realm-Level)

| Role | Purpose | Permissions | User Count |
|------|---------|-------------|-----------|
| **tms-admin** | System administrator | Full system access, user management, realm settings | ~2-5 |
| **tms-leader** | Team/group lead | Create groups, approve tasks, view team analytics | ~10-20% of users |
| **tms-staff** | Team member | Execute assigned tasks, participate in groups | ~40-60% of users |
| **tms-user** | Individual user | Create personal tasks only | ~100% of users |

#### Permission Matrix

| Feature | tms-admin | tms-leader | tms-staff | tms-user |
|---------|-----------|-----------|-----------|----------|
| Create group task | ✅ | ✅ | ❌ | ❌ |
| Assign staff to group | ✅ | ✅ | ❌ | ❌ |
| Approve sub-task | ✅ | ✅ | ❌ | ❌ |
| Execute assigned task | ✅ | ✅ | ✅ | ❌ |
| Manage personal tasks | ✅ | ✅ | ✅ | ✅ |
| Manage users | ✅ | ❌ | ❌ | ❌ |
| View analytics | ✅ | Partial* | Partial** | ❌ |
| Access admin panel | ✅ | ❌ | ❌ | ❌ |

*Leaders see only their groups | **Staff see only own tasks

### 2.2 Role Hierarchy

```
tms-admin (Super) 
├─ Full system access
├─ Can act as tms-leader
├─ Can act as tms-staff  
├─ Can manage users/roles
└─ Can configure Keycloak

tms-leader
├─ Group management
├─ Team approval rights
├─ Can act as tms-staff
└─ Limited analytics

tms-staff
├─ Task execution
└─ Collaboration only

tms-user
└─ Personal tasks only
```

### 2.3 Group-Scoped Permissions

Some permissions depend on group membership:

```typescript
// Example: Can user approve this task?
canApproveTask(user, task) {
  // User must be admin OR
  // User is task's group leader AND task is in their group
  
  return (
    user.hasRole('tms-admin') ||
    (user.hasRole('tms-leader') && 
     task.groupId === user.groups.find(g => g.role === 'leader').id)
  );
}
```

---

## 3. Keycloak Configuration for RBAC

### 3.1 Create Roles in Keycloak

**In Keycloak Admin Console:**

1. **Navigation:** Realm → tms → Roles → Create Role

2. **Create tms-admin**
   - Role name: `tms-admin`
   - Description: System administrator with full access
   - **Attributes:** (optional)
     ```
     permission_level: 999
     can_manage_users: true
     can_manage_groups: true
     ```

3. **Create tms-leader**
   - Role name: `tms-leader`
   - Description: Team leader with group management rights
   - Attributes:
     ```
     permission_level: 500
     can_create_groups: true
     can_approve_tasks: true
     ```

4. **Create tms-staff**
   - Role name: `tms-staff`
   - Description: Team member with task execution rights
   - Attributes:
     ```
     permission_level: 100
     can_execute_tasks: true
     ```

5. **Create tms-user**
   - Role name: `tms-user`
   - Description: Individual user with personal task management
   - Attributes:
     ```
     permission_level: 10
     can_manage_personal_tasks: true
     ```

### 3.2 Configure Role Mappings in Client

**For tms-backend client:**

1. **Navigation:** Clients → tms-backend → Mappers → Create Mapper

2. **Create Role Mapper**
   - Name: `realm-roles`
   - Mapper Type: `User Realm Role`
   - Token Claim Name: `realm_access.roles`
   - Add to ID Token: ON
   - Add to Access Token: ON
   - Add to Userinfo: ON

3. **Create Client Role Mapper**
   - Name: `client-roles`
   - Mapper Type: `User Client Role`
   - Token Claim Name: `resource_access.tms-backend.roles`
   - Client ID: `tms-backend`
   - Add to ID Token: ON
   - Add to Access Token: ON

### 3.3 Token Structure with Roles

When user logs in, access token includes:

```json
{
  "exp": 1681234567,
  "iat": 1681234267,
  "sub": "user-uuid-here",
  "preferred_username": "john.doe",
  "email": "john@company.com",
  "name": "John Doe",
  "given_name": "John",
  "family_name": "Doe",
  
  "realm_access": {
    "roles": [
      "tms-leader",
      "tms-staff",
      "tms-user",
      "default-roles-tms"
    ]
  },
  
  "resource_access": {
    "tms-backend": {
      "roles": [
        "tms-leader",
        "view-admin-console"
      ]
    },
    "default-client": {
      "roles": ["manage-account"]
    }
  },
  
  "iss": "http://keycloak:8080/auth/realms/tms",
  "aud": "tms-backend",
  "typ": "Bearer"
}
```

---

## 4. Backend Permission Enforcement

### 4.1 Guard Implementation with Roles

```typescript
// src/auth/guards/permission.guard.ts

import {
  Injectable,
  CanActivate,
  ExecutionContext,
  ForbiddenException,
} from '@nestjs/common';
import { Reflector } from '@nestjs/core';

@Injectable()
export class PermissionGuard implements CanActivate {
  constructor(
    private reflector: Reflector,
    private permissionService: PermissionService,
  ) {}

  async canActivate(context: ExecutionContext): Promise<boolean> {
    const requiredPermission = this.reflector.get<string>(
      'permission',
      context.getHandler(),
    );

    if (!requiredPermission) {
      return true; // No permission check required
    }

    const request = context.switchToHttp().getRequest();
    const user = request.user;

    if (!user) {
      throw new ForbiddenException('User not authenticated');
    }

    // Check if user has required permission
    const hasPermission = await this.permissionService.checkPermission(
      user.sub,
      requiredPermission,
      request.params,
      request.query,
    );

    if (!hasPermission) {
      throw new ForbiddenException(
        `Permission denied: ${requiredPermission}`,
      );
    }

    return true;
  }
}
```

### 4.2 Permission Service

```typescript
// src/auth/services/permission.service.ts

import { Injectable } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';

@Injectable()
export class PermissionService {
  constructor(
    @InjectRepository(User) private userRepository: Repository<User>,
    @InjectRepository(Group) private groupRepository: Repository<Group>,
  ) {}

  async checkPermission(
    userId: string,
    permission: string,
    params?: any,
    query?: any,
  ): Promise<boolean> {
    const user = await this.userRepository.findOne({
      where: { keycloakId: userId },
      relations: ['groups'],
    });

    if (!user) {
      return false;
    }

    // Check role-based permissions
    switch (permission) {
      case 'create:group':
        return this.hasRole(user, ['tms-admin', 'tms-leader']);

      case 'approve:task':
        // Check if user is group leader for this group
        const groupId = params?.groupId || query?.groupId;
        return (
          this.hasRole(user, ['tms-admin']) ||
          (this.hasRole(user, ['tms-leader']) &&
            user.groups.some(g => g.id === groupId && g.role === 'leader'))
        );

      case 'execute:task':
        // Check if task is assigned to user
        const taskId = params?.taskId || query?.taskId;
        return (
          this.hasRole(user, ['tms-admin']) ||
          (await this.isTaskAssigned(userId, taskId))
        );

      case 'view:group':
        const viewGroupId = params?.groupId || query?.groupId;
        return (
          this.hasRole(user, ['tms-admin']) ||
          user.groups.some(g => g.id === viewGroupId)
        );

      default:
        return false;
    }
  }

  private hasRole(user: User, roles: string[]): boolean {
    // Roles come from user.roles populated from Keycloak token
    return roles.some(role => user.roles?.includes(role));
  }

  private async isTaskAssigned(userId: string, taskId: string): Promise<boolean> {
    // Check if user is assigned to task or is task owner
    // Implementation depends on task schema
    return true; // Placeholder
  }
}
```

### 4.3 Use in Controllers

```typescript
// src/tasks/controllers/tasks.controller.ts

import { Controller, Get, Post, Param, UseGuards } from '@nestjs/common';
import { KeycloakGuard } from '../auth/guards/keycloak.guard';
import { RoleGuard } from '../auth/guards/role.guard';
import { PermissionGuard } from '../auth/guards/permission.guard';
import { Roles } from '../auth/decorators/roles.decorator';

@Controller('api/tasks')
@UseGuards(KeycloakGuard) // Authentication required
export class TasksController {
  constructor(private taskService: TaskService) {}

  /**
   * Get all user's tasks
   * Available to: all authenticated users
   */
  @Get()
  async getTasks(@Req() req) {
    return this.taskService.getUserTasks(req.user.sub);
  }

  /**
   * Create group task (leader only)
   * Available to: tms-admin, tms-leader
   */
  @Post()
  @UseGuards(RoleGuard)
  @Roles('tms-admin', 'tms-leader')
  async createGroupTask(@Req() req, @Body() dto) {
    return this.taskService.createGroupTask(req.user.sub, dto);
  }

  /**
   * Approve task (group leader only)
   * Available to: group leader OR admin
   */
  @Post(':taskId/approve')
  @UseGuards(PermissionGuard)
  @Permission('approve:task')
  async approveTask(@Req() req, @Param('taskId') taskId: string) {
    return this.taskService.approve(taskId, req.user.sub);
  }
}
```

---

## 5. User Onboarding & Role Assignment

### 5.1 User Creation Process

**Flow:**
1. Admin creates user in Keycloak
2. System sends welcome email with temp password
3. User sets password on first login
4. Admin assigns roles based on position
5. User gains access to system

### 5.2 Role Assignment Process

**Manual (Admin):**

```
Keycloak Admin Console
  → Realm: tms
  → Users
  → Select User
  → Role Mappings
  → Client Roles: tms-backend
  → Select roles → Add Selected
```

**Programmatic (Future Automation):**

```typescript
// If implementing user provisioning
async assignRoleToUser(userId: string, roleName: string) {
  const response = await fetch(
    `${KEYCLOAK_URL}/admin/realms/tms/users/${userId}/role-mappings/realm`,
    {
      method: 'POST',
      headers: {
        'Authorization': `Bearer ${adminToken}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify([
        {
          id: roleUUID,
          name: roleName,
        },
      ]),
    },
  );
}
```

### 5.3 Bulk User Import

```bash
# Using Keycloak CLI
/opt/keycloak/bin/kc.sh import --file=users.json
```

**users.json format:**

```json
{
  "realm": "tms",
  "users": [
    {
      "username": "john.doe",
      "email": "john@company.com",
      "firstName": "John",
      "lastName": "Doe",
      "enabled": true,
      "temporaryPassword": true,
      "realmRoles": ["tms-staff", "tms-user"],
      "clientRoles": {
        "tms-backend": ["tms-staff"]
      }
    }
  ]
}
```

---

## 6. Session Management

### 6.1 Token Lifespan Configuration

**In Keycloak Admin Console:**

1. Navigate: Realm Settings → Tokens
2. Configure:
   - Access Token Lifespan: 15 minutes (default)
   - Refresh Token Lifespan: 7 days
   - SSO Session Idle: 1 hour
   - SSO Session Max: 24 hours

### 6.2 Token Refresh Flow

**Frontend:**

```typescript
// src/services/authService.ts

class AuthService {
  private tokenRefreshInterval: number;

  async refreshTokenIfNeeded() {
    const token = this.getAccessToken();
    const decoded = jwtDecode(token);
    const expiresIn = decoded.exp * 1000 - Date.now();

    // Refresh if expires in less than 5 minutes
    if (expiresIn < 5 * 60 * 1000) {
      const newToken = await this.refreshToken();
      this.saveAccessToken(newToken);
    }
  }

  private async refreshToken(): Promise<string> {
    const refreshToken = this.getRefreshToken();
    const response = await fetch(
      'http://keycloak:8080/auth/realms/tms/protocol/openid-connect/token',
      {
        method: 'POST',
        headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
        body: new URLSearchParams({
          grant_type: 'refresh_token',
          client_id: 'tms-frontend',
          refresh_token: refreshToken,
        }),
      },
    );

    const data = await response.json();
    this.saveRefreshToken(data.refresh_token);
    return data.access_token;
  }
}
```

### 6.3 Logout

**Complete logout clears:**
- Access token
- Refresh token
- Session in Keycloak
- Browser storage

```typescript
async logout() {
  // 1. Call backend logout endpoint
  await fetch('/api/auth/logout', {
    method: 'POST',
    headers: {
      'Authorization': `Bearer ${this.getAccessToken()}`,
    },
  });

  // 2. Clear local storage
  localStorage.removeItem('access_token');
  localStorage.removeItem('refresh_token');

  // 3. Redirect to login
  window.location.href = '/login';
}
```

---

## 7. Security Best Practices

### 7.1 Secrets Management

❌ **Don't:**
- Hardcode secrets in code
- Share secrets via Slack/email
- Commit .env to Git
- Use weak passwords

✅ **Do:**
- Store in environment variables
- Use secure vaults (AWS Secrets Manager, HashiCorp Vault)
- Rotate secrets regularly (monthly/quarterly)
- Use strong, unique secrets for each environment

### 7.2 HTTPS/TLS

**Requirement:** All authentication traffic MUST be encrypted

```nginx
# nginx configuration
server {
    listen 443 ssl http2;
    server_name api.tms.io;

    ssl_certificate /etc/letsencrypt/live/api.tms.io/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/api.tms.io/privkey.pem;
    ssl_protocols TLSv1.2 TLSv1.3;
    ssl_ciphers HIGH:!aNULL:!MD5;

    location / {
        proxy_pass http://backend:3000;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_set_header X-Forwarded-For $remote_addr;
    }
}
```

### 7.3 Rate Limiting

Prevent brute force attacks:

```typescript
// src/auth/strategies/rate-limit.ts

import rateLimit from 'express-rate-limit';

export const loginLimiter = rateLimit({
  windowMs: 15 * 60 * 1000, // 15 minutes
  max: 5, // 5 attempts
  message: 'Too many login attempts, please try again later',
  skip: (req) => req.user, // Skip if already authenticated
});

export const apiLimiter = rateLimit({
  windowMs: 60 * 1000, // 1 minute
  max: 100, // 100 requests per minute
});
```

### 7.4 CORS Configuration

```typescript
// src/main.ts

app.enableCors({
  origin: [
    'http://localhost:5173',
    'http://localhost:3000',
    process.env.FRONTEND_URL,
  ],
  credentials: true,
  methods: ['GET', 'POST', 'PUT', 'DELETE', 'PATCH'],
  allowedHeaders: ['Content-Type', 'Authorization'],
});
```

### 7.5 Audit Logging

Log all authentication events:

```typescript
// src/auth/services/audit.service.ts

async logAuthEvent(
  eventType: 'login' | 'logout' | 'token_refresh' | 'permission_denied',
  userId: string,
  details?: any,
) {
  await this.auditLog.create({
    eventType,
    userId,
    timestamp: new Date(),
    ipAddress: this.request.ip,
    userAgent: this.request.headers['user-agent'],
    details,
  });
}
```

---

## 8. Troubleshooting Security Issues

### Issue: Users can't get tokens

**Cause:** Client secret mismatch
**Solution:** Verify `KEYCLOAK_CLIENT_SECRET` in .env matches Keycloak console

### Issue: Token validation fails with "Invalid issuer"

**Cause:** Wrong realm or hostname
**Solution:** Check `AUTH_TOKEN_ISSUER` equals `http://keycloak:8080/auth/realms/tms`

### Issue: Roles not appearing in token

**Cause:** Role mappers not configured in client
**Solution:** Add User Realm Role mapper to tms-backend client

### Issue: User has role but permission denied

**Cause:** Permission service checking wrong field
**Solution:** Verify roles come from `realm_access.roles` OR `resource_access.tms-backend.roles`

---

## 9. Compliance & Audit

### 9.1 Data Protection

- All user data encrypted in transit (TLS)
- Passwords hashed by Keycloak (bcrypt)
- Tokens signed (RS256)
- Never log passwords or tokens to console

### 9.2 Audit Trail

All auth events logged:
- User login/logout
- Permission changes
- Role assignments
- Failed login attempts
- Token generation/refresh

### 9.3 Retention Policy

- Auth logs: Keep for 90 days
- Critical security events: Keep for 1 year
- User activity: Keep for 30 days after deletion

---

## 10. Related Documentation

- [Keycloak Ubuntu Setup](TMS-Keycloak-Ubuntu-Setup.md)
- [Backend Integration Guide](TMS-Keycloak-Backend-Integration.md)
- [Troubleshooting & Monitoring](../TMS-Troubleshooting-Monitoring.md)
- [Technology Stack](../../architecture/foundation/TMS-Technology-Stack-Standard.md)

---

**Last Updated:** 2026-04-10  
**Maintainer:** TMS Security Team
