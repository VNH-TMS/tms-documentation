---
title: Branching Strategy
doc-type: Development / Policy
status: Active
last-updated: 2026-04-18
---

# 🌳 Branching Strategy

Git branching model and workflow for TMS development.

## Scope

This branching strategy applies to all TMS repositories, including:

- `tms-documentation`
- `tms-gateway`
- `tms-user`
- `tms-task`
- `tms-group`
- `tms-chat`
- `tms-notification`

Each repository maintains its own `main` and `develop` branches under the same policy.

## Branch Types

### Main Branches

**`main`** – Pro-ready code
- Protected branch, requires PR + 1 approval
- Must be deployable to pro at any time
- Tagged with semantic versions (v1.0.0, v1.2.3)

**`develop`** – Dev integration branch
- Base for feature branches  
- Dev environment deployed from this branch
- Must stay stable enough for release candidate preparation

### Support Branches

**Feature branches: `feature/short-description`**
- Branch from: `develop`
- Merge back to: `develop`
- Example: `feature/add-email-notifications`
- Delete after merge

**Bugfix branches: `bugfix/description`**
- Branch from: `develop`
- Merge back: `develop`
- Example: `bugfix/fix-login-token-expiry`
- Delete after merge

**Hotfix branches: `hotfix/urgent-fix`**
- Branch from: `main`
- Merge back to: `main` AND `develop`
- Example: `hotfix/security-patch-sql-injection`
- Delete after merge
- Tag with emergency version (v1.0.1)

**Release branches: `release/version`**
- Branch from: `develop`
- Merge back to: `main` AND `develop`
- Example: `release/v1.2.0`
- Validated in dev before prod promotion

## Branch Naming Convention

Format: `{type}/{ticket-id}-{short-description}`

**Valid names:**
- ✅ `feature/TMS-123-add-task-approval`
- ✅ `bugfix/TMS-456-fix-chat-message-ordering`
- ✅ `hotfix/critical-security-patch`

**Invalid names:**
- ❌ `new-feature` (no type)
- ❌ `feature/asdf` (no description)
- ❌ `feature/this_is_a_very_long_description_with_many_words` (too long)

## Environment Mapping

| Branch | Environment | Purpose |
|--------|-------------|---------|
| `develop` | dev | Integration and implementation baseline |
| `release/*` | prod | Release candidate validation |
| `main` | pro | Live pro baseline |

## Workflow Example

### Creating a Feature

```bash
# 1. Sync develop branch
git checkout develop
git pull origin develop

# 2. Create feature branch
git checkout -b feature/TMS-123-add-chat-widget

# 3. Work on feature
git add .
git commit -m "feat(chat): add chat widget component"
git push origin feature/TMS-123-add-chat-widget

# 4. Create Pull Request on GitHub
#    - Link to issue TMS-123
#    - Add description of changes
#    - Request review

# 5. After approval, merge on GitHub
#    - Use "Squash and merge" for feature branch
#    - Delete branch after merge
```

### Creating a Hotfix

```bash
# 1. Create hotfix from main
git checkout main
git pull origin main
git checkout -b hotfix/critical-security-issue

# 2. Fix and commit
git add .
git commit -m "fix(auth): patch security vulnerability"
git push origin hotfix/critical-security-issue

# 3. Create PR to main
# 4. After approval:
#    - Merge to main
#    - Tag version: v1.0.1
#    - Create PR from main to develop
```

## Commit Messages

Commit messages must follow [Conventional Commit Standard](TMS-Conventional-Commit-Standard.md).

**Examples:**
- ✅ `feat(auth): add email notification service`
- ✅ `fix(auth): resolve token expiration bug`
- ✅ `docs(governance): update deployment guide`

## Pull Request Process

1. ✅ Branch created from `develop` or `main`
2. ✅ Minimum 1 approval from maintainer
3. ✅ All tests passing (CI/CD green)
4. ✅ Code review completed
5. ✅ No merge conflicts
6. ✅ Commit messages clear and concise
7. ✅ Merge using "Squash and merge" for feature branches

## Release Process

```bash
# 1. Create release branch
git checkout -b release/v1.2.0 develop

# 2. Update version in package.json
npm version minor  # or patch/major

# 3. Create PR to main
# 4. After approval, merge to main
# 5. Tag release: git tag v1.2.0
# 6. Merge back to develop
```

---

**Last Updated:** 2026-04-03
