# Reverse Proxy `tms-gateway` (Port `:3001`)
- **Container:** `tms-server-gateway-1` | **Image:** `nginx:1.27-alpine` | **Baseline:** `d8a7cff`
- `client_max_body_size 50M`, DNS Docker `127.0.0.11 valid=10s`, route `/` (`tms-client:3000`), `^~ /socket.io` (`tms-chat:3050`), `~ ^/notification-ws(/socket\.io.*)$` (`tms-notification:3040`).
