-- This script will be executed when the container starts
-- But we need to wait for the writer to be fully ready before setting up replication
-- The actual replication setup should be done manually or via a startup script

-- Create ProxySQL user for application connections (needed on reader for read queries)
CREATE USER IF NOT EXISTS 'proxysql_user'@'%' IDENTIFIED WITH mysql_native_password BY 'proxysql_pass';
GRANT SELECT ON test.* TO 'proxysql_user'@'%';
FLUSH PRIVILEGES;
