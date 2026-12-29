# Vận hành, Môi trường & Runbooks
- **Môi trường:** `Local` (`localhost:3000/3002/3010/3020/3040/3050`, Keycloak `http://localhost:8080`) vs `Production` (`app.clound.io.vn`, `admin.clound.io.vn`, DNS Docker nội bộ, `~/tms-server/.env` quyền `600`).
- **Deploy:** push `origin/develop` → GitHub Actions → Docker Hub `:develop` → Watchtower (~2 phút).
- Xem hướng dẫn dựng server từ con số 0 (9 bước, đủ 16 key `.env`) và 7 runbooks sự cố chi tiết trong bản tiếng Anh [TMS-DOCUMENTATION-NEW/operations/](../../TMS-DOCUMENTATION-NEW/operations/README.md).
