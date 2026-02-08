#!/bin/bash
# Task Generator - Scan code files for TODOs and create tasks

DB_PATH="${DB_PATH:-/home/molt/.openclaw/workspace/data/agent.db}"
WORKSPACE="${WORKSPACE:-/home/molt/.openclaw/workspace}"

usage() {
    echo "Usage: $0 [directory] [priority] [project]"
    echo ""
    echo "Scan code files for TODO comments and create tasks."
    echo ""
    echo "Arguments:"
    echo "  directory    Directory to scan (default: workspace)"
    echo "  priority     Default task priority (default: 8)"
    echo "  project      Default project for tasks (default: tools-maintenance)"
    echo ""
    echo "Examples:"
    echo "  $0 /home/molt/.openclaw/workspace/flow-thru-testing 8 flow-thru"
    echo "  $0  # Scan entire workspace"
}

escape_sql() {
    printf '%s' "$1" | sed "s/'/''/g"
}

# Parse arguments
SCAN_DIR="${1:-$WORKSPACE}"
DEFAULT_PRIORITY="${2:-8}"
DEFAULT_PROJECT="${3:-tools-maintenance}"

echo "🔍 Scanning $SCAN_DIR for TODOs..."

# Scan for TODO comments
found=0
created=0

# Process each TODO found
while IFS=: read -r file line_no content; do
    # Skip if no content after TODO
    if ! echo "$content" | grep -qi "TODO:\|FIXME:\|XXX:"; then
        continue
    fi

    found=$((found + 1))

    # Extract TODO text - everything after TODO/FIXME/XXX
    task_text=$(echo "$content" | sed -E 's/.*(TODO|FIXME|XXX):\s*//i' | xargs)

    if [ -z "$task_text" ]; then
        task_text="Complete TODO comment at line $line_no"
    fi

    # Determine project from file path
    project="$DEFAULT_PROJECT"
    if [[ "$file" == *"flow-thru"* ]]; then
        project="flow-thru"
    elif [[ "$file" == *"moltbook"* ]]; then
        project="moltbook"
    elif [[ "$file" == *"memory"* ]]; then
        project="memory-maintenance"
    fi

    # Build full task description
    full_task="TODO: $task_text ($file:$line_no)"

    # Check if task already exists
    existing=$(sqlite3 "$DB_PATH" "SELECT id FROM task_queue WHERE task LIKE '%$(escape_sql "$task_text")%' AND project='$project';")

    if [ -n "$existing" ]; then
        echo "⏭  Skipped (exists): $task_text"
    else
        # Add task to queue
        sqlite3 "$DB_PATH" "INSERT INTO task_queue (task, priority, project) VALUES ('$(escape_sql "$full_task")', $DEFAULT_PRIORITY, '$project');"
        created=$((created + 1))
        echo "✓ Created: $task_text ($project)"
    fi
done < <(grep -rn --color=never -iE "TODO:|FIXME:|XXX:" "$SCAN_DIR" 2>/dev/null | head -50)

echo ""
echo "📊 Summary:"
echo "  Found: $found TODOs"
echo "  Created: $created tasks"
echo "  Skipped: $((found - created)) (already in queue)"

if [ $created -gt 0 ]; then
    echo ""
    echo "💡 Run: skills/sqlite-memory/scripts/task.sh pending"
fi
