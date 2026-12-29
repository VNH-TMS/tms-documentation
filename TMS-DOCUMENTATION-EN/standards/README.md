# Engineering & Documentation Standards

## Contents

- [templates.md](./templates.md) — Reusable templates for services, runbooks, ADRs, and API/event changes.

## 1. Documentation Standards

- Keep all Production baseline docs **100% in English** and grounded in live code/server state.
- Update the matching timestamp and [CHANGELOG.md](../CHANGELOG.md) on every baseline change.
- Use relative Markdown links inside `TMS-DOCUMENTATION-NEW/` so links stay valid across Git hosts.
- Never place plaintext secrets, passwords, or private tokens in docs — use `<REDACTED>`.

## 2. Git & Release Standards

- Follow **Conventional Commits**: `feat(...)`, `fix(...)`, `style(...)`, `docs(...)`, `refactor(...)`, `chore(...)`.
- Never commit generated artifacts: `tsconfig.tsbuildinfo`, `*.log`, `.env`, `node_modules/`, `dist/`, `.next/`.
- Required pre-push checks:
  - Backend: `npm run build` (`exit 0`).
  - Frontend: `npm exec tsc -- --noEmit` and `npm run build` (`exit 0`).
  - Inspect `git diff --stat` before committing.

## 3. UI / UX Standards

- **Palette:** layered Slate canvas (`#EEF2F7` / `#080D1A`), elevated cards (`#FFFFFF` / `#111827`), Royal Indigo accents (`#4F46E5` / `#6366F1`).
- **Themes & Localization:** verify both **Light & Dark Mode** using CSS variables (`var(--tms-*)`) and **VI / EN** translations.
- **Icons:** use crisp inline stroke SVG icons (`strokeWidth 1.75–2`, `currentColor`) instead of decorative raw emojis.
