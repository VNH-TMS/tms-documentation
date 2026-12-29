# Security, Identity & Access Management (IAM)

## 1. Centralized Authentication (Keycloak 26.6 SSO)

- **Realm:** `tms` (isolated database `tms-keycloak-keycloak-postgres-1`).
- **Login Flow:** OIDC Authorization Code Flow for both `tms-client` and `tms-admin`.
- **24-Hour (`86400`s) Session & Token Lifespan:** realm `tms` configures `sso_idle_timeout = 86400`, `sso_max_lifespan = 86400`, `sso_idle_timeout_remember_me = 86400`, `sso_max_lifespan_remember_me = 86400`, and `access_token_lifespan = 86400`, maintaining a consistent 1-day authenticated session across `tms-client` (both BFF refresh middleware and client `token_exp` cookie timer) and `tms-admin`.
- **Self-Registration:** uses a `client_credentials` service account on realm `tms`, marks `emailVerified: true`, and handles single-word names (`lastName = firstName`).
- **User Search:** queries Keycloak via service account (min 1 char) and filters out `service-account-*` entries.

## 2. Four-Tier RBAC Hierarchy

```text
Admin  >  Manager  >  Operations  >  Staff
```

- **Admin:** full platform authority — creates/locks/resets/deletes accounts (including `Manager`), rescues groups, and inspects Audit Logs.
- **Manager:** manages operations and subordinate accounts; cannot lock or delete `Admin`.
- **Self-lock prevention:** no account (including `Admin`) may disable or delete itself through `tms-admin`.

## 3. Service-to-Service & Data Protection

1. **Internal Secret Guard:** internal microservice endpoints—including `POST /notifications`, `POST /notifications/bulk`, and `POST /notifications/push/send`—enforce `x-internal-secret` via global NestJS `APP_GUARD` (`InternalSecretGuard`).
2. **Web Push VAPID Cryptography:**
   - Browser push payloads are end-to-end encrypted to the user's device keys (`p256dh` + `auth`) and signed with RFC 8292 VAPID (`VAPID_PUBLIC_KEY` / `VAPID_PRIVATE_KEY`).
   - `VAPID_PUBLIC_KEY` is safe to share with authenticated clients for `pushManager.subscribe()`, whereas `VAPID_PRIVATE_KEY` is strictly server-only (`~/tms-server/.env`, `chmod 600`) and must never be committed or exposed.
3. **Secret Hygiene:**
   - Never commit real `.env` files, tokens, DB passwords, VAPID private keys, or client secrets to Git or docs.
   - Always use `<REDACTED>` placeholders in documentation and examples.
   - *Audit note:* legacy DB password comments previously found in older Git history should be rotated if they matched live credentials.
4. **Error Sanitization:** never expose stack traces, SQL queries, or credentials in HTTP responses; return standard HTTP status codes (`400/401/403/404/409`).
5. **Soft Deletes:** task deletions use `deleted_at = NOW()` to preserve auditability and prevent accidental data loss.
