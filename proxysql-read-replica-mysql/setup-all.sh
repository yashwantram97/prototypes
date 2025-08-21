#!/bin/bash

echo "🚀 Complete ProxySQL + MySQL Replication Setup"
echo "=============================================="

./01-setup-mysql-replication.sh

if [ $? -eq 0 ]; then
    echo ""
    echo "⏳ Waiting 5 seconds before configuring ProxySQL..."
    sleep 5
    ./02-setup-proxysql.sh
else
    echo "❌ MySQL replication setup failed. Stopping."
    exit 1
fi
