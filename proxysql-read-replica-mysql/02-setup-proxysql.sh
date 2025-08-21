#!/bin/bash

echo "🚀 Configuring ProxySQL..."
echo "========================="

# Colors for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${BLUE}⏳ Waiting for ProxySQL to be ready...${NC}"
until docker exec proxysql mysql -h127.0.0.1 -P6032 -uadmin -padmin -e "SELECT 1" > /dev/null 2>&1; do
    echo "  Waiting for ProxySQL admin interface..."
    sleep 2
done
echo -e "${GREEN}✅ ProxySQL admin interface ready${NC}"

echo -e "${BLUE}🗑️  Clearing existing configuration...${NC}"
docker exec proxysql mysql -h127.0.0.1 -P6032 -uadmin -padmin -e "
DELETE FROM mysql_servers;
DELETE FROM mysql_users;
DELETE FROM mysql_query_rules;
DELETE FROM mysql_replication_hostgroups;
"

echo -e "${BLUE}🏠 Step 1: Configuring hostgroups...${NC}"
docker exec proxysql mysql -h127.0.0.1 -P6032 -uadmin -padmin -e "
INSERT INTO mysql_replication_hostgroups (writer_hostgroup, reader_hostgroup, comment) 
VALUES (0, 1, 'Writer and Reader hostgroups');
SELECT writer_hostgroup, reader_hostgroup, comment FROM mysql_replication_hostgroups;
"

echo -e "${BLUE}🖥️  Step 2: Adding MySQL servers...${NC}"
docker exec proxysql mysql -h127.0.0.1 -P6032 -uadmin -padmin -e "
INSERT INTO mysql_servers (hostgroup_id, hostname, port, weight, comment) VALUES 
(0, 'db-writer', 3306, 1000, 'Writer server'),
(1, 'db-reader', 3306, 1000, 'Reader server');
SELECT hostgroup_id, hostname, port, weight, comment FROM mysql_servers;
"

echo -e "${BLUE}👤 Step 3: Adding ProxySQL user...${NC}"
docker exec proxysql mysql -h127.0.0.1 -P6032 -uadmin -padmin -e "
INSERT INTO mysql_users (username, password, default_hostgroup, comment) VALUES 
('proxysql_user', 'proxysql_pass', 0, 'Application user');
SELECT username, default_hostgroup, comment FROM mysql_users;
"

echo -e "${BLUE}🔍 Step 3b: Configuring monitoring credentials...${NC}"
docker exec proxysql mysql -h127.0.0.1 -P6032 -uadmin -padmin -e "
SET mysql-monitor_username='proxysql_user';
SET mysql-monitor_password='proxysql_pass';
"

echo -e "${BLUE}🔀 Step 4: Configuring query routing rules...${NC}"
docker exec proxysql mysql -h127.0.0.1 -P6032 -uadmin -padmin -e "
INSERT INTO mysql_query_rules (rule_id, active, match_pattern, destination_hostgroup, apply, comment) VALUES 
(1, 1, '^SELECT.*', 1, 1, 'Route SELECT queries to reader'),
(2, 1, '^INSERT|^UPDATE|^DELETE', 0, 1, 'Route write queries to writer'),
(3, 1, '^BEGIN|^START|^COMMIT|^ROLLBACK', 0, 1, 'Route transactions to writer'),
(4, 1, '^CREATE|^ALTER|^DROP', 0, 1, 'Route DDL queries to writer');
SELECT rule_id, match_pattern, destination_hostgroup, comment FROM mysql_query_rules ORDER BY rule_id;
"

echo -e "${BLUE}⚡ Step 5: Loading configuration to runtime...${NC}"
docker exec proxysql mysql -h127.0.0.1 -P6032 -uadmin -padmin -e "LOAD MYSQL SERVERS TO RUNTIME"
docker exec proxysql mysql -h127.0.0.1 -P6032 -uadmin -padmin -e "LOAD MYSQL USERS TO RUNTIME"
docker exec proxysql mysql -h127.0.0.1 -P6032 -uadmin -padmin -e "LOAD MYSQL QUERY RULES TO RUNTIME"
docker exec proxysql mysql -h127.0.0.1 -P6032 -uadmin -padmin -e "LOAD MYSQL VARIABLES TO RUNTIME"

echo -e "${BLUE}💾 Step 6: Saving configuration to disk...${NC}"
docker exec proxysql mysql -h127.0.0.1 -P6032 -uadmin -padmin -e "SAVE MYSQL SERVERS TO DISK"
docker exec proxysql mysql -h127.0.0.1 -P6032 -uadmin -padmin -e "SAVE MYSQL USERS TO DISK"
docker exec proxysql mysql -h127.0.0.1 -P6032 -uadmin -padmin -e "SAVE MYSQL QUERY RULES TO DISK"
docker exec proxysql mysql -h127.0.0.1 -P6032 -uadmin -padmin -e "SAVE MYSQL VARIABLES TO DISK"

echo -e "${BLUE}📊 Step 7: Verifying configuration...${NC}"
echo "Active servers:"
docker exec proxysql mysql -h127.0.0.1 -P6032 -uadmin -padmin -e "SELECT hostgroup_id, hostname, port, status, comment FROM mysql_servers ORDER BY hostgroup_id"

echo ""
echo "Connection pool status:"
docker exec proxysql mysql -h127.0.0.1 -P6032 -uadmin -padmin -e "SELECT hostgroup, srv_host, srv_port, status, ConnUsed, ConnFree FROM stats_mysql_connection_pool ORDER BY hostgroup"

echo ""
echo -e "${GREEN}🎉 ProxySQL Configuration Complete!${NC}"
echo "==================================="
echo ""
echo -e "${YELLOW}📋 Testing Instructions:${NC}"
echo ""
echo "1. Connect to ProxySQL:"
echo "   docker exec -it proxysql mysql -h127.0.0.1 -P6033 -uproxysql_user -pproxysql_pass"
echo ""
echo "2. Test read routing (should hit reader, server_id=2):"
echo "   SELECT @@hostname, @@server_id;"
echo ""
echo "3. Test write routing (should hit writer, server_id=1):"
echo "   USE test;"
echo "   CREATE TABLE IF NOT EXISTS proxy_test (id INT, operation VARCHAR(50), server_id INT);"
echo "   INSERT INTO proxy_test VALUES (1, 'write test', @@server_id);"
echo ""
echo "4. Verify routing worked:"
echo "   SELECT * FROM proxy_test;  -- Data inserted on writer, read from reader"
echo ""
echo "5. Monitor query routing:"
echo "   docker exec proxysql mysql -h127.0.0.1 -P6032 -uadmin -padmin -e \"SELECT hostgroup, digest_text, count_star FROM stats_mysql_query_digest ORDER BY count_star DESC LIMIT 10;\""
echo ""
echo -e "${GREEN}✅ Setup complete! Your read-write split is now active.${NC}"
