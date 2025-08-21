package main

import (
	"database/sql"
	"fmt"
	"log"
	"sync"

	_ "github.com/go-sql-driver/mysql"
)

var db *sql.DB
var wg sync.WaitGroup

func initDatabase() {
	var err error
	db, err = sql.Open("mysql", "user:password@tcp(localhost:3306)/flight_booking")
	if err != nil {
		log.Fatal(err)
	}

	// Test the connection
	err = db.Ping()
	if err != nil {
		log.Fatal("Failed to connect to database:", err)
	}

	log.Println("Successfully connected to database")
}

func bookSeat(passengerId int, tripId int) {
	defer wg.Done()
	tx, err := db.Begin()
	if err != nil {
		log.Printf("Passenger %d: Failed to begin transaction: %v", passengerId, err)
		return
	}

	// Find an available seat (where passenger_id IS NULL)
	var seatId int
	var seatName string

	// Race condition here
	// err = tx.QueryRow(`
	// 	SELECT id, seat_name
	// 	FROM SeatAllocation
	// 	WHERE trip_id = ? AND passenger_id IS NULL
	// 	ORDER BY id ASC
	// 	LIMIT 1
	// `, tripId).Scan(&seatId, &seatName)

	// Fix race condition by adding FOR UPDATE
	// err = tx.QueryRow(`
	// 	SELECT id, seat_name
	// 	FROM SeatAllocation
	// 	WHERE trip_id = ? AND passenger_id IS NULL
	// 	ORDER BY id ASC
	// 	LIMIT 1 FOR UPDATE
	// `, tripId).Scan(&seatId, &seatName)

	err = tx.QueryRow(`
		SELECT id, seat_name 
		FROM SeatAllocation 
		WHERE trip_id = ? AND passenger_id IS NULL 
		ORDER BY id ASC 
		LIMIT 1 FOR UPDATE SKIP LOCKED
	`, tripId).Scan(&seatId, &seatName)

	if err != nil {
		tx.Rollback()
		if err == sql.ErrNoRows {
			log.Printf("Passenger %d: No available seats", passengerId)
		} else {
			log.Printf("Passenger %d: Error finding seat: %v", passengerId, err)
		}
		return
	}

	// Book the seat by updating the passenger_id
	_, err = tx.Exec("UPDATE SeatAllocation SET passenger_id = ? WHERE id = ?", passengerId, seatId)
	if err != nil {
		tx.Rollback()
		log.Printf("Passenger %d: Error booking seat %s: %v", passengerId, seatName, err)
		return
	}

	err = tx.Commit()
	if err != nil {
		log.Printf("Passenger %d: Error committing transaction: %v", passengerId, err)
		return
	}

	log.Printf("Passenger %d successfully booked seat %s (ID: %d)", passengerId, seatName, seatId)
}

func printSeatStatus(tripId int) {
	rows, err := db.Query(`
		SELECT sa.id, sa.seat_name, 
		       COALESCE(sa.passenger_id, 0) as passenger_id,
		       COALESCE(p.name, 'Available') as passenger_name
		FROM SeatAllocation sa 
		LEFT JOIN Passengers p ON sa.passenger_id = p.id
		WHERE sa.trip_id = ? 
		ORDER BY sa.id ASC
	`, tripId)
	if err != nil {
		log.Fatal(err)
	}
	defer rows.Close()

	fmt.Println("\n=== Seat Allocation Status ===")
	bookedCount := 0
	totalCount := 0

	for rows.Next() {
		var seatId, passengerId int
		var seatName, passengerName string
		err = rows.Scan(&seatId, &seatName, &passengerId, &passengerName)
		if err != nil {
			log.Fatal(err)
		}

		totalCount++
		if passengerId > 0 {
			bookedCount++
			fmt.Printf("Seat %s : %s (%d)\n", seatName, passengerName, passengerId)
		} else {
			fmt.Printf("Seat %s (ID: %d): Available\n", seatName, seatId)
		}
	}

	fmt.Printf("\nSummary: %d/%d seats booked\n", bookedCount, totalCount)

	// Print visual seat map
	printSeatMap(tripId)
}

func printSeatMap(tripId int) {
	rows, err := db.Query(`
		SELECT sa.seat_name, sa.passenger_id IS NOT NULL as is_booked
		FROM SeatAllocation sa 
		WHERE sa.trip_id = ? 
		ORDER BY sa.id ASC
	`, tripId)
	if err != nil {
		log.Fatal(err)
	}
	defer rows.Close()

	fmt.Println("\n=== Visual Seat Map ===")
	fmt.Println("Legend: . = Available, X = Booked")
	fmt.Println()

	seatCount := 0
	for rows.Next() {
		var seatName string
		var isBooked bool
		err = rows.Scan(&seatName, &isBooked)
		if err != nil {
			log.Fatal(err)
		}

		// Print seat status
		if isBooked {
			fmt.Print("X ")
		} else {
			fmt.Print(". ")
		}

		seatCount++
		// New line after every 12 seats (one row)
		if seatCount%12 == 0 {
			fmt.Printf("  (Row %d)\n", seatCount/12)
		}
	}
	fmt.Println()
}

func getAvailablePassengerIds() []int {
	rows, err := db.Query("SELECT id FROM Passengers WHERE id NOT IN (SELECT passenger_id FROM SeatAllocation WHERE passenger_id IS NOT NULL)")
	if err != nil {
		log.Fatal(err)
	}
	defer rows.Close()

	passengerIds := []int{}
	for rows.Next() {
		var id int
		err = rows.Scan(&id)
		if err != nil {
			log.Fatal(err)
		}
		passengerIds = append(passengerIds, id)
	}
	return passengerIds
}

func main() {
	initDatabase()
	passengerIds := getAvailablePassengerIds()
	wg.Add(len(passengerIds))
	for _, passengerId := range passengerIds {
		go bookSeat(passengerId, 1)
	}
	wg.Wait()

	printSeatStatus(1)
}
