package main

import (
	"fmt"
	"math"
	"sync"
	"sync/atomic"
	"time"
)

var MAX_INT = 100000000
var totalPrimeNumbers int32 = 0
var CONCURRENT_THREADS = 10
var current_num int32 = 2

func checkPrime(x int) {
	if x&1 == 0 {
		return
	}
	for i := 3; i <= int(math.Sqrt(float64(x))); i++ {
		if x%i == 0 {
			return
		}
	}
	atomic.AddInt32(&totalPrimeNumbers, 1)
}

func doWork(currentThread int, wg *sync.WaitGroup) {
	start := time.Now()
	defer wg.Done()
	for {
		num := atomic.AddInt32(&current_num, 1)
		if num > int32(MAX_INT) {
			break
		}
		checkPrime(int(num))
	}
	elapsed := time.Since(start)
	fmt.Println("Time taken for thread", currentThread, ":", elapsed.Seconds())
}

func main() {
	wg := sync.WaitGroup{}
	wg.Add(CONCURRENT_THREADS)
	for i := 0; i < CONCURRENT_THREADS; i++ {
		go doWork(i, &wg)
	}
	wg.Wait()
	fmt.Println(totalPrimeNumbers)
}
