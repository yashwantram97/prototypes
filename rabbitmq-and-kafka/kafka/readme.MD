# Kafka Setup with Docker Compose

This directory contains a complete Kafka setup using Docker Compose with KRaft mode (no Zookeeper required) and a web-based UI for easy management.

## 🚀 Quick Start

### Prerequisites
- Docker and Docker Compose installed
- Available ports: 9092, 9093, 8080

### Setup Instructions

1. **Start the Kafka cluster:**
   ```bash
   docker-compose up -d
   ```

2. **Verify services are running:**
   ```bash
   docker-compose ps
   ```

3. **Access Kafka UI:**
   Open your browser and navigate to: http://localhost:8080

4. **View logs (optional):**
   ```bash
   # Check broker logs
   docker-compose logs broker
   
   # Check topic creation logs
   docker-compose logs init-kafka
   
   # Check UI logs
   docker-compose logs kafka-ui
   ```

### Stop Services
```bash
docker-compose down
```

## 📦 What's Included

### Services

1. **Kafka Broker** (`broker`)
   - Image: `confluentinc/cp-kafka:7.4.0`
   - Ports: 9092 (client), 9093 (controller)
   - Mode: KRaft (Kafka Raft) - no Zookeeper needed
   - Health check enabled

2. **Topic Initializer** (`init-kafka`)
   - Automatically creates a `test-topic` on startup
   - Runs once and exits after topic creation

3. **Kafka UI** (`kafka-ui`)
   - Image: `provectuslabs/kafka-ui:latest`
   - Port: 8080
   - Web-based management interface

### Default Configuration

- **Cluster ID**: `4L6g3nShT-eMCtK--X86sw`
- **Replication Factor**: 1 (single broker setup)
- **Default Topic**: `test-topic` (1 partition, 1 replica)

## 🔧 Customization

### Adding More Topics

You can modify the `init-kafka` service command in `docker-compose.yml` to create additional topics:

```yaml
command: |
  "
  # Wait for Kafka to be ready
  kafka-topics --bootstrap-server broker:19092 --list

  echo -e 'Creating kafka topics...'
  kafka-topics --bootstrap-server broker:19092 --create --topic test-topic --partitions 1 --replication-factor 1
  kafka-topics --bootstrap-server broker:19092 --create --topic my-new-topic --partitions 3 --replication-factor 1

  echo -e 'Successfully created kafka topics'
  kafka-topics --bootstrap-server broker:19092 --list
  "
```

### Scaling Brokers

For production use, you can add more brokers by:
1. Adding more broker services in docker-compose.yml
2. Updating replication factors
3. Adjusting partition counts

## 🛡️ Kafka Guarantees

Kafka provides several important guarantees that make it suitable for mission-critical applications:

### 1. **Ordering Guarantees**
- **Within a Partition**: Messages are strictly ordered within each partition
- **Across Partitions**: No ordering guarantee across different partitions
- **Best Practice**: Use partition keys to ensure related messages go to the same partition

### 2. **Durability Guarantees**
- **Configurable Persistence**: Messages are written to disk before acknowledgment
- **Replication**: Data is replicated across multiple brokers (configurable)
- **Retention**: Messages persist for a configurable time period (default: 7 days)
- **Log Compaction**: Option to keep only the latest value for each key

### 3. **Delivery Guarantees**

#### At-Least-Once Delivery
- **Default behavior** with proper configuration
- Messages are delivered one or more times
- Possible duplicates, but no message loss
- **Producer Config**: `acks=all`, `retries > 0`

#### At-Most-Once Delivery
- Messages are delivered zero or one time
- No duplicates, but possible message loss
- **Producer Config**: `acks=0` or `acks=1`, `retries=0`

#### Exactly-Once Semantics (EOS)
- Messages are delivered exactly once
- **Producer Config**: `enable.idempotence=true`, `acks=all`
- **Consumer Config**: Read committed transactions only
- **Use Case**: Financial transactions, critical data processing

### 4. **Availability Guarantees**
- **Partition Tolerance**: Continues operating during network partitions
- **Leader Election**: Automatic failover when brokers fail
- **Configurable Consistency**: Trade-off between consistency and availability

### 5. **Performance Guarantees**
- **High Throughput**: Millions of messages per second
- **Low Latency**: Sub-millisecond latency possible
- **Horizontal Scaling**: Add brokers and partitions to scale

### 6. **Consumer Guarantees**
- **Offset Management**: Consumers track their position in the log
- **Consumer Groups**: Load balancing and fault tolerance
- **Replay Capability**: Consumers can re-read messages from any offset

## 🔍 Configuration Details

### Key Environment Variables

```yaml
# Broker Configuration
KAFKA_BROKER_ID: Unique identifier for this broker
KAFKA_LISTENERS: Network interfaces to bind to
KAFKA_ADVERTISED_LISTENERS: How clients should connect
KAFKA_PROCESS_ROLES: KRaft roles (broker, controller, or both)
KAFKA_CONTROLLER_QUORUM_VOTERS: Controller election participants
CLUSTER_ID: Unique cluster identifier

# Replication Settings
KAFKA_OFFSETS_TOPIC_REPLICATION_FACTOR: Internal topic replication
KAFKA_TRANSACTION_STATE_LOG_REPLICATION_FACTOR: Transaction log replication
```

### Security Considerations

For production deployment, consider:
- **Authentication**: SASL, SSL/TLS
- **Authorization**: ACLs (Access Control Lists)
- **Encryption**: In-transit and at-rest encryption
- **Network Security**: VPCs, firewalls, network segmentation

## 🐛 Troubleshooting

### Common Issues

1. **Port Conflicts**: Ensure ports 9092, 9093, 8080 are available
2. **Memory Issues**: Increase Docker memory allocation if needed
3. **Apple Silicon Macs**: This setup uses Confluent images for better ARM64 compatibility

### Useful Commands

```bash
# List topics
docker exec -it broker kafka-topics --bootstrap-server localhost:9092 --list

# Produce messages
docker exec -it broker kafka-console-producer --bootstrap-server localhost:9092 --topic test-topic

# Consume messages
docker exec -it broker kafka-console-consumer --bootstrap-server localhost:9092 --topic test-topic --from-beginning

# Check consumer groups
docker exec -it broker kafka-consumer-groups --bootstrap-server localhost:9092 --list
```

## 📚 Further Reading

- [Apache Kafka Documentation](https://kafka.apache.org/documentation/)
- [Confluent Platform Documentation](https://docs.confluent.io/)
- [Kafka: The Definitive Guide](https://www.confluent.io/resources/kafka-the-definitive-guide/)
