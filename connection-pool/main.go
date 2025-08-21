package main

import (
	"database/sql"
	"fmt"
	"log"
	"sync"

	QueueChannel "connection-pool/queue-channel"

	_ "github.com/go-sql-driver/mysql"
)

func withConnectionPool() {
	dsn := "user:password@tcp(localhost:3306)/testdb?parseTime=true"

	wg := &sync.WaitGroup{}
	threads := 10000
	wg.Add(threads)

	numOfConnections := 100

	q := QueueChannel.CreateQueue(numOfConnections)
	for i := 0; i < numOfConnections; i++ {
		db, _ := sql.Open("mysql", dsn)
		q.Put(db)
	}

	for i := 0; i < threads; i++ {
		go func(i int) {
			db := q.Get().(*sql.DB)
			testConnection(db, i, wg)
			db.Close()
			db_new, _ := sql.Open("mysql", dsn)
			q.Put(db_new)
		}(i)
	}

	wg.Wait()
}

func withOutConnectionPool() {
	dsn := "user:password@tcp(localhost:3306)/testdb?parseTime=true"

	wg := &sync.WaitGroup{}
	threads := 10000
	wg.Add(threads)

	for i := 0; i < threads; i++ {
		db, err := sql.Open("mysql", dsn)
		if err != nil {
			log.Fatal("Error opening database:", err)
		}
		// Test the connection by running SELECT SLEEP(1)
		go func(i int) {
			testConnection(db, i, wg)
			db.Close()
		}(i)
	}

	wg.Wait()
}

func testConnection(db *sql.DB, i int, wg *sync.WaitGroup) {
	defer wg.Done()

	_, err := db.Exec("SELECT SLEEP(0.1)")
	if err != nil {
		log.Printf("Error running SELECT SLEEP(1): %v", err)
		return
	}
	fmt.Printf("Query %d completed\n", i)
}

func main() {
	withConnectionPool()
}
