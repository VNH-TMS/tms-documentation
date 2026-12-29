#!/bin/bash
# ============================================================
# TMS Database Setup Script - Production Grade
# Creates 5 separate databases for microservices architecture
# Run inside PostgreSQL Docker container
# ============================================================

set -e

PSQL="psql -U tms"

echo "============================================"
echo "  TMS Database Setup - Production Grade"
echo "============================================"
echo ""

# Step 1: Create database users with strong passwords
echo "[1/5] Creating database users..."
$PSQL -c "DO \$\$
BEGIN
  IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname = 'tms_user_svc') THEN
    CREATE USER tms_user_svc WITH PASSWORD 'TmsUser@Prod2026!';
  END IF;
  IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname = 'tms_group_svc') THEN
    CREATE USER tms_group_svc WITH PASSWORD 'TmsGroup@Prod2026!';
  END IF;
  IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname = 'tms_task_svc') THEN
    CREATE USER tms_task_svc WITH PASSWORD 'TmsTask@Prod2026!';
  END IF;
  IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname = 'tms_notif_svc') THEN
    CREATE USER tms_notif_svc WITH PASSWORD 'TmsNotif@Prod2026!';
  END IF;
  IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname = 'tms_chat_svc') THEN
    CREATE USER tms_chat_svc WITH PASSWORD 'TmsChat@Prod2026!';
  END IF;
END
\$\$;"
echo "  ✓ 5 database users created"
echo ""

# Step 2: Create 5 separate databases
echo "[2/5] Creating databases..."
for db in tms_user_db tms_group_db tms_task_db tms_notification_db tms_chat_db; do
  $PSQL -tc "SELECT 1 FROM pg_database WHERE datname = '$db'" | grep -q 1 || $PSQL -c "CREATE DATABASE $db;"
done

# Assign ownership
$PSQL -c "ALTER DATABASE tms_user_db OWNER TO tms_user_svc;"
$PSQL -c "ALTER DATABASE tms_group_db OWNER TO tms_group_svc;"
$PSQL -c "ALTER DATABASE tms_task_db OWNER TO tms_task_svc;"
$PSQL -c "ALTER DATABASE tms_notification_db OWNER TO tms_notif_svc;"
$PSQL -c "ALTER DATABASE tms_chat_db OWNER TO tms_chat_svc;"
echo "  ✓ 5 databases created with ownership"
echo ""

# Step 3: Enable extensions and set timezone for each database
echo "[3/5] Configuring extensions and timezone..."
for db in tms_user_db tms_group_db tms_task_db tms_notification_db tms_chat_db; do
  psql -U tms -d $db -c "CREATE EXTENSION IF NOT EXISTS \"uuid-ossp\"; CREATE EXTENSION IF NOT EXISTS \"pgcrypto\";"
  $PSQL -c "ALTER DATABASE $db SET timezone = 'UTC';"
done
echo "  ✓ Extensions (uuid-ossp, pgcrypto) enabled"
echo "  ✓ Timezone set to UTC"
echo ""

# Step 4: Grant privileges
echo "[4/5] Granting privileges..."
psql -U tms -d tms_user_db -c "GRANT ALL PRIVILEGES ON SCHEMA public TO tms_user_svc; GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA public TO tms_user_svc; ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON TABLES TO tms_user_svc; ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON SEQUENCES TO tms_user_svc;"
psql -U tms -d tms_group_db -c "GRANT ALL PRIVILEGES ON SCHEMA public TO tms_group_svc; GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA public TO tms_group_svc; ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON TABLES TO tms_group_svc; ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON SEQUENCES TO tms_group_svc;"
psql -U tms -d tms_task_db -c "GRANT ALL PRIVILEGES ON SCHEMA public TO tms_task_svc; GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA public TO tms_task_svc; ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON TABLES TO tms_task_svc; ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON SEQUENCES TO tms_task_svc;"
psql -U tms -d tms_notification_db -c "GRANT ALL PRIVILEGES ON SCHEMA public TO tms_notif_svc; GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA public TO tms_notif_svc; ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON TABLES TO tms_notif_svc; ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON SEQUENCES TO tms_notif_svc;"
psql -U tms -d tms_chat_db -c "GRANT ALL PRIVILEGES ON SCHEMA public TO tms_chat_svc; GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA public TO tms_chat_svc; ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON TABLES TO tms_chat_svc; ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON SEQUENCES TO tms_chat_svc;"
echo "  ✓ Full privileges granted"
echo ""

# Step 5: Verify
echo "[5/5] Verification..."
echo ""
echo "=== All Databases ==="
$PSQL -c "\l" | grep tms_
echo ""
echo "=== All Users ==="
$PSQL -c "\du" | grep tms_
echo ""
echo "============================================"
echo "  ✅ TMS Database Setup Complete!"
echo "============================================"
echo ""
echo "Connection strings for .env files:"
echo "  tms-user:         postgresql://tms_user_svc:TmsUser@Prod2026!@postgres:5432/tms_user_db"
echo "  tms-group:        postgresql://tms_group_svc:TmsGroup@Prod2026!@postgres:5432/tms_group_db"
echo "  tms-task:         postgresql://tms_task_svc:TmsTask@Prod2026!@postgres:5432/tms_task_db"
echo "  tms-notification: postgresql://tms_notif_svc:TmsNotif@Prod2026!@postgres:5432/tms_notification_db"
echo "  tms-chat:         postgresql://tms_chat_svc:TmsChat@Prod2026!@postgres:5432/tms_chat_db"
