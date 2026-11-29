-- Tables are created in dependency order: calendar_day, station, trip.

DROP TABLE IF EXISTS trip;
DROP TABLE IF EXISTS station;
DROP TABLE IF EXISTS calendar_day;

-- One row per day of January 2025, with weekday, weekend and holiday information.
CREATE TABLE calendar_day (
    day_date      DATE PRIMARY KEY,
    day_name      TEXT    NOT NULL,
    is_weekend    BOOLEAN NOT NULL,
    is_holiday    BOOLEAN NOT NULL,
    holiday_name  TEXT,
    CHECK ( (is_holiday AND holiday_name IS NOT NULL)
         OR (NOT is_holiday AND holiday_name IS NULL) ),
    CONSTRAINT uq_holiday_name UNIQUE (holiday_name)
);

-- station_id is the trip station id (the GBFS short_name), e.g. 6182.02 or JC104.
CREATE TABLE station (
    station_id    TEXT PRIMARY KEY,
    station_name  TEXT NOT NULL,
    lat           NUMERIC(9,6) CHECK (lat BETWEEN 40.45 AND 40.95),
    lng           NUMERIC(9,6) CHECK (lng BETWEEN -74.30 AND -73.65),
    CONSTRAINT uq_station_name_coords UNIQUE (station_name, lat, lng)
);

-- One row per cleaned trip.
-- start_date is generated from started_at; do not insert it.
-- The last 6 columns are the cleaning flags from the trips file.
CREATE TABLE trip (
    ride_id                   TEXT PRIMARY KEY,
    started_at                TIMESTAMP NOT NULL,
    start_date                DATE GENERATED ALWAYS AS (started_at::date) STORED
                              REFERENCES calendar_day (day_date),
    ended_at                  TIMESTAMP NOT NULL,
    duration_sec              NUMERIC(10,3) NOT NULL CHECK (duration_sec > 0),
    start_station_id          TEXT REFERENCES station (station_id),
    end_station_id            TEXT REFERENCES station (station_id),
    rideable_type             TEXT NOT NULL CHECK (rideable_type IN ('classic_bike', 'electric_bike')),
    member_casual             TEXT NOT NULL CHECK (member_casual IN ('member', 'casual')),
    short_round_trip          BOOLEAN NOT NULL,
    end_station_id_recovered  BOOLEAN NOT NULL,
    missing_start_station     BOOLEAN NOT NULL,
    missing_end_station       BOOLEAN NOT NULL,
    jersey_city_trip          BOOLEAN NOT NULL,
    hoboken_trip              BOOLEAN NOT NULL,
    new_jersey_trip           BOOLEAN NOT NULL,
    CHECK (ended_at > started_at)
);

-- Indexes for the joins used by the queries.
CREATE INDEX idx_trip_start_station ON trip (start_station_id);
CREATE INDEX idx_trip_end_station   ON trip (end_station_id);
CREATE INDEX idx_trip_start_date    ON trip (start_date);
