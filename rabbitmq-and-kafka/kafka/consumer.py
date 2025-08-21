from confluent_kafka import Consumer, KafkaError

conf = {
    'bootstrap.servers': 'localhost:9092',
    'group.id': 'my-consumer-group',
    'auto.offset.reset': 'earliest',
    'enable.auto.commit': False,
}

consumer = Consumer(conf)

consumer.subscribe(['test-topic'])

try:
    while True:
        msg = consumer.poll(timeout=1.0)

        if msg is None:
            continue

        if msg.error():
            if msg.error().code() == KafkaError._PARTITION_EOF:
                print(f'No more messages at offset {msg.offset()}')
            else:
                print(f'Error: {msg.error()}')
        else:
            print(f'Received message: {msg.value().decode("utf-8")} from topic {msg.topic()} at offset {msg.offset()} with key {msg.key().decode("utf-8")}')
            consumer.commit(asynchronous=True)
except KeyboardInterrupt:
    pass
finally:
    consumer.close()