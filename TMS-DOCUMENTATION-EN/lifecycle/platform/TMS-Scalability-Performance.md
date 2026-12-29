---
title: Task Management System – Scalability & Performance Guide
doc-type: Operations & Performance
author: TMS Operations Team
status: Active
version: 1.0
last-updated: 2026-04-03
classification: Internal – Operations / Performance
---

# 1. Purpose

This document provides comprehensive guidance on **scaling the Task Management System** as user load and data volume grow.

**Purpose:**
- Plan for horizontal and vertical scaling
- Optimize performance at each layer
- Identify bottlenecks before they impact users
- Establish capacity planning processes

---

# 2. Scalability Architecture

## 2.1 Current State (Single Instance)

**Deployment:** Single server, single database

```
┌────────────────┐
│  Users (1-200) │
└────────────────┘
        │
        ↓
┌──────────────────────────────┐
│  NestJS API (Single Instance) │
└──────────────────────────────┘
        │
    ┌───┼───┐
    ↓   ↓   ↓
   PG  Redis BullMQ
  (1)  (1)   (1)
```

**Capacity:**
- 200-500 concurrent users
- 1-2 million tasks
- 10-50K requests/hour

---

## 2.2 Phase 1: Database Optimization (500-2K users)

**When:** User base growing, API response times increasing

**Actions:**

### 2.2.1 Add Database Read Replicas

```
Primary (Write)
    ├── Replica 1 (Read)
    └── Replica 2 (Read)
```

**Implementation (Prisma):**
```typescript
// prisma/schema.prisma
datasource db {
  provider = "postgresql"
  url      = env("DATABASE_URL")        // Primary (write)
}

// In application.module.ts
// Route read queries to replicas
const readDb = new PrismaClient({
  datasources: {
    db: { url: process.env.DATABASE_REPLICA_URL },
  },
});

// Usage pattern
@Injectable()
export class TasksService {
  async findAll(userId: string) {
    // Read from replica
    return readDb.task.findMany({
      where: {
        assigneeId: userId,
        assignmentStatus: 'ACTIVE',
      },
    });
  }

  async create(data: CreateTaskDto) {
    // Write to primary
    return prisma.task.create({ data });
  }
}
```

### 2.2.2 Implement Query Optimization

**Add database indexes:**
```sql
-- High-volume queries
CREATE INDEX idx_tasks_assignee_id ON tasks(assignee_id);
CREATE INDEX idx_tasks_project_id ON tasks(project_id);
CREATE INDEX idx_tasks_execution_status ON tasks(execution_status);
CREATE INDEX idx_tasks_review_status ON tasks(review_status);
CREATE INDEX idx_tasks_assignment_status ON tasks(assignment_status);
CREATE INDEX idx_tasks_updated_at ON tasks(updated_at DESC);
CREATE INDEX idx_project_members_user_id ON project_members(user_id);

-- Composite indexes for common filters
CREATE INDEX idx_tasks_assignee_execution ON tasks(assignee_id, execution_status);
CREATE INDEX idx_tasks_parent_assignment ON tasks(parent_task_id, assignment_status);
CREATE INDEX idx_tasks_project_type_status ON tasks(project_id, task_type, execution_status);
```

**Query analysis:**
```typescript
// Identify slow queries
app.use(async (req, res, next) => {
  const start = Date.now();
  res.on('finish', () => {
    const duration = Date.now() - start;
    if (duration > 1000) {
      logger.warn(`Slow request: ${req.method} ${req.url} - ${duration}ms`);
    }
  });
  next();
});
```

### 2.2.3 Connection Pooling

**Prisma handles pooling automatically:**
```typescript
// .env
DATABASE_URL="postgresql://user:password@host/db?schema=public&connection_limit=20"
```

---

## 2.3 Phase 2: Redis Clustering (2K-5K users)

**When:** Cache hit rates dropping, session management bottleneck

**Current:**
```
┌─────────┐
│ Redis   │  Single instance
└─────────┘
```

**Target:**
```
┌──────────┬──────────┬──────────┐
│ Shard 1  │ Shard 2  │ Shard 3  │  Redis Cluster
└──────────┴──────────┴──────────┘
```

**Setup Redis Cluster:**
```bash
# Using AWS ElastiCache or self-hosted cluster
# Each shard replicates for HA

# Connection string
REDIS_CLUSTER_NODES=node1:6379,node2:6379,node3:6379
```

**Update application (ioredis):**
```typescript
import Redis from 'ioredis';

const cluster = new Redis.Cluster([
  { host: 'node1', port: 6379 },
  { host: 'node2', port: 6379 },
  { host: 'node3', port: 6379 },
]);

// BullMQ automatically uses cluster
const queue = new Queue('tasks', {
  connection: cluster,
});
```

---

## 2.4 Phase 3: Horizontal API Scaling (5K-20K users)

**When:** Single API instance CPU > 70%, response times degrading

**Target Architecture:**

```
        Load Balancer (nginx, AWS ALB)
       /              |              \
    API v1         API v2          API v3
    (Port 3000)   (Port 3000)     (Port 3000)
       \              |              /
        Shared PostgreSQL + Redis Cluster
```

### 3.4.1 Load Balancing Strategy

**nginx Configuration:**
```nginx
upstream tms_backend {
  least_conn;  # Route to least connected backend
  server api-1.internal:3000 weight=3;
  server api-2.internal:3000 weight=3;
  server api-3.internal:3000 weight=3;
  
  keepalive 32;
}

server {
  listen 80;
  server_name api.tms.io;

  location / {
    proxy_pass http://tms_backend;
    proxy_http_version 1.1;
    proxy_set_header Connection "";
    proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    proxy_set_header X-Request-ID $request_id;
  }
}
```

### 3.4.2 Sticky Sessions for WebSocket

**Challenge:** Socket.IO requires maintained connection

**Solutions:**

**Option 1: Socket.IO Adapter (Redis)**
```typescript
// In app.module.ts
import { createAdapter } from '@socket.io/redis-adapter';

@WebSocketGateway()
export class TaskGateway {
  @WebSocketServer() server: Server;

  afterInit(server: Server) {
    // All instances share same namespace via Redis
    const pubClient = redis.duplicate();
    const subClient = redis.duplicate();

    server.adapter(createAdapter(pubClient, subClient));
  }
}
```

**Option 2: Load Balancer IP Hash**
```nginx
upstream tms_backend {
  ip_hash;  # Route same client to same backend
  server api-1.internal:3000;
  server api-2.internal:3000;
  server api-3.internal:3000;
}
```

### 3.4.3 Session Management (Distributed)

```typescript
// All sessions stored in Redis (shared)
// Every API instance can serve any client

// Login endpoint
@Post('login')
async login(@Body() dto: LoginDto) {
  const user = await this.authService.validateUser(dto);
  const token = this.authService.generateJWT(user);
  
  // Store session metadata in Redis
  await redis.setex(`session:${token}`, 3600 * 24, JSON.stringify({
    userId: user.id,
    email: user.email,
    loginTime: Date.now(),
  }));

  return { token };
}
```

---

## 2.5 Phase 4: Database Sharding (20K+ users)

**When:** Database becomes bottleneck, vertical scaling exhausted

**Sharding Strategy: User-based**

```
Users A-F → Shard 1 (DB Cluster 1)
Users G-M → Shard 2 (DB Cluster 2)
Users N-T → Shard 3 (DB Cluster 3)
Users U-Z → Shard 4 (DB Cluster 4)
```

**Implementation:**
```typescript
// middleware/sharding.middleware.ts
@Injectable()
export class ShardingMiddleware implements NestMiddleware {
  use(req: Request, res: Response, next: NextFunction) {
    const userId = req.user?.id;
    const shardId = this.getShardId(userId);
    
    req['shardId'] = shardId;
    req['prismaClient'] = this.getPrismaForShard(shardId);
    
    next();
  }

  private getShardId(userId: string): number {
    const hash = userId.charCodeAt(0);
    return hash % 4; // 4 shards
  }

  private getPrismaForShard(shardId: number): PrismaClient {
    return this.prismaClients[shardId];
  }
}

// Usage in services
@Injectable()
export class TasksService {
  async findByUserId(userId: string, prismaClient: PrismaClient) {
    return prismaClient.task.findMany({
      where: { userId },
    });
  }
}
```

---

# 3. Caching Strategy

## 3.1 Multi-Layer Caching

```
Browser Cache (Static Assets)
        ↓ (Cache-Control: max-age=3600)
CDN (Cloudflare, CloudFront)
        ↓ (Vary: Authorization)
Application Cache (Redis)
        ↓ (TTL: 5-60 minutes)
Database
```

## 3.2 Redis Caching Patterns

### 3.2.1 Cache-Aside Pattern

```typescript
@Injectable()
export class TasksService {
  async getTask(taskId: string): Promise<Task> {
    // Try cache first
    const cached = await redis.get(`task:${taskId}`);
    if (cached) {
      return JSON.parse(cached);
    }

    // Cache miss - fetch from DB
    const task = await prisma.task.findUnique({
      where: { id: taskId },
    });

    // Store in cache (5 minutes)
    await redis.setex(`task:${taskId}`, 300, JSON.stringify(task));

    return task;
  }
}
```

### 3.2.2 Cache Invalidation

```typescript
@Injectable()
export class TasksService {
  async updateTask(taskId: string, updates: Partial<Task>) {
    const task = await prisma.task.update({
      where: { id: taskId },
      data: updates,
    });

    // Invalidate related caches
    await redis.del(`task:${taskId}`);
    await redis.del(`project:${task.projectId}:tasks`);
    await redis.del(`user:${task.userId}:tasks`);

    // Emit event for real-time updates
    this.eventsGateway.emitTaskUpdated(task);

    return task;
  }
}
```

### 3.2.3 Cache Warming

```typescript
// Preload frequently accessed data
@Cron('0 */6 * * *')  // Every 6 hours
async warmCache() {
  const topProjects = await prisma.project.findMany({
    take: 100,
    orderBy: { taskCount: 'desc' },
  });

  for (const project of topProjects) {
    const tasks = await prisma.task.findMany({
      where: { projectId: project.id },
      take: 50,
    });

    await redis.setex(
      `project:${project.id}:tasks`,
      3600,
      JSON.stringify(tasks)
    );
  }
}
```

---

# 4. Performance Optimization

## 4.1 API Response Times

**Target:** 95th percentile < 500ms

**Measurement:**
```typescript
@Injectable()
export class PerformanceInterceptor implements NestInterceptor {
  intercept(context: ExecutionContext, next: CallHandler) {
    const req = context.switchToHttp().getRequest();
    const start = Date.now();

    return next.handle().pipe(
      tap(() => {
        const duration = Date.now() - start;
        prometheus.histogram('http_request_duration_ms', duration, {
          method: req.method,
          route: req.route.path,
        });

        if (duration > 500) {
          logger.warn(`Slow request: ${req.method} ${req.url} - ${duration}ms`);
        }
      }),
    );
  }
}
```

## 4.2 Database Query Optimization

**Techniques:**

1. **Pagination** - Never fetch all records
```typescript
@Get('tasks')
async getTasks(
  @Query('page', new DefaultValuePipe(1), ParseIntPipe) page: number,
  @Query('limit', new DefaultValuePipe(20), ParseIntPipe) limit: number,
) {
  const skip = (page - 1) * limit;
  return prisma.task.findMany({
    skip,
    take: limit,
    orderBy: { createdAt: 'desc' },
  });
}
```

2. **Select only needed fields**
```typescript
// Don't fetch everything
const tasks = await prisma.task.findMany({
  select: {
    id: true,
    title: true,
    executionStatus: true,
    reviewStatus: true,
    assignmentStatus: true,
    // Omit description, comments, metadata, etc.
  },
});
```

3. **Batch loading** - Prevent N+1 queries
```typescript
// Bad: N+1 queries
const projects = await prisma.project.findMany();
for (const project of projects) {
  project.tasks = await prisma.task.findMany({
    where: { projectId: project.id },
  });
}

// Good: Batch in one query
const projectsWithTasks = await prisma.project.findMany({
  include: { tasks: true },
});
```

## 4.3 Async Processing Optimization

**BullMQ Best Practices:**

1. **Queue Priority**
```typescript
// High priority = early processing
await emailQueue.add('send-reminder', data, {
  priority: 10,  // Higher = more important
  delay: 0,
});

// Low priority = batch later
await analyticsQueue.add('update-stats', data, {
  priority: 1,
  delay: 60000,  // 1 minute delay
});
```

2. **Concurrency Limits**
```typescript
const worker = new Worker('email', processor, {
  concurrency: 10,  // Process 10 jobs in parallel
});
```

3. **Dead-Letter Queue**
```typescript
// Automatically retry failed jobs
const queue = new Queue('tasks', {
  defaultJobOptions: {
    attempts: 3,
    backoff: {
      type: 'exponential',
      delay: 2000,
    },
    removeOnComplete: true,
  },
});
```

---

# 5. Real-time Performance

## 5.1 Socket.IO Optimization

1. **Message Batching**
```typescript
let pendingUpdates = [];
let batchTimeout = null;

function emitTaskUpdate(task: Task) {
  pendingUpdates.push(task);

  if (!batchTimeout) {
    batchTimeout = setTimeout(() => {
      // Send all updates at once
      socket.emit('tasks:batch-updated', pendingUpdates);
      pendingUpdates = [];
      batchTimeout = null;
    }, 100);  // Wait 100ms for more updates
  }
}
```

2. **Namespace & Room Management**
```typescript
@SubscribeMessage('task:move')
handleTaskMove(client: Socket, data: any) {
  // Only broadcast within project room
  client.broadcast.to(`project:${data.projectId}`)
    .emit('task:updated', data);
}

// Join room on connection
@SubscribeMessage('project:join')
handleProjectJoin(client: Socket, projectId: string) {
  client.join(`project:${projectId}`);
}
```

3. **Connection Pooling**
```typescript
// Limit connections per user
const MAX_CONNECTIONS_PER_USER = 5;

@SubscribeMessage('connect')
handleConnect(client: Socket) {
  const userConnections = getConnectionsForUser(client.user.id);
  
  if (userConnections.length >= MAX_CONNECTIONS_PER_USER) {
    // Disconnect oldest
    userConnections[0].disconnect();
  }
}
```

---

# 6. Monitoring & Alerting

## 6.1 Key Metrics

```
RED Method:
  - Rate: Requests/second
  - Errors: Error rate %
  - Duration: Response time p50, p95, p99

USE Method:
  - Utilization: CPU, Memory %
  - Saturation: Queue depth
  - Errors: Error count/type
```

## 6.2 Alert Thresholds

| Metric | Warning | Critical | Window |
|--------|---------|----------|--------|
| API Response (p95) | > 1000ms | > 3000ms | 5 min |
| Error Rate | > 1% | > 5% | 5 min |
| Database CPU | > 70% | > 90% | 10 min |
| Queue Depth | > 1000 | > 10000 | 15 min |
| Memory Usage | > 75% | > 90% | 10 min |

---

# 7. Capacity Planning

## 7.1 Resource Requirements by Phase

| Phase | Users | API Instances | DB Size | Redis | Storage |
|-------|-------|---------------|---------|-------|---------|
| Phase 1 | 500 | 1 | 10GB | 2GB | 50GB |
| Phase 2 | 2K | 2 | 50GB | 10GB | 200GB |
| Phase 3 | 5K | 4 | 100GB | 20GB | 500GB |
| Phase 4 | 20K | 8-12 | 400GB (sharded) | 50GB | 2TB |

---

# 8. Disaster Recovery

### 8.1 RTO & RPO Targets

| Component | RTO | RPO |
|-----------|-----|-----|
| **Database** | 30 min | 5 min |
| **API Server** | 5 min | 0 (stateless) |
| **Redis** | 10 min | 1 min |
| **Storage** | 1 hour | 1 hour |

### 8.2 Backup Strategy

```typescript
// Automated backups
@Cron('0 2 * * *')  // 2 AM daily
async backupDatabase() {
  const backup = await pg.query('BACKUP TO S3');
  logger.info('Database backed up to S3');
}

@Cron('0 * * * *')  // Every hour
async backupRedis() {
  const data = await redis.bgsave();
  logger.info('Redis snapshot saved');
}
```

---

**Document Version:** 1.0  
**Last Updated:** April 3, 2026  
**Status:** Active
