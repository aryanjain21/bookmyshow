-- BookMyShow Assignment SQL (MySQL 8+)
-- Covers:
-- P1: Entity modeling, normalized schema (1NF/2NF/3NF/BCNF), sample data
-- P2: Query to list all shows for a given theatre and date with timings

CREATE DATABASE IF NOT EXISTS bookmyshow;
USE bookmyshow;

-- Drop in dependency-safe order
DROP TABLE IF EXISTS shows;
DROP TABLE IF EXISTS movie_languages;
DROP TABLE IF EXISTS movies;
DROP TABLE IF EXISTS languages;
DROP TABLE IF EXISTS screens;
DROP TABLE IF EXISTS theatres;
DROP TABLE IF EXISTS cities;

-- 1) Master tables
CREATE TABLE cities (
    city_id INT PRIMARY KEY AUTO_INCREMENT,
    city_name VARCHAR(100) NOT NULL,
    state_name VARCHAR(100) NOT NULL,
    country_name VARCHAR(100) NOT NULL,
    UNIQUE KEY uq_city_state_country (city_name, state_name, country_name)
) ENGINE=InnoDB;

CREATE TABLE theatres (
    theatre_id INT PRIMARY KEY AUTO_INCREMENT,
    theatre_name VARCHAR(150) NOT NULL,
    city_id INT NOT NULL,
    address_line VARCHAR(255) NOT NULL,
    timezone_name VARCHAR(50) NOT NULL DEFAULT 'Asia/Kolkata',
    UNIQUE KEY uq_theatre_city_name (city_id, theatre_name),
    CONSTRAINT fk_theatre_city
        FOREIGN KEY (city_id) REFERENCES cities(city_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE screens (
    screen_id INT PRIMARY KEY AUTO_INCREMENT,
    theatre_id INT NOT NULL,
    screen_name VARCHAR(50) NOT NULL,
    seating_capacity INT NOT NULL,
    screen_format VARCHAR(30) NOT NULL,
    UNIQUE KEY uq_screen_per_theatre (theatre_id, screen_name),
    CONSTRAINT chk_seating_capacity CHECK (seating_capacity > 0),
    CONSTRAINT fk_screen_theatre
        FOREIGN KEY (theatre_id) REFERENCES theatres(theatre_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE languages (
    language_id SMALLINT PRIMARY KEY AUTO_INCREMENT,
    language_code CHAR(5) NOT NULL,
    language_name VARCHAR(50) NOT NULL,
    UNIQUE KEY uq_language_code (language_code),
    UNIQUE KEY uq_language_name (language_name)
) ENGINE=InnoDB;

CREATE TABLE movies (
    movie_id INT PRIMARY KEY AUTO_INCREMENT,
    movie_title VARCHAR(200) NOT NULL,
    duration_minutes SMALLINT NOT NULL,
    release_date DATE,
    certification VARCHAR(10),
    is_active TINYINT(1) NOT NULL DEFAULT 1,
    CONSTRAINT chk_duration CHECK (duration_minutes > 0)
) ENGINE=InnoDB;

-- Movie can have multiple languages; language can map to multiple movies
CREATE TABLE movie_languages (
    movie_id INT NOT NULL,
    language_id SMALLINT NOT NULL,
    PRIMARY KEY (movie_id, language_id),
    CONSTRAINT fk_ml_movie
        FOREIGN KEY (movie_id) REFERENCES movies(movie_id)
        ON UPDATE CASCADE
        ON DELETE CASCADE,
    CONSTRAINT fk_ml_language
        FOREIGN KEY (language_id) REFERENCES languages(language_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT
) ENGINE=InnoDB;

-- 2) Transactional/scheduling table
CREATE TABLE shows (
    show_id BIGINT PRIMARY KEY AUTO_INCREMENT,
    screen_id INT NOT NULL,
    movie_id INT NOT NULL,
    show_date DATE NOT NULL,
    start_time TIME NOT NULL,
    end_time TIME NOT NULL,
    base_price DECIMAL(10,2) NOT NULL,
    status ENUM('SCHEDULED', 'CANCELLED', 'COMPLETED') NOT NULL DEFAULT 'SCHEDULED',
    UNIQUE KEY uq_show_slot (screen_id, show_date, start_time),
    KEY idx_show_lookup (show_date, screen_id),
    CONSTRAINT chk_show_time CHECK (end_time > start_time),
    CONSTRAINT chk_base_price CHECK (base_price >= 0),
    CONSTRAINT fk_show_screen
        FOREIGN KEY (screen_id) REFERENCES screens(screen_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT fk_show_movie
        FOREIGN KEY (movie_id) REFERENCES movies(movie_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT
) ENGINE=InnoDB;

-- -------------------------------------------------
-- Sample Data
-- -------------------------------------------------

INSERT INTO cities (city_name, state_name, country_name)
VALUES ('Hyderabad', 'Telangana', 'India');

INSERT INTO theatres (theatre_name, city_id, address_line, timezone_name)
VALUES
('PVR Nexus (For Mall)', 1, 'Road No 36, Jubilee Hills, Hyderabad', 'Asia/Kolkata');

INSERT INTO screens (theatre_id, screen_name, seating_capacity, screen_format)
VALUES
(1, 'Screen 1', 220, '2D'),
(1, 'Screen 2', 180, '2D');

INSERT INTO languages (language_code, language_name)
VALUES
('te', 'Telugu'),
('hi', 'Hindi'),
('en', 'English');

INSERT INTO movies (movie_title, duration_minutes, release_date, certification, is_active)
VALUES
('Dasara', 156, '2026-03-01', 'UA', 1),
('Kisi Ka Bhai Kisi Ki Jaan', 145, '2026-03-10', 'UA', 1),
('Tu Jhoothi Main Makkaar', 150, '2026-03-05', 'UA', 1),
('Avatar: The Way of Water', 192, '2026-03-12', 'UA', 1);

INSERT INTO movie_languages (movie_id, language_id)
VALUES
(1, 1),
(2, 2),
(3, 2),
(4, 3);

-- Sample date from assignment context
INSERT INTO shows (screen_id, movie_id, show_date, start_time, end_time, base_price, status)
VALUES
(1, 1, '2026-04-25', '12:15:00', '14:51:00', 150.00, 'SCHEDULED'),
(1, 2, '2026-04-25', '01:00:00', '03:25:00', 180.00, 'SCHEDULED'),
(1, 2, '2026-04-25', '04:10:00', '06:35:00', 180.00, 'SCHEDULED'),
(1, 2, '2026-04-25', '06:20:00', '08:45:00', 180.00, 'SCHEDULED'),
(1, 2, '2026-04-25', '07:20:00', '09:45:00', 180.00, 'SCHEDULED'),
(2, 3, '2026-04-25', '10:30:00', '13:00:00', 170.00, 'SCHEDULED'),
(2, 4, '2026-04-25', '01:20:00', '04:32:00', 220.00, 'SCHEDULED'),
(1, 1, '2026-04-26', '11:00:00', '13:36:00', 150.00, 'SCHEDULED');

-- -------------------------------------------------
-- P2 Query: Shows at a given theatre and date (one row per showtime)
-- Replace :theatre_id and :show_date with concrete values
-- Example: theatre_id = 1, show_date = '2026-04-25'
-- -------------------------------------------------
SELECT
    t.theatre_name,
    s.show_date,
    m.movie_title,
    l.language_name,
    DATE_FORMAT(s.start_time, '%h:%i %p') AS show_time,
    sc.screen_name
FROM shows s
JOIN screens sc
    ON sc.screen_id = s.screen_id
JOIN theatres t
    ON t.theatre_id = sc.theatre_id
JOIN movies m
    ON m.movie_id = s.movie_id
LEFT JOIN movie_languages ml
    ON ml.movie_id = m.movie_id
LEFT JOIN languages l
    ON l.language_id = ml.language_id
WHERE t.theatre_id = 1
  AND s.show_date = '2026-04-25'
  AND s.status = 'SCHEDULED'
ORDER BY m.movie_title, s.start_time;

-- Optional compact view: one row per movie with comma-separated show timings
SELECT
    t.theatre_name,
    s.show_date,
    m.movie_title,
    GROUP_CONCAT(DATE_FORMAT(s.start_time, '%h:%i %p') ORDER BY s.start_time SEPARATOR ', ') AS show_timings
FROM shows s
JOIN screens sc
    ON sc.screen_id = s.screen_id
JOIN theatres t
    ON t.theatre_id = sc.theatre_id
JOIN movies m
    ON m.movie_id = s.movie_id
WHERE t.theatre_id = 1
  AND s.show_date = '2026-04-25'
  AND s.status = 'SCHEDULED'
GROUP BY t.theatre_name, s.show_date, m.movie_id, m.movie_title
ORDER BY MIN(s.start_time);
