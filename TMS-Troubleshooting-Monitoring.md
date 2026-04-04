---
title: Task Management System – Troubleshooting & Monitoring Guide
doc-type: Operations / Troubleshooting
author: TMS Operations Team
status: Active
version: 1.0
last-updated: 2026-04-03
classification: Internal – Operations / Support
---

# 1. Purpose

This document provides **troubleshooting procedures and monitoring strategies** for identifying and resolving TMS issues quickly.

**Purpose:**
- Enable rapid issue diagnosis
- Provide step-by-step troubleshooting flowcharts
- Establish monitoring baselines
- Document common solutions

---

# 2. Monitoring Infrastructure

## 2.1 Monitoring Stack

```
┌──────────────────────────────────────┐
│    Application Metrics (Prometheus)  │
│    - Request rates, latencies        │
│    - Error rates                     │
│    - Queue depths                    │
└───────────────┬──────────────────────┘
                ↓
┌──────────────────────────────────────┐
│    Visualization (Grafana)           │
│    - Dashboards                      │
│    - Alerts configuration            │
│    - Trending over time              │
└───────────────┬──────────────────────┘
                ↓
┌──────────────────────────────────────┐
│    Log Aggregation (ELK Stack)       │
│    - Elasticsearch (logs storage)    │
│    - Logstash (log parsing)          │
│    - Kibana (log search/analysis)    │
└──────────────────────────────────────┘
```

---

## 2.2 Key Metrics to Monitor

### 2.2.1 Application Metrics

```typescript
// Prometheus metrics
const httpRequestDuration = new Histogram({
  name: 'http_request_duration_ms',
  help: 'HTTP request latency in milliseconds',
  labelNames: ['method', 'route', 'status'],
  buckets: [50, 100, 200, 500, 1000, 2000, 5000],
});

const queueDepth = new Gauge({
  name: 'bullmq_queue_depth',
  help: 'Number of pending jobs in queue',
  labelNames: ['queue_name'],
});

const cacheHitRate = new Counter({
  name: 'redis_cache_hits_total',
  help: 'Total Redis cache hits',
  labelNames: ['cache_key'],
});

const dbConnectionPoolSize = new Gauge({
  name: 'db_connection_pool_size',
  help: 'Database connection pool usage',
  labelNames: ['pool_name'],
});

const activeUsers = new Gauge({
  name: 'active_users_connected',
  help: 'Number of users with active WebSocket connections',
});

const taskReviewPending = new Gauge({
  name: 'task_review_pending_total',
  help: 'Number of sub-tasks waiting for Leader review',
});

const taskParentProcessing = new Gauge({
  name: 'task_parent_processing_total',
  help: 'Number of Parent Tasks currently in Processing',
});

const taskVersionConflicts = new Counter({
  name: 'task_version_conflicts_total',
  help: 'Total number of optimistic locking conflicts on task updates',
});
```

### 2.2.2 Infrastructure Metrics

| Metric | Warning | Critical |
|--------|---------|----------|
| CPU Usage | > 70% | > 90% |
| Memory Usage | > 75% | > 90% |
| Disk Usage | > 80% | > 95% |
| Network I/O | > 1Gbps | > 5Gbps (capacity limit) |
| Swap Usage | > 10% | > 50% |

---

## 2.3 Grafana Dashboards

### 2.3.1 System Overview Dashboard

```json
{
  "dashboard": {
    "title": "TMS System Overview",
    "panels": [
      {
        "title": "API Request Rate",
        "targets": [
          {
            "expr": "rate(http_requests_total[5m])"
          }
        ]
      },
      {
        "title": "API Latency (p95)",
        "targets": [
          {
            "expr": "histogram_quantile(0.95, http_request_duration_ms)"
          }
        ]
      },
      {
        "title": "Error Rate",
        "targets": [
          {
            "expr": "rate(http_requests_total{status=~'5..'}[5m])"
          }
        ]
      },
      {
        "title": "Queue Depth",
        "targets": [
          {
            "expr": "bullmq_queue_depth"
          }
        ]
      },
      {
        "title": "DB Connections",
        "targets": [
          {
            "expr": "db_connection_pool_size"
          }
        ]
      },
      {
        "title": "Cache Hit Rate",
        "targets": [
          {
            "expr": "redis_cache_hits_total"
          }
        ]
      }
    ]
  }
}
```

---

# 3. Troubleshooting Flowcharts

## 3.1 "API Slow" Flowchart

```
User reports slowness
    ↓
Check metric: HTTP response time (p95)
    ├─ If p95 > 1000ms → SLOW
    └─ If p95 < 1000ms → User perception issue
        ↓
        Check: Is it consistent across all users?
        ├─ YES → Go to "Investigate API Latency"
        └─ NO → Check: User's network bandwidth
                Screen share and test locally

Investigate API Latency
    ↓
1. Check which endpoint is slow
   - Query logs: filter by slow requests
   - GET /api/tasks?projectId=X - multiple results → DB query slow
   - POST /api/tasks - response slow → Business logic slow
        ↓
2. If DB query slow → Go to "Database Slow Query Investigation"
3. If Business logic slow → Check CPU usage → If high, check code
```

---

## 3.2 "Users Can't Login" Flowchart

```
Multiple user reports
    ↓
Check: Is auth service responding?
  curl https://api.tms.io/health
    ├─ 200 OK → Go to "Auth Service Slow"
    └─ 502/503 → Go to "Auth Service Down"

Auth Service Down
    ↓
1. Check if service is running
   systemctl status tms-api
   docker-compose ps
        ↓
   Not running? → systemctl start tms-api
   Running? → Check logs for errors
        ↓
2. Check logs
   tail -f /var/log/tms/app.error.log
        ├─ "Database connection refused" 
        │  → Check PostgreSQL status
        ├─ "Redis connection refused"
        │  → Check Redis status
        └─ Other error → Investigate error message

Auth Service Slow
    ↓
1. Check database: psql -h db.tms.io -c "SELECT 1"
   └─ Takes > 2s? → Database slow
2. Check if many concurrent logins
   redis-cli DBSIZE
   └─ Growing? → Session table leaking
3. Check error logs for auth module
   grep "auth" /var/log/tms/app.error.log
```

---

## 3.3 "Real-time Updates Not Working" Flowchart

```
Drag-drop doesn't update for other users
    ↓
1. Check: WebSocket connection established?
   Browser DevTools → Network → WS
        ├─ Red X → WebSocket connection failed
        └─ Connected → Go to step 2

WebSocket Connection Failed
    ↓
Check Socket.IO server responding
  curl https://api.tms.io/socket.io/
        ├─ 200 → Server responding
        │  ├─ CORS error in console?
        │  │  → Update CORS configuration
        │  └─ JWT auth error?
        │     → Verify token in localStorage
        └─ 502/503 → Server down
           → Check API server status

2. Check: Message broadcasting working?
   Browser console: socket.on('task:updated', (data) => console.log(data))
        ├─ Logs appearing? → Real-time working
        │  └─ Is UI updating? If not → Check React state management
        └─ No logs? → Message not broadcasting

## 3.4 "Parent Task Stuck in Processing" Flowchart

```
User reports Parent Task never reaches Done
  ↓
1. Check ACTIVE sub-task count
   ├─ No ACTIVE sub-tasks? → Recompute Parent Task state
   └─ ACTIVE sub-tasks exist → Continue
  ↓
2. Check execution/review state
   ├─ Any ACTIVE sub-task in Processing? → Expected, still not complete
   ├─ Any ACTIVE sub-task review Pending/Rejected? → Leader review required
   └─ All ACTIVE sub-tasks Done + Approved? → Parent should be Done
  ↓
3. Check Parent approvalStatus
   ├─ Pending → Leader still needs to approve
   └─ Approved → Investigate stale cache or failed transaction
```

## 3.5 "Update Rejected Due to Version Mismatch" Flowchart

```
User saves task change
  ↓
Check incoming version vs stored version
  ├─ Mismatch → Reject update with conflict error
  └─ Match → Apply transaction and increment version
```
           → Check server logs for errors
           → Verify room subscription: socket.on('project:join')
```

---

## 3.4 "Tasks Disappearing" Flowchart

```
User reports lost task
    ↓
1. Check database directly
   SELECT * FROM tasks WHERE id = 'xxx';
        ├─ Task exists → Frontend caching issue
        │  └─ Clear browser cache, reload
        └─ Task missing → Data loss

Data Loss Investigation
    ↓
1. Check if recently deleted by mistake
   SELECT * FROM task_activity_log 
   WHERE task_id = 'xxx' 
   ORDER BY created_at DESC;
        ├─ Shows DELETE action → User accidentally deleted
        └─ No DELETE → Query issue

2. Check audit trail for user actions
   SELECT * FROM audit_log 
   WHERE user_id = 'xxx' 
   AND created_at > now() - interval '1 hour';

3. If no audit trail → Database restore needed
   → Contact backup team
   → Restore from last backup
   → Identify what needs manual recovery
```

---

# 4. Command-Line Diagnostics

## 4.1 API Server Health

```bash
#!/bin/bash
# diagnose-api.sh

echo "=== API Diagnostics ==="

# 1. Service Status
echo "1. Service Status:"
systemctl status tms-api --no-pager

# 2. Recent Logs
echo -e "\n2. Recent Error Logs:"
journalctl -u tms-api -n 20 -p err --no-pager

# 3. Port Listening
echo -e "\n3. Port 3000 Listening:"
netstat -tlnp | grep 3000

# 4. Process Info
echo -e "\n4. Process Info:"
ps aux | grep "node.*tms"

# 5. Resource Usage
echo -e "\n5. Resource Usage:"
ps aux | grep "node.*tms" | grep -v "grep"
```

---

## 4.2 Database Diagnostics

```bash
#!/bin/bash
# diagnose-db.sh

DB_HOST="db.tms.io"
DB_NAME="tms_prod"

echo "=== Database Diagnostics ==="

# 1. Connection Test
echo "1. Connection Test:"
psql -h $DB_HOST -U admin -d $DB_NAME -c "SELECT 1;"

# 2. Active Connections
echo -e "\n2. Active Connections:"
psql -h $DB_HOST -U admin -d $DB_NAME -c \
  "SELECT usename, count(*) FROM pg_stat_activity GROUP BY usename;"

# 3. Long-Running Queries
echo -e "\n3. Long-Running Queries:"
psql -h $DB_HOST -U admin -d $DB_NAME -c \
  "SELECT pid, usename, application_name, query_start, query 
   FROM pg_stat_activity 
   WHERE query_start < now() - interval '5 minutes';"

# 4. Disk Usage
echo -e "\n4. Database Disk Usage:"
psql -h $DB_HOST -U admin -d $DB_NAME -c \
  "SELECT datname, pg_size_pretty(pg_database_size(datname)) 
   FROM pg_database;"

# 5. Cache Hit Rate
echo -e "\n5. Cache Hit Rate:"
psql -h $DB_HOST -U admin -d $DB_NAME -c \
  "SELECT 
     sum(heap_blks_read) as heap_read,
     sum(heap_blks_hit)  as heap_hit,
     sum(heap_blks_hit) / (sum(heap_blks_hit) + sum(heap_blks_read)) as ratio
   FROM pg_statio_user_tables;"
```

---

## 4.3 Redis Diagnostics

```bash
#!/bin/bash
# diagnose-redis.sh

REDIS_HOST="redis.tms.io"

echo "=== Redis Diagnostics ==="

# 1. Connectivity
echo "1. Connectivity:"
redis-cli -h $REDIS_HOST ping

# 2. Memory Usage
echo -e "\n2. Memory Usage:"
redis-cli -h $REDIS_HOST INFO memory

# 3. Key Statistics
echo -e "\n3. Key Statistics:"
redis-cli -h $REDIS_HOST DBSIZE

# 4. Memory by Pattern
echo -e "\n4. Memory by Key Type:"
redis-cli -h $REDIS_HOST \
  --eval /opt/scripts/memory-by-type.lua , 0

# 5. Slowlog
echo -e "\n5. Recent Slow Commands:"
redis-cli -h $REDIS_HOST SLOWLOG GET 10

# 6. Queue Status
echo -e "\n6. Queue Depths:"
redis-cli -h $REDIS_HOST KEYS "bullmq:*:jobs" | \
  while read queue; do
    count=$(redis-cli -h $REDIS_HOST LLEN "$queue")
    echo "$queue: $count"
  done
```

---

# 5. Log Analysis

## 5.1 Structured Logging Format

```json
{
  "timestamp": "2026-04-03T10:30:45.123Z",
  "level": "ERROR",
  "service": "task-api",
  "request_id": "req_abc123",
  "user_id": "user_xyz",
  "route": "POST /api/tasks",
  "method": "POST",
  "path": "/api/tasks",
  "duration_ms": 5000,
  "status_code": 500,
  "message": "Database connection timeout",
  "error": {
    "name": "TimeoutError",
    "stack": "at PrismaClient.task.create (prisma/client.ts:123)"
  },
  "context": {
    "projectId": "proj_123",
    "taskData": { "title": "..." }
  }
}
```

## 5.2 Searching Logs in Kibana

```
# Find all 500 errors in last hour
status_code: 500 AND timestamp: [now-1h TO now]

# Find slow endpoints (> 5 seconds)
duration_ms: [5000 TO *]

# Find specific user errors
user_id: "user_xyz" AND level: "ERROR"

# Find database-related errors
error.message: *timeout* OR error.message: *connection*

# Find high-volume errors in last 5 minutes
timestamp: [now-5m TO now] | stats count() by status_code
```

---

# 6. Performance Profiling

## 6.1 Database Query Profiling

```sql
-- Enable query logging
ALTER SYSTEM SET log_min_duration_statement = 1000;  -- Log queries > 1s
SELECT pg_reload_conf();

-- View slow queries
SELECT query, calls, mean_time, max_time
FROM pg_stat_statements
ORDER BY mean_time DESC
LIMIT 20;

-- Find N+1 query patterns
SELECT query
FROM pg_stat_statements
WHERE query LIKE '%SELECT%FROM%WHERE%'
ORDER BY calls DESC
LIMIT 20;
```

---

## 6.2 API Response Time Analysis

```typescript
// Add timing breakdown in response headers
@Injectable()
export class TimingHeaderInterceptor implements NestInterceptor {
  intercept(context: ExecutionContext, next: CallHandler) {
    const startTotal = Date.now();

    return next.handle().pipe(
      tap((_) => {
        const totalTime = Date.now() - startTotal;
        const res = context.switchToHttp().getResponse();

        res.setHeader('X-Total-Time', `${totalTime}ms`);
        res.setHeader('X-DB-Time', `${dbTime}ms`);
        res.setHeader('X-CACHE-HIT', cacheHit ? 'true' : 'false');
      }),
    );
  }
}

// Client analysis
fetch(url)
  .then(res => {
    console.log('Total:', res.headers.get('X-Total-Time'));
    console.log('DB:', res.headers.get('X-DB-Time'));
    console.log('Cache Hit:', res.headers.get('X-CACHE-HIT'));
  });
```

---

# 7. Common Issues & Solutions

## 7.1 Issue: "ECONNREFUSED: Connection Refused"

**Root Cause:** Service not running or wrong port

**Diagnosis:**
```bash
# Check if service running
systemctl status tms-api

# Check port listening
netstat -tlnp | grep 3000

# Check if Docker container running
docker-compose ps
```

**Solution:**
```bash
# Start service
systemctl start tms-api

# Or restart Docker
docker-compose restart api

# Check logs for startup errors
journalctl -u tms-api -n 100 -p err
```

---

## 7.2 Issue: "ETIMEDOUT: Connection Timeout"

**Root Cause:** Network issue or service overloaded

**Diagnosis:**
```bash
# Check network connectivity
ping -c 4 db.tms.io

# Check DNS resolution
nslookup db.tms.io

# Check connection pool exhaustion
psql -c "SELECT count(*) FROM pg_stat_activity;"

# Check server load
top -b -n 1 | head -5
```

**Solution:**
```bash
# Increase timeout values
DATABASE_URL="...&connect_timeout=10"

# Scale more instances
kubectl scale deployment tms-api --replicas 3

# Kill idle connections
psql -c "SELECT pg_terminate_backend(pid)
         FROM pg_stat_activity
         WHERE state = 'idle' AND query_start < now() - interval '5 min';"
```

---

## 7.3 Issue: WebSocket Disconnecting Repeatedly

**Root Cause:** Client or server issue

**Client-side diagnosis:**
```javascript
socket.on('disconnect', (reason) => {
  console.log('Disconnected:', reason);
  // Some possible reasons:
  // - "transport error": Network error
  // - "server namespace disconnect": Server forcefully disconnected
  // - "client namespace disconnect": Client requested
  // - "ping response timeout": Server not responding
});

socket.on('connect_error', (error) => {
  console.log('Connection error:', error.message);
});
```

**Server-side diagnosis:**
```typescript
@WebSocketGateway()
export class TaskGateway {
  @SubscribeMessage('connect')
  handleConnect(client: Socket) {
    logger.log(`Client ${client.id} connected`);
  }

  @SubscribeMessage('disconnect')
  handleDisconnect(client: Socket) {
    logger.log(`Client ${client.id} disconnected`);
  }

  @SubscribeMessage('error')
  handleError(client: Socket, error: any) {
    logger.error(`Socket error: ${error}`, error);
  }
}
```

**Solution:**
```typescript
// Implement reconnection strategy (client)
const socket = io(url, {
  reconnection: true,
  reconnectionDelay: 1000,
  reconnectionDelayMax: 5000,
  reconnectionAttempts: 5,
});

// Increase ping timeout (server)
const io = new Server(server, {
  pingInterval: 25000,
  pingTimeout: 60000,  // Increase if network is slow
});
```

---

# 8. Alert Configuration

## 8.1 Alert Examples (Prometheus AlertManager)

```yaml
groups:
  - name: tms_alerts
    rules:
      # API Latency Alert
      - alert: APILatencyHigh
        expr: histogram_quantile(0.95, http_request_duration_ms) > 1000
        for: 5m
        annotations:
          summary: "API latency is high ({{ $value }}ms)"
          action: "Check API logs and database performance"

      # Error Rate Alert
      - alert: ErrorRateHigh
        expr: rate(http_requests_total{status=~"5.."}[5m]) > 0.05
        for: 5m
        annotations:
          summary: "Error rate > 5%"
          action: "Review error logs and affected services"

      # Queue Backlog Alert
      - alert: QueueBacklogHigh
        expr: bullmq_queue_depth > 50000
        for: 10m
        annotations:
          summary: "Queue backlog > 50k jobs"
          action: "Scale up workers or investigate hanging jobs"

      # Database Connection Alert
      - alert: DBConnPoolExhausted
        expr: db_connection_pool_size{pool_name="primary"} > 0.9
        for: 5m
        annotations:
          summary: "Database connection pool > 90%"
          action: "Kill idle connections or increase pool size"
```

---

# 9. Performance Baseline

## 9.1 Healthy System Metrics

```
API Latency (p95):        200-500ms
API Error Rate:           < 0.1%
Database Query Time:      < 100ms
Cache Hit Rate:           > 80%
Queue Processing Time:    < 30 seconds
WebSocket Connection Time: < 2 seconds
Memory Usage:             < 70%
CPU Usage:                < 50%
Disk I/O:                 < 1000 IOPS
```

---

**Document Version:** 1.0  
**Last Updated:** April 3, 2026  
**Status:** Active
