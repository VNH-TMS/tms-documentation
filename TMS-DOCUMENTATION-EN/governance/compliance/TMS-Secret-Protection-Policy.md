---
title: Code Review Protection Guidelines
doc-type: Security / Policy
status: Active
last-updated: 2026-04-03
---

# 🛡️ Code Review & Secret Protection Policy

Critical policy for protecting sensitive information in code reviews.

## Core Rule

**NEVER commit, review, or merge code containing:**
- ❌ Database passwords or connection strings with real credentials
- ❌ API keys (OpenAI, Anthropic, AWS, GCP, GitHub tokens)
- ❌ JWT secrets or private keys
- ❌ Email credentials  
- ❌ Authentication tokens
- ❌ Cloud provider access keys

## What to Do Instead

### ✅ For Configuration

**WRONG:**
```javascript
// ❌ DON'T DO THIS
const config = {
  database_url: 'postgresql://admin:pro_password@prod.db:5432/tms',
  jwt_secret: 'super-secret-key-xyz-123'
}
```

**CORRECT:**
```javascript
// ✅ DO THIS
const config = {
  database_url: process.env.DATABASE_URL,
  jwt_secret: process.env.JWT_SECRET
}
```

### ✅ For Examples

**WRONG:**
```env
# .env (committed to git)
DATABASE_URL=postgresql://user:my_real_password@db.example.com/tms
```

**CORRECT:**
```env
# .env.example (committed to git)
DATABASE_URL=postgresql://username:password@localhost:5432/database_name
```

## Code Review Checklist

Reviewers must verify:

- [ ] No hardcoded API keys
- [ ] No database passwords in code
- [ ] Environment variables are used correctly
- [ ] `.env` files not committed
- [ ] Secrets are in `.env.example` as placeholders only
- [ ] GitHub Secrets are configured for CI/CD
- [ ] New dependencies checked for security issues

## If Credentials Are Found in History

**Immediate actions:**
1. 🚨 Comment on PR/commit: Mark as URGENT
2. Request revocation of all exposed credentials
3. Rotate all secrets immediately
4. Remove from git history: `git filter-branch` or `BFG Repo-Cleaner`
5. Force push to reset history
6. Audit logs for unauthorized access

## GitHub Secrets Setup

All sensitive values should be in GitHub Secrets:

```bash
# Set in GitHub repo: Settings → Secrets → New repository secret
DATABASE_URL
JWT_SECRET
OPENAI_API_KEY
ANTHROPIC_API_KEY
AWS_ACCESS_KEY_ID
AWS_SECRET_ACCESS_KEY
```

In GitHub Actions workflow:
```yaml
env:
  DATABASE_URL: ${{ secrets.DATABASE_URL }}
  JWT_SECRET: ${{ secrets.JWT_SECRET }}
```

## Pro Safety

**For Pro Deployments:**
- ✅ Use GitHub Secrets or CI/CD secret management
- ✅ Use cloud provider secret management (AWS Secrets Manager, GCP Secret Manager)
- ✅ Enable audit logging for all credential access
- ✅ Rotate secrets regularly (quarterly minimum)
- ✅ Use least-privilege access principles

---

**Last Updated:** 2026-04-03
