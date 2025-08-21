package main

import (
	"log"
	"net/http"
	"os"
	"time"

	"github.com/gin-gonic/gin"
	"github.com/joho/godotenv"
	"github.com/robfig/cron/v3"
	"gorm.io/driver/mysql"
	"gorm.io/gorm"
)

var db_shard1 *gorm.DB
var db_shard2 *gorm.DB
var cronScheduler *cron.Cron

type Store struct {
	Key       string     `gorm:"primaryKey;column:key" json:"key"`
	Value     string     `gorm:"not null;column:value" json:"value"`
	ExpiresAt *time.Time `gorm:"column:expires_at" json:"expires_at,omitempty"`
}

type AddAndUpdateStoreRequest struct {
	Key   string `json:"key"`
	Value string `json:"value"`
	TTL   int64  `json:"ttl"`
}

type DeleteStoreRequest struct {
	Key string `json:"key"`
}

// SetDefaults sets default values for uninitialized fields
func (sr *AddAndUpdateStoreRequest) SetDefaults() {
	if sr.TTL == 0 {
		sr.TTL = 300
	}
}

// TableName specifies the table name for GORM
func (Store) TableName() string {
	return "store"
}

// getShardForKey determines which shard to use based on first character ASCII value
func getShardForKey(key string) int {
	if len(key) == 0 {
		return 0 // Default to shard1 for empty keys
	}

	firstCharASCII := int(key[0])
	if firstCharASCII < 96 {
		return 0 // shard1
	}
	return 1 // shard2
}

// getDB returns the appropriate database connection based on the key
func getDB(key string) *gorm.DB {
	shardIndex := getShardForKey(key)
	if shardIndex == 0 {
		return db_shard1
	}
	return db_shard2
}

func main() {
	err := godotenv.Load()
	if err != nil {
		log.Println("No .env file found, using system environment variables")
	}

	// Initialize database
	initDatabase()

	setupDatabaseCleanupCron()

	// Set Gin to release mode for production
	gin.SetMode(gin.ReleaseMode)
	router := gin.Default()
	app := router.Group("/api/v1")
	{
		app.POST("/store", add)
		app.PUT("/store", update)
		app.DELETE("/store", delete)
		app.GET("/store", get)
	}
	router.GET("/", func(c *gin.Context) {
		c.JSON(200, gin.H{"message": "Hello, I am a key-value store!"})
	})
	router.Run(":8080")
}

func initDatabase() {
	dsn_shard1, dsn_shard2 := getDatabaseURL()

	var err error
	db_shard1, err = gorm.Open(mysql.Open(dsn_shard1), &gorm.Config{})
	if err != nil {
		log.Fatal("Failed to connect to shard1:", err)
	}

	db_shard2, err = gorm.Open(mysql.Open(dsn_shard2), &gorm.Config{})
	if err != nil {
		log.Fatal("Failed to connect to shard2:", err)
	}

	err = db_shard1.AutoMigrate(&Store{})
	if err != nil {
		log.Fatal("Failed to migrate shard1:", err)
	}

	err = db_shard2.AutoMigrate(&Store{})
	if err != nil {
		log.Fatal("Failed to migrate shard2:", err)
	}

	log.Println("Database migrated successfully")
}

func getDatabaseURL() (string, string) {
	// Get database credentials from environment variables
	username := getEnv("DB_USERNAME", "root")
	password := getEnv("DB_PASSWORD", "password")
	host := getEnv("DB_HOST", "localhost")
	port_shard1 := getEnv("DB_PORT_SHARD1", "3306")
	port_shard2 := getEnv("DB_PORT_SHARD2", "3307")
	database := getEnv("DB_NAME", "kvstore")

	return username + ":" + password + "@tcp(" + host + ":" + port_shard1 + ")/" + database + "?charset=utf8mb4&parseTime=True&loc=UTC",
		username + ":" + password + "@tcp(" + host + ":" + port_shard2 + ")/" + database + "?charset=utf8mb4&parseTime=True&loc=UTC"
}

func getEnv(key, defaultValue string) string {
	if value := os.Getenv(key); value != "" {
		return value
	}
	return defaultValue
}

func get(c *gin.Context) {
	var storeRequest DeleteStoreRequest
	if err := c.ShouldBindJSON(&storeRequest); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	var store Store
	db := getDB(storeRequest.Key)
	out := db.Model(&Store{}).Where("`key` = ?", storeRequest.Key).Where("`expires_at` > UTC_TIMESTAMP()").First(&store)
	if out.Error != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": out.Error.Error()})
		return
	}
	if out.RowsAffected == 0 {
		c.JSON(http.StatusNotFound, gin.H{"error": "Key-value pair not found or expired"})
		return
	}
	c.JSON(http.StatusOK, gin.H{"message": "Key-value pair retrieved successfully", "data": store})
}

func add(c *gin.Context) {
	var storeRequest AddAndUpdateStoreRequest
	if err := c.ShouldBindJSON(&storeRequest); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	// Set default values for uninitialized fields
	storeRequest.SetDefaults()

	// Convert Unix timestamp to time.Time and create Store object (use UTC)
	expiresAt := time.Now().UTC().Add(time.Duration(storeRequest.TTL) * time.Second)
	store := Store{
		Key:       storeRequest.Key,
		Value:     storeRequest.Value,
		ExpiresAt: &expiresAt,
	}

	db := getDB(storeRequest.Key)
	if err := db.Create(&store).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to create store entry"})
		return
	}

	c.JSON(http.StatusOK, gin.H{"message": "Key-value pair added successfully", "data": store})
}

func update(c *gin.Context) {
	var storeRequest AddAndUpdateStoreRequest
	var out *gorm.DB
	if err := c.ShouldBindJSON(&storeRequest); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}
	storeRequest.SetDefaults()
	expiresAt := time.Now().UTC().Add(time.Duration(storeRequest.TTL) * time.Second)

	db := getDB(storeRequest.Key)
	if storeRequest.TTL == 0 {
		// Raw SQL to update only if key doesn't exist OR if it exists and is not expired
		query := `INSERT INTO store (` + "`key`" + `, ` + "`value`" + `, ` + "`expires_at`" + `) VALUES (?, ?, ?) 
				  ON DUPLICATE KEY UPDATE 
				  ` + "`value`" + ` = CASE 
					  WHEN expires_at IS NOT NULL OR expires_at > NOW() 
					  THEN VALUES(` + "`value`" + `)
					  ELSE ` + "`value`" + `
				  END`
		out = db.Exec(query, storeRequest.Key, storeRequest.Value, expiresAt)
	} else {
		c.JSON(http.StatusBadRequest, gin.H{"error": "You can't update the TTL of a key-value pair"})
		return
	}
	if out.Error != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": out.Error.Error()})
		return
	}
	if out.RowsAffected == 0 {
		c.JSON(http.StatusNotFound, gin.H{"error": "Key-value pair not found or expired"})
		return
	}
	c.JSON(http.StatusOK, gin.H{"message": "Key-value pair updated successfully"})
}

func delete(c *gin.Context) {
	var storeRequest DeleteStoreRequest
	if err := c.ShouldBindJSON(&storeRequest); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	db := getDB(storeRequest.Key)
	out := db.Model(&Store{}).Where("`key` = ?", storeRequest.Key).Where("`expires_at` > UTC_TIMESTAMP()").Update("expires_at", nil)
	if out.Error != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": out.Error.Error()})
		return
	}
	if out.RowsAffected == 0 {
		c.JSON(http.StatusNotFound, gin.H{"error": "Key-value pair not found or expired"})
		return
	}
	c.JSON(http.StatusOK, gin.H{"message": "Key-value pair deleted successfully"})
}

func setupDatabaseCleanupCron() {
	cronScheduler = cron.New()
	cronScheduler.AddFunc("0 21 * * *", cleanupExpiredKeys)
	cronScheduler.Start()
}

func cleanupExpiredKeys() {
	log.Println("Cleaning up expired keys")

	// Cleanup on shard1
	cleanupShardExpiredKeys(db_shard1, "shard1")

	// Cleanup on shard2
	cleanupShardExpiredKeys(db_shard2, "shard2")

	log.Println("Cleaned up expired keys from all shards")
}

func cleanupShardExpiredKeys(db *gorm.DB, shardName string) {
	batchDeleteLoop := true
	totalDeleted := 0

	for batchDeleteLoop {
		out := db.Exec(`
        DELETE FROM store
        WHERE expires_at IS NULL OR expires_at < UTC_TIMESTAMP()
        ORDER BY expires_at ASC
        LIMIT 1000
    	`)
		if out.Error != nil {
			log.Printf("Failed to cleanup expired keys from %s: %s", shardName, out.Error.Error())
			batchDeleteLoop = false
		} else {
			totalDeleted += int(out.RowsAffected)
			if out.RowsAffected == 0 {
				batchDeleteLoop = false
			}
		}
	}

	if totalDeleted > 0 {
		log.Printf("Cleaned up %d expired keys from %s", totalDeleted, shardName)
	}
}
