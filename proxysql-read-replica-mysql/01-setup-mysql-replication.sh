#!/bin/bash

echo "🚀 Setting up MySQL Replication..."
echo "=================================="

# Colors for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}📦 Starting Docker containers...${NC}"
docker-compose up -d --build --force-recreate

echo -e "${BLUE}⏳ Waiting for databases to be ready...${NC}"
# Wait for writer database
until docker exec db-writer mysql -uroot -pwriter -e "SELECT 1" > /dev/null 2>&1; do
    echo "  Waiting for writer database..."
    sleep 2
done
echo -e "${GREEN}✅ Writer database ready${NC}"

# Wait for reader database
until docker exec db-reader mysql -uroot -preader -e "SELECT 1" > /dev/null 2>&1; do
    echo "  Waiting for reader database..."
    sleep 2
done
echo -e "${GREEN}✅ Reader database ready${NC}"

echo -e "${BLUE}👤 Creating replication user on both servers...${NC}"
# Create replication user on writer
docker exec db-writer mysql -uroot -pwriter -e "
CREATE USER IF NOT EXISTS 'replicator'@'%' IDENTIFIED WITH mysql_native_password BY 'replicator_password';
GRANT REPLICATION SLAVE ON *.* TO 'replicator'@'%';
FLUSH PRIVILEGES;
"

# Create ProxySQL user on both servers
docker exec db-writer mysql -uroot -pwriter -e "
CREATE USER IF NOT EXISTS 'proxysql_user'@'%' IDENTIFIED BY 'proxysql_pass';
GRANT ALL PRIVILEGES ON *.* TO 'proxysql_user'@'%';
FLUSH PRIVILEGES;
"

docker exec db-reader mysql -uroot -preader -e "
CREATE USER IF NOT EXISTS 'proxysql_user'@'%' IDENTIFIED BY 'proxysql_pass';
GRANT ALL PRIVILEGES ON *.* TO 'proxysql_user'@'%';
FLUSH PRIVILEGES;
"

echo -e "${BLUE}🔗 Configuring replication on reader...${NC}"
# Configure replication on reader
docker exec db-reader mysql -uroot -preader -e "
STOP SLAVE;
RESET SLAVE ALL;
CHANGE MASTER TO
    MASTER_HOST='db-writer',
    MASTER_USER='replicator',
    MASTER_PASSWORD='replicator_password',
    MASTER_AUTO_POSITION=1,
    GET_MASTER_PUBLIC_KEY=1;
START SLAVE;
"

echo -e "${BLUE}📊 Checking replication status...${NC}"
echo "Writer status:"
docker exec db-writer mysql -uroot -pwriter -e "SHOW MASTER STATUS\G"

echo ""
echo "Reader status:"
docker exec db-reader mysql -uroot -preader -e "SHOW SLAVE STATUS\G" | grep -E "(Slave_IO_Running|Slave_SQL_Running|Master_Host|Last_Error)"

echo ""
echo -e "${GREEN}🎉 MySQL Replication Setup Complete!${NC}"
echo "=================================="
echo ""
echo "📋 Quick Test:"
echo "1. Insert data on writer:"
echo "   docker exec db-writer mysql -uroot -pwriter test -e \"CREATE TABLE test_repl (id INT, data VARCHAR(50)); INSERT INTO test_repl VALUES (1, 'replication test');\""
echo ""
echo "2. Check data on reader:"
echo "   docker exec db-reader mysql -uroot -preader test -e \"SELECT * FROM test_repl;\""
echo ""
echo "✅ Ready for ProxySQL configuration! Run: ./02-setup-proxysql.sh"
