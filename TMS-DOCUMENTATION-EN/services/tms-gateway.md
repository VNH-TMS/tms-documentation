# `tms-gateway` Reverse Proxy (Port `:3001`)

- **Repository:** `https://github.com/VNH-TMS/tms-gateway`
- **Container:** `tms-server-gateway-1` (bound to `127.0.0.1:3001`)
- **Image:** `nginx:1.27-alpine`
- **Baseline Commit (`develop`):** `d8a7cff`

## Active Routing (`config/default.conf`)

| Path Pattern | Upstream Target | Notes |
|---|---|---|
| `/` | `http://tms-client:3000` (`$client_upstream`) | Next.js BFF; `300s` timeouts, `16k` / `8 16k` / `32k` buffers |
| `^~ /socket.io` | `http://tms-chat:3050` (`$chat_upstream`) | HTTP/1.1 WebSocket upgrade, `3600s` timeouts, buffering disabled |
| `~ ^/notification-ws(/socket\.io.*)$` | `http://tms-notification:3040$1$is_args$args` (`$notif_upstream`) | Strips `/notification-ws`, preserves query string, `3600s` timeouts, buffering disabled |

## Key Settings

- `client_max_body_size 50M` (supports large evidence uploads and Excel files).
- Docker DNS resolver: `127.0.0.11 valid=10s ipv6=off`, `resolver_timeout 5s` (prevents stale-IP `502` after container restarts).
- Forwards `Host`, `X-Real-IP`, `X-Forwarded-For`, `X-Forwarded-Proto`.
