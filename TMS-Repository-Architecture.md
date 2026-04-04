---
title: Task Management System – Repository Architecture
doc-type: Architecture Overview
author: TMS Architecture Team
status: Active
version: 1.0
last-updated: 2026-04-03
classification: Internal – Technical Standards
---

# 1. Purpose

This document defines the **repository structure and organization** for the Task Management System (TMS).

**Purpose:**
- Establish consistent folder organization
- Enable efficient feature development
- Facilitate onboarding and code discovery
- Separate concerns between backend, frontend, and infrastructure

---

# 2. Repository Strategy

## 2.1 Monorepo vs. Multi-repo

**Decision: Monorepo Structure**

**Rationale:**
- Shared types between frontend and backend
- Easier dependency management
- Single CI/CD pipeline
- Unified version control history

**Tools:** npm workspaces or Lerna

---

## 2.2 Repository Structure Overview

```
tms/                                    # Root monorepo
├── backend/                            # NestJS backend
├── frontend/                           # Next.js client
├── admin/                              # Angular admin portal
├── shared/                             # Shared types and utilities
├── docker-compose.yml
├── package.json                        # Root workspace config
├── tsconfig.json                       # Root TypeScript config
├── .eslintrc.json
├── .prettierrc
├── .gitignore
└── README.md
```

---

# 3. Root Configuration Files

## 3.1 package.json (Monorepo)

```json
{
  "name": "@tms/workspace",
  "version": "1.0.0",
  "description": "Task Management System - Monorepo",
  "private": true,
  "workspaces": [
    "backend",
    "frontend",
    "admin",
    "shared"
  ],
  "scripts": {
    "dev": "npm run dev -ws --parallel",
    "dev:backend": "npm run dev -w backend",
    "dev:frontend": "npm run dev -w frontend",
    "dev:admin": "npm run dev -w admin",
    "build": "npm run build -ws",
    "test": "npm run test -ws --parallel",
    "lint": "npm run lint -ws",
    "format": "prettier --write '**/*.{ts,tsx,json,md}'"
  }
}
```

---

## 3.2 tsconfig.json (Root)

```json
{
  "compilerOptions": {
    "target": "ES2022",
    "module": "commonjs",
    "lib": ["ES2022"],
    "jsx": "react-jsx",
    "declaration": true,
    "declarationMap": true,
    "sourceMap": true,
    "outDir": "./dist",
    "rootDir": "./src",
    "strict": true,
    "esModuleInterop": true,
    "skipLibCheck": true,
    "forceConsistentCasingInFileNames": true,
    "resolveJsonModule": true,
    "allowSyntheticDefaultImports": true,
    "moduleResolution": "node",
    "baseUrl": ".",
    "paths": {
      "@tms/shared": ["shared/src"],
      "@tms/backend": ["backend/src"],
      "@tms/frontend": ["frontend/src"],
      "@tms/admin": ["admin/src"]
    }
  }
}
```

---

# 4. Backend Project Structure (NestJS)

```
backend/
├── src/
│   ├── modules/
│   │   ├── auth/
│   │   │   ├── controllers/
│   │   │   │   └── auth.controller.ts
│   │   │   ├── services/
│   │   │   │   └── auth.service.ts
│   │   │   ├── dto/
│   │   │   │   ├── login.dto.ts
│   │   │   │   └── register.dto.ts
│   │   │   ├── entities/
│   │   │   │   └── user.entity.ts
│   │   │   ├── guards/
│   │   │   │   └── jwt.guard.ts
│   │   │   ├── decorators/
│   │   │   │   ├── current-user.decorator.ts
│   │   │   │   └── roles.decorator.ts
│   │   │   └── auth.module.ts
│   │   │
│   │   ├── tasks/
│   │   │   ├── controllers/
│   │   │   │   └── tasks.controller.ts
│   │   │   ├── services/
│   │   │   │   └── tasks.service.ts
│   │   │   ├── dto/
│   │   │   │   ├── create-task.dto.ts
│   │   │   │   ├── update-task.dto.ts
│   │   │   │   ├── query-task.dto.ts
│   │   │   │   ├── create-group-task.dto.ts
│   │   │   │   ├── update-sub-task-status.dto.ts
│   │   │   │   ├── review-sub-task.dto.ts
│   │   │   │   └── reassign-sub-task.dto.ts
│   │   │   ├── entities/
│   │   │   │   └── task.entity.ts
│   │   │   ├── repositories/
│   │   │   │   └── tasks.repository.ts
│   │   │   └── tasks.module.ts
│   │   │
│   │   ├── projects/
│   │   │   ├── controllers/
│   │   │   ├── services/
│   │   │   ├── dto/
│   │   │   ├── entities/
│   │   │   └── projects.module.ts
│   │   │
│   │   ├── notifications/
│   │   │   ├── services/
│   │   │   ├── dto/
│   │   │   └── notifications.module.ts
│   │   │
│   │   └── users/
│   │       ├── controllers/
│   │       ├── services/
│   │       ├── dto/
│   │       └── users.module.ts
│   │
│   ├── gateway/
│   │   └── events.gateway.ts              # Socket.IO gateway
│   │
│   ├── queue/
│   │   ├── producers/
│   │   │   ├── email-producer.ts
│   │   │   └── notification-producer.ts
│   │   ├── consumers/
│   │   │   ├── email-consumer.ts
│   │   │   └── notification-consumer.ts
│   │   └── queue.module.ts
│   │
│   ├── common/
│   │   ├── guards/
│   │   │   ├── rbac.guard.ts
│   │   │   └── jwt.guard.ts
│   │   ├── interceptors/
│   │   │   ├── logging.interceptor.ts
│   │   │   └── transform.interceptor.ts
│   │   ├── filters/
│   │   │   ├── http-exception.filter.ts
│   │   │   └── validation-exception.filter.ts
│   │   ├── decorators/
│   │   │   ├── public.decorator.ts
│   │   │   ├── roles.decorator.ts
│   │   │   └── current-user.decorator.ts
│   │   ├── pipes/
│   │   │   └── validation.pipe.ts
│   │   ├── exceptions/
│   │   │   ├── business.exception.ts
│   │   │   └── not-found.exception.ts
│   │   └── constants/
│   │       ├── messages.ts
│   │       └── errors.ts
│   │
│   ├── config/
│   │   ├── database.config.ts
│   │   ├── redis.config.ts
│   │   ├── jwt.config.ts
│   │   └── app.config.ts
│   │
│   ├── middleware/
│   │   └── logger.middleware.ts
│   │
│   ├── app.module.ts
│   └── main.ts
│
├── test/
│   ├── app.e2e-spec.ts
│   └── jest-e2e.json
│
├── prisma/
│   ├── schema.prisma
│   ├── seed.ts
│   └── migrations/
│       ├── migration_lock.toml
│       ├── 001_init/
│       │   └── migration.sql
│       ├── 002_add_auth/
│       │   └── migration.sql
│       └── ...
│
├── .env.example
├── .eslintrc.js
├── .prettierrc
├── Dockerfile
├── package.json
├── tsconfig.json
├── tsconfig.build.json
└── README.md
```

---

## 4.1 Naming Conventions (Backend)

| File Type | Convention | Example |
|-----------|-----------|---------|
| **Controller** | `*.controller.ts` | `tasks.controller.ts` |
| **Service** | `*.service.ts` | `tasks.service.ts` |
| **Repository** | `*.repository.ts` | `tasks.repository.ts` |
| **Entity** | `*.entity.ts` | `task.entity.ts` |
| **DTO** | `*.dto.ts` | `create-task.dto.ts` |
| **Guard** | `*.guard.ts` | `jwt.guard.ts` |
| **Interceptor** | `*.interceptor.ts` | `logging.interceptor.ts` |
| **Module** | `*.module.ts` | `tasks.module.ts` |
| **Decorator** | `*.decorator.ts` | `roles.decorator.ts` |
| **Test** | `*.spec.ts` | `tasks.service.spec.ts` |

---

## 4.2 Module Organization Pattern

Each module should follow this pattern:

```typescript
// tasks.module.ts
import { Module } from '@nestjs/common';
import { TasksController } from './controllers/tasks.controller';
import { TasksService } from './services/tasks.service';
import { TasksRepository } from './repositories/tasks.repository';

@Module({
  controllers: [TasksController],
  providers: [TasksService, TasksRepository],
  exports: [TasksService],
})
export class TasksModule {}
```

---

## 4.3 Controller Pattern

```typescript
// tasks.controller.ts
import { Controller, Get, Post, Body, Param, UseGuards } from '@nestjs/common';
import { TasksService } from '../services/tasks.service';
import { CreateTaskDto } from '../dto/create-task.dto';
import { JwtGuard } from '../../common/guards/jwt.guard';
import { CurrentUser } from '../../common/decorators/current-user.decorator';

@Controller('tasks')
@UseGuards(JwtGuard)
export class TasksController {
  constructor(private readonly tasksService: TasksService) {}

  @Get()
  async getTasks(@CurrentUser() user: any) {
    return this.tasksService.findAll(user.id);
  }

  @Post()
  async createTask(@Body() dto: CreateTaskDto, @CurrentUser() user: any) {
    return this.tasksService.create(dto, user.id);
  }
}
```

---

## 4.4 Service Pattern

```typescript
// tasks.service.ts
import { Injectable } from '@nestjs/common';
import { TasksRepository } from '../repositories/tasks.repository';
import { CreateTaskDto } from '../dto/create-task.dto';

@Injectable()
export class TasksService {
  constructor(private readonly tasksRepository: TasksRepository) {}

  async findAll(userId: number) {
    return this.tasksRepository.findByUserId(userId);
  }

  async create(dto: CreateTaskDto, userId: number) {
    return this.tasksRepository.create({
      ...dto,
      userId,
    });
  }
}
```

---

# 5. Frontend Project Structure (Next.js)

```
frontend/
├── src/
│   ├── app/                            # App directory (Next.js 13+)
│   │   ├── layout.tsx
│   │   ├── page.tsx
│   │   ├── (auth)/
│   │   │   ├── login/page.tsx
│   │   │   └── register/page.tsx
│   │   ├── (dashboard)/
│   │   │   ├── layout.tsx
│   │   │   ├── projects/page.tsx
│   │   │   ├── tasks/page.tsx
│   │   │   └── tasks/[id]/page.tsx
│   │   └── api/
│   │       ├── auth/[...nextauth].ts  # NextAuth or custom auth
│   │       └── health/route.ts
│   │
│   ├── components/
│   │   ├── common/
│   │   │   ├── Header.tsx
│   │   │   ├── Sidebar.tsx
│   │   │   ├── Footer.tsx
│   │   │   └── Loader.tsx
│   │   │
│   │   ├── ui/
│   │   │   ├── Button.tsx
│   │   │   ├── Modal.tsx
│   │   │   ├── Card.tsx
│   │   │   ├── Input.tsx
│   │   │   └── Badge.tsx
│   │   │
│   │   ├── features/
│   │   │   ├── TaskCard/
│   │   │   │   ├── TaskCard.tsx
│   │   │   │   ├── TaskCard.module.css
│   │   │   │   └── TaskCard.spec.ts
│   │   │   ├── KanbanBoard/
│   │   │   │   ├── KanbanBoard.tsx
│   │   │   │   ├── Column.tsx
│   │   │   │   └── KanbanBoard.module.css
│   │   │   ├── TaskForm/
│   │   │   │   ├── TaskForm.tsx
│   │   │   │   └── TaskForm.schema.ts
│   │   │   └── ProjectList/
│   │   │       └── ProjectList.tsx
│   │   │
│   │   └── layouts/
│   │       ├── DashboardLayout.tsx
│   │       └── AuthLayout.tsx
│   │
│   ├── hooks/
│   │   ├── useTasks.ts
│   │   ├── useProjects.ts
│   │   ├── useAuth.ts
│   │   └── useSocket.ts
│   │
│   ├── services/
│   │   ├── api/
│   │   │   ├── tasks.api.ts         # API client for tasks
│   │   │   ├── projects.api.ts
│   │   │   └── users.api.ts
│   │   └── socket/
│   │       ├── socket.ts            # Socket.IO client
│   │       └── events.ts
│   │
│   ├── store/
│   │   ├── authStore.ts             # Zustand stores
│   │   ├── appStore.ts
│   │   └── notificationStore.ts
│   │
│   ├── types/
│   │   ├── index.ts                 # Main types file
│   │   ├── api.types.ts
│   │   ├── domain.types.ts
│   │   └── socket.types.ts
│   │
│   ├── utils/
│   │   ├── cn.ts                    # Class name utility
│   │   ├── date.ts
│   │   └── validators.ts
│   │
│   ├── config/
│   │   └── env.ts
│   │
│   └── styles/
│       ├── globals.css
│       └── variables.css
│
├── public/
│   ├── images/
│   ├── icons/
│   └── favicon.ico
│
├── __tests__/
│   ├── components/
│   ├── hooks/
│   ├── services/
│   └── utils/
│
├── .env.example
├── .env.local (local only)
├── next.config.js
├── tailwind.config.ts
├── tsconfig.json
├── jest.config.js
├── package.json
└── README.md
```

---

## 5.1 Naming Conventions (Frontend)

| File Type | Convention | Example |
|-----------|-----------|---------|
| **Component** | PascalCase | `TaskCard.tsx` |
| **Hook** | `use*` prefix | `useTasks.ts` |
| **Service** | lowercase + `service` suffix | `tasks.api.ts` |
| **Store** | lowercase + `Store` suffix | `authStore.ts` |
| **Types** | PascalCase | `Task.ts` |
| **Utils** | lowercase + descriptive | `cn.ts`, `date.ts` |
| **Test** | `*.spec.ts` or `*.test.ts` | `TaskCard.spec.ts` |
| **Styles** | `*.module.css` | `TaskCard.module.css` |

---

## 5.2 Component Structure Pattern

```
components/features/TaskCard/
├── TaskCard.tsx                # Component logic
├── TaskCard.module.css          # Scoped styles
├── TaskCard.spec.ts             # Unit tests
└── index.ts                     # Export

// TaskCard.tsx
import styles from './TaskCard.module.css';

export interface TaskCardProps {
  task: Task;
  onUpdate: (task: Task) => void;
}

export const TaskCard: React.FC<TaskCardProps> = ({ task, onUpdate }) => {
  return <div className={styles.card}>...</div>;
};
```

---

## 5.3 Hook Pattern

```typescript
// hooks/useTasks.ts
import { useQuery, useMutation } from '@tanstack/react-query';
import { tasksApi } from '../services/api/tasks.api';

export const useTasks = (projectId: string) => {
  return useQuery({
    queryKey: ['tasks', projectId],
    queryFn: () => tasksApi.getByProject(projectId),
  });
};

export const useUpdateTask = () => {
  return useMutation({
    mutationFn: (data) => tasksApi.update(data),
    onSuccess: (data) => {
      // Invalidate queries
    },
  });
};
```

---

# 6. Admin Project Structure (Angular)

```
admin/
├── src/
│   ├── app/
│   │   ├── app.component.ts
│   │   ├── app.component.html
│   │   ├── app.routing.ts
│   │   │
│   │   ├── core/
│   │   │   ├── auth/
│   │   │   │   ├── auth.service.ts
│   │   │   │   ├── auth.guard.ts
│   │   │   │   └── jwt.interceptor.ts
│   │   │   ├── http/
│   │   │   │   └── http.service.ts
│   │   │   └── core.module.ts
│   │   │
│   │   ├── shared/
│   │   │   ├── components/
│   │   │   │   ├── header/
│   │   │   │   ├── sidebar/
│   │   │   │   └── card/
│   │   │   ├── pipes/
│   │   │   │   └── safe-html.pipe.ts
│   │   │   ├── directives/
│   │   │   │   └── has-role.directive.ts
│   │   │   ├── types/
│   │   │   │   ├── index.ts
│   │   │   │   └── api.types.ts
│   │   │   └── shared.module.ts
│   │   │
│   │   ├── features/
│   │   │   ├── dashboard/
│   │   │   │   ├── dashboard.component.ts
│   │   │   │   ├── dashboard.component.html
│   │   │   │   ├── dashboard.component.scss
│   │   │   │   ├── store/
│   │   │   │   │   ├── dashboard.actions.ts
│   │   │   │   │   ├── dashboard.reducer.ts
│   │   │   │   │   └── dashboard.effects.ts
│   │   │   │   └── dashboard.module.ts
│   │   │   │
│   │   │   ├── user-management/
│   │   │   │   ├── user-list/
│   │   │   │   ├── user-detail/
│   │   │   │   ├── user-form/
│   │   │   │   ├── store/
│   │   │   │   └── user-management.module.ts
│   │   │   │
│   │   │   ├── analytics/
│   │   │   │   ├── metrics/
│   │   │   │   ├── reports/
│   │   │   │   ├── store/
│   │   │   │   └── analytics.module.ts
│   │   │   │
│   │   │   └── settings/
│   │   │       ├── system-settings/
│   │   │       ├── role-management/
│   │   │       └── settings.module.ts
│   │   │
│   │   └── layout/
│   │       ├── admin-layout/
│   │       └── auth-layout/
│   │
│   ├── assets/
│   │   ├── images/
│   │   ├── icons/
│   │   └── styles/
│   │
│   ├── environments/
│   │   ├── environment.ts
│   │   ├── environment.prod.ts
│   │   └── environment.uat.ts
│   │
│   └── main.ts
│
├── angular.json
├── tsconfig.json
├── package.json
└── README.md
```

---

# 7. Shared Library Structure

```
shared/
├── src/
│   ├── types/
│   │   ├── index.ts
│   │   ├── api.types.ts
│   │   ├── domain.types.ts
│   │   ├── user.types.ts
│   │   ├── task.types.ts
│   │   └── project.types.ts
│   │
│   ├── utils/
│   │   ├── validators.ts
│   │   ├── formatters.ts
│   │   └── helpers.ts
│   │
│   ├── constants/
│   │   ├── index.ts
│   │   ├── roles.constants.ts
│   │   ├── status.constants.ts
│   │   └── messages.constants.ts
│   │
│   ├── schemas/
│   │   ├── task.schema.ts          # Zod/Yup schemas
│   │   ├── user.schema.ts
│   │   └── project.schema.ts
│   │
│   └── index.ts                     # Main export
│
├── package.json
├── tsconfig.json
└── README.md
```

**Shared Types Example:**
```typescript
// shared/src/types/domain.types.ts
export enum TaskType {
  INDIVIDUAL = 'INDIVIDUAL',
  PARENT = 'PARENT',
  SUB_TASK = 'SUB_TASK',
}

export enum ExecutionStatus {
  TODO = 'TODO',
  PROCESSING = 'PROCESSING',
  DONE = 'DONE',
}

export enum ReviewStatus {
  NONE = 'NONE',
  PENDING = 'PENDING',
  APPROVED = 'APPROVED',
  REJECTED = 'REJECTED',
}

export enum AssignmentStatus {
  ACTIVE = 'ACTIVE',
  OUT_OF_GROUP = 'OUT_OF_GROUP',
}

export enum ApprovalStatus {
  PENDING = 'PENDING',
  APPROVED = 'APPROVED',
}

export enum UserRole {
  ADMIN = 'ADMIN',
  LEADER = 'LEADER',
  STAFF = 'STAFF',
  USER = 'USER',
}

export interface Task {
  id: string;
  taskType: TaskType;
  title: string;
  description: string;
  executionStatus: ExecutionStatus;
  reviewStatus?: ReviewStatus | null;
  assignmentStatus?: AssignmentStatus | null;
  approvalStatus?: ApprovalStatus | null;
  parentTaskId?: string | null;
  projectId: string;
  assigneeId?: string | null;
  version: number;
  createdAt: Date;
  updatedAt: Date;
}

export interface User {
  id: string;
  email: string;
  name: string;
  role: UserRole;
  createdAt: Date;
}

// Export from shared/src/index.ts
export * from './types';
export * from './utils';
export * from './constants';
```

---

# 8. Docker & Infrastructure

```
├── Dockerfile                   # Backend
├── frontend/Dockerfile
├── admin/Dockerfile
├── docker-compose.yml
├── docker-compose.prod.yml
├── .dockerignore
└── .env.example
```

---

# 9. CI/CD Configuration

```
.github/
├── workflows/
│   ├── test.yml
│   ├── build.yml
│   ├── deploy-uat.yml
│   └── deploy-pro.yml
```

---

# 10. Documentation

```
docs/
├── README.md                    # Project overview
├── ARCHITECTURE.md              # System architecture
├── API.md                       # API documentation
├── DATABASE.md                  # Database schema
├── CONTRIBUTING.md              # Contribution guidelines
├── SETUP.md                     # Local development setup
├── DEPLOYMENT.md                # Deployment procedures
└── TROUBLESHOOTING.md           # Common issues
```

---

# 11. Git Workflow

## 11.1 Branch Naming

```
feature/task-kanban-board              # New feature
bugfix/socket-io-reconnect             # Bug fix
hotfix/auth-token-expiry               # Pro hotfix
chore/update-dependencies              # Maintenance
docs/api-documentation                 # Documentation
```

---

## 11.2 Conventional Commit Examples

Commit messages should follow [TMS Conventional Commit Standard](./governance/policies/TMS-Conventional-Commit-Standard.md).

```
feat(tasks): add drag and drop functionality
fix(auth): resolve token refresh issue
docs(api): update task endpoints
chore(deps): upgrade NestJS to 10.2.0
test(tasks): add unit tests for service
```

---

# 12. Code Review Checklist

- [ ] Code follows naming conventions
- [ ] No console.log in production code
- [ ] Unit tests written and passing
- [ ] No linting errors (`npm run lint`)
- [ ] Formatted with Prettier (`npm run format`)
- [ ] TypeScript strict mode passes
- [ ] Database migrations (if applicable)
- [ ] API documented (if applicable)
- [ ] Environment variables added to `.env.example`

---

# 13. Implementation Workflow

1. Create work in a feature branch from the dev baseline.
2. Use environment templates instead of committing secrets.
3. Apply only the migrations and seeds required by the change.
4. Verify the change in the appropriate environment before promotion.
5. Keep the repository structure aligned with the architecture rules above.

---

**Document Version:** 1.0  
**Last Updated:** April 3, 2026  
**Status:** Active
