---
title: Contribution Guidelines
doc-type: Development / Process
status: Active
last-updated: 2026-04-03  
---

# 🤝 Contribution Guidelines

How to contribute code, documentation, and improvements to TMS.

## Before You Start

1. ✅ Read [Branching Strategy](TMS-Branching-Strategy.md)
2. ✅ Read [Code Review Standards](TMS-Code-Review-Standards.md)
3. ✅ Read [Conventional Commit Standard](TMS-Conventional-Commit-Standard.md)
4. ✅ Read [Environment Promotion Standard](TMS-Environment-Promotion.md)
5. ✅ Ensure you know which environment your change belongs to: dev / uat / pro

## Making a Contribution

### Step 1: Create Issue
1. Go to GitHub Issues
2. Describe what you want to fix/build
3. Get assignment or approval from tech lead
4. Note the issue number (e.g., TMS-123)

### Step 2: Create Branch
```bash
git checkout develop
git pull origin develop
git checkout -b feature/TMS-123-description
```

See [Branching Strategy](TMS-Branching-Strategy.md) for naming conventions.

### Step 3: Develop Locally

- Make the change in a feature branch from `develop`
- Keep the change aligned with the dev baseline and documented standards
- Run the relevant tests and lint checks for the change
- Do not introduce hardcoded credentials or environment-specific assumptions

### Step 4: Push & Create PR

```bash
git push origin feature/TMS-123-description
```

On GitHub:
1. Click "Create Pull Request"
2. Link the issue: "Closes #TMS-123"
3. Describe what you changed
4. Request review from at least 1 maintainer
5. Ensure CI/CD checks pass (✅ green)

### Step 5: Address Review Comments

1. Make requested changes
2. Commit using Conventional Commit format, for example: `fix(auth): address review comments`
3. Push: `git push origin feature/TMS-123-description`
4. Comment to request review

### Step 6: Merge

After approval:
1. Maintainer merges PR to `develop`
2. Your branch is automatically deleted
3. The change enters the dev baseline
4. A release candidate is cut to `uat` when the plan calls for promotion
5. Approved release moves to `pro`

## Code Quality Standards

### Before Pushing

```bash
# Format code
npm run format

# Lint
npm run lint

# Type check
npm run type-check

# Run tests
npm run test

# Build
npm run build
```

### What We Look For

- ✅ Clear, readable code
- ✅ Functions < 25 lines when possible
- ✅ Proper error handling
- ✅ Tests for new features
- ✅ Documentation updated
- ✅ No console.log in production code
- ❌ No hardcoded secrets/credentials
- ❌ No large dependencies without justification

## Documentation Requirements

Contributing code? Update docs too:

- ✅ Update README if new setup needed
- ✅ Add comments for complex logic
- ✅ Document API endpoints
- ✅ Add tests with examples

See [architecture/foundation/TMS-Repository-Architecture.md](../../architecture/foundation/TMS-Repository-Architecture.md) for codebase organization.

## Special Contributions

### Security Issues
- ⚠️ DO NOT create public issue
- 🔐 Email security@example.com with details
- Follow [Responsible Disclosure](https://www.example.com/security)

### Documentation
- Same PR process as code
- Reviewed for clarity and accuracy
- See [START-HERE.md](../../START-HERE.md) for doc structure

## Getting Help

Stuck? Reach out:
- 💬 Ask technical questions in GitHub discussions
- 👥 Ask your tech lead for guidance
- 📖 Check [learning/troubleshooting/](../../learning/troubleshooting/)
- 🔗 See [learning/faq/](../../learning/faq/) for common questions

## Code Review Process

Your code will be reviewed by:
- ✅ For features: +1 core engineer approval
- ✅ For security-related: +1 security engineer approval  
- ✅ For docs: +1 tech lead approval

Reviewers check for:
- Code quality and style
- Test coverage
- Performance implications
- Security issues
- Documentation accuracy

## After Your First Contribution

Congratulations! 🎉

1. You'll be added to contributors list
2. Keep the momentum – make more contributions!
3. Eventually become a maintainer

---

**Questions?** Ask your tech lead or create GitHub Discussion.

**Last Updated:** 2026-04-03
