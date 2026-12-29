# Sơ Đồ ERD & Sơ Đồ Tuần Tự Database (Production)

Được trích xuất trực tiếp từ **4 file `prisma/schema.prisma` thực tế đang chạy** của `tms-task`, `tms-group`, `tms-chat`, và `tms-notification` (**PostgreSQL 16**, mô hình cô lập **Database-per-Service**).

> Các khóa liên kết giữa các service (`group_id`, `owner_id`, `user_id`, `assigned_to`, `invitation_id`) là **khóa ngoại logic** (logical FK) được xác thực qua JWT/API và đồng bộ bằng **Redis 7 Pub/Sub** — hệ thống **không JOIN SQL chéo giữa các database**.

---

## 1. `tms_task_db` — Task 3 tầng & Audit (`tms-task` · 8 bảng)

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

## 2. `tms_group_db` — Nhóm, Thành viên & Lời mời (`tms-group` · 3 bảng)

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

## 3. `tms_chat_db` — Phòng chat, File mã hóa & Đã xem (`tms-chat` · 5 bảng)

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
        timestamptz muted_until "thoi han tat thong bao phong"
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
        varchar storage_key UK "file ma hoa AES-256-GCM"
        varchar iv "vector khoi tao GCM"
        varchar auth_tag "tag xac thuc GCM"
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

## 4. `tms_notification_db` — Thông báo & Đăng ký Web Push (`tms-notification` · 2 bảng)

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

## 5. Quan hệ logic liên Database (Cross-Service)

```mermaid
flowchart LR
    KC["Keycloak 26.6\n(sub / UUID)"] -.->|"owner_id / assigned_to / user_id"| DB_TASK[("tms_task_db\n8 bang")]
    KC -.->|"owner_id / user_id / invitee_id"| DB_GROUP[("tms_group_db\n3 bang")]
    KC -.->|"sender_id / user_id"| DB_CHAT[("tms_chat_db\n5 bang")]
    KC -.->|"user_id / actor_id"| DB_NOTIF[("tms_notification_db\n2 bang")]
    DB_GROUP -.->|"group_id"| DB_TASK
    DB_GROUP -.->|"group_id (UNIQUE)"| DB_CHAT
    DB_GROUP -.->|"invitation_id"| DB_TASK
```

---

## 6. Sơ đồ tuần tự (Sequence Diagrams)

### 6.1. Chấp nhận lời mời vào nhóm → Đồng bộ sự kiện Redis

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
    RD-->>TA: Nhan su kien
    TA->>TA: Chuyen pending_assignment -> todo
    RD-->>CH: Nhan su kien
    CH->>CH: Upsert chat_room_members
    Note over TA: Cron 15 phut tu doi soat<br/>bu neu lo mat su kien Pub/Sub
```

### 6.2. Gửi tin nhắn / Voice mã hóa + Web Push (`@mention` vượt mute)

```mermaid
sequenceDiagram
    actor A as Nguoi gui
    participant CH as tms-chat
    participant VOL as Encrypted Volume
    participant NO as tms-notification
    participant PUSH as APNs / FCM
    actor B as Nguoi nhan

    A->>CH: Upload anh/tai lieu/voice (<= 25 MB) + tin nhan
    CH->>VOL: Ma hoa AES-256-GCM (storage_key ngau nhien, iv, auth_tag)
    CH->>CH: Luu chat_messages & chat_attachments
    CH-->>B: Phat Socket.IO (real-time)
    CH->>CH: Kiem tra muted_until vs @mentionUserIds
    alt Khong mute HOAC co @mention
        CH->>NO: POST /notifications/push/send (x-internal-secret)
        NO->>PUSH: Ban push VAPID (/chat?roomId=...)
        PUSH-->>B: Hien thong bao pop-up
        opt Endpoint tra 404 hoac 410
            NO->>NO: Tu xoa dong push_subscriptions het han
        end
    else Dang mute & khong @mention
        Note over CH,B: Im lang — chi cap nhat Socket.IO
    end
```

---

## 7. Sơ đồ Triển khai & Vùng Mạng (Deployment & Network Topology)

```mermaid
flowchart TB
    subgraph Z1["Vung 1 — Internet cong cong"]
        USER["Web / Admin / iOS 16.4+ PWA"]
        PUSH_GW["Apple APNs / Google FCM"]
    end

    subgraph Z2["Vung 2 — Cloudflare Edge (TLS)"]
        CF["Cloudflare Tunnel (cloudflared 2026.3.0)\nKhong mo port 80/443 · An IP VM"]
    end

    subgraph Z3["Vung 3 — Host Ubuntu 24.04.4 LTS (Docker Compose)"]
        subgraph EDGE["Chi bind Loopback (127.0.0.1)"]
            GW["tms-gateway (nginx:1.27)\n127.0.0.1:3001 · 50M body"]
            AD["tms-admin (Next.js 14)\n127.0.0.1:3002"]
            DOK["Dokploy v0.29.13\n(UI xem CPU/RAM tuy chon)"]
        end

        subgraph NET["Mang noi bo Docker (Khong public port)"]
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

## 8. Sơ đồ Vòng đời Trạng thái (State Diagrams)

### 8.1. Vòng đời Công việc (Task)

```mermaid
stateDiagram-v2
    [*] --> pending_assignment : Import Excel / loi moi dang cho
    [*] --> todo : Tao truc tiep cho thanh vien active
    pending_assignment --> todo : group.member.added / cron 15 phut
    todo --> in_progress : Thanh vien bat dau lam
    in_progress --> done : Hoan thanh (co minh chung neu bat buoc)
    done --> in_progress : Mo lai / yeu cau sua
    in_progress --> todo : Thu hoi khi thanh vien roi nhom
    todo --> [*] : Xoa mem (deleted_at)
    done --> [*] : Xoa mem (deleted_at)
```

### 8.2. Vòng đời Lời mời vào Nhóm (Invitation)

```mermaid
stateDiagram-v2
    [*] --> pending : Moi truc tiep bang username
    [*] --> pending_approval : Tham gia qua invite link
    pending --> accepted : updateMany nguyen tu (status = 'pending')
    pending --> rejected : Nguoi duoc moi tu choi
    pending --> expired : Het han 7 ngay (expires_at)
    pending_approval --> approved : Leader duyet
    pending_approval --> rejected_by_leader : Leader tu choi
    accepted --> [*]
    approved --> [*]
    rejected --> [*]
    rejected_by_leader --> [*]
    expired --> [*]
```

---

## 9. Sơ đồ Luồng CI/CD Tự động

```mermaid
flowchart LR
    DEV["Developer\ngit push origin develop"] --> GHA["GitHub Actions\n(concurrency: cancel-in-progress)"]
    GHA --> BUILD["Docker Build\n(Next.js / NestJS / Prisma)"]
    BUILD --> DH["Docker Hub\nimage :develop"]
    DH --> WT["Watchtower tren VM\n(quet ~2 phut)"]
    WT --> RUN["Khoi dong lai container\n(Nginx DNS 127.0.0.11 tu nhan IP moi)"]
    NOTE["Luu y: them env/volume moi thi\nchay tay docker compose up -d 1 lan"]
    RUN -.-> NOTE
```
