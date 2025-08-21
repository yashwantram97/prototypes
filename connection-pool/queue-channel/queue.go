package QueueChannel

type Queue struct {
	queue chan interface{}
}

func CreateQueue(capacity int) *Queue {
	return &Queue{
		queue: make(chan interface{}, capacity),
	}
}

func (q *Queue) Put(item interface{}) {
	q.queue <- item
}

func (q *Queue) Get() interface{} {
	return <-q.queue
}
