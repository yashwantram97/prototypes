-- Create database tables
CREATE TABLE IF NOT EXISTS Passengers (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(255) NOT NULL
);

CREATE TABLE IF NOT EXISTS Trip (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(255) NOT NULL
);

CREATE TABLE IF NOT EXISTS SeatAllocation (
    id INT AUTO_INCREMENT PRIMARY KEY,
    trip_id INT NOT NULL,
    seat_name VARCHAR(50) NOT NULL,
    passenger_id INT NULL,
    FOREIGN KEY (trip_id) REFERENCES Trip(id),
    FOREIGN KEY (passenger_id) REFERENCES Passengers(id)
);

-- Insert 1 trip
INSERT INTO Trip (name) VALUES ('Flight ABC123 - New York to Los Angeles');

-- Insert 120 passengers
INSERT INTO Passengers (name) VALUES 
('John Smith'), ('Emma Johnson'), ('Michael Brown'), ('Sarah Davis'), ('James Wilson'),
('Jessica Miller'), ('David Garcia'), ('Ashley Martinez'), ('Christopher Anderson'), ('Amanda Taylor'),
('Matthew Thomas'), ('Jennifer Jackson'), ('Andrew White'), ('Stephanie Harris'), ('Joshua Martin'),
('Michelle Thompson'), ('Daniel Garcia'), ('Lisa Rodriguez'), ('Anthony Lewis'), ('Karen Lee'),
('Mark Walker'), ('Nancy Hall'), ('Steven Allen'), ('Betty Young'), ('Paul Hernandez'),
('Helen King'), ('Ryan Wright'), ('Sharon Lopez'), ('Kevin Hill'), ('Donna Scott'),
('Timothy Green'), ('Carol Adams'), ('Jason Baker'), ('Ruth Gonzalez'), ('Jeffrey Nelson'),
('Sandra Carter'), ('Jacob Mitchell'), ('Deborah Perez'), ('Gary Roberts'), ('Maria Turner'),
('Nicholas Phillips'), ('Linda Campbell'), ('Eric Parker'), ('Barbara Evans'), ('Jonathan Edwards'),
('Susan Collins'), ('Stephen Stewart'), ('Margaret Sanchez'), ('Larry Morris'), ('Lisa Rogers'),
('Justin Reed'), ('Kimberly Cook'), ('Scott Morgan'), ('Dorothy Cooper'), ('Brandon Richardson'),
('Sharon Cox'), ('Benjamin Ward'), ('Cynthia Torres'), ('Gregory Peterson'), ('Amy Gray'),
('Alexander Ramirez'), ('Angela James'), ('Patrick Watson'), ('Brenda Brooks'), ('Kenneth Kelly'),
('Emma Sanders'), ('Jose Price'), ('Julie Bennett'), ('Ralph Wood'), ('Joyce Barnes'),
('Jack Ross'), ('Frances Henderson'), ('Albert Coleman'), ('Marilyn Jenkins'), ('Wayne Perry'),
('Alice Powell'), ('Arthur Long'), ('Jean Patterson'), ('Harold Hughes'), ('Janice Flores'),
('Carl Washington'), ('Kathryn Butler'), ('Roger Simmons'), ('Gloria Foster'), ('Willie Gonzales'),
('Theresa Bryant'), ('Lawrence Alexander'), ('Diana Russell'), ('Johnny Griffin'), ('Christine Diaz'),
('Eugene Hayes'), ('Evelyn Myers'), ('Philip Ford'), ('Janet Hamilton'), ('Bobby Graham'),
('Cheryl Sullivan'), ('Sean Wallace'), ('Mildred Woods'), ('Douglas Cole'), ('Catherine West'),
('Billy Jordan'), ('Frances Owens'), ('Bruce Reynolds'), ('Wanda Fisher'), ('Roy Ellis'),
('Virginia Harper'), ('Louis Mason'), ('Irene Dixon'), ('Jeremy Hunt'), ('Lois Wells'),
('Philip Gibson'), ('Marie Fox'), ('Gerald Washington'), ('Kelly Hart'), ('Austin Elliott'),
('Ann Franklin'), ('Adam Lawson'), ('Denise Fields'), ('Peter Gutierrez'), ('Tammy Schmidt');

-- Insert 120 seat allocations (10 rows, 12 seats per row: A-F on left, G-L on right)
-- passenger_id is left NULL to indicate available seats
INSERT INTO SeatAllocation (trip_id, seat_name, passenger_id) VALUES 
(1, '1A', NULL), (1, '1B', NULL), (1, '1C', NULL), (1, '1D', NULL), (1, '1E', NULL), (1, '1F', NULL), (1, '1G', NULL), (1, '1H', NULL), (1, '1I', NULL), (1, '1J', NULL), (1, '1K', NULL), (1, '1L', NULL),
(1, '2A', NULL), (1, '2B', NULL), (1, '2C', NULL), (1, '2D', NULL), (1, '2E', NULL), (1, '2F', NULL), (1, '2G', NULL), (1, '2H', NULL), (1, '2I', NULL), (1, '2J', NULL), (1, '2K', NULL), (1, '2L', NULL),
(1, '3A', NULL), (1, '3B', NULL), (1, '3C', NULL), (1, '3D', NULL), (1, '3E', NULL), (1, '3F', NULL), (1, '3G', NULL), (1, '3H', NULL), (1, '3I', NULL), (1, '3J', NULL), (1, '3K', NULL), (1, '3L', NULL),
(1, '4A', NULL), (1, '4B', NULL), (1, '4C', NULL), (1, '4D', NULL), (1, '4E', NULL), (1, '4F', NULL), (1, '4G', NULL), (1, '4H', NULL), (1, '4I', NULL), (1, '4J', NULL), (1, '4K', NULL), (1, '4L', NULL),
(1, '5A', NULL), (1, '5B', NULL), (1, '5C', NULL), (1, '5D', NULL), (1, '5E', NULL), (1, '5F', NULL), (1, '5G', NULL), (1, '5H', NULL), (1, '5I', NULL), (1, '5J', NULL), (1, '5K', NULL), (1, '5L', NULL),
(1, '6A', NULL), (1, '6B', NULL), (1, '6C', NULL), (1, '6D', NULL), (1, '6E', NULL), (1, '6F', NULL), (1, '6G', NULL), (1, '6H', NULL), (1, '6I', NULL), (1, '6J', NULL), (1, '6K', NULL), (1, '6L', NULL),
(1, '7A', NULL), (1, '7B', NULL), (1, '7C', NULL), (1, '7D', NULL), (1, '7E', NULL), (1, '7F', NULL), (1, '7G', NULL), (1, '7H', NULL), (1, '7I', NULL), (1, '7J', NULL), (1, '7K', NULL), (1, '7L', NULL),
(1, '8A', NULL), (1, '8B', NULL), (1, '8C', NULL), (1, '8D', NULL), (1, '8E', NULL), (1, '8F', NULL), (1, '8G', NULL), (1, '8H', NULL), (1, '8I', NULL), (1, '8J', NULL), (1, '8K', NULL), (1, '8L', NULL),
(1, '9A', NULL), (1, '9B', NULL), (1, '9C', NULL), (1, '9D', NULL), (1, '9E', NULL), (1, '9F', NULL), (1, '9G', NULL), (1, '9H', NULL), (1, '9I', NULL), (1, '9J', NULL), (1, '9K', NULL), (1, '9L', NULL),
(1, '10A', NULL), (1, '10B', NULL), (1, '10C', NULL), (1, '10D', NULL), (1, '10E', NULL), (1, '10F', NULL), (1, '10G', NULL), (1, '10H', NULL), (1, '10I', NULL), (1, '10J', NULL), (1, '10K', NULL), (1, '10L', NULL);
