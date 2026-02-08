#!/bin/bash
# State Management CLI for SQLite

DB_PATH="${DB_PATH:-/home/molt/.openclaw/workspace/data/agent.db}"

usage() {
    echo "Usage: $0 <command> [args]"
    echo ""
    echo "Commands:"
    echo "  get <key>              Get state value by key"
    echo "  set <key> <value>      Set state value (supports JSON)"
    echo "  delete <key>          Delete state value by key"
    echo "  list [pattern]        List all state values or filter by pattern"
    echo ""
    echo "Examples:"
    echo "  $0 get heartbeat.lastChecks.moltbook_aggregator"
    echo "  $0 set lastChecks.database_backup_check \$(date +%s)000"
    echo "  $0 list heartbeat"
}

case "$1" in
    get)
        if [ -z "$2" ]; then
            echo "Error: get requires a key"
            usage
            exit 1
        fi
        sqlite3 "$DB_PATH" "SELECT value FROM state WHERE key = '$2';"
        ;;
    set)
        if [ -z "$2" ] || [ -z "$3" ]; then
            echo "Error: set requires a key and a value"
            usage
            exit 1
        fi
        sqlite3 "$DB_PATH" "INSERT OR REPLACE INTO state (key, value) VALUES ('$2', '$3');"
        echo "State updated: $2 = $3"
        ;;
    delete)
        if [ -z "$2" ]; then
            echo "Error: delete requires a key"
            usage
            exit 1
        fi
        sqlite3 "$DB_PATH" "DELETE FROM state WHERE key = '$2';"
        echo "State deleted: $2"
        ;;
    list)
        pattern="${2:-}"
        sqlite3 -header "$DB_PATH" "SELECT key, substr(value, 1, 80) as value FROM state WHERE key LIKE '%$pattern%' ORDER BY key;"
        ;;
    *)
        usage
        exit 1
        ;;
esac
