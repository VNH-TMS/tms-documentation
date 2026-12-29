# API, Web Push & Sự kiện Real-time
- Điểm vào chính: `/api/auth/me`, `/api/users/search`, `/tasks/groups/:groupId/tree?slim=1`, `/tasks/groups/import/template|preview|import`, `/api/v1/invitations/:id/accept|reject|approve`, `/api/chat/rooms/direct`, `/api/notifications/push/vapid-public-key|subscribe|unsubscribe`, và nội bộ `POST /notifications`, `POST /notifications/bulk`, `POST /notifications/push/send` (`x-internal-secret`).
- Xem chi tiết Socket.IO, Web Push VAPID & 3 kênh Redis tại [realtime-and-events.md](./realtime-and-events.md).
