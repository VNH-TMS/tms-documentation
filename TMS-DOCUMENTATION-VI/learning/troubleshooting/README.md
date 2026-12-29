---
title: Troubleshooting Guide
doc-type: Troubleshooting / Help
status: Active
last-updated: 2026-04-03
---

# 🔧 Troubleshooting Guide

Common issues and how to fix them.

## Docker & Environment Issues

### Docker containers won't start

**Error:** `docker-compose up` fails or containers exit

**Steps to debug:**
1. Check logs: `docker-compose logs`
2. Check specific service: `docker-compose logs postgres` (or `api`, `redis`)
3. Ensure Docker daemon is running
4. Check ports aren't in use: `lsof -i :3000` (replace with your port)

**Solutions:**
- If port in use, change in `.env` or stop conflicting service
- Rebuild images: `docker-compose build --no-cache`
- Remove orphaned containers: `docker-compose down --remove-orphans`

### Environment variables not loading

**Issue:** `.env` values not being used

**Solutions:**
- Ensure `.env` file exists in project root
- Restart containers after changing `.env`: `docker-compose restart`
- Verify variable names exactly match (case-sensitive)
- `.env` file should never be committed (check `.gitignore`)

## Database Issues

### Database connection fails

**Error:** `ECONNREFUSED` or `connection timeout`

**Steps:**
1. Check PostgreSQL running: `docker-compose logs postgres`
2. Verify connection string in `.env`: `DATABASE_URL=postgresql://user:pass@postgres:5432/db`
3. Try connecting directly: `psql <your-connection-string>`

**Solutions:**
- Restart PostgreSQL: `docker-compose restart postgres`
- Check credentials in `.env`
- Ensure PostgreSQL volume isn't corrupted: `docker-compose down -v && docker-compose up postgres`

### Migrations fail

**Error:** Migration won't apply or rolls back

**Steps:**
1. Check migration status: `npm run db:status`
2. Review migration file for syntax errors
3. Check database permissions
4. Verify no concurrent migrations running

**Solutions:**
- Rollback failed migration: `npm run db:rollback`
- Review migration and fix syntax
- Reapply: `npm run db:migrate`

### Data looks wrong after migration

**Solution:**
- Verify migration logic
- Check if seed data is correct
- Query database directly: `psql <connection-string>`

## Backend API Issues

### API returns 500 errors

**Error:** `GET/POST /api/endpoint` → 500 Internal Server Error

**Steps:**
1. Check backend logs: `docker-compose logs api`
2. Look for error stack trace
3. Check if service is running: `curl http://localhost:3000/api/health`

**Common causes:**
- Missing environment variables (see `.env.example`)
- Database connection failed
- Unhandled exception in code

**Solutions:**
- Ensure `.env` has all required variables
- Restart API: `docker-compose restart api`
- Check database connection
- Review code for bugs

### API timeout

**Error:** Request hangs or times out

**Causes:**
- Database query too slow
- API endpoint has infinite loop
- Service is unresponsive

**Solutions:**
- Check database query performance
- Restart API: `docker-compose restart api`
- Check network connectivity
- Review recent code changes

## Frontend Issues

### App won't load (blank page)

**Steps:**
1. Open browser DevTools (F12) → Console tab
2. Look for error messages
3. Check Network tab for failed requests
4. Try hard refresh: `Ctrl+Shift+R` (or `Cmd+Shift+R`)

**Common causes:**
- Backend not running
- API connection failed
- Build artifacts corrupted

**Solutions:**
- Ensure backend is running: `curl localhost:3000/api/health`
- Clear cache: `docker-compose down && docker-compose up`
- Rebuild frontend: `npm run build`

### Login not working

**Error:** Can't create account or login

**Steps:**
1. Check app console for errors
2. Check backend logs: `docker-compose logs api`
3. Clear localStorage: DevTools → Application → Storage → Clear All
4. Verify user exists in database

**Solutions:**
- Ensure database is initialized
- Check JWT_SECRET in `.env`
- Verify email/password is correct
- Create new test account

### Chat widget not appearing

**Error:** 💬 button not visible or chat won't open

**Steps:**
1. Ensure you're logged in
2. Check console for JavaScript errors
3. Verify OpenAI/Anthropic API keys (if using external AI)

**Solutions:**
- Logout and login again
- Clear browser cache
- Check if using fallback responses (no API key)

## Cache Issues (Redis)

### Cache returns stale data

**Solution:**
- Restart Redis: `docker-compose restart redis`
- Clear cache: `redis-cli FLUSHALL`

### Redis connection fails

**Error:** Cannot connect to cache

**Steps:**
1. Check Redis running: `docker-compose logs redis`
2. Verify connection string: `REDIS_URL=redis://redis:6379`

**Solutions:**
- Restart Redis: `docker-compose restart redis`
- Check connection permissions

## Email Issues

### Emails not sending

**Error:** Email notifications don't arrive

**Steps:**
1. Check backend logs for email errors
2. Verify email credentials in `.env`
3. Check if using Gmail App Password (not regular password)

**Solutions:**
- Ensure EMAIL_USER and EMAIL_PASSWORD are set
- For Gmail: use App Passwords, not regular password
- Whitelist sender in email client
- Check spam folder

## Getting More Help

**Doc Links:**
- [guides/developer/](../../guides/developer/) – Development troubleshooting
- [guides/operator/](../../guides/operator/) – Operations issues
- [learning/faq/](../faq/) – General questions

**Reaching out:**
- Ask your tech lead
- Create GitHub issue with:
  - Reproduction steps
  - Error messages
  - Environment info (OS, versions, etc.)
  - Logs (if applicable)

---

**Last Updated:** 2026-04-03
