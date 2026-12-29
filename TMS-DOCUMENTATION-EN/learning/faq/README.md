---
title: FAQ
doc-type: Frequently Asked Questions
status: Active
last-updated: 2026-04-03
---

# ❓ FAQ

Frequently asked questions about TMS.

## General Questions

**Q: What is TMS?**  
A: Task Management System – a platform for individual task management, group tasks, notifications, Excel import, and group chat.

**Q: Who uses TMS?**  
A: Individual Users, Leaders, Staff, and Admins.

**Q: Where is the application structure documented?**  
A: Start with [architecture/README.md](../../architecture/) and [guides/developer/README.md](../../guides/developer/)

## Technical Questions

**Q: What's the tech stack?**  
A: Frontend: Next.js / Angular, Backend: NestJS, Database: PostgreSQL, Cache: Redis, Queue: BullMQ  
See [TMS-Technology-Stack-Standard.md](../../architecture/foundation/TMS-Technology-Stack-Standard.md)

**Q: How do I work on a change?**  
A: See [guides/developer/README.md](../../guides/developer/) for role-based implementation guidance

**Q: How do changes move to pro?**  
A: See [governance/policies/TMS-Environment-Promotion.md](../../governance/policies/TMS-Environment-Promotion.md) and [guides/operator/README.md](../../guides/operator/)

**Q: What's the architecture?**  
A: See [architecture/README.md](../../architecture/) and [TMS-Platform-Big-Picture.md](../../architecture/platform/TMS-Platform-Big-Picture.md)

## Security Questions

**Q: Where are the credentials stored?**  
A: ✅ Never in documentation or git. Use `.env` files and GitHub Secrets.  
See `.env.example` template for what to configure.

**Q: How do I handle sensitive data?**  
A: Never commit credentials, passwords, or API keys. Use environment variables or GitHub Secrets.

**Q: What if I accidentally commit a secret?**  
A: Contact your tech lead immediately. Secrets should be rotated and system updated.

## Troubleshooting Questions

**Q: Docker containers won't start?**  
A: Check Docker Compose logs: `docker-compose logs`  
See [learning/troubleshooting/](../troubleshooting/) for common issues

**Q: Database migration fails?**  
A: Ensure PostgreSQL is running: `docker-compose logs postgres`  
Run migrations manually if needed

**Q: API returns 500 errors?**  
A: Check backend logs: `docker-compose logs api`  
See [learning/troubleshooting/](../troubleshooting/) for diagnosis

**Q: I can't login?**  
A: Clear browser cookies/localStorage and try again  
Check if the account exists, is active, and has the correct role

## Process Questions

**Q: How do I report a bug?**  
A: Create an issue in GitHub with: reproduction steps, expected vs actual behavior

**Q: How do I request a feature?**  
A: Create a GitHub issue or discuss with your tech lead

**Q: How do I contribute code?**  
A: See [governance/policies/](../../governance/policies/) for contribution guidelines

**Q: Who do I ask for help?**  
A: Contact your team lead or check [learning/troubleshooting/](../troubleshooting/)

---

**Can't find your answer?** Create an issue or ask your tech lead.

**Last Updated:** 2026-04-03
