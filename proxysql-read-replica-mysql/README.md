# ProxySQL with MySQL Read Replica Setup

This project demonstrates how to set up ProxySQL with MySQL writer-reader replication using Docker Compose.

## Problem Solved

The original setup was failing with the authentication error:
```
Authentication plugin 'caching_sha2_password' reported error: Authentication requires secure connection.
```

## Solution

The issue was fixed by:

1. **Using `mysql_native_password` authentication plugin** instead of the default `caching_sha2_password`
2. **Creating proper initialization scripts** to set up the replication user with correct authentication
3. **Automated setup scripts** for both MySQL replication and ProxySQL configuration

## Quick Start

### Option 1: Complete Setup (Recommended)
```bash
./setup-all.sh
```

### Option 2: Step-by-Step Setup
```bash
# Step 1: Setup MySQL replication
./01-setup-mysql-replication.sh

# Step 2: Configure ProxySQL
./02-setup-proxysql.sh
```

### Test the Setup
```bash
# Connect to ProxySQL
docker exec -it proxysql mysql -h127.0.0.1 -P6033 -uproxysql_user -pproxysql_pass

# Test read routing (should hit reader, server_id=2)
SELECT @@hostname, @@server_id;

# Test write routing (should hit writer, server_id=1)
USE test;
CREATE TABLE routing_test (id INT, operation VARCHAR(50), server_id INT);
INSERT INTO routing_test VALUES (1, 'write test', @@server_id);

# Verify data was written to writer and read from reader
SELECT * FROM routing_test;
```

## Container Details

- **db-writer** (port 3306): MySQL writer instance with server-id=1
- **db-reader** (port 3307): MySQL reader instance with server-id=2 (read-only)
- **proxysql** (ports 6032/6033): ProxySQL load balancer

## Manual Replication Setup

If you need to manually configure replication:

```sql
-- On reader container
docker exec -it db-reader mysql -uroot -preader

-- Configure replication
STOP SLAVE;
CHANGE MASTER TO
    MASTER_HOST='db-writer',
    MASTER_USER='replicator',
    MASTER_PASSWORD='replicator_password',
    MASTER_AUTO_POSITION=1,
    GET_MASTER_PUBLIC_KEY=1;
START SLAVE;

-- Check status
SHOW SLAVE STATUS\G
```

## ProxySQL Configuration

After replication is working, you'll need to configure ProxySQL to route reads and writes appropriately. Connect to ProxySQL admin interface:

```bash
docker exec -it proxysql mysql -h127.0.0.1 -P6032 -uadmin -padmin
```

## Troubleshooting

- **Check container logs:** `docker-compose logs [service-name]`
- **Check replication status:** `docker exec db-reader mysql -uroot -preader -e "SHOW SLAVE STATUS\G"`
- **Verify connectivity:** `docker exec db-reader mysql -h db-writer -u replicator -preplicator_password -e "SELECT 1"`

## Files

- `docker-compose.yml`: Container orchestration
- `init-writer.sql`: Writer database initialization (creates replication user and sample data)
- `init-reader.sql`: Reader database initialization (placeholder)
- `setup-replication.sh`: Script to configure replication after containers start
- `writer-conf/writer.conf`: Additional MySQL configuration for writer
