#!/bin/bash
# Backup SQLite database

DB_PATH="${DB_PATH:-/home/molt/.openclaw/workspace/data/agent.db}"
BACKUP_DIR="${BACKUP_DIR:-/home/molt/.openclaw/workspace/data/backups}"

mkdir -p "$BACKUP_DIR"

TIMESTAMP=$(date +%Y%m%d_%H%M%S)
BACKUP_PATH="$BACKUP_DIR/agent.db.$TIMESTAMP"

cp "$DB_PATH" "$BACKUP_PATH"
echo "Backup created: $BACKUP_PATH"

# Keep only last 10 backups
ls -t "$BACKUP_DIR"/agent.db.* 2>/dev/null | tail -n +11 | xargs -r rm
echo "Cleaned up old backups"
