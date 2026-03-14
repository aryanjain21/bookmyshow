# BookMyShow Assignment Solution

## Problem Understanding

For a selected theatre, users can see a date strip (next 7 days). On selecting a date, all shows in that theatre with timings are displayed.

This solution includes:

- P1: Entities, attributes, normalized table design, SQL DDL + sample DML
- P2: Query to fetch all shows on a given date in a given theatre with timings

MySQL compatibility: **MySQL 8+**

## P1 - Entities and Attributes

### 1) `cities`

- `city_id` (PK)
- `city_name`
- `state_name`
- `country_name`

### 2) `theatres`

- `theatre_id` (PK)
- `theatre_name`
- `city_id` (FK -> `cities.city_id`)
- `address_line`
- `timezone_name`

### 3) `screens`

- `screen_id` (PK)
- `theatre_id` (FK -> `theatres.theatre_id`)
- `screen_name`
- `seating_capacity`
- `screen_format`

### 4) `languages`

- `language_id` (PK)
- `language_code`
- `language_name`

### 5) `movies`

- `movie_id` (PK)
- `movie_title`
- `duration_minutes`
- `release_date`
- `certification`
- `is_active`

### 6) `movie_languages` (Bridge table)

- `movie_id` (FK -> `movies.movie_id`)
- `language_id` (FK -> `languages.language_id`)
- PK = (`movie_id`, `language_id`)

### 7) `shows`

- `show_id` (PK)
- `screen_id` (FK -> `screens.screen_id`)
- `movie_id` (FK -> `movies.movie_id`)
- `show_date`
- `start_time`
- `end_time`
- `base_price`
- `status`

## Why This Design Is Normalized

### 1NF

- All columns are atomic (no repeating groups, no comma-separated storage in base tables).
- One fact per field (e.g., each show row stores one start time only).

### 2NF

- Non-key attributes fully depend on the whole key.
- In bridge table `movie_languages`, there are no non-key attributes; hence no partial dependency.

### 3NF

- No transitive dependency in a table.
- Example: city/state/country details are in `cities`, not repeated in `theatres`.

### BCNF

- For every functional dependency X -> Y, X is a superkey.
- Enforced via PKs, unique constraints, and bridge-table composite PK.

## Table Structures and SQL

The executable SQL is provided in:

- `bookmyshow_mysql.sql`

It contains:

- `CREATE DATABASE` + `USE`
- `DROP TABLE IF EXISTS` (safe reruns)
- All `CREATE TABLE` statements with PK/FK/UNIQUE/CHECK constraints
- Sample inserts for each table
- P2 query (detailed + aggregated timing version)

## Few Example Rows (Logical View)

### Example: `theatres`

| theatre_id | theatre_name         | city_id | address_line                         | timezone_name |
| ---------- | -------------------- | ------- | ------------------------------------ | ------------- |
| 1          | PVR Nexus (For Mall) | 1       | Road No 36, Jubilee Hills, Hyderabad | Asia/Kolkata  |

### Example: `movies`

| movie_id | movie_title               | duration_minutes | release_date | certification | is_active |
| -------- | ------------------------- | ---------------- | ------------ | ------------- | --------- |
| 1        | Dasara                    | 156              | 2026-03-01   | UA            | 1         |
| 2        | Kisi Ka Bhai Kisi Ki Jaan | 145              | 2026-03-10   | UA            | 1         |
| 3        | Tu Jhoothi Main Makkaar   | 150              | 2026-03-05   | UA            | 1         |
| 4        | Avatar: The Way of Water  | 192              | 2026-03-12   | UA            | 1         |

### Example: `shows` (for 2026-04-25)

| show_id | screen_id | movie_id | show_date  | start_time | end_time | base_price | status    |
| ------- | --------- | -------- | ---------- | ---------- | -------- | ---------- | --------- |
| 1       | 1         | 1        | 2026-04-25 | 12:15:00   | 14:51:00 | 150.00     | SCHEDULED |
| 2       | 1         | 2        | 2026-04-25 | 01:00:00   | 03:25:00 | 180.00     | SCHEDULED |
| 3       | 1         | 2        | 2026-04-25 | 04:10:00   | 06:35:00 | 180.00     | SCHEDULED |
| 4       | 1         | 2        | 2026-04-25 | 06:20:00   | 08:45:00 | 180.00     | SCHEDULED |
| 5       | 1         | 2        | 2026-04-25 | 07:20:00   | 09:45:00 | 180.00     | SCHEDULED |

## P2 - Query

### Detailed output (one row per showtime)

```sql
SELECT
    t.theatre_name,
    s.show_date,
    m.movie_title,
    l.language_name,
    DATE_FORMAT(s.start_time, '%h:%i %p') AS show_time,
    sc.screen_name
FROM shows s
JOIN screens sc ON sc.screen_id = s.screen_id
JOIN theatres t ON t.theatre_id = sc.theatre_id
JOIN movies m ON m.movie_id = s.movie_id
LEFT JOIN movie_languages ml ON ml.movie_id = m.movie_id
LEFT JOIN languages l ON l.language_id = ml.language_id
WHERE t.theatre_id = 1
  AND s.show_date = '2026-04-25'
  AND s.status = 'SCHEDULED'
ORDER BY m.movie_title, s.start_time;
```

### Aggregated output (one row per movie, timings grouped)

```sql
SELECT
    t.theatre_name,
    s.show_date,
    m.movie_title,
    GROUP_CONCAT(DATE_FORMAT(s.start_time, '%h:%i %p') ORDER BY s.start_time SEPARATOR ', ') AS show_timings
FROM shows s
JOIN screens sc ON sc.screen_id = s.screen_id
JOIN theatres t ON t.theatre_id = sc.theatre_id
JOIN movies m ON m.movie_id = s.movie_id
WHERE t.theatre_id = 1
  AND s.show_date = '2026-04-25'
  AND s.status = 'SCHEDULED'
GROUP BY t.theatre_name, s.show_date, m.movie_id, m.movie_title
ORDER BY MIN(s.start_time);
```
