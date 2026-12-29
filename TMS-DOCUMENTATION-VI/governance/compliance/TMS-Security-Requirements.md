---
title: Security Requirements
doc-type: Security / Policy  
status: Active
last-updated: 2026-04-03
---

# 🔐 Security Requirements

Core security standards and requirements for TMS.

## Authentication & Authorization

### JWT Tokens
- ✅ All API endpoints (except `/health`) require valid JWT
- ✅ JWT expires in 24 hours (configurable via `.env`)  
- ✅ Refresh tokens for extended sessions (7 days)
- ✅ Tokens stored securely in httpOnly cookies (frontend)

### Password Requirements
- ✅ Minimum 8 characters
- ✅ Hashed with bcrypt (salt rounds: 10+)
- ✅ NEVER stored in plaintext
- ✅ NEVER transmitted over unencrypted connection

### Access Control
- ✅ Customers can only access own data
- ✅ Admins have elevated permissions (logged)
- ✅ All admin actions audited

## Data Protection

### Sensitive Data Handling
- ✅ Database passwords NEVER in code/docs
- ✅ API keys stored in environment variables
- ✅ PII (email, phone) encrypted in database
- ✅ Audit trails for data access

### Encryption
- ✅ HTTPS for all external communication
- ✅ Database connections use TLS
- ✅ Sensitive fields encrypted at rest

## Logging & Monitoring

### What to Log
- ✅ Authentication attempts (success/failure)
- ✅ API operations (with user context)
- ✅ Database changes
- ✅ Error events

### What NOT to Log
- ❌ Passwords or tokens
- ❌ Credit card numbers
- ❌ PII in cleartext
- ❌ API keys or secrets

### Log Security
- ✅ Logs stored securely
- ✅ Access controlled via IAM
- ✅ Retention: 90 days minimum
- ✅ Audit trail immutable

## API Security

### Rate Limiting
- ✅ 100 requests/minute per API key (configurable)
- ✅ 1000 requests/hour per IP
- ✅ Stricter for auth endpoints

### CORS (Cross-Origin Resource Sharing)
- ✅ Only whitelisted domains
- ✅ Configure: `CLIENT_URL=http://localhost:3000`
- ✅ Pro: HTTPS only

### SQL Injection Prevention
- ✅ Use parameterized queries
- ✅ ORM validation (Prisma)
- ✅ Input validation on all endpoints

## Deployment Security

### Environment Variables
- ✅ Never hardcoded in source
- ✅ Use `.env` files (not in git)
- ✅ GitHub Secrets for CI/CD
- ✅ Cloud secrets for pro

### Container Security
- ✅ Images scanned for vulnerabilities
- ✅ Run with least privileges
- ✅ No hardcoded credentials in images

## Compliance

### Audit Requirements
- ✅ All changes traceable to user
- ✅ Admin actions logged
- ✅ Security incidents documented
- ✅ Annual access reviews

### Data Retention
- ✅ Customer data: retain 2 years minimum
- ✅ Logs: 90 days
- ✅ Audit trails: immutable, 5 years
- ✅ Deletions: soft-delete initially for audit trail

---

**Last Updated:** 2026-04-03
