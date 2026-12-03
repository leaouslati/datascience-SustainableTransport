-- Populate the calendar_day table with all days of January 2025.
-- This table helps us analyze trips by weekdays, weekends and holidays.

INSERT INTO calendar_day

SELECT
    -- Convert the generated timestamp into a date.
    d::date,

    -- Extract the name of the day, such as Monday or Tuesday.
    -- TRIM removes unnecessary spaces.
    trim(to_char(d, 'Day')),

    -- Check whether the day is a weekend.
    -- ISODOW returns 1 for Monday and 7 for Sunday.
    -- Saturday = 6, Sunday = 7.
    EXTRACT(ISODOW FROM d) IN (6,7),

    -- Check whether the date is a public holiday.
    d::date IN ('2025-01-01','2025-01-20'),

    -- Assign a holiday name when the date matches a holiday.
    -- Otherwise, the holiday name will be NULL.
    CASE d::date
        WHEN '2025-01-01'
            THEN 'New Year''s Day'
        WHEN '2025-01-20'
            THEN 'Martin Luther King Jr. Day'
    END

-- Generate all dates from January 1 to January 31.
-- The interval is one day.
FROM generate_series(
    '2025-01-01'::date,
    '2025-01-31'::date,
    '1 day'
) AS d;


-- Verify that all 31 days were inserted successfully.
SELECT COUNT(*) FROM calendar_day;


-- check 
-- Verify that all calendar days were inserted.
SELECT 'calendar_day' AS table_name,
       COUNT(*) AS total_rows
FROM calendar_day

UNION ALL

-- Verify that all stations were imported.
SELECT 'station', COUNT(*)
FROM station

UNION ALL

-- Verify that all bike trips were imported.
SELECT 'trip', COUNT(*)
FROM trip;

-- Q3: Stations with the Largest Departure-Arrival Imbalance
-- Purpose: Identify the 10 stations with the largest difference
-- between the number of departing and arriving bikes.

-- CTE 1: Count the number of departures from each station.
WITH departures AS (
    SELECT
        start_station_id AS station_id,
        COUNT(*) AS departures
    FROM trip
    WHERE start_station_id IS NOT NULL
    GROUP BY start_station_id
),

-- CTE 2: Count the number of arrivals at each station.
arrivals AS (
    SELECT
        end_station_id AS station_id,
        COUNT(*) AS arrivals
    FROM trip
    WHERE end_station_id IS NOT NULL
    GROUP BY end_station_id
),

-- CTE 3: Combine station information, departures and arrivals.
station_balance AS (
    SELECT
        s.station_id,
        s.station_name,

        -- Replace missing counts with zero.
        COALESCE(d.departures, 0) AS departures,
        COALESCE(a.arrivals, 0) AS arrivals,

        -- Calculate the difference between departures and arrivals.
        COALESCE(d.departures, 0) -
        COALESCE(a.arrivals, 0) AS net_imbalance

    FROM station s

    -- Join each station with its departure count.
    LEFT JOIN departures d
        ON s.station_id = d.station_id

    -- Join each station with its arrival count.
    LEFT JOIN arrivals a
        ON s.station_id = a.station_id
)

-- Display and rank the stations with the largest imbalance.
SELECT
    RANK() OVER (
        ORDER BY ABS(net_imbalance) DESC
    ) AS station_rank,

    station_id,
    station_name,
    departures,
    arrivals,
    net_imbalance,

    -- Calculate the magnitude of the imbalance.
    ABS(net_imbalance) AS absolute_imbalance

FROM station_balance

-- Sort by the largest imbalance, regardless of its sign.
ORDER BY absolute_imbalance DESC, station_id

-- Return only the top 10 stations.
LIMIT 10;

--This query identifies and ranks the ten stations with the largest absolute difference between departures and arrivals, highlighting locations that may require bike redistribution or additional bike-sharing infrastructure.

-- =====================================================
-- Q4: Most Popular Routes Between Stations
-- Purpose: Identify the 10 most frequently used routes
-- between different bike stations.
-- =====================================================

SELECT
    -- Retrieve the departure station ID and name.
    s1.station_id AS start_station_id,
    s1.station_name AS start_station,

    -- Retrieve the destination station ID and name.
    s2.station_id AS end_station_id,
    s2.station_name AS end_station,

    -- Count the total number of trips for each route.
    COUNT(*) AS total_trips

FROM trip t

-- First JOIN: retrieve the departure station information.
JOIN station s1
    ON t.start_station_id = s1.station_id

-- Second JOIN: retrieve the destination station information.
JOIN station s2
    ON t.end_station_id = s2.station_id

-- Exclude trips that start and end at the same station.
WHERE t.start_station_id <> t.end_station_id

-- Group trips that share the same departure and destination.
GROUP BY
    s1.station_id,
    s1.station_name,
    s2.station_id,
    s2.station_name

-- Sort routes from the most popular to the least popular.
-- Use station IDs to break ties.
ORDER BY
    total_trips DESC,
    start_station_id,
    end_station_id

-- Display only the 10 most popular routes.
LIMIT 10;

-- =====================================================
-- Q7: Casual Rider Percentage by Station
-- Purpose: Identify stations with the highest percentage
-- of casual riders, considering only stations with
-- at least 100 departures.
-- =====================================================

SELECT
    -- Retrieve the station ID and name.
    s.station_id,
    s.station_name,

    -- Count all departures from each station.
    COUNT(*) AS total_departures,

    -- Count departures made by casual riders only.
    COUNT(*) FILTER (
        WHERE t.member_casual = 'casual'
    ) AS casual_departures,

    -- Count departures made by members only.
    COUNT(*) FILTER (
        WHERE t.member_casual = 'member'
    ) AS member_departures,

    -- Calculate the casual rider percentage.
    -- Multiply by 100.0 to avoid integer division.
    -- ROUND formats the result to two decimal places.
    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE t.member_casual = 'casual'
        ) / COUNT(*),
        2
    ) AS casual_percentage

FROM trip t

-- Join the trip table with the station table
-- to retrieve departure station information.
JOIN station s
    ON t.start_station_id = s.station_id

-- Group all departures belonging to the same station.
GROUP BY
    s.station_id,
    s.station_name

-- Exclude stations with fewer than 100 departures
-- to ensure more meaningful percentage comparisons.
HAVING COUNT(*) >= 100

-- Sort stations from highest to lowest casual percentage.
-- Use station ID to break ties.
ORDER BY
    casual_percentage DESC,
    s.station_id;

	--This query identifies stations with the highest percentages of casual riders, considering only stations with at least 100 departures, highlighting locations that may benefit from additional bike-sharing services for non-member users.