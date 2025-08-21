from confluent_kafka import Producer
import socket

conf = {
    'bootstrap.servers': 'localhost:9092',
    'client.id': socket.gethostname(),
}

producer = Producer(conf)

def delivery_report(err, msg):
    if err is not None:
        print(f'Message delivery failed: {err}')
    else:
        print(f'Message delivered to {msg.topic()} [{msg.partition()}] at offset {msg.offset()}')

topic_name = 'test-topic'

for i in range(10):
    key = f'key-{i}'.encode('utf-8')
    value = f'Hello, Kafka! {i}'.encode('utf-8')

    print(f'Sending message {i} to topic {topic_name}')

    producer.produce(topic_name, key=key, value=value, callback=delivery_report)
    producer.flush()

print('Messages sent successfully')