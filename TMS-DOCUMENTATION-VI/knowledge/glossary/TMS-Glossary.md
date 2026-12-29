---
title: Glossary
doc-type: Reference
status: Active
last-updated: 2026-04-03
---

# 📚 TMS Glossary

Common terminology and definitions used in TMS documentation and codebase.

## General Terms

**API** – Application Programming Interface; the interface for interacting with TMS services

**Backend** – Server-side code handling business logic, validation, and data persistence

**Frontend** – Client-side code rendering UI and handling user interactions

**DTO** – Data Transfer Object; structured data format for request/response payloads

## Project-Specific Terms

**TMS** – Task Management System; the platform this documentation describes

**Individual Task** – Personal task; has only execution status and no sub-tasks or approval

**Group Task** – Task created inside a group; represented by one Parent Task and one or more Sub-tasks

**Parent Task** – Aggregate task for a group; status is auto-computed from active Sub-tasks and later approved by Leader

**Sub-task** – Task owned by one assignee inside a group task

**Assignee** – User assigned to perform a Sub-task

**Leader** – Group owner who can edit, delete, approve, and reject group tasks

**Staff** – Group member who can update only their ACTIVE Sub-tasks

**Execution Status** – Progress state: `Todo`, `Processing`, `Done`

**Review Status** – Review state for Sub-tasks: `None`, `Pending`, `Approved`, `Rejected`

**Assignment Status** – Assignment state for Sub-tasks: `ACTIVE`, `OUT_OF_GROUP`

**Approval Status** – Approval state for Parent Task: `Pending`, `Approved`

**KPI** – Performance metric calculated from Individual Task and ACTIVE Sub-task outcomes

**Mention** – Direct user reference in chat or comment that triggers notification delivery

## Technical Terms

**Migrations** – Database schema changes (in `/database/migrations/`)

**Seed Data** – Initial or test data loaded into database

**CI/CD** – Continuous Integration / Continuous Deployment; automated build and deployment

**SRE** – Site Reliability Engineer; responsible for system reliability and operations

## Architecture Terms

**Microservices** – Independent services that work together  

**Authentication** – Process of verifying user identity (login)

**Authorization** – Determining what an authenticated user can access

**JWT** – JSON Web Token; secure token for session management

---

**Last Updated:** 2026-04-03
