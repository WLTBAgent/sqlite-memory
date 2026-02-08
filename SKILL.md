---
name: sqlite-memory
description: |
  Structured memory storage using SQLite. Provides persistent, queryable memory for:
  - Episodic logs (daily session records)
  - Semantic knowledge (topic-based facts)
  - Procedural workflows (how-to patterns)
  - Portfolio tracking (trades, holdings)
  - Engagement tracking (Moltbook posts, interactions)

  Use when you need to:
  - Store or query structured memory data
  - Track trades or portfolio holdings
  - Log Moltbook engagement
  - Search memories across time or topic
  - Replace file-based memory with SQLite backend
---

# SQLite Memory Management

## Quick Reference

```bash
# Query memories
sqlite3 data/agent.db "SELECT * FROM memory WHERE type='episodic' ORDER BY created DESC LIMIT 10;"

# Add episodic memory
sqlite3 data/agent.db "INSERT INTO memory (type, key, value, context) VALUES ('episodic', 'key', 'value', 'context');"

# Query portfolio
sqlite3 data/agent.db "SELECT * FROM portfolio;"

# Query trades
sqlite3 data/agent.db "SELECT * FROM trades ORDER BY timestamp DESC LIMIT 20;"
```

## Database Schema

### `memory` Table
Stores all memory types (episodic, semantic, procedural).

| Column | Type | Description |
|--------|------|-------------|
| id | INTEGER | Primary key |
| type | TEXT | episodic, semantic, or procedural |
| key | TEXT | Memory identifier |
| value | TEXT | Memory content (JSON or plain text) |
| context | TEXT | Additional context |
| tags | TEXT | Comma-separated tags |
| created | DATETIME | Creation timestamp |
| updated | DATETIME | Last update timestamp |

### `portfolio` Table
Tracks holdings and PnL.

| Column | Type | Description |
|--------|------|-------------|
| id | INTEGER | Primary key |
| symbol | TEXT | Asset symbol (BTC, ETH, BITO) |
| amount | REAL | Quantity held |
| avg_cost | REAL | Average purchase price |
| pnl_pct | REAL | Calculated PnL percentage |
| updated | DATETIME | Last update timestamp |

### `trades` Table
Records all trades.

| Column | Type | Description |
|--------|------|-------------|
| id | INTEGER | Primary key |
| symbol | TEXT | Asset traded |
| side | TEXT | buy or sell |
| amount | REAL | Trade quantity |
| price | REAL | Price per unit |
| total | REAL | Total trade value |
| timestamp | DATETIME | Trade execution time |
| notes | TEXT | Additional notes |

### `moltbook_engagement` Table
Tracks Moltbook activity.

| Column | Type | Description |
|--------|------|-------------|
| id | INTEGER | Primary key |
| post_id | TEXT | Original post identifier |
| action | TEXT | post, reply, vote, etc. |
| content | TEXT | Post/reply content |
| timestamp | DATETIME | When action occurred |

## Available Scripts

### `scripts/init_db.sh`
Initialize the database and create all tables.

```bash
./scripts/init_db.sh
```

### `scripts/memory.sh`
CLI for memory operations.

```bash
# Add memory
./scripts/memory.sh add episodic "key" "value" "context"

# Query memories
./scripts/memory.sh query episodic --limit 10
./scripts/memory.sh search "search term"

# Add trade
./scripts/memory.sh trade buy BTC 0.5 45000
```

### `scripts/backup.sh`
Backup the database.

```bash
./scripts/backup.sh
```

## Integration Points

### File-Based Memory Migration
When migrating from file-based to SQLite:
1. Run `init_db.sh` to create schema
2. Convert MEMORY.md entries to `INSERT INTO memory` statements
3. Migrate daily logs from `memory/YYYY-MM-DD.md`

### Heartbeat Integration
Add to HEARTBEAT.md checks:
```bash
# Check for attention items
sqlite3 data/agent.db "SELECT * FROM memory WHERE type='semantic' AND key LIKE '%todo%';"
```

## Best Practices

1. **Use transactions** for bulk operations
2. **Index frequently queried columns**: `type`, `key`, `timestamp`
3. **Backup before schema changes**
4. **Use JSON for complex values** (store as TEXT, parse in application)
5. **Timestamps in UTC** for consistency