---
title: Task Management System – Deployment & CI/CD Guide
doc-type: DevOps / Deployment
author: TMS DevOps Team
status: Active
version: 1.0
last-updated: 2026-04-03
classification: Internal – DevOps / Deployment
---

# 1. Purpose

This document defines the **deployment pipeline, CI/CD strategy, and infrastructure-as-code** for TMS.

**Purpose:**
- Automated testing and deployment
- Consistent environment configurations
- Rapid iteration and rollback capability
- Pro reliability

---

# 2. Deployment Pipeline

## 2.1 Pipeline Architecture

```
Code Push (GitHub)
    ↓ (webhook trigger)
┌─────────────────────────────────────┐
│  GitHub Actions CI/CD               │
├─────────────────────────────────────┤
│ 1. Lint & Format Check              │
│ 2. Unit Tests                       │
│ 3. Integration Tests                │
│ 4. Build Docker Images              │
│ 5. Push to Registry                 │
│ 6. Deploy to UAT                    │
│ 7. Smoke Tests                      │
│ 8. Manual Approval                  │
│ 9. Deploy to Pro                    │
│ 10. Health Checks                   │
└─────────────────────────────────────┘
```

---

## 2.2 GitHub Actions Workflow

### 2.2.1 CI Workflow (.github/workflows/ci.yaml)

```yaml
name: CI

on:
  push:
    branches: [develop, main]
  pull_request:
    branches: [develop, main]

jobs:
  lint-test:
    runs-on: ubuntu-latest
    
    services:
      postgres:
        image: postgres:15
        env:
          POSTGRES_USER: test
          POSTGRES_PASSWORD: test
          POSTGRES_DB: tms_test
        options: >-
          --health-cmd pg_isready
          --health-interval 10s
          --health-timeout 5s
          --health-retries 5
      redis:
        image: redis:7-alpine
        options: >-
          --health-cmd "redis-cli ping"
          --health-interval 10s
          --health-timeout 5s
          --health-retries 5

    steps:
      - uses: actions/checkout@v3
      
      - name: Setup Node.js
        uses: actions/setup-node@v3
        with:
          node-version: '18'
          cache: 'npm'
      
      - name: Install dependencies
        run: npm ci
      
      - name: Lint code
        run: npm run lint
      
      - name: Format check
        run: npm run format:check
      
      - name: Type check
        run: npm run type-check
      
      - name: Run unit tests
        run: npm run test:unit
        env:
          DATABASE_URL: postgresql://test:test@localhost:5432/tms_test
          REDIS_URL: redis://localhost:6379
      
      - name: Run integration tests
        run: npm run test:integration
        env:
          DATABASE_URL: postgresql://test:test@localhost:5432/tms_test
          REDIS_URL: redis://localhost:6379
      
      - name: Generate coverage report
        run: npm run test:coverage
      
      - name: Upload coverage to Codecov
        uses: codecov/codecov-action@v3
        with:
          files: ./coverage/lcov.info
          fail_ci_if_error: true
```

### 2.2.1b Task Domain Test Matrix

The CI pipeline must include tests for the BRD task domain:
- Create a Group Task and verify Parent Task + Sub-task creation
- Move a Sub-task Todo → Processing → Done and verify reviewStatus becomes Pending
- Approve and reject a Sub-task and verify allowed transitions only
- Reject only selected Sub-tasks and verify non-rejected Sub-tasks keep their state
- Add, remove, and re-assign assignees and verify OUT_OF_GROUP behavior
- Reject requests when `ParentDeadline < max(SubTaskDeadline) + 30 minutes`
- Reject updates when the optimistic-lock version mismatches

These tests must fail the build if any rule regresses.

### 2.2.2 Build & Push Workflow (.github/workflows/build.yaml)

```yaml
name: Build & Push

on:
  push:
    branches: [main]
    tags: ['v*']

env:
  REGISTRY: ghcr.io
  IMAGE_NAME: ${{ github.repository }}

jobs:
  build:
    runs-on: ubuntu-latest
    permissions:
      contents: read
      packages: write

    steps:
      - uses: actions/checkout@v3
      
      - name: Set up Docker Buildx
        uses: docker/setup-buildx-action@v2
      
      - name: Log in to Container Registry
        uses: docker/login-action@v2
        with:
          registry: ${{ env.REGISTRY }}
          username: ${{ github.actor }}
          password: ${{ secrets.GITHUB_TOKEN }}
      
      - name: Extract metadata
        id: meta
        uses: docker/metadata-action@v4
        with:
          images: ${{ env.REGISTRY }}/${{ env.IMAGE_NAME }}
          tags: |
            type=ref,event=branch
            type=semver,pattern={{version}}
            type=sha
      
      - name: Build and push Docker image
        uses: docker/build-push-action@v4
        with:
          context: ./backend
          push: true
          tags: ${{ steps.meta.outputs.tags }}
          labels: ${{ steps.meta.outputs.labels }}
          cache-from: type=gha
          cache-to: type=gha,mode=max
```

### 2.2.3 Deploy Workflow (.github/workflows/deploy.yaml)

```yaml
name: Deploy

on:
  workflow_run:
    workflows: ["Build & Push"]
    types: [completed]
    branches: [main]
  workflow_dispatch:

jobs:
  deploy-uat:
    runs-on: ubuntu-latest
    if: github.event.workflow_run.conclusion == 'success'
    
    steps:
      - uses: actions/checkout@v3

      - name: Validate database migrations
        run: |
          npm run prisma:validate
          npm run prisma:migrate:deploy -- --preview-feature
      
      - name: Deploy to UAT
        run: |
          ./scripts/deploy.sh uat
        env:
          GCP_KEY: ${{ secrets.GCP_KEY }}
          UAT_PROJECT: ${{ secrets.GCP_UAT_PROJECT }}
      
      - name: Run smoke tests
        run: npm run e2e:smoke
        env:
          API_URL: https://api-uat.tms.io

  approval:
    needs: deploy-uat
    runs-on: ubuntu-latest
    environment:
      name: pro
    steps:
      - name: Manual approval
        run: echo "Awaiting manual approval to deploy to pro"

  deploy-pro:
    needs: approval
    runs-on: ubuntu-latest
    
    steps:
      - uses: actions/checkout@v3
      
      - name: Deploy to Pro
        run: |
          ./scripts/deploy.sh pro
        env:
          GCP_KEY: ${{ secrets.GCP_KEY }}
          PRO_PROJECT: ${{ secrets.GCP_PRO_PROJECT }}
      
      - name: Verify deployment
        run: |
          ./scripts/verify-health.sh pro
```

---

# 3. Docker Configuration

## 3.1 Dockerfile (Multi-stage Build)

```dockerfile
# Stage 1: Builder
FROM node:18-alpine AS builder

WORKDIR /app

# Copy package files
COPY package*.json ./

# Install dependencies
RUN npm ci --only=production && npm cache clean --force

# Copy source
COPY src ./src
COPY tsconfig.json prisma ./

# Build application
FROM node:18-alpine AS build

WORKDIR /app
COPY --from=builder /app .
RUN npm install && npm run build

# Stage 2: Runtime
FROM node:18-alpine

WORKDIR /app

# Create non-root user
RUN addgroup -g 1001 -S nodejs && \
    adduser -S nodejs -u 1001

# Copy built application
COPY --from=build --chown=nodejs:nodejs /app/dist ./dist
COPY --from=build --chown=nodejs:nodejs /app/node_modules ./node_modules
COPY --from=build --chown=nodejs:nodejs /app/prisma ./prisma
COPY --from=build --chown=nodejs:nodejs /app/package*.json ./

# Health check
HEALTHCHECK --interval=30s --timeout=3s --start-period=10s --retries=3 \
  CMD node -e "require('http').get('http://localhost:3000/health', (r) => {if (r.statusCode !== 200) throw new Error(r.statusCode)})"

# Switch user
USER nodejs

# Expose port
EXPOSE 3000

# Start application
CMD ["node", "dist/main"]
```

---

## 3.2 Docker Compose (Development)

```yaml
version: '3.9'

services:
  # PostgreSQL Database
  postgres:
    image: postgres:15-alpine
    container_name: tms_postgres
    environment:
      POSTGRES_USER: ${POSTGRES_USER:-tms}
      POSTGRES_PASSWORD: ${POSTGRES_PASSWORD:-tms_password}
      POSTGRES_DB: ${POSTGRES_DB:-tms_dev}
    ports:
      - "5432:5432"
    volumes:
      - postgres_data:/var/lib/postgresql/data
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U ${POSTGRES_USER:-tms}"]
      interval: 10s
      timeout: 5s
      retries: 5

  # Redis Cache
  redis:
    image: redis:7-alpine
    container_name: tms_redis
    ports:
      - "6379:6379"
    volumes:
      - redis_data:/data
    healthcheck:
      test: ["CMD", "redis-cli", "ping"]
      interval: 10s
      timeout: 5s
      retries: 5

  # Backend API
  api:
    build:
      context: ./backend
      dockerfile: Dockerfile
    container_name: tms_api
    ports:
      - "3000:3000"
    environment:
      NODE_ENV: development
      DATABASE_URL: postgresql://tms:tms_password@postgres:5432/tms_dev
      REDIS_URL: redis://redis:6379
      JWT_SECRET: dev_secret_key_change_in_prod
      CLIENT_URL: http://localhost:3001
    depends_on:
      postgres:
        condition: service_healthy
      redis:
        condition: service_healthy
    volumes:
      - ./backend/src:/app/src
      - ./backend/prisma:/app/prisma
    command: npm run dev
    healthcheck:
      test: ["CMD", "curl", "-f", "http://api:3000/health"]
      interval: 30s
      timeout: 3s
      retries: 3

  # Frontend (Next.js)
  frontend:
    build:
      context: ./frontend
      dockerfile: Dockerfile
    container_name: tms_frontend
    ports:
      - "3001:3000"
    environment:
      NEXT_PUBLIC_API_URL: http://localhost:3000
      NEXT_PUBLIC_WS_URL: ws://localhost:3000
    depends_on:
      - api
    volumes:
      - ./frontend/src:/app/src
      - ./frontend/public:/app/public
    command: npm run dev

  # Admin Portal (Angular)
  admin:
    build:
      context: ./admin
      dockerfile: Dockerfile
    container_name: tms_admin
    ports:
      - "4200:4200"
    environment:
      API_URL: http://localhost:3000
    depends_on:
      - api
    volumes:
      - ./admin/src:/app/src
    command: npm run dev

volumes:
  postgres_data:
  redis_data:

networks:
  default:
    name: tms_network
```

---

# 4. Infrastructure as Code

## 4.1 Kubernetes Manifests (Pro)

### 4.1.1 Namespace & ConfigMap

```yaml
---
apiVersion: v1
kind: Namespace
metadata:
  name: tms

---
apiVersion: v1
kind: ConfigMap
metadata:
  name: tms-config
  namespace: tms
data:
  NODE_ENV: "production"
  LOG_LEVEL: "info"
  JWT_EXPIRATION: "24h"
  CORS_ORIGIN: "https://tms.io"
```

### 4.1.2 API Deployment

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: tms-api
  namespace: tms
  labels:
    app: tms-api
spec:
  replicas: 3
  selector:
    matchLabels:
      app: tms-api
  template:
    metadata:
      labels:
        app: tms-api
    spec:
      containers:
        - name: api
          image: ghcr.io/myorg/tms-api:latest
          imagePullPolicy: Always
          ports:
            - containerPort: 3000
              name: http
            - containerPort: 3001
              name: ws
          
          envFrom:
            - configMapRef:
                name: tms-config
            - secretRef:
                name: tms-secrets
          
          env:
            - name: DATABASE_URL
              valueFrom:
                secretKeyRef:
                  name: database-url
                  key: connection-string
          
          livenessProbe:
            httpGet:
              path: /health
              port: 3000
            initialDelaySeconds: 10
            periodSeconds: 10
            timeoutSeconds: 3
          
          readinessProbe:
            httpGet:
              path: /health
              port: 3000
            initialDelaySeconds: 5
            periodSeconds: 5
            timeoutSeconds: 3
          
          resources:
            requests:
              cpu: 200m
              memory: 256Mi
            limits:
              cpu: 500m
              memory: 512Mi
          
          volumeMounts:
            - name: logs
              mountPath: /var/log/tms
      
      volumes:
        - name: logs
          emptyDir: {}

---
apiVersion: v1
kind: Service
metadata:
  name: tms-api
  namespace: tms
spec:
  selector:
    app: tms-api
  ports:
    - port: 80
      targetPort: 3000
      protocol: TCP
      name: http
    - port: 81
      targetPort: 3001
      protocol: TCP
      name: ws
  type: LoadBalancer

---
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: tms-api-hpa
  namespace: tms
spec:
  scaleTargetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: tms-api
  minReplicas: 3
  maxReplicas: 10
  metrics:
    - type: Resource
      resource:
        name: cpu
        target:
          type: Utilization
          averageUtilization: 70
    - type: Resource
      resource:
        name: memory
        target:
          type: Utilization
          averageUtilization: 80
```

---

# 5. Deployment Strategies

## 5.1 Blue-Green Deployment

```bash
#!/bin/bash
# deploy-blue-green.sh

VERSION=$1
ENVIRONMENT=$2

echo "Blue-Green Deployment for $VERSION to $ENVIRONMENT"

# 1. Deploy to GREEN environment
echo "1. Deploying to GREEN..."
kubectl set image deployment/tms-api-green \
  api=ghcr.io/myorg/tms-api:$VERSION \
  -n tms

# 2. Wait for rollout
kubectl rollout status deployment/tms-api-green -n tms

# 3. Run health checks on GREEN
echo "2. Running health checks..."
kubectl run curl --image=curlimages/curl -i -t \
  --rm --restart=Never -- \
  curl http://tms-api-green/health

# 4. Switch traffic to GREEN
echo "3. Switching traffic..."
kubectl patch service tms-api -n tms -p \
  '{"spec":{"selector":{"version":"green"}}}'

# 5. Monitor for issues
echo "4. Monitoring (60s)..."
sleep 60

# 6. Check error rate
ERROR_RATE=$(curl -s http://prometheus:9090/api/query \
  --data-urlencode 'query=rate(http_requests_total{status=~"5.."}[1m])' \
  | jq '.data.result[0].value[1]' | tr -d '"')

if (( $(echo "$ERROR_RATE > 0.05" | bc -l) )); then
  echo "✗ Error rate too high! Rolling back..."
  kubectl patch service tms-api -n tms -p \
    '{"spec":{"selector":{"version":"blue"}}}'
  exit 1
fi

echo "✓ Deployment successful!"
```

---

## 5.2 Canary Deployment

```yaml
apiVersion: fluxcd.io/v1
kind: Canary
metadata:
  name: tms-api
  namespace: tms
spec:
  provider: kubernetes
  targetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: tms-api
  
  progressDeadlineSeconds: 300
  service:
    port: 3000
    targetPort: 3000
  
  # Gradually increase traffic
  analysis:
    interval: 1m
    threshold: 5
    maxWeight: 50
    stepWeight: 5
    
    metrics:
      - name: error-rate
        thresholdRange:
          max: 1
        interval: 1m
      
      - name: latency
        thresholdRange:
          max: 500
        interval: 1m
  
  # Rollback if metrics fail
  skipAnalysis: false
```

---

# 6. Release Management

## 6.1 Semantic Versioning

```
MAJOR.MINOR.PATCH
  ↓     ↓     ↓
  1.    2.    3
  
Breaking changes (major): v1.0.0 → v2.0.0
New features (minor):     v1.0.0 → v1.1.0
Bug fixes (patch):        v1.0.0 → v1.0.1
```

## 6.2 Release Checklist

```bash
#!/bin/bash
# Automated release checklist

echo "📋 Pre-release Checklist"

# 1. Run full test suite
npm run test:all || exit 1

# 2. Build Docker images
docker build -t tms-api:$VERSION ./backend || exit 1

# 3. Security scan
trivy image tms-api:$VERSION || exit 1

# 4. Update CHANGELOG
echo "- Release v$VERSION" >> CHANGELOG.md

# 5. Update version in package.json
npm version $VERSION

# 6. Create git tag
git tag -a v$VERSION -m "Release version $VERSION"

# 7. Push changes
git push origin main
git push origin v$VERSION

echo "✓ Release $VERSION ready for deployment!"
```

---

# 7. Rollback Procedures

## 7.1 Quick Rollback

```bash
#!/bin/bash
# rollback.sh

PREVIOUS_VERSION=$1

echo "Rolling back to version $PREVIOUS_VERSION"

# 1. Update deployment
kubectl set image deployment/tms-api \
  api=ghcr.io/myorg/tms-api:$PREVIOUS_VERSION \
  -n tms

# 2. Wait for rollout
kubectl rollout status deployment/tms-api -n tms

# 3. Verify health
curl -f http://api.tms.io/health || exit 1

# 4. Check error rate is normal
echo "✓ Rollback to $PREVIOUS_VERSION complete"
```

---

# 8. Monitoring Deployments

## 8.1 Prometheus Alerts

```yaml
- alert: DeploymentReplicasMismatch
  expr: kube_deployment_spec_replicas != kube_deployment_status_replicas_available
  for: 10m

- alert: PodCrashLooping
  expr: rate(kube_pod_container_status_restarts_total[15m]) > 0.1
  for: 5m

- alert: HighErrorRate
  expr: rate(http_requests_total{status=~"5.."}[5m]) > 0.05
  for: 5m
```

---

**Document Version:** 1.0  
**Last Updated:** April 3, 2026  
**Status:** Active
