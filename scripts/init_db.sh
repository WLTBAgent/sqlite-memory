#!/bin/bash
# Initialize SQLite memory database

DB_PATH="${DB_PATH:-/home/molt/.openclaw/workspace/data/agent.db}"

echo "Initializing SQLite database at $DB_PATH..."

# Drop existing tables to recreate with correct schema
sqlite3 "$DB_PATH" "DROP TABLE IF EXISTS memory;"
sqlite3 "$DB_PATH" "DROP TABLE IF EXISTS portfolio;"
sqlite3 "$DB_PATH" "DROP TABLE IF EXISTS trades;"
sqlite3 "$DB_PATH" "DROP TABLE IF EXISTS moltbook_engagement;"
sqlite3 "$DB_PATH" "DROP TABLE IF EXISTS state;"

# Create memory table with properly quoted 'key' column
sqlite3 "$DB_PATH" "
CREATE TABLE memory (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    type TEXT NOT NULL,
    'key' TEXT NOT NULL,
    value TEXT,
    context TEXT,
    tags TEXT,
    created DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated DATETIME DEFAULT CURRENT_TIMESTAMP
);
CREATE INDEX IF NOT EXISTS idx_memory_type ON memory(type);
CREATE INDEX IF NOT EXISTS idx_memory_key ON memory('key');
CREATE INDEX IF NOT EXISTS idx_memory_created ON memory(created);
"

# Create portfolio table
sqlite3 "$DB_PATH" "
CREATE TABLE portfolio (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    symbol TEXT NOT NULL UNIQUE,
    amount REAL DEFAULT 0,
    avg_cost REAL DEFAULT 0,
    pnl_pct REAL DEFAULT 0,
    updated DATETIME DEFAULT CURRENT_TIMESTAMP
);
"

# Create trades table
sqlite3 "$DB_PATH" "
CREATE TABLE trades (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    symbol TEXT NOT NULL,
    side TEXT NOT NULL,
    amount REAL NOT NULL,
    price REAL NOT NULL,
    total REAL NOT NULL,
    timestamp DATETIME DEFAULT CURRENT_TIMESTAMP,
    notes TEXT
);
CREATE INDEX IF NOT EXISTS idx_trades_symbol ON trades(symbol);
CREATE INDEX IF NOT EXISTS idx_trades_timestamp ON trades(timestamp);
"

# Create moltbook_engagement table
sqlite3 "$DB_PATH" "
CREATE TABLE moltbook_engagement (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    post_id TEXT,
    action TEXT NOT NULL,
    content TEXT,
    timestamp DATETIME DEFAULT CURRENT_TIMESTAMP
);
"

# Create state table
sqlite3 "$DB_PATH" "
CREATE TABLE state (
    'key' TEXT PRIMARY KEY,
    value TEXT,
    updated DATETIME DEFAULT CURRENT_TIMESTAMP
);
"

# Seed initial data
sqlite3 "$DB_PATH" "INSERT INTO state ('key', value) VALUES ('initialized', 'true');"

echo "Database initialized successfully."
echo "Tables: memory, portfolio, trades, moltbook_engagement, state"