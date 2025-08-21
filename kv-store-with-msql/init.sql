-- Initialize the kvstore database with the store table
USE kvstore;

CREATE TABLE store (
    `key` VARCHAR(255) PRIMARY KEY,
    `value` TEXT NOT NULL,
    expires_at DATETIME NULL
);

-- Create an index on expires_at for efficient cleanup queries
CREATE INDEX idx_expires_at ON store(expires_at);