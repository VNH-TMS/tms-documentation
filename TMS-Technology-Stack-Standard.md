---
title: Task Management System – Technology Stack Standard
doc-type: Technology Standard
author: TMS Architecture Team
status: Active
version: 1.0
last-updated: 2026-04-03
classification: Internal – Technical Standards
---

# 1. Overview

This document defines the **approved technology stack, versions, and usage standards** for the Task Management System (TMS).

**Purpose:**
- Standardize technology choices across the team
- Establish version requirements and upgrade policies
- Define when technologies are mandatory vs. optional
- Provide rationale for each choice

---

# 2. Technology Selection Criteria

Technologies are approved based on:

1. **Maturity** – Stable, proven in production
2. **Community Support** – Active maintenance, large ecosystem
3. **Type Safety** – Compile-time error detection preferred
4. **Performance** – Meets scalability requirements
5. **Development Velocity** – Reduces boilerplate, speeds delivery
6. **Operational Simplicity** – Easy to deploy, monitor, maintain

---

# 3. Backend Stack

## 3.1 Framework & Runtime

### NestJS (Mandatory)

**Version:** `^17.0.0`

**Purpose:** TypeScript-first backend framework

**Rationale:**
- Built-in dependency injection and modularity
- Decorator-based routing and middleware
- Full TypeScript support out-of-the-box
- Excellent for microservices and large projects
- Built-in OpenAPI/Swagger support

**Setup:**
```bash
npm install -g @nestjs/cli
nest new tms-backend
cd tms-backend
npm install
```

**Core Dependencies:**
```json
{
  "@nestjs/core": "^10.0.0",
  "@nestjs/common": "^10.0.0",
  "@nestjs/platform-express": "^10.0.0",
  "@nestjs/websockets": "^10.0.0",
  "@nestjs/microservices": "^10.0.0"
}
```

---

### TypeScript (Mandatory)

**Version:** `^5.0.0`

**Purpose:** Type-safe JavaScript

**Rationale:**
- Catches errors at compile time
- Excellent IDE support and autocomplete
- Required for NestJS

**Configuration Example:**
```json
{
  "compilerOptions": {
    "target": "ES2022",
    "module": "commonjs",
    "lib": ["ES2022"],
    "declaration": true,
    "outDir": "./dist",
    "rootDir": "./src",
    "strict": true,
    "esModuleInterop": true,
    "skipLibCheck": true,
    "forceConsistentCasingInFileNames": true
  }
}
```

---

### Node.js (Mandatory)

**Version:** `^18.0.0` (LTS)

**Purpose:** JavaScript runtime

**Rationale:**
- LTS provides 12-month support window
- Excellent async/await support
- Rich npm ecosystem

**Environment Check:**
```bash
node --version  # Should be 18.x or higher
npm --version   # Should be 9.x or higher
```

---

## 3.2 Database & ORM

### PostgreSQL (Mandatory)

**Version:** `^14` (minimum 14, recommend 15+)

**Purpose:** Primary data store

**Deployment:** Supabase managed instance

**Rationale:**
- ACID compliance for data integrity
- JSON/JSONB support for flexible data
- Excellent for relational data
- Advanced features: window functions, CTEs, GIN indexes
- Proven scalability

**Connection String Format:**
```
postgresql://user:password@host:port/dbname?sslmode=require
```

---

### Prisma (Mandatory)

**Version:** `^5.0.0`

**Purpose:** TypeScript ORM and schema management

**Rationale:**
- Type-safe database queries with auto-completion
- Automatic migrations with schema versioning
- Built-in seed support
- Clear separation of concerns

**Installation:**
```bash
npm install @prisma/client
npm install -D prisma
npx prisma init
```

**Schema Example:**
```prisma
datasource db {
  provider = "postgresql"
  url      = env("DATABASE_URL")
}

generator client {
  provider = "prisma-client-js"
}

model User {
  id        Int     @id @default(autoincrement())
  email     String  @unique
  name      String?
  tasks     Task[]
  createdAt DateTime @default(now())
}

model Task {
  id        Int     @id @default(autoincrement())
  title     String
  userId    Int
  user      User    @relation(fields: [userId], references: [id])
  createdAt DateTime @default(now())
}
```

**Common Commands:**
```bash
npx prisma migrate dev --name add_users          # Create migration
npx prisma db push                               # Sync schema
npx prisma studio                                # Visual browser
npx prisma generate                              # Generate types
```

---

## 3.3 Caching Layer

### Redis (Mandatory)

**Version:** `^7.0.0`

**Purpose:** In-memory cache and session store

**Deployment:** Supabase Redis or self-hosted

**Rationale:**
- Sub-millisecond latency
- Atomic operations for counters, sets
- Support for complex data structures
- Session storage, rate limiting
- Pub/Sub for real-time features

**Client Library:** ioredis or redis

```bash
npm install ioredis
# or
npm install redis
```

**Connection Example (ioredis):**
```typescript
import Redis from 'ioredis';

const redis = new Redis({
  host: process.env.REDIS_HOST,
  port: process.env.REDIS_PORT,
  password: process.env.REDIS_PASSWORD,
  retryStrategy: (times) => Math.min(times * 50, 2000),
});

// Usage
await redis.set('key', 'value', 'EX', 3600);
await redis.get('key');
await redis.del('key');
```

---

## 3.4 Job Queue

### BullMQ (Mandatory)

**Version:** `^4.0.0`

**Purpose:** Reliable async job processing

**Rationale:**
- Built on Redis for speed and reliability
- Automatic retries with exponential backoff
- Scheduled jobs and cron integration
- Rate limiting per queue
- Dead-letter queues for failed jobs

**Installation:**
```bash
npm install bullmq
npm install @nestjs/bull @nestjs/bullmq  # NestJS integration
```

**Basic Usage:**
```typescript
import { Queue } from 'bullmq';

const emailQueue = new Queue('email', {
  connection: {
    host: process.env.REDIS_HOST,
    port: process.env.REDIS_PORT,
  },
});

// Add job
await emailQueue.add('send-email', {
  userId: 123,
  subject: 'Task Reminder',
}, {
  delay: 5000,  // 5 seconds
  attempts: 3,  // Retry 3 times
  backoff: { type: 'exponential', delay: 2000 },
});

// Worker (separate process)
const worker = new Worker('email', async (job) => {
  console.log(`Processing job ${job.id}`);
  // Send email logic
}, { connection });
```

---

## 3.5 Real-time Communication

### Socket.IO (Mandatory)

**Version:** `^4.5.0`

**Purpose:** WebSocket communication and real-time events

**Rationale:**
- Automatic fallbacks (polling, long-polling)
- Rooms and namespaces for organizing events
- Broadcasting and targeted messaging
- Built-in error handling and reconnection logic
- Works across browsers and platforms

**Installation:**
```bash
npm install socket.io express socket.io-redis
```

**Server Setup (NestJS Gateway):**
```typescript
import {
  WebSocketGateway,
  WebSocketServer,
  SubscribeMessage,
  OnGatewayConnection,
  OnGatewayDisconnect,
} from '@nestjs/websockets';
import { Server, Socket } from 'socket.io';

@WebSocketGateway(3001, {
  cors: {
    origin: process.env.CLIENT_URL,
    methods: ['GET', 'POST'],
  },
})
export class TaskGateway implements OnGatewayConnection, OnGatewayDisconnect {
  @WebSocketServer() server: Server;

  handleConnection(client: Socket) {
    console.log(`Client connected: ${client.id}`);
  }

  handleDisconnect(client: Socket) {
    console.log(`Client disconnected: ${client.id}`);
  }

  @SubscribeMessage('task:move')
  async handleTaskMove(client: Socket, data: any) {
    // Validate, process, broadcast
    this.server.emit('task:updated', { ...data, updatedAt: new Date() });
  }
}
```

---

## 3.6 API Documentation

### Swagger/OpenAPI (Mandatory)

**Version:** `^7.0.0`

**Purpose:** Auto-generated API documentation

**Rationale:**
- Interactive API playground
- Auto-generated from TypeScript decorators
- Version tracking and schema history

**Installation:**
```bash
npm install @nestjs/swagger swagger-ui-express
```

**Setup:**
```typescript
import { SwaggerModule, DocumentBuilder } from '@nestjs/swagger';

const config = new DocumentBuilder()
  .setTitle('Task Management System')
  .setDescription('TMS API Documentation')
  .setVersion('1.0')
  .addBearerAuth()
  .build();

const document = SwaggerModule.createDocument(app, config);
SwaggerModule.setup('api', app, document);
```

---

## 3.7 Authentication & Security

### JWT (JSON Web Tokens) – Mandatory

**Library:** `@nestjs/jwt` or `jsonwebtoken`

**Purpose:** Stateless authentication

**Token Structure:**
```json
{
  "sub": "user_id",
  "email": "user@example.com",
  "roles": ["staff"],
  "iat": 1234567890,
  "exp": 1234571490
}
```

---

### bcrypt (Mandatory)

**Version:** `^5.0.0`

**Purpose:** Password hashing

**Usage:**
```typescript
import * as bcrypt from 'bcrypt';

const hashedPassword = await bcrypt.hash(plainPassword, 10);
const isValid = await bcrypt.compare(plainPassword, hashedPassword);
```

---

### Helmet (Mandatory)

**Version:** `^7.0.0`

**Purpose:** HTTP security headers

**Installation & Usage:**
```bash
npm install helmet
```

```typescript
import helmet from 'helmet';
app.use(helmet());
```

---

## 3.8 Validation

### class-validator (Mandatory)

**Version:** `^0.14.0`

**Purpose:** Input validation and DTO enforcement

**Usage:**
```typescript
import { IsEmail, IsString, MinLength } from 'class-validator';

export class CreateUserDto {
  @IsEmail()
  email: string;

  @IsString()
  @MinLength(8)
  password: string;
}
```

---

### class-transformer (Mandatory)

**Version:** `^0.5.0`

**Purpose:** Type transformation in request/response

```typescript
import { plainToInstance } from 'class-transformer';

const dto = plainToInstance(CreateUserDto, req.body);
```

---

## 3.9 Logging

### Winston (Recommended)

**Version:** `^3.10.0`

**Purpose:** Structured logging

**Configuration:**
```typescript
import * as winston from 'winston';

const logger = winston.createLogger({
  format: winston.format.json(),
  transports: [
    new winston.transports.Console(),
    new winston.transports.File({ filename: 'error.log', level: 'error' }),
    new winston.transports.File({ filename: 'combined.log' }),
  ],
});
```

---

## 3.10 Environment Management

### dotenv (Mandatory)

**Version:** `^16.0.0`

**Purpose:** Environment variable management

**.env.example (commit to repo):**
```
DATABASE_URL=postgresql://user:password@localhost:5432/tms
REDIS_URL=redis://localhost:6379
JWT_SECRET=your-secret-key
JWT_EXPIRATION=24h
NODE_ENV=development
CLIENT_URL=http://localhost:3000
```

---

## 3.11 Testing

### Jest (Mandatory)

**Version:** `^29.0.0`

**Purpose:** Unit and integration testing

**Installation:**
```bash
npm install -D jest @types/jest ts-jest
npx jest --init
```

**jest.config.js:**
```javascript
module.exports = {
  preset: 'ts-jest',
  testEnvironment: 'node',
  roots: ['<rootDir>/src'],
  testMatch: ['**/__tests__/**/*.ts', '**/?(*.)+(spec|test).ts'],
  collectCoverageFrom: [
    'src/**/*.ts',
    '!src/**/*.module.ts',
    '!src/main.ts',
  ],
  coverageThreshold: {
    global: { branches: 75, functions: 75, lines: 75, statements: 75 },
  },
};
```

---

### Supertest (Recommended)

**Version:** `^6.3.0`

**Purpose:** HTTP assertion library for E2E tests

```bash
npm install -D supertest @types/supertest
```

---

## 3.12 Code Quality

### ESLint (Mandatory)

**Version:** `^8.0.0`

**ESLint Config:**
```bash
npm install -D eslint @typescript-eslint/parser @typescript-eslint/eslint-plugin
```

### Prettier (Mandatory)

**Version:** `^3.0.0`

**Purpose:** Code formatting

```bash
npm install -D prettier
```

**.prettierrc:**
```json
{
  "singleQuote": true,
  "trailingComma": "es5",
  "tabWidth": 2,
  "semi": true,
  "printWidth": 100
}
```

---

# 4. Frontend – Next.js Stack

## 4.1 Framework

### Next.js (Mandatory)

**Version:** `^14.0.0`

**Purpose:** React SSR framework

**Rationale:**
- Server-side rendering for SEO
- API routes (backend within frontend)
- Incremental static regeneration
- Image optimization

**Installation:**
```bash
npx create-next-app@latest tms-client
cd tms-client
npm install
```

---

## 4.2 UI & Styling

### React (Mandatory)

**Version:** `^18.0.0`

**Purpose:** UI library

### TailwindCSS (Mandatory)

**Version:** `^3.3.0`

**Purpose:** Utility-first CSS

```bash
npm install -D tailwindcss postcss autoprefixer
npx tailwindcss init -p
```

### Shadcn/ui (Recommended)

**Version:** Latest

**Purpose:** Headless UI component library

```bash
npx shadcn-ui@latest add button card modal
```

---

## 4.3 State Management

### TanStack Query (Mandatory)

**Version:** `^5.0.0` (React Query v5)

**Purpose:** Server state management

```bash
npm install @tanstack/react-query
```

**Usage:**
```typescript
import { useQuery } from '@tanstack/react-query';

function TaskList() {
  const { data: tasks, isLoading } = useQuery({
    queryKey: ['tasks'],
    queryFn: async () => {
      const res = await fetch('/api/tasks');
      return res.json();
    },
  });

  return (
    <>
      {isLoading && <div>Loading...</div>}
      {tasks?.map(task => <TaskCard key={task.id} task={task} />)}
    </>
  );
}
```

---

### Zustand (Recommended)

**Version:** `^4.0.0`

**Purpose:** Client state management

```bash
npm install zustand
```

**Store Example:**
```typescript
import { create } from 'zustand';

interface AppStore {
  theme: 'light' | 'dark';
  setTheme: (theme: 'light' | 'dark') => void;
}

export const useAppStore = create<AppStore>((set) => ({
  theme: 'light',
  setTheme: (theme) => set({ theme }),
}));
```

---

## 4.4 Forms

### React Hook Form (Mandatory)

**Version:** `^7.0.0`

**Purpose:** Performant form handling

```bash
npm install react-hook-form zod
```

**Usage:**
```typescript
import { useForm } from 'react-hook-form';
import { zodResolver } from '@hookform/resolvers/zod';
import { z } from 'zod';

const schema = z.object({
  title: z.string().min(1),
  description: z.string(),
});

export function TaskForm() {
  const { register, handleSubmit, formState: { errors } } = useForm({
    resolver: zodResolver(schema),
  });

  return (
    <form onSubmit={handleSubmit(onSubmit)}>
      <input {...register('title')} />
      {errors.title && <span>{errors.title.message}</span>}
    </form>
  );
}
```

---

## 4.5 Real-time

### Socket.IO Client (Mandatory)

**Version:** `^4.5.0`

**Purpose:** WebSocket client

```bash
npm install socket.io-client
```

**Setup:**
```typescript
import io from 'socket.io-client';

const socket = io(process.env.NEXT_PUBLIC_API_URL, {
  auth: { token: localStorage.getItem('token') },
});

socket.on('task:updated', (task) => {
  // Update local state
});

socket.emit('task:move', { taskId, newStatus });
```

---

## 4.6 Drag & Drop

### dnd-kit (Recommended)

**Version:** `^8.0.0`

**Purpose:** Drag and drop for Kanban

```bash
npm install @dnd-kit/core @dnd-kit/utilities @dnd-kit/sortable
```

---

## 4.7 Testing

### Vitest (Recommended)

**Version:** `^1.0.0`

**Purpose:** Unit testing

```bash
npm install -D vitest
```

---

### Cypress (Recommended)

**Version:** `^13.0.0`

**Purpose:** E2E testing

```bash
npm install -D cypress
npx cypress open
```

---

# 5. Frontend – Angular Stack (Admin Portal)

## 5.1 Framework

### Angular (Mandatory)

**Version:** `^17.0.0`

**Purpose:** Enterprise SPA framework

**Installation:**
```bash
npm install -g @angular/cli
ng new tms-admin
cd tms-admin
npm install
```

---

## 5.2 State Management

### NgRx (Mandatory)

**Version:** `^17.0.0`

**Purpose:** Centralized Redux-like state

```bash
npm install @ngrx/store @ngrx/effects @ngrx/entity @ngrx/store-devtools
```

---

## 5.3 UI Components

### Angular Material (Mandatory)

**Version:** `^17.0.0`

```bash
ng add @angular/material
```

---

## 5.4 HTTP Client

### HttpClient (Mandatory)

**Purpose:** Built-in Angular HTTP client with RxJS

**Interceptors for Auth:**
```typescript
@Injectable()
export class AuthInterceptor implements HttpInterceptor {
  intercept(
    request: HttpRequest<any>,
    next: HttpHandler
  ): Observable<HttpEvent<any>> {
    const token = localStorage.getItem('token');
    if (token) {
      request = request.clone({
        setHeaders: { Authorization: `Bearer ${token}` },
      });
    }
    return next.handle(request);
  }
}
```

---

# 6. Infrastructure & Deployment

## 6.1 Containerization

### Docker (Mandatory)

**Version:** Latest stable

**Rationale:**
- Consistent development and pro environments
- Easy scaling and orchestration
- Reproducible builds

**Dockerfile (Backend):**
```dockerfile
FROM node:18-alpine

WORKDIR /app

# Copy package files
COPY package*.json ./

# Install dependencies
RUN npm ci --only=production

# Copy source
COPY dist ./dist

# Health check
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
  CMD node -e "require('http').get('http://localhost:3000/health', (r) => {if (r.statusCode !== 200) throw new Error(r.statusCode)})"

# Start
CMD ["node", "dist/main"]
```

---

## 6.2 Container Registry

### Docker Hub or GitHub Container Registry

**Purpose:** Image storage and distribution

---

## 6.3 Orchestration (Future)

### Docker Compose (Current)

**docker-compose.yml Example:**
```yaml
version: '3.9'
services:
  postgres:
    image: postgres:15-alpine
    environment:
      POSTGRES_USER: tms
      POSTGRES_PASSWORD: tms_dev
      POSTGRES_DB: tms_db
    ports:
      - "5432:5432"
    volumes:
      - postgres_data:/var/lib/postgresql/data

  redis:
    image: redis:7-alpine
    ports:
      - "6379:6379"

  backend:
    build: ./backend
    ports:
      - "3000:3000"
    environment:
      DATABASE_URL: postgresql://tms:tms_dev@postgres:5432/tms_db
      REDIS_URL: redis://redis:6379
    depends_on:
      - postgres
      - redis

  frontend:
    build: ./frontend
    ports:
      - "3001:3000"
    environment:
      NEXT_PUBLIC_API_URL: http://localhost:3000

volumes:
  postgres_data:
```

---

# 7. Package Management

### npm (Mandatory)

**Version:** `^9.0.0`

**Best Practices:**
- Lock `package-lock.json` in version control
- Use `npm ci` in CI/CD (not `npm install`)
- Regular `npm audit` for security vulnerabilities
- Update dependencies monthly

---

# 8. Version Control & Collaboration

### Git (Mandatory)

**Branching Strategy:**
- `main` – Pro deployment
- `develop` – Integration branch
- `feature/*` – Feature branches
- `bugfix/*` – Bug branches

---

# 9. Environment Configuration

### .env Files (Mandatory)

**Never commit `.env` to repository.**

**.gitignore:**
```
.env
.env.local
.env.*.local
node_modules/
dist/
```

**Environment Variables by Layer:**

**Backend (.env):**
```
DATABASE_URL=
REDIS_URL=
JWT_SECRET=
JWT_EXPIRATION=24h
NODE_ENV=
CLIENT_URL=
```

**Frontend (.env.local):**
```
NEXT_PUBLIC_API_URL=
NEXT_PUBLIC_WS_URL=
```

**Admin (.env.ts):**
```typescript
export const environment = {
  production: false,
  apiUrl: 'http://localhost:3000/api',
};
```

---

# 10. Dependency Update Policy

| Library Type | Update Frequency | Constraints |
|-------------|-----------------|-------------|
| **Framework** (NestJS, Next.js) | Quarterly | Peer dependencies |
| **Database** (Prisma) | Monthly | Schema changes tested |
| **Utilities** | Monthly | Non-breaking updates |
| **Security** | Immediate | Always update |
| **Dev Tools** | Quarterly | Does not affect output |

---

# 11. Sunset & Deprecated Technologies

Deprecated (do not use in new code):

- ❌ express-session (use JWT + Redis)
- ❌ Sequelize (use Prisma)
- ❌ REST only (use Socket.IO for real-time)
- ❌ Vue.js (standardize on Next.js + Angular)

---

# 12. Technology Decision Process

To introduce a new technology:

1. **Identify the problem** – What is the current limitation?
2. **Research alternatives** – Compare 3+ options
3. **RFD (Request for Discussion)** – Present to team
4. **Proof of concept** – Small experiment
5. **Update this document** – Add to approved or conditional list
6. **Team training** – Ensure shared knowledge

---

# 13. Reference Implementation Checklist

Starting a new feature:

- [ ] Prisma schema updated
- [ ] NestJS service + controller created
- [ ] DTOs for input/output defined
- [ ] Unit tests written
- [ ] API documented in Swagger
- [ ] Socket.IO events if real-time
- [ ] Queue jobs if async
- [ ] Next.js component created
- [ ] React Hook Form for inputs
- [ ] TanStack Query for data fetching
- [ ] E2E test in Cypress

---

**Document Version:** 1.0  
**Last Updated:** April 3, 2026  
**Status:** Active  
**Next Review:** Q3 2026
