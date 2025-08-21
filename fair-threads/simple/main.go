package main

import (
	"fmt"
	"math"
	"time"
)

var MAX_INT = 100000000
var totalPrimeNumbers = 0

func checkPrime(x int) {
	if x&1 == 0 {
		return
	}
	for i := 3; i <= int(math.Sqrt(float64(x))); i++ {
		if x%i == 0 {
			return
		}
	}
	totalPrimeNumbers++
}

func main() {
	start := time.Now()
	for i := 0; i < MAX_INT; i++ {
		checkPrime(i)
	}
	elapsed := time.Since(start)
	fmt.Println(totalPrimeNumbers)
	fmt.Println("Time taken:", elapsed.Seconds())
}
