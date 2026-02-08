#!/bin/bash
# CLI for SQLite memory operations

DB_PATH="${DB_PATH:-/home/molt/.openclaw/workspace/data/agent.db}"

usage() {
    echo "Usage: $0 <command> [args]"
    echo ""
    echo "Commands:"
    echo "  init                        Initialize database"
    echo "  add <type> <key> <value> [context] [tags] [project]  Add memory"
    echo "  get <key>                   Get memory by key"
    echo "  query <type> [--limit N]    Query memories by type"
    echo "  project <project> [--limit N]  Query memories by project"
    echo "  search <term>               Search memories"
    echo "  trade <side> <symbol> <amount> <price> [notes]  Record trade"
    echo "  portfolio                  Show portfolio"
    echo "  trades [symbol]             Show trades"
    echo "  backup                      Backup database"
    echo ""
    echo "Types: episodic, semantic, procedural"
    echo "Projects: general, flow-thru, moltbook, crypto, wordpress, or any name"
}

escape_sql() {
    printf '%s' "$1" | sed "s/'/''/g"
}

case "$1" in
    init)
        chmod +x "$(dirname "$0")/init_db.sh"
        "$(dirname "$0")/init_db.sh"
        ;;
    add)
        if [ $# -lt 4 ]; then
            echo "Error: Not enough arguments"
            usage
            exit 1
        fi
        TYPE="$2"
        KEY=$(escape_sql "$3")
        VALUE=$(escape_sql "$4")
        CONTEXT=$(escape_sql "${5:-}")
        TAGS=$(escape_sql "${6:-}")
        PROJECT=$(escape_sql "${7:-}")
        
        sqlite3 "$DB_PATH" "INSERT INTO memory (type, 'key', value, context, tags, project) VALUES ('$TYPE', '$KEY', '$VALUE', '$CONTEXT', '$TAGS', '$PROJECT');"
        echo "Added memory: $TYPE:$3${PROJECT:+ (project: $PROJECT)}"
        ;;
    get)
        if [ -z "$2" ]; then
            echo "Error: Key required"
            usage
            exit 1
        fi
        KEY=$(escape_sql "$2")
        sqlite3 "$DB_PATH" "SELECT * FROM memory WHERE 'key'='$KEY' LIMIT 1;"
        ;;
    query)
        if [ -z "$2" ]; then
            echo "Error: Type required"
            usage
            exit 1
        fi
        TYPE="$2"
        LIMIT="${4:-50}"
        sqlite3 "$DB_PATH" "SELECT * FROM memory WHERE type='$TYPE' ORDER BY created DESC LIMIT $LIMIT;"
        ;;
    project)
        if [ -z "$2" ]; then
            echo "Error: Project required"
            usage
            exit 1
        fi
        PROJECT=$(escape_sql "$2")
        LIMIT="${4:-50}"
        sqlite3 "$DB_PATH" "SELECT * FROM memory WHERE project='$PROJECT' ORDER BY created DESC LIMIT $LIMIT;"
        ;;
    search)
        if [ -z "$2" ]; then
            echo "Error: Search term required"
            usage
            exit 1
        fi
        TERM=$(escape_sql "$2")
        sqlite3 "$DB_PATH" "SELECT * FROM memory WHERE value LIKE '%$TERM%' OR 'key' LIKE '%$TERM%' OR context LIKE '%$TERM%' ORDER BY created DESC LIMIT 20;"
        ;;
    trade)
        if [ $# -lt 6 ]; then
            echo "Error: trade <side> <symbol> <amount> <price> [notes]"
            usage
            exit 1
        fi
        SIDE=$(escape_sql "$2")
        SYMBOL=$(escape_sql "$3")
        AMOUNT="$4"
        PRICE="$5"
        NOTES=$(escape_sql "${6:-}")
        TOTAL=$(echo "$AMOUNT * $PRICE" | bc)
        
        sqlite3 "$DB_PATH" "INSERT INTO trades (symbol, side, amount, price, total, notes) VALUES ('$SYMBOL', '$SIDE', $AMOUNT, $PRICE, $TOTAL, '$NOTES');"
        echo "Recorded trade: $SIDE $AMOUNT $SYMBOL at \$$PRICE"
        ;;
    portfolio)
        sqlite3 "$DB_PATH" "SELECT symbol, amount, avg_cost, pnl_pct, updated FROM portfolio ORDER BY symbol;"
        ;;
    trades)
        if [ -n "$2" ]; then
            SYMBOL=$(escape_sql "$2")
            sqlite3 "$DB_PATH" "SELECT * FROM trades WHERE symbol='$SYMBOL' ORDER BY timestamp DESC LIMIT 20;"
        else
            sqlite3 "$DB_PATH" "SELECT * FROM trades ORDER BY timestamp DESC LIMIT 20;"
        fi
        ;;
    backup)
        BACKUP_PATH="${2:-/home/molt/.openclaw/workspace/data/agent.db.backup}"
        cp "$DB_PATH" "$BACKUP_PATH"
        echo "Backup created: $BACKUP_PATH"
        ;;
    *)
        usage
        exit 1
        ;;
esac