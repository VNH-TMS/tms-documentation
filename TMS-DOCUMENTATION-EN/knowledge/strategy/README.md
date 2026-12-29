---
title: Technical Decisions & Strategy
doc-type: Strategy / ADR
status: Active
last-updated: 2026-04-03
---

# 🎯 Technical Decisions & Strategy

Architectural decisions, technology choices, and strategic direction for TMS.

## Architectural Decision Records (ADRs)

Records of significant technical decisions and their rationale.

| Decision | Status | Read |
|----------|--------|------|
| ADR-0001: Use Node.js + Express for Backend | ✅ Accepted | [ADR-0001](ADR-0001-Node-Express-Backend.md) |
| ADR-0002: Use React + Vite for Frontend | ✅ Accepted | [ADR-0002](ADR-0002-React-Vite-Frontend.md) |
| ADR-0003: PostgreSQL for Primary Database | ✅ Accepted | [ADR-0003](ADR-0003-PostgreSQL-Database.md) |
| ADR-0004: Redis for Caching & Sessions | ✅ Accepted | [ADR-0004](ADR-0004-Redis-Cache.md) |
| ADR-0005: JWT for Authentication | ✅ Accepted | [ADR-0005](ADR-0005-JWT-Authentication.md) |

## Technology Rationale

- **Why Node.js?** – Unified JavaScript ecosystem, event-driven, good for I/O-heavy operations
- **Why React?** – Component-based, large ecosystem, good developer experience
- **Why PostgreSQL?** – Reliable ACID transactions, great for complex queries, proven at scale
- **Why Redis?** – Fast caching, session management, excellent performance
- **Why Docker?** – Consistent environments, easy deployment, industry standard

## Product Roadmap

Future features and improvements planned for TMS.

**See:** [TMS-Roadmap.md](TMS-Roadmap.md)

---

**Last Updated:** 2026-04-03
