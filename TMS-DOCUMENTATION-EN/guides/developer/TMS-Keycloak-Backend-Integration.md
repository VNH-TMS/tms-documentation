---
title: Keycloak Backend Integration Guide for NestJS
doc-type: Developer / Implementation Guide
author: TMS Development Team
status: Active
version: 1.0
last-updated: 2026-04-18
classification: Internal – Development
---

# Keycloak Backend Integration Guide for NestJS

This guide explains how to integrate Keycloak authentication into the TMS NestJS gateway/service layer (typically `tms-gateway`), replacing the JWT-based authentication system.

---

## 📋 Overview

### What's Changing

| Aspect | JWT (Old) | Keycloak (New) |
|--------|-----------|----------------|
| **Token Generation** | Backend generates JWT | Keycloak server generates token |
| **Token Storage** | JWT secret in .env | Client secret in Keycloak + .env |
| **User Management** | Database-based | Keycloak-based |
| **RBAC** | Database roles | Keycloak realm roles |
| **Token Validation** | Verify signature locally | Validate with Keycloak/JWKS |
| **Session Management** | Token expiration in .env | Keycloak token lifespan |

### Key Benefits

- ✅ Centralized user/role management
- ✅ SSO support for future integrations
- ✅ Token refresh mechanism built-in
- ✅ Better security with role-based access
- ✅ Audit logging of auth events
- ✅ Multi-application support

---

## 1. Dependencies Installation

### 1.1 Install Keycloak Adapter for NestJS

```bash
cd tms-gateway

# Install Keycloak adapter
npm install keycloak-connect express-session

# OR Modern approach (JWT validation from JWKS)
npm install jwks-rsa jsonwebtoken

# Additional dependencies
npm install @nestjs/jwt @nestjs/passport passport-jwt
npm install @nestjs/guard  # Already included in NestJS
```

### 1.2 Update package.json

```json
{
  "dependencies": {
    "@nestjs/common": "^10.0.0",
    "@nestjs/core": "^10.0.0",
    "@nestjs/jwt": "^12.0.0",
    "@nestjs/passport": "^10.0.0",
    "@nestjs/microservices": "^10.0.0",
    "jwks-rsa": "^3.0.0",
    "jsonwebtoken": "^9.0.0",
    "passport-jwt": "^4.0.0"
  }
}
```

---

## 2. Environment Configuration

### 2.1 Update .env File

```bash
# ============================================================
# AUTHENTICATION & SECURITY (KEYCLOAK)
# ============================================================
KEYCLOAK_ENABLED=true
KEYCLOAK_REALM=tms
KEYCLOAK_AUTH_SERVER_URL=http://keycloak:8080/auth
KEYCLOAK_CLIENT_ID=tms-gateway
KEYCLOAK_CLIENT_SECRET=your_client_secret_from_keycloak_console
KEYCLOAK_PUBLIC_CLIENT=false

# Token Configuration
AUTH_TOKEN_ISSUER=http://keycloak:8080/auth/realms/tms
AUTH_TOKEN_JWKS_URI=http://keycloak:8080/auth/realms/tms/protocol/openid-connect/certs

# Application
NODE_ENV=development
API_URL=http://localhost:3001
PORT=3001

# For development with Docker:
# KEYCLOAK_AUTH_SERVER_URL=http://keycloak:8080/auth
# For production/separate VM:
# KEYCLOAK_AUTH_SERVER_URL=https://keycloak.yourdomain.io/auth
```

### 2.2 Configuration File

Create `src/config/keycloak.config.ts`:

```typescript
import { Injectable } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';

@Injectable()
export class KeycloakConfig {
  constructor(private configService: ConfigService) {}

  get realm(): string {
    return this.configService.get('KEYCLOAK_REALM', 'tms');
  }

  get authServerUrl(): string {
    return this.configService.get('KEYCLOAK_AUTH_SERVER_URL', 'http://localhost:8080/auth');
  }

  get clientId(): string {
    return this.configService.get('KEYCLOAK_CLIENT_ID', 'tms-gateway');
  }

  get clientSecret(): string {
    return this.configService.get('KEYCLOAK_CLIENT_SECRET', '');
  }

  get publicClient(): boolean {
    return this.configService.get('KEYCLOAK_PUBLIC_CLIENT', false);
  }

  get issuer(): string {
    return `${this.authServerUrl}/realms/${this.realm}`;
  }

  get jwksUri(): string {
    return `${this.authServerUrl}/realms/${this.realm}/protocol/openid-connect/certs`;
  }
}
```

---

## 3. Keycloak Guard Implementation

### 3.1 Create JWT Guard

Create `src/auth/guards/keycloak.guard.ts`:

```typescript
import {
  Injectable,
  UnauthorizedException,
  CanActivate,
  ExecutionContext,
} from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import { ConfigService } from '@nestjs/config';
import * as jwksClient from 'jwks-rsa';
import { Request } from 'express';

@Injectable()
export class KeycloakGuard implements CanActivate {
  private jwksClient: jwksClient.JwksClient;
  private readonly publicKeyCache = new Map<string, string>();

  constructor(
    private jwtService: JwtService,
    private configService: ConfigService,
  ) {
    this.jwksClient = jwksClient({
      jwksUri: this.configService.get('AUTH_TOKEN_JWKS_URI'),
      cache: true,
      cacheMaxEntries: 5,
      cacheMaxAge: 10 * 60 * 1000, // 10 minutes
    });
  }

  async canActivate(context: ExecutionContext): Promise<boolean> {
    const request = context.switchToHttp().getRequest<Request>();
    const token = this.extractTokenFromRequest(request);

    if (!token) {
      throw new UnauthorizedException('No token provided');
    }

    try {
      // Get signing key from JWKS endpoint
      const decoded = this.jwtService.decode(token, { complete: true });
      
      if (!decoded) {
        throw new UnauthorizedException('Invalid token format');
      }

      const kid = decoded.header?.kid;
      if (!kid) {
        throw new UnauthorizedException('Token missing key ID');
      }

      const signingKey = await this.jwksClient.getSigningKey(kid);
      const publicKey = signingKey.getPublicKey();

      // Verify token signature
      const verified = this.jwtService.verify(token, {
        key: publicKey,
        algorithms: ['RS256'],
      });

      // Verify issuer
      const expectedIssuer = this.configService.get('AUTH_TOKEN_ISSUER');
      if (verified.iss !== expectedIssuer) {
        throw new UnauthorizedException('Invalid token issuer');
      }

      // Attach user info to request
      request.user = {
        sub: verified.sub,
        username: verified.preferred_username,
        email: verified.email,
        roles: verified.realm_access?.roles || [],
        clientRoles: verified.resource_access?.[this.configService.get('KEYCLOAK_CLIENT_ID')]?.roles || [],
        name: verified.name,
        givenName: verified.given_name,
        familyName: verified.family_name,
      };

      return true;
    } catch (error) {
      console.error('Token validation error:', error.message);
      throw new UnauthorizedException(
        `Token validation failed: ${error.message}`,
      );
    }
  }

  private extractTokenFromRequest(request: Request): string | undefined {
    const authHeader = request.headers.authorization;
    if (!authHeader) return undefined;

    const [scheme, token] = authHeader.split(' ');
    if (scheme !== 'Bearer') return undefined;

    return token;
  }
}
```

### 3.2 Create Role Guard

Create `src/auth/guards/role.guard.ts`:

```typescript
import {
  Injectable,
  CanActivate,
  ExecutionContext,
  ForbiddenException,
} from '@nestjs/common';
import { Reflector } from '@nestjs/core';
import { Request } from 'express';

@Injectable()
export class RoleGuard implements CanActivate {
  constructor(private reflector: Reflector) {}

  canActivate(context: ExecutionContext): boolean {
    const requiredRoles = this.reflector.get<string[]>(
      'roles',
      context.getHandler(),
    );

    if (!requiredRoles || requiredRoles.length === 0) {
      return true; // No role requirement
    }

    const request = context.switchToHttp().getRequest<Request>();
    const user = request.user;

    if (!user) {
      throw new ForbiddenException('No user in request');
    }

    // Check both realm roles and client roles
    const userRoles = [
      ...(user.roles || []),
      ...(user.clientRoles || []),
    ];

    const hasRole = requiredRoles.some((role) => userRoles.includes(role));

    if (!hasRole) {
      throw new ForbiddenException(
        `Required role(s): ${requiredRoles.join(', ')}`,
      );
    }

    return true;
  }
}
```

### 3.3 Create Roles Decorator

Create `src/auth/decorators/roles.decorator.ts`:

```typescript
import { SetMetadata } from '@nestjs/common';

export const Roles = (...roles: string[]) => SetMetadata('roles', roles);
```

---

## 4. Auth Module Setup

### 4.1 Create Auth Module

Create `src/auth/auth.module.ts`:

```typescript
import { Module } from '@nestjs/common';
import { JwtModule } from '@nestjs/jwt';
import { ConfigService } from '@nestjs/config';
import { KeycloakGuard } from './guards/keycloak.guard';
import { RoleGuard } from './guards/role.guard';
import { AuthService } from './services/auth.service';
import { AuthController } from './controllers/auth.controller';

@Module({
  imports: [
    JwtModule.registerAsync({
      useFactory: async (configService: ConfigService) => ({
        secret: configService.get('KEYCLOAK_CLIENT_SECRET'),
        signOptions: {
          algorithm: 'HS256',
        },
      }),
      inject: [ConfigService],
    }),
  ],
  providers: [
    KeycloakGuard,
    RoleGuard,
    AuthService,
  ],
  controllers: [AuthController],
  exports: [KeycloakGuard, RoleGuard, AuthService],
})
export class AuthModule {}
```

### 4.2 Create Auth Service

Create `src/auth/services/auth.service.ts`:

```typescript
import { Injectable, UnauthorizedException } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import axios from 'axios';

interface TokenResponse {
  access_token: string;
  refresh_token?: string;
  expires_in: number;
  token_type: string;
}

@Injectable()
export class AuthService {
  private readonly keycloakTokenUrl: string;

  constructor(private configService: ConfigService) {
    const realm = this.configService.get('KEYCLOAK_REALM');
    const authServerUrl = this.configService.get('KEYCLOAK_AUTH_SERVER_URL');
    this.keycloakTokenUrl = `${authServerUrl}/realms/${realm}/protocol/openid-connect/token`;
  }

  /**
   * Exchange username/password for tokens (Resource Owner Password Credential flow)
   * Used primarily for testing; frontend should use Authorization Code flow
   */
  async login(username: string, password: string): Promise<TokenResponse> {
    try {
      const response = await axios.post(this.keycloakTokenUrl, {
        grant_type: 'password',
        client_id: this.configService.get('KEYCLOAK_CLIENT_ID'),
        client_secret: this.configService.get('KEYCLOAK_CLIENT_SECRET'),
        username,
        password,
      });

      return response.data;
    } catch (error) {
      throw new UnauthorizedException('Invalid credentials');
    }
  }

  /**
   * Refresh access token using refresh token
   */
  async refreshToken(refreshToken: string): Promise<TokenResponse> {
    try {
      const response = await axios.post(this.keycloakTokenUrl, {
        grant_type: 'refresh_token',
        client_id: this.configService.get('KEYCLOAK_CLIENT_ID'),
        client_secret: this.configService.get('KEYCLOAK_CLIENT_SECRET'),
        refresh_token: refreshToken,
      });

      return response.data;
    } catch (error) {
      throw new UnauthorizedException('Failed to refresh token');
    }
  }

  /**
   * Logout user on Keycloak server
   */
  async logout(refreshToken: string): Promise<void> {
    const logoutUrl = `${this.keycloakTokenUrl.replace(
      '/token',
      '/logout',
    )}`;

    try {
      await axios.post(logoutUrl, {
        client_id: this.configService.get('KEYCLOAK_CLIENT_ID'),
        client_secret: this.configService.get('KEYCLOAK_CLIENT_SECRET'),
        refresh_token: refreshToken,
      });
    } catch (error) {
      // Logout failure shouldn't prevent client-side logout
      console.warn('Keycloak logout error:', error.message);
    }
  }

  /**
   * Get user info from Keycloak
   */
  async getUserInfo(accessToken: string) {
    const userInfoUrl = `${this.configService
      .get('KEYCLOAK_AUTH_SERVER_URL')
      .replace(
        '/auth',
        '',
      )}/realms/${this.configService.get(
      'KEYCLOAK_REALM',
    )}/protocol/openid-connect/userinfo`;

    try {
      const response = await axios.get(userInfoUrl, {
        headers: {
          Authorization: `Bearer ${accessToken}`,
        },
      });

      return response.data;
    } catch (error) {
      throw new UnauthorizedException('Failed to fetch user info');
    }
  }
}
```

### 4.3 Create Auth Controller

Create `src/auth/controllers/auth.controller.ts`:

```typescript
import {
  Controller,
  Post,
  Body,
  Get,
  UseGuards,
  Request,
  Req,
} from '@nestjs/common';
import { AuthService } from '../services/auth.service';
import { KeycloakGuard } from '../guards/keycloak.guard';

@Controller('api/auth')
export class AuthController {
  constructor(private authService: AuthService) {}

  /**
   * Login with username/password (for testing/CLI use)
   * Frontend should use Keycloak authorization endpoint instead
   */
  @Post('login')
  async login(
    @Body() loginDto: { username: string; password: string },
  ) {
    const tokens = await this.authService.login(
      loginDto.username,
      loginDto.password,
    );

    return {
      accessToken: tokens.access_token,
      refreshToken: tokens.refresh_token,
      expiresIn: tokens.expires_in,
    };
  }

  /**
   * Refresh access token
   */
  @Post('refresh')
  async refresh(@Body() body: { refreshToken: string }) {
    const tokens = await this.authService.refreshToken(body.refreshToken);

    return {
      accessToken: tokens.access_token,
      refreshToken: tokens.refresh_token || body.refreshToken,
      expiresIn: tokens.expires_in,
    };
  }

  /**
   * Logout (server-side cleanup)
   */
  @Post('logout')
  async logout(@Body() body: { refreshToken: string }) {
    await this.authService.logout(body.refreshToken);
    return { message: 'Logged out successfully' };
  }

  /**
   * Get current user info (protected endpoint)
   */
  @Get('profile')
  @UseGuards(KeycloakGuard)
  async getProfile(@Req() req) {
    return {
      user: req.user,
    };
  }

  /**
   * Get user info from Keycloak
   */
  @Get('userinfo')
  @UseGuards(KeycloakGuard)
  async getUserInfo(@Req() req) {
    const userInfo = await this.authService.getUserInfo(
      req.headers.authorization?.split(' ')[1],
    );
    return userInfo;
  }
}
```

---

## 5. Integrate into App Module

### 5.1 Update App Module

Modify `src/app.module.ts`:

```typescript
import { Module } from '@nestjs/common';
import { ConfigModule } from '@nestjs/config';
import { TypeOrmModule } from '@nestjs/typeorm';
import { AuthModule } from './auth/auth.module';
import { AppController } from './app.controller';
import { AppService } from './app.service';


@Module({
  imports: [
    ConfigModule.forRoot({
      isGlobal: true,
      envFilePath: '.env',
    }),
    TypeOrmModule.forRootAsync({
      useFactory: () => ({
        type: 'postgres',
        url: process.env.DATABASE_URL,
        autoLoadEntities: true,
        synchronize: process.env.NODE_ENV === 'development',
        logging: process.env.NODE_ENV === 'development',
      }),
    }),
    AuthModule,
    // ... other modules
  ],
  controllers: [AppController],
  providers: [AppService],
})
export class AppModule {}
```

### 5.2 Global Guard Setup (Optional)

Apply guard globally in `main.ts`:

```typescript
import { NestFactory } from '@nestjs/core';
import { AppModule } from './app.module';
import { KeycloakGuard } from './auth/guards/keycloak.guard';

async function bootstrap() {
  const app = await NestFactory.create(AppModule);

  // Apply Keycloak guard globally to all routes
  // (Can skip specific routes with @Public() decorator)
  // app.useGlobalGuards(new KeycloakGuard(...));

  await app.listen(process.env.PORT || 3000);
}

bootstrap();
```

---

## 6. Usage in Controllers

### 6.1 Protected Endpoint Example

```typescript
import { Controller, Get, UseGuards, Req } from '@nestjs/common';
import { KeycloakGuard } from '../auth/guards/keycloak.guard';
import { RoleGuard } from '../auth/guards/role.guard';
import { Roles } from '../auth/decorators/roles.decorator';
import { Request } from 'express';

@Controller('api/tasks')
@UseGuards(KeycloakGuard)  // All endpoints require auth
export class TasksController {
  /**
   * Get all tasks for current user
   */
  @Get()
  async getTasks(@Req() req: Request) {
    const userId = req.user.sub; // Keycloak subject (user ID)
    // ... fetch user's tasks
  }

  /**
   * Admin-only endpoint
   */
  @Get('admin/stats')
  @UseGuards(RoleGuard)
  @Roles('tms-admin')
  async getAdminStats() {
    // ... only accessible by admin role
  }

  /**
   * Leaders can manage groups
   */
  @Post('groups')
  @UseGuards(RoleGuard)
  @Roles('tms-leader', 'tms-admin')
  async createGroup(@Req() req: Request) {
    const leaderId = req.user.sub;
    // ... create group
  }
}
```

### 6.2 Public Endpoints (No Auth Required)

```typescript
import { Controller, Get } from '@nestjs/common';
import { Public } from '../auth/decorators/public.decorator';

@Controller('api/public')
export class PublicController {
  /**
   * Publicly accessible endpoint
   */
  @Get('status')
  @Public()
  getStatus() {
    return { status: 'ok' };
  }
}
```

Create decorator `src/auth/decorators/public.decorator.ts`:

```typescript
import { SetMetadata } from '@nestjs/common';

export const Public = () => SetMetadata('isPublic', true);
```

---

## 7. Frontend Integration (High-Level)

### 7.1 Frontend Environment Variables

#### tms-client (.env.local)

```bash
NEXT_PUBLIC_KEYCLOAK_URL=http://localhost:8081/auth
NEXT_PUBLIC_KEYCLOAK_REALM=tms
NEXT_PUBLIC_KEYCLOAK_CLIENT_ID=tms-client
NEXT_PUBLIC_GATEWAY_URL=http://localhost:3001
```

#### tms-admin (.env.local)

```bash
NEXT_PUBLIC_KEYCLOAK_URL=http://localhost:8081/auth
NEXT_PUBLIC_KEYCLOAK_REALM=tms
NEXT_PUBLIC_KEYCLOAK_CLIENT_ID=tms-admin
NEXT_PUBLIC_GATEWAY_URL=http://localhost:3001
```

### 7.2 Frontend Keycloak Setup (Next.js - tms-client)

```bash
cd tms-client
npm install keycloak-js

# In app/lib/keycloak.ts:
import Keycloak from 'keycloak-js';

const keycloak = new Keycloak({
  url: process.env.NEXT_PUBLIC_KEYCLOAK_URL,
  realm: process.env.NEXT_PUBLIC_KEYCLOAK_REALM,
  clientId: process.env.NEXT_PUBLIC_KEYCLOAK_CLIENT_ID,
});

keycloak.init({ onLoad: 'login-required' })
  .then((authenticated) => {
    if (authenticated) {
      const token = keycloak.token;
      // Add to fetch/axios interceptors for API calls
    }
  });
```

### 7.3 Frontend Keycloak Setup (Next.js - tms-admin)

```bash
cd tms-admin
npm install keycloak-js

# In app/lib/keycloak.ts with tms-admin config
const keycloak = new Keycloak({
  url: process.env.NEXT_PUBLIC_KEYCLOAK_URL,
  realm: process.env.NEXT_PUBLIC_KEYCLOAK_REALM,
  clientId: process.env.NEXT_PUBLIC_KEYCLOAK_CLIENT_ID, // tms-admin
});
```

**Note:** Both Next.js 14 applications use identical Keycloak integration patterns with separate client IDs for role-based access control.

---

## 8. Database Migration from JWT to Keycloak

### 8.1 User Migration Strategy

Option A: **Soft Migration** (Users keep existing local accounts)
```sql
-- Add Keycloak columns to users table
ALTER TABLE users ADD COLUMN keycloak_id VARCHAR(255) UNIQUE;
ALTER TABLE users ADD COLUMN keycloak_migrated BOOLEAN DEFAULT FALSE;

-- During login, link Keycloak ID to existing user
UPDATE users SET keycloak_id = $1 WHERE email = $2;
```

Option B: **Hard Migration** (Switch to Keycloak only)
```sql
-- Remove local password storage
ALTER TABLE users DROP COLUMN password_hash;
ALTER TABLE users DROP COLUMN password_salt;

-- Add Keycloak ID as required
ALTER TABLE users ADD COLUMN keycloak_id VARCHAR(255) NOT NULL UNIQUE;
```

### 8.2 Role Migration

```sql
-- Old: roles stored in database
-- New: roles managed in Keycloak

-- Keep local role mapping for reference (optional)
ALTER TABLE user_roles ADD COLUMN keycloak_role_name VARCHAR(100);
```

---

## 9. Testing

### 9.1 Test User Credentials

```bash
# From Keycloak setup
Username: testuser
Password: (set during user creation)
Roles: tms-staff

# Admin test
Username: tmsadmin
Password: (set during user creation)
Roles: tms-admin
```

### 9.2 Test Endpoints

```bash
# Get access token (Resource Owner Password)
curl -X POST http://localhost:8080/auth/realms/tms/protocol/openid-connect/token \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "grant_type=password" \
  -d "client_id=tms-gateway" \
  -d "client_secret=<YOUR_CLIENT_SECRET>" \
  -d "username=testuser" \
  -d "password=<USER_PASSWORD>"

# Use token on protected endpoint
curl -H "Authorization: Bearer <ACCESS_TOKEN>" \
  http://localhost:3001/api/tasks

# Refresh token
curl -X POST http://localhost:8080/auth/realms/tms/protocol/openid-connect/token \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "grant_type=refresh_token" \
  -d "client_id=tms-gateway" \
  -d "client_secret=<YOUR_CLIENT_SECRET>" \
  -d "refresh_token=<REFRESH_TOKEN>"
```

### 9.3 Unit Tests

Create `src/auth/guards/keycloak.guard.spec.ts`:

```typescript
import { Test, TestingModule } from '@nestjs/testing';
import { KeycloakGuard } from './keycloak.guard';
import { JwtService } from '@nestjs/jwt';
import { ConfigService } from '@nestjs/config';

describe('KeycloakGuard', () => {
  let guard: KeycloakGuard;
  let jwtService: JwtService;

  beforeEach(async () => {
    const module: TestingModule = await Test.createTestingModule({
      providers: [
        KeycloakGuard,
        {
          provide: JwtService,
          useValue: { ... },
        },
        {
          provide: ConfigService,
          useValue: { ... },
        },
      ],
    }).compile();

    guard = module.get<KeycloakGuard>(KeycloakGuard);
  });

  it('should validate valid token', async () => {
    // Test implementation
  });

  it('should reject invalid token', async () => {
    // Test implementation
  });
});
```

---

## 10. Troubleshooting

### Common Issues

| Issue | Cause | Solution |
|-------|-------|----------|
| "JWKS endpoint not found" | Keycloak not running | Restart Keycloak; verify KEYCLOAK_AUTH_SERVER_URL |
| "Invalid client secret" | Wrong secret | Copy exact secret from Keycloak console |
| "Invalid token issuer" | Realm mismatch | Verify KEYCLOAK_REALM in .env |
| "No token provided" | Missing Authorization header | Ensure frontend sends `Authorization: Bearer {token}` |
| "Role not found" | Role not assigned in Keycloak | Assign role to user in Keycloak console |
| Token expires frequently | TOKEN_EXPIRATION too short | Increase token lifespan in Keycloak realm settings |

### Debugging

```typescript
// Add logging to KeycloakGuard
console.log('Token:', token);
console.log('Decoded:', decoded);
console.log('User roles:', user.roles, user.clientRoles);
console.log('Issuer:', verified.iss);
```

---

## 11. Deployment Checklist

- [ ] .env variables updated with Keycloak URLs
- [ ] TMS realm created in Keycloak
- [ ] tms-gateway client created with correct secret
- [ ] Keycloak and backend network connectivity tested
- [ ] Test user created with appropriate roles
- [ ] Database migration run (if using hybrid approach)
- [ ] Auth endpoints tested end-to-end
- [ ] Token refresh flow working
- [ ] Admin role assignments tested
- [ ] Logging configured for auth events
- [ ] HTTPS/TLS configured for production

---

## 12. Related Documents

- [Keycloak Ubuntu Setup Guide](TMS-Keycloak-Ubuntu-Setup.md)
- [Keycloak Security & RBAC](TMS-Keycloak-Security-RBAC.md)
- [Frontend Integration Guide](../../guides/developer/TMS-Frontend-Integration.md) (pending)
- [API Documentation](../../api-docs/)

---

**Last Updated:** 2026-04-10  
**Maintainer:** TMS Development Team
