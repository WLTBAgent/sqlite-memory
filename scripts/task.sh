#!/bin/bash
# CLI for task queue management

DB_PATH="${DB_PATH:-/home/molt/.openclaw/workspace/data/agent.db}"

usage() {
    echo "Usage: $0 <command> [args]"
    echo ""
    echo "Commands:"
    echo "  init                        Initialize task_queue table"
    echo "  add <task> <priority> [project]  Add task to queue"
    echo "  complete <id>              Mark task as completed"
    echo "  list [status]              List tasks or filter by status"
    echo "  next                       Get next task (highest priority, oldest)"
    echo "  pending                    Show pending tasks"
    echo "  completed                  Show completed tasks"
    echo "  cleanup [days]             Remove completed tasks older than N days (default: 30)"
    echo ""
    echo "Priority: 1-10 (higher = more important)"
    echo "Status: pending, completed, cancelled"
}

escape_sql() {
    printf '%s' "$1" | sed "s/'/''/g"
}

case "$1" in
    init)
        sqlite3 "$DB_PATH" "
        CREATE TABLE IF NOT EXISTS task_queue (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            task TEXT NOT NULL,
            priority INTEGER DEFAULT 5,
            project TEXT,
            status TEXT DEFAULT 'pending',
            created DATETIME DEFAULT CURRENT_TIMESTAMP,
            completed DATETIME
        );
        CREATE INDEX IF NOT EXISTS idx_task_queue_status ON task_queue(status);
        CREATE INDEX IF NOT EXISTS idx_task_queue_priority ON task_queue(priority);
        CREATE INDEX IF NOT EXISTS idx_task_queue_project ON task_queue(project);
        CREATE INDEX IF NOT EXISTS idx_task_queue_created ON task_queue(created);
        "
        echo "Task queue initialized"
        ;;
    add)
        if [ $# -lt 3 ]; then
            echo "Error: add <task> <priority> [project]"
            usage
            exit 1
        fi
        TASK=$(escape_sql "$2")
        PRIORITY="$3"
        PROJECT=$(escape_sql "${4:-}")

        if [ -n "$PROJECT" ]; then
            sqlite3 "$DB_PATH" "INSERT INTO task_queue (task, priority, project) VALUES ('$TASK', $PRIORITY, '$PROJECT');"
        else
            sqlite3 "$DB_PATH" "INSERT INTO task_queue (task, priority) VALUES ('$TASK', $PRIORITY);"
        fi

        echo "Task added: $TASK (priority $PRIORITY${PROJECT:+, project: $PROJECT})"
        ;;
    complete)
        if [ -z "$2" ]; then
            echo "Error: complete <id>"
            usage
            exit 1
        fi
        ID="$2"

        sqlite3 "$DB_PATH" "UPDATE task_queue SET status='completed', completed=CURRENT_TIMESTAMP WHERE id=$ID;"
        echo "Task $ID marked as completed"
        ;;
    list)
        if [ -n "$2" ]; then
            STATUS=$(escape_sql "$2")
            sqlite3 -header "$DB_PATH" "SELECT id, task, priority, project, status, datetime(created) as created FROM task_queue WHERE status='$STATUS' ORDER BY priority DESC, created ASC;"
        else
            sqlite3 -header "$DB_PATH" "SELECT id, task, priority, project, status, datetime(created) as created FROM task_queue ORDER BY status, priority DESC, created ASC;"
        fi
        ;;
    next)
        # Get next task: highest priority, oldest pending task
        sqlite3 -header "$DB_PATH" "
        SELECT id, task, priority, project
        FROM task_queue
        WHERE status='pending'
        ORDER BY priority DESC, created ASC
        LIMIT 1;
        "
        ;;
    pending)
        sqlite3 -header "$DB_PATH" "SELECT id, task, priority, project, datetime(created) as created FROM task_queue WHERE status='pending' ORDER BY priority DESC, created ASC;"
        ;;
    completed)
        DAYS="${2:-30}"
        sqlite3 -header "$DB_PATH" "SELECT id, task, priority, project, datetime(created) as created, datetime(completed) as completed FROM task_queue WHERE status='completed' AND datetime(completed) >= datetime('now', '-$DAYS days') ORDER BY completed DESC;"
        ;;
    cleanup)
        DAYS="${2:-30}"
        DELETED=$(sqlite3 "$DB_PATH" "DELETE FROM task_queue WHERE status='completed' AND datetime(completed) < datetime('now', '-$DAYS days'); SELECT changes();")
        echo "Deleted $DELETED completed tasks (older than $DAYS days)"
        ;;
    *)
        usage
        exit 1
        ;;
esac
