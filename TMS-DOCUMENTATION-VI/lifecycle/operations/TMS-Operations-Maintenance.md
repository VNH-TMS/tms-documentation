---
title: Task Management System – Operations & Maintenance Guide
doc-type: Operations Manual
author: TMS Operations Team
status: Active
version: 1.0
last-updated: 2026-04-03
classification: Internal – Operations / Maintenance
---

# 1. Purpose

This document provides **operational procedures and maintenance guidelines** for running and maintaining the Task Management System across controlled environments.

**Purpose:**
- Establish regular maintenance schedules
- Document operational runbooks
- Enable rapid incident response
- Track system health and performance

---

# 2. Pro System Overview

## 2.1 System Components

```
┌─────────────────────────────────────────────────┐
│          Pro Environment                        │
├─────────────────────────────────────────────────┤
│                                                 │
│  Load Balancer (80/443)                        │
│         ↓                                       │
│  API Server Cluster (NestJS)                   │
│  - 3+ instances running                        │
│  - Horizontal scaling enabled                  │
│  - Health checks every 30s                     │
│         ↓                                       │
│  ┌─────────────────────────────────────────┐   │
│  │ PostgreSQL Primary                      │   │
│  │ + 2x Read Replicas                      │   │
│  │ Automated backups every 6 hours         │   │
│  └─────────────────────────────────────────┘   │
│         ↓                                       │
│  ┌─────────────────────────────────────────┐   │
│  │ Redis Cluster (3 nodes)                 │   │
│  │ - Session storage                       │   │
│  │ - Real-time locks                       │   │
│  │ - Cache                                 │   │
│  └─────────────────────────────────────────┘   │
│         ↓                                       │
│  ┌─────────────────────────────────────────┐   │
│  │ BullMQ Workers (Queue Processing)       │   │
│  │ - Email notifications                   │   │
│  │ - Analytics updates                     │   │
│  │ - Webhooks                              │   │
│  └─────────────────────────────────────────┘   │
│         ↓                                       │
│  ┌─────────────────────────────────────────┐   │
│  │ Application Storage (S3/GCS)            │   │
│  │ - File uploads                          │   │
│  │ - Backups                               │   │
│  │ - Logs                                  │   │
│  └─────────────────────────────────────────┘   │
│                                                 │
└─────────────────────────────────────────────────┘
```

---

# 3. Daily Maintenance Tasks

## 3.1 Daily Checklist (08:00 AM)

- [ ] **Health Checks** - Verify all services reachable
- [ ] **Error Rate Monitor** - Check logs for unusual errors
- [ ] **Database Connections** - Verify connection pool health
- [ ] **Queue Backlog** - Check BullMQ queue depths
- [ ] **Disk Space** - Ensure > 20% free space
- [ ] **Alerts** - Review overnight alerts

**Duration:** 15-30 min

**Script:**
```bash
#!/bin/bash
# daily-health-check.sh

echo "=== TMS Daily Health Check ==="

# API Health
curl_result=$(curl -s -o /dev/null -w "%{http_code}" https://api.tms.io/health)
if [ "$curl_result" -eq 200 ]; then
  echo "✓ API Health: OK"
else
  echo "✗ API Health: FAILED ($curl_result)"
  exit 1
fi

# Database Connection
psql -h db.tms.io -U admin -d tms_prod -c "SELECT 1" > /dev/null 2>&1
if [ $? -eq 0 ]; then
  echo "✓ Database: OK"
else
  echo "✗ Database: FAILED"
  exit 1
fi

# Redis Connection
redis-cli -h redis.tms.io ping | grep -q PONG
if [ $? -eq 0 ]; then
  echo "✓ Redis: OK"
else
  echo "✗ Redis: FAILED"
  exit 1
fi

# Queue Status
queue_depth=$(redis-cli -h redis.tms.io LLEN bullmq:email:jobs)
echo "✓ Queue Depth: $queue_depth jobs pending"

# Disk Space
disk_free=$(df -h / | awk 'NR==2 {print $4}')
echo "✓ Disk Space: $disk_free available"

echo "=== All systems operational ==="
```

---

## 3.2 Error Log Review

**Location:** `/var/log/tms/app.error.log`

**Check for:**
- 500 errors (server issues)
- 401/403 errors (auth issues)
- Timeout errors (performance issues)
- Database connection errors

**Review Script:**
```bash
# Extract errors from last 24 hours
tail -n 10000 /var/log/tms/app.error.log | \
  grep -E "ERROR|FATAL" | \
  jq 'select(.timestamp > now - 86400)' | \
  sort | uniq -c | sort -rn
```

---

# 4. Weekly Maintenance

## 4.1 Database Maintenance (Every Sunday 02:00 AM)

### 4.1.1 Analyze Query Plans

```sql
-- Analyze table statistics (rebuilds cost estimates)
ANALYZE users;
ANALYZE tasks;
ANALYZE projects;
ANALYZE task_comments;

-- Identify missing indexes
SELECT schemaname, tablename, attname, n_distinct, correlation
FROM pg_stats
WHERE schemaname NOT IN ('pg_catalog', 'information_schema')
AND n_distinct < 100
AND correlation < 0.5
ORDER BY n_distinct DESC;
```

### 4.1.2 Vacuum & Cleanup

```sql
-- Remove dead rows
VACUUM ANALYZE;

-- Reorder table on disk (optional, if very fragmented)
REINDEX TABLE tasks;
```

### 4.1.3 Check Replication Lag

```sql
-- On Primary
SELECT slot_name, restart_lsn, confirmed_flush_lsn 
FROM pg_replication_slots;

-- On Replica
SELECT 
  now() - pg_postmaster_start_time() as uptime,
  pg_last_wal_receive_lsn() AS receive_lsn,
  pg_last_wal_replay_lsn() AS replay_lsn,
  NOW() - pg_last_xact_replay_timestamp() AS lag;
```

---

## 4.2 Redis Maintenance (Every Saturday 03:00 AM)

### 4.2.1 Clear Expired Keys

```bash
redis-cli \
  --eval /opt/redis-scripts/clear-expired.lua , 0
```

**clear-expired.lua:**
```lua
-- Clear old session keys
local cursor = "0"
local pattern = "session:*"
local count = 0

repeat
  local result = redis.call("SCAN", cursor, "MATCH", pattern)
  cursor = result[1]
  
  for _, key in ipairs(result[2]) do
    local ttl = redis.call("TTL", key)
    if ttl == -1 then
      -- No expiration set, delete
      redis.call("DEL", key)
      count = count + 1
    end
  end
until cursor == "0"

return count
```

### 4.2.2 Monitor Memory Usage

```bash
redis-cli INFO memory | grep -E "used_memory|maxmemory"
```

---

## 4.3 Backup Verification

**Every Friday 23:00 UTC**

```bash
#!/bin/bash
# verify-backups.sh

echo "Verifying latest database backup..."

# Download latest backup
aws s3 cp \
  s3://tms-backups/postgres/latest.sql.gz \
  /tmp/latest.sql.gz

# Decompress
gunzip /tmp/latest.sql.gz

# Verify backup integrity
file /tmp/latest.sql | grep -q "SQL"
if [ $? -eq 0 ]; then
  echo "✓ Backup valid"
  rm /tmp/latest.sql
else
  echo "✗ Backup corrupted!"
  exit 1
fi
```

---

# 5. Monthly Maintenance

## 5.1 Performance Analysis (First Monday of month)

### 5.1.1 Review Metrics

```sql
-- Top 10 slowest queries
SELECT 
  mean_time,
  calls,
  query
FROM pg_stat_statements
ORDER BY mean_time DESC
LIMIT 10;
```

### 5.1.2 Cache Hit Rate

```bash
redis-cli INFO stats | grep -E "keyspace_hits|keyspace_misses"
# Calculate: hits / (hits + misses)
```

### 5.1.3 Queue Health

```bash
# Check dead-letter queue
redis-cli LLEN bullmq:email:dead_letter
redis-cli LLEN bullmq:notification:dead_letter
```

---

## 5.2 Dependency Updates (Second Tuesday of month)

### 5.2.1 Security Audit

```bash
npm audit --production
npm audit fix --production

# Check outdated packages
npm outdated
```

### 5.2.2 Update Strategy

```bash
# 1. Test updates in dev
npm install <package>@latest
npm test

# 2. Promote to prod
npm install --production

# 3. Verify health
curl https://api.tms.io/health
```

---

## 5.3 Documentation Review (Last Friday of month)

- [ ] Update runbooks with new procedures
- [ ] Review and update architecture diagrams
- [ ] Document any recent changes
- [ ] Update troubleshooting guide

---

# 6. Incident Response

## 6.1 Severity Levels

| Level | Impact | Response Time | Duration | Examples |
|-------|--------|---|----------|----------|
| **P1** | Users blocked | 15 min | 4 hours | API down, no login |
| **P2** | Major degradation | 30 min | 24 hours | 50%+ slower |
| **P3** | Minor issues | 2 hours | 3 days | Single feature broken |
| **P4** | Cosmetic | Next update | N/A | UI bug |

---

## 6.2 P1 Incident Runbook

### 6.2.1 Initial Response (0-5 min)

```
1. DETECT
   - Monitor alert triggering
   - Page on-call engineer
   - Start incident timer

2. ASSESS
   - Check system status page
   - Review recent deployments
   - Check error logs for patterns
   
3. COMMUNICATE
   - Post to #incidents Slack channel
   - Notify stakeholders
   - Update status page

4. GATHER INFO
   - Collect logs and metrics
   - Identify affected users
   - Check recent changes
```

### 6.2.2 Mitigation (5-30 min)

```
OPTION A: Quick Fix
  - Roll back latest deployment
  - Clear caches if needed
  - Verify system recovery

OPTION B: Temporary Workaround
  - Route traffic to known-good instance
  - Disable feature if broken
  - Scale down problematic service

OPTION C: Debug & Fix
  - SSH to affected server
  - Check logs for immediate cause
  - Apply hotfix if safe
  - Deploy to canary first
```

### 6.2.3 Recovery & Follow-up

```
1. MONITOR (2 hours minimum)
   - Watch error rates
   - Verify user traffic normal
   - Check queue backlogs clearing

2. COMMUNICATE
   - Post recovery message
   - Explain what happened
   - Provide ETA for fix

3. POST-INCIDENT (24 hours)
   - Write incident summary
   - Root cause analysis
   - Action items to prevent recurrence
   - Schedule retro with team
```

---

## 6.3 Common Incidents & Fixes

### 6.3.1 API Server Down

**Symptoms:** API returns 502/503

**Quick Checks:**
```bash
# Check if service running
systemctl status tms-api

# Check resource usage
top -b -n 1 | head -15

# Check logs for errors
tail -n 100 /var/log/tms/app.error.log

# Check database connection
psql -h db.tms.io -U admin -d tms_prod -c "SELECT 1"
```

**Recovery:**
```bash
# Restart service
systemctl restart tms-api

# If still down, restart Docker
docker-compose restart api

# If still down, check database
# If database down: get backup, restore, update DNS/load balancer
```

---

### 6.3.2 Database Connection Pool Exhausted

**Symptoms:** 
- "Connect timeout" errors
- Response times > 10s

**Quick Checks:**
```sql
SELECT count(*)
FROM pg_stat_activity
WHERE datname = 'tms_prod';

-- Check max connections
SHOW max_connections;

-- Show idle connections
SELECT 
  usename, 
  application_name,
  state,
  query_start
FROM pg_stat_activity
WHERE state = 'idle'
AND query_start < now() - interval '10 minutes';
```

**Recovery:**
```sql
-- Kill long-running idle connections
SELECT pg_terminate_backend(pid) 
FROM pg_stat_activity 
WHERE state = 'idle' 
AND query_start < now() - interval '5 minutes';

-- Increase connection limit (requires restart)
ALTER SYSTEM SET max_connections = 300;
SELECT pg_ctl_restart();
```

---

### 6.3.3 Redis Memory Exhausted

**Symptoms:**
- "OOM command not allowed" errors
- Cache misses increasing

**Quick Checks:**
```bash
redis-cli INFO memory
redis-cli DBSIZE
redis-cli --scan --pattern '*'
```

**Recovery:**
```bash
# Option 1: Clear cache
redis-cli FLUSHDB

# Option 2: Evict expired keys
redis-cli CONFIG SET maxmemory-policy allkeys-lru

# Option 3: Upgrade Redis
# Provision larger instance, migrate data, cut over
```

---

### 6.3.4 Queue Backlog Growing

**Symptoms:**
- Notifications delayed
- Queue depth > 100,000

**Quick Checks:**
```bash
redis-cli LLEN bullmq:email:jobs
redis-cli LLEN bullmq:notification:jobs

# Check worker status
redis-cli HGETALL bullmq:worker-id:state
```

**Recovery:**
```bash
# Increase worker concurrency
# Edit worker config: concurrency: 20 -> 30

# Add more worker instances
kubectl scale deployment tms-workers --replicas 3

# Clear dead-letter queue (if safe)
redis-cli DEL bullmq:email:dead_letter
```

---

# 7. Performance Tuning

## 7.1 Request Timeout Investigation

```typescript
// Add comprehensive timing metrics
@Injectable()
export class TimingInterceptor implements NestInterceptor {
  intercept(context: ExecutionContext, next: CallHandler) {
    const req = context.switchToHttp().getRequest();
    const startTotal = Date.now();

    return next.handle().pipe(
      tap((_) => {
        const totalTime = Date.now() - startTotal;
        const route = req.route?.path || 'unknown';

        // Log timings
        logger.debug({
          route,
          method: req.method,
          statusCode: context.switchToHttp().getResponse().statusCode,
          totalTime,
          timestamp: new Date(),
        });

        // Alert if slow
        if (totalTime > 5000) {
          logger.warn(`SLOW REQUEST: ${route} took ${totalTime}ms`);
        }
      }),
    );
  }
}
```

---

# 8. Maintenance Windows

## 8.1 Scheduled Downtime

**Frequency:** Monthly, second Sunday 02:00-04:00 AM UTC

**Activities:**
- Database optimization
- System updates
- Network maintenance
- Dependency updates

**Communication:**
- Notify users 1 week in advance
- Post on status page 24 hours before
- Update Slack, email, in-app notifications

---

## 8.2 Rolling Deployments

**Zero-downtime deployment process:**

```bash
#!/bin/bash
# rolling-deploy.sh

set -e

VERSION=$1
INSTANCES=3
HEALTHY=0

echo "Starting rolling deployment of $VERSION"

for i in $(seq 1 $INSTANCES); do
  INSTANCE="api-$i"
  
  # Remove from load balancer
  echo "Draining $INSTANCE from load balancer..."
  aws elb deregister-instances-from-load-balancer \
    --instances $INSTANCE \
    --load-balancer-name tms-lb
  
  # Wait for connections to close
  sleep 10
  
  # Deploy new version
  echo "Deploying $VERSION to $INSTANCE..."
  ssh "ec2-user@$INSTANCE" \
    "cd /opt/tms && docker pull tms:$VERSION && \
     docker-compose up -d"
  
  # Health check
  sleep 5
  RESPONSE=$(curl -s -o /dev/null -w "%{http_code}" \
    http://$INSTANCE:3000/health)
  
  if [ "$RESPONSE" != "200" ]; then
    echo "ERROR: Health check failed for $INSTANCE"
    exit 1
  fi
  
  # Add back to load balancer
  echo "Adding $INSTANCE back to load balancer..."
  aws elb register-instances-with-load-balancer \
    --instances $INSTANCE \
    --load-balancer-name tms-lb
  
  echo "✓ $INSTANCE deployed successfully"
done

echo "✓ Rolling deployment completed!"
```

---

# 9. Disaster Recovery

## 9.1 Database Restore Procedure

```bash
#!/bin/bash
# restore-database.sh

BACKUP_DATE=$1  # e.g., "2026-04-01"

echo "Restoring database from backup: $BACKUP_DATE"

# 1. Download backup
aws s3 cp \
  s3://tms-backups/postgres/$BACKUP_DATE.sql.gz \
  /tmp/backup.sql.gz

# 2. Stop application
systemctl stop tms-api

# 3. Create new database
createdb tms_prod_restore

# 4. Restore data
gunzip -c /tmp/backup.sql.gz | \
  psql -d tms_prod_restore

# 5. Verify integrity
psql -d tms_prod_restore -c "SELECT COUNT(*) FROM tasks;"

# 6. Swap databases
psql -c "ALTER DATABASE tms_prod RENAME TO tms_prod_old;"
psql -c "ALTER DATABASE tms_prod_restore RENAME TO tms_prod;"

# 7. Restart application
systemctl start tms-api

# 8. Verify
curl -f http://localhost:3000/health

echo "✓ Database restored successfully"
```

---

**Document Version:** 1.0  
**Last Updated:** April 3, 2026  
**Status:** Active
