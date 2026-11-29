
-- ============================================================
-- load.sql
-- Loads cleaned January 2025 Citi Bike data into PostgreSQL.
--
-- Run from the project root using:
-- psql -U postgres -d citibike -f sql/load.sql
--
-- Required CSV files:
-- data/clean/stations/stations_from_trips.csv
-- data/clean/trips/trips_clean.csv
--
-- Prerequisite: calendar_day must already contain
-- January 1–31, 2025.
-- ============================================================

\set ON_ERROR_STOP on

BEGIN;

-- ============================================================
-- 1. CHECK CALENDAR TABLE
-- ============================================================

DO $$
BEGIN
    IF (
        SELECT COUNT(*)
        FROM calendar_day
        WHERE day_date BETWEEN '2025-01-01' AND '2025-01-31'
    ) <> 31 THEN
        RAISE EXCEPTION
            'calendar_day must contain all 31 days of January 2025. Load calendar_day first.';
    END IF;
END $$;


-- ============================================================
-- 2. TEMPORARY STAGING TABLE FOR STATIONS
-- ============================================================

CREATE TEMP TABLE staging_station (
    station_id    TEXT,
    station_name  TEXT,
    latitude      NUMERIC(12,8),
    longitude     NUMERIC(12,8)
) ON COMMIT DROP;

-- Load the station CSV.
-- The CSV columns are:
-- station_id, station_name, latitude, longitude

\copy staging_station (station_id, station_name, latitude, longitude) FROM 'data/clean/stations/stations_from_trips.csv' WITH (FORMAT CSV, HEADER TRUE);


-- ============================================================
-- 3. VALIDATE AND INSERT STATIONS
-- ============================================================

DO $$
BEGIN
    IF EXISTS (
        SELECT 1
        FROM staging_station
        WHERE station_id IS NULL
           OR station_name IS NULL
           OR latitude IS NULL
           OR longitude IS NULL
    ) THEN
        RAISE EXCEPTION 'Station CSV contains missing required values.';
    END IF;

    IF EXISTS (
        SELECT station_id
        FROM staging_station
        GROUP BY station_id
        HAVING COUNT(*) > 1
    ) THEN
        RAISE EXCEPTION 'Station CSV contains duplicate station IDs.';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM staging_station
        WHERE latitude NOT BETWEEN 40.45 AND 40.95
           OR longitude NOT BETWEEN -74.30 AND -73.65
    ) THEN
        RAISE EXCEPTION
            'Some station coordinates violate the coordinate CHECK constraints in station.';
    END IF;
END $$;

INSERT INTO station (
    station_id,
    station_name,
    lat,
    lng
)
SELECT
    station_id,
    station_name,
    latitude,
    longitude
FROM staging_station;


-- ============================================================
-- 4. TEMPORARY STAGING TABLE FOR TRIPS
-- ============================================================

-- This staging table follows the exact column order of
-- trips_clean.csv (24 columns).
--
-- start_date is loaded here for validation, but is NOT inserted
-- into trip because trip.start_date is generated automatically.

CREATE TEMP TABLE staging_trip (
    ride_id                   TEXT,
    rideable_type             TEXT,
    started_at                TIMESTAMP,
    ended_at                  TIMESTAMP,
    start_station_name        TEXT,
    start_station_id          TEXT,
    end_station_name          TEXT,
    end_station_id            TEXT,
    start_lat                 NUMERIC(12,8),
    start_lng                 NUMERIC(12,8),
    end_lat                   NUMERIC(12,8),
    end_lng                   NUMERIC(12,8),
    member_casual             TEXT,
    duration_sec              NUMERIC(10,3),
    start_hour                INTEGER,
    start_weekday             TEXT,
    start_date                DATE,
    short_round_trip          BOOLEAN,
    end_station_id_recovered  BOOLEAN,
    missing_start_station     BOOLEAN,
    missing_end_station       BOOLEAN,
    jersey_city_trip          BOOLEAN,
    hoboken_trip              BOOLEAN,
    new_jersey_trip           BOOLEAN
) ON COMMIT DROP;

-- Load the cleaned trips CSV.

\copy staging_trip (ride_id, rideable_type, started_at, ended_at, start_station_name, start_station_id, end_station_name, end_station_id, start_lat, start_lng, end_lat, end_lng, member_casual, duration_sec, start_hour, start_weekday, start_date, short_round_trip, end_station_id_recovered, missing_start_station, missing_end_station, jersey_city_trip, hoboken_trip, new_jersey_trip) FROM 'data/clean/trips/trips_clean.csv' WITH (FORMAT CSV, HEADER TRUE);


-- ============================================================
-- 5. VALIDATE TRIP DATA BEFORE INSERTING
-- ============================================================

DO $$
BEGIN
    -- Required values
    IF EXISTS (
        SELECT 1
        FROM staging_trip
        WHERE ride_id IS NULL
           OR rideable_type IS NULL
           OR started_at IS NULL
           OR ended_at IS NULL
           OR duration_sec IS NULL
           OR member_casual IS NULL
           OR start_date IS NULL
           OR short_round_trip IS NULL
           OR end_station_id_recovered IS NULL
           OR missing_start_station IS NULL
           OR missing_end_station IS NULL
           OR jersey_city_trip IS NULL
           OR hoboken_trip IS NULL
           OR new_jersey_trip IS NULL
    ) THEN
        RAISE EXCEPTION 'Trip CSV contains missing required values.';
    END IF;

    -- Primary key validation
    IF EXISTS (
        SELECT ride_id
        FROM staging_trip
        GROUP BY ride_id
        HAVING COUNT(*) > 1
    ) THEN
        RAISE EXCEPTION 'Trip CSV contains duplicate ride IDs.';
    END IF;

    -- Timestamp and duration validation
    IF EXISTS (
        SELECT 1
        FROM staging_trip
        WHERE ended_at <= started_at
           OR duration_sec <= 0
    ) THEN
        RAISE EXCEPTION 'Trip CSV contains invalid timestamps or durations.';
    END IF;

    -- Check the stored CSV date against the timestamp date.
    IF EXISTS (
        SELECT 1
        FROM staging_trip
        WHERE start_date <> started_at::date
    ) THEN
        RAISE EXCEPTION
            'Some start_date values do not match the date derived from started_at.';
    END IF;

    -- Make sure every trip belongs to January 2025.
    IF EXISTS (
        SELECT 1
        FROM staging_trip
        WHERE started_at < '2025-01-01'
           OR started_at >= '2025-02-01'
    ) THEN
        RAISE EXCEPTION 'Trip CSV contains trips outside January 2025.';
    END IF;

    -- Check station references. NULL station IDs are allowed.
    IF EXISTS (
        SELECT 1
        FROM staging_trip t
        LEFT JOIN station s
            ON t.start_station_id = s.station_id
        WHERE t.start_station_id IS NOT NULL
          AND s.station_id IS NULL
    ) THEN
        RAISE EXCEPTION
            'Some start station IDs do not exist in the station table.';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM staging_trip t
        LEFT JOIN station s
            ON t.end_station_id = s.station_id
        WHERE t.end_station_id IS NOT NULL
          AND s.station_id IS NULL
    ) THEN
        RAISE EXCEPTION
            'Some end station IDs do not exist in the station table.';
    END IF;
END $$;


-- ============================================================
-- 6. INSERT TRIPS
-- ============================================================

-- start_date is deliberately excluded because PostgreSQL
-- generates it from started_at.

INSERT INTO trip (
    ride_id,
    started_at,
    ended_at,
    duration_sec,
    start_station_id,
    end_station_id,
    rideable_type,
    member_casual,
    short_round_trip,
    end_station_id_recovered,
    missing_start_station,
    missing_end_station,
    jersey_city_trip,
    hoboken_trip,
    new_jersey_trip
)
SELECT
    ride_id,
    started_at,
    ended_at,
    duration_sec,
    NULLIF(start_station_id, ''),
    NULLIF(end_station_id, ''),
    rideable_type,
    member_casual,
    short_round_trip,
    end_station_id_recovered,
    missing_start_station,
    missing_end_station,
    jersey_city_trip,
    hoboken_trip,
    new_jersey_trip
FROM staging_trip;


-- ============================================================
-- 7. FINAL VALIDATION
-- ============================================================

DO $$
BEGIN
    RAISE NOTICE '-----------------------------------------';
    RAISE NOTICE 'DATA LOADING COMPLETED';
    RAISE NOTICE '-----------------------------------------';
    RAISE NOTICE 'Calendar days: %',
        (SELECT COUNT(*) FROM calendar_day);
    RAISE NOTICE 'Stations loaded: %',
        (SELECT COUNT(*) FROM station);
    RAISE NOTICE 'Trips loaded: %',
        (SELECT COUNT(*) FROM trip);
    RAISE NOTICE 'Trips with missing start station: %',
        (SELECT COUNT(*) FROM trip WHERE start_station_id IS NULL);
    RAISE NOTICE 'Trips with missing end station: %',
        (SELECT COUNT(*) FROM trip WHERE end_station_id IS NULL);
END $$;

COMMIT;
