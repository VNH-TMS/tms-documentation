---
title: Conventional Commit Standard
doc-type: Governance / Standard
status: Active
last-updated: 2026-04-03
---

# Conventional Commit Standard

This document defines the required commit message format for TMS.

## 1. Why It Exists

Conventional commits are used so that commit history is:
- readable by humans
- consistent across contributors
- useful for release notes and changelogs
- easier to review and trace

## 2. Required Format

Use this structure:

```text
type(scope): short description
```

If the change introduces a breaking change, use:

```text
type(scope)!: short description
```

### Rules
- `type` is required and must be lowercase
- `scope` is recommended when the change affects a known area
- the description should be short, imperative, and specific
- keep the subject line concise, ideally under 72 characters
- use the body when the change needs extra context

## 3. Allowed Types

| Type | Use When |
|------|----------|
| `feat` | Add a new feature or capability |
| `fix` | Fix a bug or incorrect behavior |
| `docs` | Change documentation only |
| `refactor` | Change code structure without changing behavior |
| `perf` | Improve performance |
| `test` | Add or update tests only |
| `build` | Change build tooling, packaging, or dependencies |
| `ci` | Change CI/CD configuration |
| `chore` | Maintenance work that does not affect product behavior |
| `revert` | Revert a previous commit |
| `style` | Formatting or whitespace only |

## 4. Recommended Scopes

Scopes should describe the main area affected by the change.

Examples:
- `auth`
- `api`
- `ui`
- `db`
- `docs`
- `ops`
- `ci`
- `deps`
- `infra`
- `governance`

## 5. Examples

```text
feat(auth): add refresh token rotation
fix(db): handle null task status values
docs(governance): add conventional commit standard
chore(deps): upgrade Prisma
refactor(api): split task service into smaller units
test(ui): add task board component tests
ci(github): update workflow node version
```

## 6. Breaking Changes

Use `!` in the header when the commit introduces a breaking change.

```text
feat(api)!: rename task status enum
```

If needed, add a footer:

```text
BREAKING CHANGE: task status values were renamed
```

## 7. What Good Looks Like

A good commit message:
- describes one logical change
- can be understood without opening the diff
- uses the correct type
- uses a meaningful scope when useful
- avoids vague wording like `update`, `fix stuff`, or `wip`

## 8. What To Avoid

Avoid commit messages like:
- `update`
- `fix`
- `wip`
- `misc changes`
- `final`
- `stuff`
- `changes`

Avoid mixing unrelated work in one commit when possible.

## 9. Merge and Review Rules

- Every commit in a PR should follow this standard, or the PR should be squashed into a compliant final commit
- Squash merge output should still be a valid conventional commit message
- Reviewers may request commit message changes if the format is not compliant

## 10. Related Documents

- [TMS-Branching-Strategy.md](TMS-Branching-Strategy.md)
- [TMS-Contribution-Guidelines.md](TMS-Contribution-Guidelines.md)
- [TMS-Repository-Architecture.md](../../architecture/foundation/TMS-Repository-Architecture.md)

---

**Last Updated:** 2026-04-03
