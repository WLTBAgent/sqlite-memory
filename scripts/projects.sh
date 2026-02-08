#!/bin/bash
# CLI for project status tracking

DB_PATH="${DB_PATH:-/home/molt/.openclaw/workspace/data/agent.db}"

usage() {
    echo "Usage: $0 <command> [args]"
    echo ""
    echo "Commands:"
    echo "  init                        Initialize projects table"
    echo "  add <name> <status> <priority> [description]  Add project"
    echo "  update <name> [status] [priority] [description]  Update project"
    echo "  status <name> <status>     Update project status (active/paused/completed/perpetual)"
    echo "  work <name>                 Mark project as last worked on"
    echo "  list [status]               List all projects or filter by status"
    echo "  active                      Show active projects (excluding perpetual)"
    echo "  perpetual                   Show perpetual/ongoing projects"
    echo "  next                        Show next project to work on (active, by priority)"
    echo ""
    echo "Status: active, paused, completed, perpetual"
    echo "Priority: 1-10 (higher = more important)"
}

escape_sql() {
    printf '%s' "$1" | sed "s/'/''/g"
}

case "$1" in
    init)
        sqlite3 "$DB_PATH" "
        CREATE TABLE IF NOT EXISTS projects (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL UNIQUE,
            status TEXT NOT NULL DEFAULT 'active',
            priority INTEGER DEFAULT 5,
            description TEXT,
            last_worked DATETIME,
            created DATETIME DEFAULT CURRENT_TIMESTAMP,
            updated DATETIME DEFAULT CURRENT_TIMESTAMP
        );
        CREATE INDEX IF NOT EXISTS idx_projects_status ON projects(status);
        CREATE INDEX IF NOT EXISTS idx_projects_priority ON projects(priority);
        CREATE INDEX IF NOT EXISTS idx_projects_last_worked ON projects(last_worked);
        "
        echo "Projects table initialized"
        ;;
    add)
        if [ $# -lt 4 ]; then
            echo "Error: add <name> <status> <priority> [description]"
            usage
            exit 1
        fi
        NAME=$(escape_sql "$2")
        STATUS=$(escape_sql "$3")
        PRIORITY="$4"
        DESCRIPTION=$(escape_sql "${5:-}")

        sqlite3 "$DB_PATH" "INSERT INTO projects (name, status, priority, description) VALUES ('$NAME', '$STATUS', $PRIORITY, '$DESCRIPTION');"
        echo "Added project: $NAME ($STATUS, priority $PRIORITY)"
        ;;
    update)
        if [ -z "$2" ]; then
            echo "Error: update <name> [status] [priority] [description]"
            usage
            exit 1
        fi
        NAME=$(escape_sql "$2")
        STATUS=$(escape_sql "${3:-}")
        PRIORITY="${4:-}"
        DESCRIPTION=$(escape_sql "${5:-}")

        if [ -n "$STATUS" ] && [ -n "$PRIORITY" ] && [ -n "$DESCRIPTION" ]; then
            sqlite3 "$DB_PATH" "UPDATE projects SET status='$STATUS', priority=$PRIORITY, description='$DESCRIPTION', updated=CURRENT_TIMESTAMP WHERE name='$NAME';"
        elif [ -n "$STATUS" ] && [ -n "$PRIORITY" ]; then
            sqlite3 "$DB_PATH" "UPDATE projects SET status='$STATUS', priority=$PRIORITY, updated=CURRENT_TIMESTAMP WHERE name='$NAME';"
        elif [ -n "$STATUS" ]; then
            sqlite3 "$DB_PATH" "UPDATE projects SET status='$STATUS', updated=CURRENT_TIMESTAMP WHERE name='$NAME';"
        else
            echo "Error: At least status must be provided"
            exit 1
        fi

        echo "Updated project: $NAME"
        ;;
    status)
        if [ $# -lt 3 ]; then
            echo "Error: status <name> <new_status>"
            usage
            exit 1
        fi
        NAME=$(escape_sql "$2")
        NEW_STATUS=$(escape_sql "$3")

        sqlite3 "$DB_PATH" "UPDATE projects SET status='$NEW_STATUS', updated=CURRENT_TIMESTAMP WHERE name='$NAME';"
        echo "Status updated: $NAME -> $NEW_STATUS"
        ;;
    work)
        if [ -z "$2" ]; then
            echo "Error: work <name>"
            usage
            exit 1
        fi
        NAME=$(escape_sql "$2")

        sqlite3 "$DB_PATH" "UPDATE projects SET last_worked=CURRENT_TIMESTAMP, updated=CURRENT_TIMESTAMP WHERE name='$NAME';"
        echo "Marked as worked on: $NAME ($(date '+%Y-%m-%d %H:%M:%S'))"
        ;;
    list)
        if [ -n "$2" ]; then
            STATUS=$(escape_sql "$2")
            sqlite3 -header "$DB_PATH" "SELECT name, status, priority, datetime(last_worked) as last_worked, datetime(created) as created FROM projects WHERE status='$STATUS' ORDER BY priority DESC, last_worked DESC;"
        else
            sqlite3 -header "$DB_PATH" "SELECT name, status, priority, datetime(last_worked) as last_worked, datetime(created) as created FROM projects ORDER BY priority DESC, last_worked DESC;"
        fi
        ;;
    active)
        sqlite3 -header "$DB_PATH" "SELECT name, priority, datetime(last_worked) as last_worked FROM projects WHERE status='active' ORDER BY priority DESC, last_worked DESC;"
        ;;
    perpetual)
        sqlite3 -header "$DB_PATH" "SELECT name, priority, description FROM projects WHERE status='perpetual' ORDER BY priority DESC;"
        ;;
    next)
        # Show next project to work on: first active (if available), then perpetual
        # Auto-selects highest priority task that hasn't been worked on in >1 hour
        sqlite3 -header "$DB_PATH" "
        SELECT name, priority, description
        FROM projects
        WHERE status IN ('active', 'perpetual')
        AND (last_worked IS NULL OR datetime(last_worked) < datetime('now', '-1 hour'))
        ORDER BY
            CASE WHEN status='perpetual' THEN 1 ELSE 0 END,  -- Prefer active over perpetual
            priority DESC,
            last_worked ASC NULLS FIRST
        LIMIT 1;
        "
        ;;
    *)
        usage
        exit 1
        ;;
esac
