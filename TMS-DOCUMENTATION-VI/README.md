# VNH-TMS — Tài liệu Kỹ thuật & Vận hành (Bản Tiếng Việt — Chuẩn Production 2026-12)

> **Phiên bản:** `2.0.0-production` | **Ngày cập nhật:** `2026-12-28` | **Trạng thái:** Production Live (`https://app.clound.io.vn/`, `https://admin.clound.io.vn/`)
> **Lưu ý:** Thư mục này là **bản dịch tiếng Việt đầy đủ (1-1)** để đọc nội bộ / ôn tập / bảo vệ kiến trúc. **CHỈ đẩy thư mục tiếng Anh `TMS-DOCUMENTATION-NEW/` lên GitHub.**

---

## Bản đồ Tài liệu (Khớp 1-1 với bản tiếng Anh)

| Mục | Nội dung chính | Đối tượng |
|---|---|---|
| [overview.md](./overview.md) | Bối cảnh nghiệp vụ, ranh giới hệ thống, RBAC 4 bậc, tính năng live | PO, Mentor, Kỹ sư mới |
| [architecture/](./architecture/README.md) | Kiến trúc tổng thể Mermaid, [danh mục 7 dịch vụ](./architecture/service-catalog.md), [6 luồng chạy thực tế](./architecture/runtime-flows.md), [ADR chọn công nghệ & bảo mật 6 lớp](./architecture/adr-va-bao-mat.md) | Architect, Backend, DevOps |
| [services/](./services/README.md) | 7 file microservice độc lập: [tms-task](./services/tms-task.md), [tms-group](./services/tms-group.md), [tms-notification](./services/tms-notification.md), [tms-chat](./services/tms-chat.md), [tms-client](./services/tms-client.md), [tms-admin](./services/tms-admin.md), [tms-gateway](./services/tms-gateway.md) | Developer |
| [database/](./database/README.md) | PostgreSQL 16 tách DB, Redis 7 Pub/Sub & [hợp đồng dữ liệu](./database/data-contracts.md) | Backend, DBA |
| [api/](./api/README.md) | Điểm vào API, Excel 7 cột, [Socket.IO & sự kiện Redis](./api/realtime-and-events.md) | Frontend, Backend, QA |
| [operations/](./operations/README.md) | [Bảng môi trường Local vs Prod](./operations/environments.md), [Hướng dẫn dựng server từ con số 0](./operations/deployment-guide.md), [7 Runbook xử lý sự cố](./operations/runbooks.md) | DevOps, On-call |
| [security/identity-and-access.md](./security/identity-and-access.md) | Keycloak 26.6 SSO, RBAC 4 bậc, `InternalSecretGuard` | Security, Admin |
| [standards/](./standards/README.md) | Chuẩn Git/UI/Tài liệu & [biểu mẫu chuẩn](./standards/templates.md) | Cả team |
| [CHANGELOG.md](./CHANGELOG.md) | Nhật ký thay đổi & các mốc release | Cả team |

## Kho Tài liệu Kỹ thuật Chi tiết (đã đồng bộ đủ 100/99 file)

- [documentation/](./documentation/) — 1 tài liệu tổng hợp.
- [governance/](./governance/) — 16 tài liệu quy trình & quản trị.
- [guides/](./guides/) — 18 hướng dẫn lập trình & vận hành.
- [knowledge/](./knowledge/) — 7 tài liệu tri thức miền nghiệp vụ.
- [learning/](./learning/) — 8 tài liệu nghiên cứu & học tập.
- [lifecycle/](./lifecycle/) — 6 tài liệu vòng đời phát triển.

*(Lưu ý: toàn bộ phần Production Baseline + `architecture/adr-va-bao-mat.md` đã viết 100% tiếng Việt. 74 file tham chiếu chuyên sâu vừa đồng bộ giữ nguyên cấu trúc/nội dung kỹ thuật gốc để không mất bất kỳ dòng nào.)*
