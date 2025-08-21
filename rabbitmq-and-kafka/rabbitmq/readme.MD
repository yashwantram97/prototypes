# RabbitMQ Producer-Consumer Example

This example demonstrates a basic RabbitMQ producer-consumer pattern with message acknowledgments.

## Prerequisites

- Docker installed on your system
- Python 3.x installed

## Setup Instructions

### 1. Start RabbitMQ Server

Run the following command to start a RabbitMQ server with management interface:

```bash
docker run -d --name my-rabbitmq -p 5672:5672 -p 15672:15672 rabbitmq:3-management
```

- Port `5672`: AMQP protocol port for client connections
- Port `15672`: Management web interface (accessible at http://localhost:15672)
- Default credentials: username `guest`, password `guest`

### 2. Install Dependencies

```bash
pip3 install -r requirements.txt
```

### 3. Run the Example

**Start the consumer first (in one terminal):**
```bash
python3 consumer.py
```

**Send messages with the producer (in another terminal):**
```bash
python3 producer.py
```

## How It Works

- **Producer**: Sends a "Hello, World!" message to the 'hello' queue
- **Consumer**: Listens for messages, processes them with a simulated delay, and acknowledges receipt

## Message Guarantees

This implementation provides the following guarantees:

### 1. **Message Durability**
- Messages are stored in memory by default (not persistent across RabbitMQ restarts)
- Queue declarations ensure the queue exists before sending/receiving

### 2. **At-Least-Once Delivery**
- `auto_ack=False` ensures messages aren't automatically acknowledged
- Manual acknowledgment (`ch.basic_ack()`) confirms message processing
- If consumer crashes before acknowledgment, message returns to queue

### 3. **Message Ordering**
- FIFO (First-In-First-Out) ordering within a single queue
- Messages are delivered in the order they were published

### 4. **Connection Reliability**
- `BlockingConnection` provides synchronous, reliable communication
- Automatic connection recovery on network issues (with proper configuration)

## Limitations

- **No persistence**: Messages lost if RabbitMQ server restarts (would need durable queues/messages)
- **Single consumer**: No load balancing across multiple consumers in this basic example
- **No dead letter handling**: Failed messages aren't redirected to error queues

## Management Interface

Access the RabbitMQ management interface at http://localhost:15672 to:
- Monitor queues and exchanges
- View message statistics
- Manage connections and channels