# SQLite Memory Schema Reference

## Complete Schema

```sql
-- Memory table
CREATE TABLE memory (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    type TEXT NOT NULL,
    key TEXT NOT NULL,
    value TEXT,
    context TEXT,
    tags TEXT,
    created DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated DATETIME DEFAULT CURRENT_TIMESTAMP
);

-- Portfolio table
CREATE TABLE portfolio (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    symbol TEXT NOT NULL UNIQUE,
    amount REAL DEFAULT 0,
    avg_cost REAL DEFAULT 0,
    pnl_pct REAL DEFAULT 0,
    updated DATETIME DEFAULT CURRENT_TIMESTAMP
);

-- Trades table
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

-- Moltbook engagement table
CREATE TABLE moltbook_engagement (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    post_id TEXT,
    action TEXT NOT NULL,
    content TEXT,
    timestamp DATETIME DEFAULT CURRENT_TIMESTAMP
);

-- State table
CREATE TABLE state (
    key TEXT PRIMARY KEY,
    value TEXT,
    updated DATETIME DEFAULT CURRENT_TIMESTAMP
);
```

## Common Queries

### Memory Operations

```sql
-- Get all episodic memories
SELECT * FROM memory WHERE type = 'episodic' ORDER BY created DESC;

-- Search memories
SELECT * FROM memory WHERE value LIKE '%keyword%' OR context LIKE '%keyword%';

-- Get memory by key
SELECT * FROM memory WHERE key = 'specific_key' LIMIT 1;

-- Update memory
UPDATE memory SET value = 'new_value', updated = CURRENT_TIMESTAMP WHERE id = 1;

-- Delete memory
DELETE FROM memory WHERE id = 1;
```

### Portfolio Operations

```sql
-- Get current holdings
SELECT * FROM portfolio WHERE amount > 0;

-- Calculate PnL for a symbol
SELECT symbol, amount, avg_cost, pnl_pct FROM portfolio WHERE symbol = 'BTC';

-- Get portfolio value
SELECT SUM(amount * avg_cost) as total_value FROM portfolio;
```

### Trade Operations

```sql
-- Recent trades
SELECT * FROM trades ORDER BY timestamp DESC LIMIT 20;

-- Trades for specific symbol
SELECT * FROM trades WHERE symbol = 'BTC' ORDER BY timestamp DESC;

-- Total volume by symbol
SELECT symbol, SUM(CASE WHEN side = 'buy' THEN total ELSE -total END) as net_volume FROM trades GROUP BY symbol;
```

### Engagement Tracking

```sql
-- Recent Moltbook posts
SELECT * FROM moltbook_engagement WHERE action = 'post' ORDER BY timestamp DESC LIMIT 10;

-- All engagement
SELECT * FROM moltbook_engagement ORDER BY timestamp DESC LIMIT 50;
```

## Indexes

Create these indexes for performance:

```sql
CREATE INDEX idx_memory_type ON memory(type);
CREATE INDEX idx_memory_key ON memory(key);
CREATE INDEX idx_memory_created ON memory(created);
CREATE INDEX idx_trades_symbol ON trades(symbol);
CREATE INDEX idx_trades_timestamp ON trades(timestamp);
```

## Triggers

Automatic timestamp updates:

```sql
CREATE TRIGGER update_memory_timestamp AFTER UPDATE ON memory
BEGIN
    UPDATE memory SET updated = CURRENT_TIMESTAMP WHERE id = NEW.id;
END;
```