# Database ERD & Core Sequence Diagrams (Production)

Generated directly from the 4 live `prisma/schema.prisma` files across `tms-task`, `tms-group`, `tms-chat`, and `tms-notification` (**PostgreSQL 16**, Database-per-Service isolation).

> Cross-service references (`group_id`, `owner_id`, `user_id`, `assigned_to`, `invitation_id`) are **logical foreign keys** validated via JWT/APIs and synchronized via **Redis 7 Pub/Sub** — there are intentionally **no cross-database SQL joins**.

---

## 1. `tms_task_db` — Task Hierarchy & Audit (`tms-task`)

```mermaid
erDiagram
    tasks ||--o{ tasks : "parent_task_id (3-tier)"
    tasks ||--o{ task_comments : "task_id"
    task_comments ||--o{ task_comments : "parent_comment_id (thread)"
    tasks ||--o{ unassigned_tasks : "task_id"
    tasks ||--o{ approval_audit_log : "task_id"
    tasks ||--o{ task_proposals : "result_task_id (SetNull)"

    tasks {
        uuid id PK
        varchar title
        varchar context "personal | group"
        varchar task_type "personal | group | subtask | individual"
        uuid owner_id "logical FK -> Keycloak sub"
        uuid group_id "logical FK -> tms_group.groups"
        uuid parent_task_id FK
        uuid assigned_to "logical FK -> Keycloak sub"
        varchar execution_status "todo | in_progress | done | pending_assignment"
        varchar approval_status
        boolean requires_evidence
        text evidence_url
        varchar import_batch_id
        uuid invitation_id "logical FK -> group_invitations"
        timestamp start_date
        timestamp due_date
        timestamp deleted_at "soft delete"
    }

    unassigned_tasks {
        uuid id PK
        uuid task_id FK
        uuid group_id "logical FK"
        varchar reason "staff_left | staff_removed"
        uuid previous_assignee_id
        uuid reassigned_to
        timestamp reassigned_at
    }

    task_comments {
        uuid id PK
        uuid task_id FK
        uuid user_id
        text content
        uuid parent_comment_id FK
        boolean is_edited
    }

    approval_audit_log {
        uuid id PK
        uuid task_id FK
        varchar action "submitted | approved | rejected | reworked"
        varchar previous_status
        varchar new_status
        uuid performed_by
        timestamp performed_at
    }

    project_members {
        uuid id PK
        uuid project_id "unique with user_id"
        uuid user_id
        uuid added_by
    }

    subtask_members {
        uuid id PK
        uuid subtask_id "unique with user_id"
        uuid user_id
        uuid added_by
    }

    task_proposals {
        uuid id PK
        uuid group_id
        uuid proposed_by
        varchar proposal_type "subtask | individual"
        uuid parent_task_id
        varchar status "pending | approved | rejected"
        uuid result_task_id FK
    }

    admin_audit_logs {
        uuid id PK
        varchar actor_id
        varchar actor_username
        varchar action
        varchar target_type
        varchar target_id
        text details
        timestamp created_at
    }
```

---

## 2. `tms_group_db` — Groups, Members & Invitations (`tms-group`)

```mermaid
erDiagram
    groups ||--o{ group_members : "group_id (Cascade)"
    groups ||--o{ group_invitations : "group_id (Cascade)"

    groups {
        uuid id PK
        varchar name
        text description
        uuid owner_id "logical FK -> Keycloak sub"
        boolean invite_link_enabled
        varchar invite_link_token UK
        timestamp deleted_at "soft delete"
    }

    group_members {
        uuid id PK
        uuid group_id FK "unique(group_id, user_id)"
        uuid user_id
        varchar username
        varchar role "owner | staff"
        timestamp joined_at
        timestamp left_at "NULL = active"
    }

    group_invitations {
        uuid id PK
        uuid group_id FK "unique(group_id, invitee_id, status)"
        varchar group_name
        uuid inviter_id
        uuid invitee_id
        varchar status "pending | pending_approval | accepted | rejected | expired"
        varchar invitation_type "direct | link"
        boolean requires_approval
        timestamp expires_at
    }
```

---

## 3. `tms_chat_db` — Rooms, Encrypted Attachments & Read Receipts (`tms-chat`)

```mermaid
erDiagram
    chat_rooms ||--o{ chat_room_members : "room_id (Cascade)"
    chat_rooms ||--o{ chat_messages : "room_id (Cascade)"
    chat_messages ||--o{ chat_attachments : "message_id (Cascade)"
    chat_messages ||--o{ chat_message_reads : "message_id (Cascade)"

    chat_rooms {
        uuid id PK
        varchar name
        varchar room_type "group | direct | custom"
        uuid group_id UK "logical FK -> tms_group.groups"
        uuid created_by
        timestamp created_at
    }

    chat_room_members {
        uuid id PK
        uuid room_id FK "unique(room_id, user_id)"
        uuid user_id
        varchar role "admin | member"
        timestamp joined_at
        timestamp left_at "NULL = active"
        timestamptz muted_until "room mute expiry"
    }

    chat_messages {
        uuid id PK
        uuid room_id FK
        uuid sender_id
        varchar sender_name
        text content
        varchar message_type "text | image | file | audio"
        boolean is_edited
        timestamp deleted_at "soft delete"
    }

    chat_attachments {
        uuid id PK
        uuid message_id FK
        uuid room_id
        uuid uploaded_by
        varchar original_name
        varchar mime_type
        int size_bytes "max 25 MB"
        varchar storage_key UK "AES-256-GCM ciphertext file"
        varchar iv "GCM initialization vector"
        varchar auth_tag "GCM authentication tag"
    }

    chat_message_reads {
        uuid id PK
        uuid message_id FK "unique(message_id, user_id)"
        uuid user_id
        varchar user_name
        timestamp read_at
    }
```

---

## 4. `tms_notification_db` — Notifications & Web Push Subscriptions (`tms-notification`)

```mermaid
erDiagram
    notifications {
        uuid id PK
        uuid user_id "logical FK -> Keycloak sub"
        varchar trigger_type
        varchar recipient_scope
        varchar title
        text message
        text link "deep-link URL"
        varchar entity_type
        uuid entity_id
        uuid actor_id
        boolean is_read
        boolean email_sent
        boolean in_app_sent
        timestamp created_at
    }

    push_subscriptions {
        uuid id PK
        uuid user_id "logical FK -> Keycloak sub"
        text endpoint UK "APNs / FCM endpoint"
        text p256dh "Web Push public key"
        text auth "Web Push auth secret"
        text user_agent
        timestamp updated_at
    }
```

---

## 5. Cross-Service Logical Relationships

```mermaid
flowchart LR
    KC["Keycloak 26.6\n(sub / UUID)"] -.->|"owner_id / assigned_to / user_id"| DB_TASK[("tms_task_db\n8 tables")]
    KC -.->|"owner_id / user_id / invitee_id"| DB_GROUP[("tms_group_db\n3 tables")]
    KC -.->|"sender_id / user_id"| DB_CHAT[("tms_chat_db\n5 tables")]
    KC -.->|"user_id / actor_id"| DB_NOTIF[("tms_notification_db\n2 tables")]
    DB_GROUP -.->|"group_id"| DB_TASK
    DB_GROUP -.->|"group_id (UNIQUE)"| DB_CHAT
    DB_GROUP -.->|"invitation_id"| DB_TASK
```

---

## 6. Core Sequence Diagrams

### 6.1. Accept Group Invitation → Redis Event Sync

```mermaid
sequenceDiagram
    actor U as User (iPhone / Web)
    participant GR as tms-group
    participant RD as Redis 7 Pub/Sub
    participant TA as tms-task
    participant CH as tms-chat

    U->>GR: POST /invitations/:id/accept
    GR->>GR: $transaction: updateMany(status='pending' -> 'accepted')
    GR->>GR: Upsert group_members
    GR-->>RD: Publish group.member.added
    RD-->>TA: Deliver event
    TA->>TA: Update pending_assignment -> todo
    RD-->>CH: Deliver event
    CH->>CH: Upsert chat_room_members
    Note over TA: Cron every 15m reconciles<br/>any missed Pub/Sub events
```

### 6.2. Encrypted Chat Message / Voice + Web Push (with `@mention` Override)

```mermaid
sequenceDiagram
    actor A as Sender
    participant CH as tms-chat
    participant VOL as Encrypted Volume
    participant NO as tms-notification
    participant PUSH as APNs / FCM
    actor B as Recipient

    A->>CH: Upload file/voice (<= 25 MB) + message
    CH->>VOL: Encrypt AES-256-GCM (random storage_key, iv, auth_tag)
    CH->>CH: Persist chat_messages & chat_attachments
    CH-->>B: Socket.IO broadcast (real-time)
    CH->>CH: Check muted_until vs @mentionUserIds
    alt Not muted OR @mentioned
        CH->>NO: POST /notifications/push/send (x-internal-secret)
        NO->>PUSH: Send VAPID push (/chat?roomId=...)
        PUSH-->>B: Native pop-up notification
        opt Endpoint returns 404 or 410
            NO->>NO: Auto-delete stale push_subscriptions row
        end
    else Muted & not @mentioned
        Note over CH,B: Silent — Socket.IO update only
    end
```

---

## 7. Deployment & Network Topology (3 Security Zones)

```mermaid
flowchart TB
    subgraph Z1["Zone 1 — Public Internet"]
        USER["Web / Admin / iOS 16.4+ PWA"]
        PUSH_GW["Apple APNs / Google FCM"]
    end

    subgraph Z2["Zone 2 — Cloudflare Edge (TLS)"]
        CF["Cloudflare Tunnel (cloudflared 2026.3.0)\nNo open host 80/443 ports · Hidden VM IP"]
    end

    subgraph Z3["Zone 3 — Ubuntu 24.04.4 LTS Host (Docker Compose)"]
        subgraph EDGE["Host Loopback Bindings (127.0.0.1 only)"]
            GW["tms-gateway (nginx:1.27)\n127.0.0.1:3001 · 50M body"]
            AD["tms-admin (Next.js 14)\n127.0.0.1:3002"]
            DOK["Dokploy v0.29.13\n(Optional CPU/RAM UI)"]
        end

        subgraph NET["Docker Internal Network (No Public Ports)"]
            CL["tms-client (:3000)"]
            TA["tms-task (:3010)"]
            GR["tms-group (:3020)"]
            CH["tms-chat (:3050)"]
            NO["tms-notification (:3040)"]
            KC["Keycloak 26.6.0 (:8080)"]
            RD[("Redis 7 (Pub/Sub)")]
            PG_APP[("PostgreSQL 16\ntms_task · group · chat · notif")]
            PG_KC[("PostgreSQL 16\nkeycloak")]
            VOL[("Docker Volume\nchat_uploads (AES-256-GCM)")]
        end
    end

    USER -->|HTTPS| CF
    CF --> GW
    CF --> AD
    GW --> CL
    GW --> CH
    GW --> NO
    CL --> TA
    CL --> GR
    CL --> KC
    GR --> RD
    RD --> TA
    RD --> CH
    CH --> VOL
    CH --> NO
    NO -->|VAPID TLS| PUSH_GW
    TA --> PG_APP
    GR --> PG_APP
    CH --> PG_APP
    NO --> PG_APP
    KC --> PG_KC
```

---

## 8. Lifecycle State Diagrams

### 8.1. Task Execution Lifecycle

```mermaid
stateDiagram-v2
    [*] --> pending_assignment : Created via Excel / invite pending
    [*] --> todo : Created directly for active member
    pending_assignment --> todo : group.member.added / 15m cron
    todo --> in_progress : Member starts work
    in_progress --> done : Complete (evidence uploaded if required)
    done --> in_progress : Reopened / reworked
    in_progress --> todo : Unassigned on member removal
    todo --> [*] : Soft deleted (deleted_at)
    done --> [*] : Soft deleted (deleted_at)
```

### 8.2. Group Invitation Lifecycle

```mermaid
stateDiagram-v2
    [*] --> pending : Direct username invite
    [*] --> pending_approval : Joined via shareable invite link
    pending --> accepted : Atomic updateMany (status = 'pending')
    pending --> rejected : Invitee declines
    pending --> expired : Past 7-day expires_at
    pending_approval --> approved : Group leader approves
    pending_approval --> rejected_by_leader : Group leader rejects
    accepted --> [*]
    approved --> [*]
    rejected --> [*]
    rejected_by_leader --> [*]
    expired --> [*]
```

---

## 9. CI/CD & Automated Deployment Pipeline

```mermaid
flowchart LR
    DEV["Developer\ngit push origin develop"] --> GHA["GitHub Actions\n(concurrency: cancel-in-progress)"]
    GHA --> BUILD["Docker Build\n(Next.js / NestJS / Prisma)"]
    BUILD --> DH["Docker Hub\n:develop image"]
    DH --> WT["Watchtower on VM\n(~2 min poll)"]
    WT --> RUN["Rolling Container Restart\n(Nginx DNS 127.0.0.11 auto-updates)"]
    NOTE["Note: run docker compose up -d\nmanually once when adding new env/volumes"]
    RUN -.-> NOTE
```
