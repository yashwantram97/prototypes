-- Initialize the writer database with replication user
CREATE USER IF NOT EXISTS 'replicator'@'%' IDENTIFIED WITH mysql_native_password BY 'replicator_password';
GRANT REPLICATION SLAVE ON *.* TO 'replicator'@'%';

-- Create ProxySQL user for application connections
CREATE USER IF NOT EXISTS 'proxysql_user'@'%' IDENTIFIED WITH mysql_native_password BY 'proxysql_pass';
GRANT ALL PRIVILEGES ON test.* TO 'proxysql_user'@'%';

FLUSH PRIVILEGES;