-- This view shows the departures, arrivals, total activity and net imbalance of each station --
-- to support station demand analysis, bike redistribution and Power BI visualizations. --

CREATE OR REPLACE VIEW v_station_demand AS

WITH departures AS (
    SELECT
        start_station_id AS station_id,
        COUNT(*) AS departures
    FROM trip
    WHERE start_station_id IS NOT NULL
    GROUP BY start_station_id
),

arrivals AS (
    SELECT
        end_station_id AS station_id,
        COUNT(*) AS arrivals
    FROM trip
    WHERE end_station_id IS NOT NULL
    GROUP BY end_station_id
)

SELECT
    s.station_id,
    s.station_name,
    s.lat,
    s.lng,
    COALESCE(d.departures, 0) AS departures,
    COALESCE(a.arrivals, 0) AS arrivals,
    COALESCE(d.departures, 0) +
        COALESCE(a.arrivals, 0) AS total_activity,
    COALESCE(d.departures, 0) -
        COALESCE(a.arrivals, 0) AS net_imbalance

FROM station s
LEFT JOIN departures d
    ON s.station_id = d.station_id
LEFT JOIN arrivals a
    ON s.station_id = a.station_id;