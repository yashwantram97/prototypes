# KV Store with MySQL Sharding

A high-performance key-value store built with Go (Gin framework) and MySQL, featuring database sharding across two MySQL instances for improved scalability and performance.

## Project Overview

This project implements a RESTful key-value store with the following features:

- **Sharded MySQL Database**: Data is distributed across two MySQL instances (shard1 and shard2)
- **TTL Support**: Keys can have expiration times with automatic cleanup
- **RESTful API**: Full CRUD operations via HTTP endpoints
- **Automatic Cleanup**: Cron job removes expired keys every minute
- **Docker Containerized**: Easy deployment with docker-compose
- **Health Monitoring**: Built-in health checks for database services

## Architecture

The application uses two MySQL database shards:
- **Shard 1**: Accessible on port 3306
- **Shard 2**: Accessible on port 3307

Each shard contains the same table structure but different data sets, allowing for horizontal scaling.

## Database Schema

The `store` table structure in each shard:

| Column     | Type         | Constraint   | Description |
|------------|-------------|--------------|-------------|
| key        | VARCHAR(255) | PRIMARY KEY  | Unique identifier |
| value      | TEXT        | NOT NULL     | Stored value |
| expires_at | DATETIME    | NULL         | Expiration timestamp (UTC) |

## API Endpoints

All endpoints are prefixed with `/api/v1`:

| Method | Endpoint | Description | Request Body |
|--------|----------|-------------|--------------|
| GET    | `/store` | Retrieve a key-value pair | `{"key": "string"}` |
| POST   | `/store` | Add a new key-value pair | `{"key": "string", "value": "string", "ttl": int64}` |
| PUT    | `/store` | Update an existing key-value pair | `{"key": "string", "value": "string", "ttl": int64}` |
| DELETE | `/store` | Delete a key-value pair | `{"key": "string"}` |
| GET    | `/`      | Health check | - |

### Request/Response Examples

**Add a key-value pair:**
```bash
curl -X POST http://localhost:8080/api/v1/store \
  -H "Content-Type: application/json" \
  -d '{"key": "user:123", "value": "john_doe", "ttl": 3600}'
```

**Retrieve a value:**
```bash
curl -X GET http://localhost:8080/api/v1/store \
  -H "Content-Type: application/json" \
  -d '{"key": "user:123"}'
```

## Getting Started

### Prerequisites

- Docker and Docker Compose
- Go 1.24.4+ (if running locally without Docker)

### Quick Start

1. **Clone and navigate to the project:**
   ```bash
   cd kv-store-with-msql
   ```

2. **Start the MySQL shards:**
   ```bash
   docker-compose up -d
   ```

3. **Wait for databases to initialize** (check health status):
   ```bash
   docker-compose ps
   ```

4. **Run the Go application:**
   ```bash
   go mod tidy
   go run main.go
   ```

   The API will be available at `http://localhost:8080`

### Environment Variables

The application supports the following environment variables:

| Variable       | Default     | Description |
|----------------|-------------|-------------|
| DB_USERNAME    | root        | Database username |
| DB_PASSWORD    | password    | Database password |
| DB_HOST        | localhost   | Database host |
| DB_PORT_SHARD1 | 3306        | Port for shard 1 |
| DB_PORT_SHARD2 | 3307        | Port for shard 2 |
| DB_NAME        | kvstore     | Database name |

Create a `.env` file to override defaults:
```bash
DB_USERNAME=root
DB_PASSWORD=rootpassword
DB_HOST=localhost
DB_PORT_SHARD1=3306
DB_PORT_SHARD2=3307
DB_NAME=kvstore
```

## Database Management

### Connect to MySQL Shards

**Shard 1 (port 3306):**
```bash
docker exec -it kv_store_mysql_shard1 mysql -u kvuser -p kvstore
```

**Shard 2 (port 3307):**
```bash
docker exec -it kv_store_mysql_shard2 mysql -u kvuser -p kvstore
```

Password: `kvpassword`

### Database Credentials

- **Root Password**: rootpassword
- **Database Name**: kvstore
- **Username**: kvuser
- **Password**: kvpassword

## Features in Detail

### TTL (Time To Live)
- Default TTL: 300 seconds (5 minutes) if not specified
- Expired keys are automatically cleaned up every minute
- Keys with `expires_at` set to NULL are considered deleted

### Sharding Strategy
The application is prepared for sharding but currently uses a simple key-based routing strategy. The `getDB()` function determines which shard to use based on the key.

### Automatic Cleanup
A cron job runs every minute to remove expired entries:
- Deletes keys where `expires_at < UTC_TIMESTAMP()`
- Processes in batches for performance
- Logs cleanup operations

## Development

### Dependencies

Key Go dependencies (see `go.mod`):
- `github.com/gin-gonic/gin` - HTTP web framework
- `gorm.io/gorm` - ORM library
- `gorm.io/driver/mysql` - MySQL driver
- `github.com/robfig/cron/v3` - Cron scheduler
- `github.com/joho/godotenv` - Environment variable loader

### Building

```bash
go build -o kv-store main.go
./kv-store
```

## Stopping the Services

**Stop all services:**
```bash
docker-compose down
```

**Remove all data (destructive):**
```bash
docker-compose down -v
```

## Monitoring and Health

- Application health check: `GET http://localhost:8080/`
- MySQL health checks are built into the docker-compose configuration
- Check service status: `docker-compose ps`

## Notes

- The application uses UTC timestamps for all time operations
- MySQL is configured with native password authentication
- Data persistence is handled through Docker volumes
- The cleanup process runs with a batch size of 2 to prevent performance issues

## Future Enhancements

- Add metrics and monitoring endpoints
- Implement connection pooling optimization
- Add configuration for cleanup batch sizes and intervals