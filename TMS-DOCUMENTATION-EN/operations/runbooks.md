# Production Runbooks

## RB-01: Full System Health Check

```bash
ssh <SSH_USER>@<PROD_VM_IP> "
docker ps --format 'table {{.Names}}\t{{.Image}}\t{{.Status}}'
free -h | head -n 2
df -h / | tail -n 1
curl -s -o /dev/null -w 'app:%{http_code}\n' https://app.clound.io.vn/
curl -s -o /dev/null -w 'admin:%{http_code}\n' https://admin.clound.io.vn/
curl -s -o /dev/null -w 'auth_me:%{http_code}\n' https://app.clound.io.vn/api/auth/me
"
```

**Expected:** All 14 containers `Up` (`client`, `admin`, `watchtower`, `dokploy`, `keycloak-postgres` `healthy`), `app:200`, `admin:200`, `auth_me:401`.

## RB-02: Standard Release Deployment

1. Run local build verification before pushing:
   - Backend (NestJS): `npm run build` → `exit 0`.
   - Frontend (Next.js): `npm exec tsc -- --noEmit` and `npm run build` → `exit 0`.
2. Commit and push to `origin/develop` (never stage `tsconfig.tsbuildinfo` or temp logs).
3. Wait ~2 minutes for GitHub Actions + Watchtower to roll out the new container.
4. Confirm container uptime and clean logs:
   ```bash
   docker logs --since 2m tms-server-<service>-1
   ```

## RB-03: Fast Rollback

1. Inspect pre-deploy backup tags (`prev-*`) on the VM.
2. Pin the previous image tag in `~/tms-server/docker-compose.yml` and run `docker compose up -d <service>`.
3. If a Watchtower race leaves a container named `<hash>_tms-server-<service>-1`, rename it with `docker rename <hash>_tms-server-<service>-1 tms-server-<service>-1`.

## RB-04: Tasks Stuck in `pending_assignment`

1. Confirm `tms-group` logged `Published group.member.added event`.
2. Confirm `tms-task` is subscribed to `group.member.added` (`group-events.subscriber.ts`) with a valid `REDIS_URL`.
3. Count remaining stuck tasks inside `tms-server-tms-task-1` without printing credentials:
   ```bash
   docker exec -i tms-server-tms-task-1 node -e "const {Client}=require('pg');(async()=>{const c=new Client({connectionString:process.env.DATABASE_URL});await c.connect();const r=await c.query(\"SELECT count(*)::int AS cnt FROM tasks WHERE execution_status='pending_assignment' AND deleted_at IS NULL\");console.log(r.rows);await c.end();})();"
   ```

## RB-05: Notification `500` or `fetch failed`

- `TypeError: fetch failed` in `tms-group`: confirm `NOTIFICATION_SERVICE_URL=http://tms-notification:3040` is set in the container environment.
- `PrismaClientValidationError: Argument userId is missing`: verify callers (`tms-task` / `tms-group`) guard `if (!payload.userId) return;`.

## RB-06: Direct Chat Creation Error (`P2010 void`)

- Verify `pg_advisory_xact_lock` in `tms-chat` uses **`tx.$executeRaw`**, never `tx.$queryRaw`.

## RB-07: Re-Invitation Accept Failure (`P2002 uq_active_invitation`)

- Ensure `tms-group` runs commit `b99636d` or later (clears prior historical `accepted` row and atomically claims `status: 'pending'` inside `$transaction`).
