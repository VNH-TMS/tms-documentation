# Tổng quan Hệ thống VNH-TMS

**VNH-TMS** (*Task Management System*) là nền tảng quản lý công việc, nhóm làm việc, nộp minh chứng – phê duyệt, trò chuyện nhóm/1-1 và thông báo thời gian thực theo kiến trúc **microservices**.

## 1. Ranh giới hệ thống
- **Trong phạm vi V1 Production:** Keycloak 26.6 SSO (`realm: tms`, phiên đăng nhập **24 giờ / `86400`s**), quản lý nhóm/lời mời/chuyển quyền Leader, phân cấp công việc 3 tầng (`Dự án` → `Task chung` → `Task cá nhân`), bảng Kanban tối ưu tải lớn, kéo thả desktop & mobile, nhập Excel **7 cột phẳng** (tương thích 5 cột cũ), chat nhóm & chat 1-1, thông báo real-time kèm **PWA & Thông báo đẩy Web Push (VAPID) pop-up trên iPhone (iOS 16.4+ Thêm vào MH chính) và Android**, cổng quản trị `tms-admin` 4 phân hệ.
- **Hướng mở rộng V2:** App native trên App Store / Google Play (hiện đã có PWA độc lập + Web Push miễn phí ở V1), lưu ảnh minh chứng trên Object Storage (S3/R2), thanh toán SaaS đa tổ chức, E2E test tự động trong CI.

## 2. Phân quyền 4 bậc (RBAC)
| Vai trò | Phạm vi quyền | Ghi chú |
|---|---|---|
| **Admin** | Quyền cao nhất; quản lý cả `Manager`, Audit Log, cứu hộ nhóm, khóa/mở/reset tài khoản | Không tự khóa/tự xóa |
| **Manager** | Quản lý vận hành & cấp dưới, hỗ trợ cứu hộ nhóm | Không sửa/khóa `Admin` hoặc `Manager` khác |
| **Điều hành (Operations)** | Điều phối nhóm & theo dõi tiến độ | Thấp hơn `Manager` |
| **Nhân sự (Staff)** | Tham gia nhóm, thực hiện task, nộp minh chứng, đề xuất việc, chat nhóm & 1-1 | Mặc định khi đăng ký mới |

## 3. Tính năng đã chạy live (`2026-12`)
- **Kanban `?slim=1`:** giảm **97.31%** dung lượng payload (`133.8 KB` → `3.6 KB`, `284ms` → `57ms`), 3 composite index, lazy load ảnh minh chứng.
- **Import Excel 7 cột phẳng:** điền cả *Task chung* & *Task cá nhân* trên 1 dòng; tự tạo dự án & mời user; chuẩn hóa ngày UTC; tương thích 5 cột cũ.
- **Real-time đa lớp & Thông báo đẩy Điện thoại (PWA Web Push):** Socket.IO + Redis Pub/Sub (`group.member.added` kích hoạt `pending_assignment` → `todo` tức thì) + fallback polling (`5.5s` / `3.75s`) + **W3C Web Push (VAPID)** bắn pop-up thẳng về màn hình khóa iPhone (PWA) & Android cho cả Công việc, Lời mời và Tin nhắn Nhóm/1-1.
- **Phiên đăng nhập SSO 1 ngày (`86400`s / 24h):** đồng bộ `sso_idle_timeout`, `sso_max_lifespan` và `access_token_lifespan` trên Keycloak cho cả `tms-client` và `tms-admin`.
- **Chat nhóm & 1-1:** chống tạo trùng bằng `pg_advisory_xact_lock` (`$executeRaw`).
- **Kéo thả mobile mượt:** trì hoãn cleanup `touchend`/`pointerup` `60ms`.
- **Light/Dark & VI/EN** đồng bộ cả `tms-client` và `tms-admin`, icon SVG nét mảnh.
