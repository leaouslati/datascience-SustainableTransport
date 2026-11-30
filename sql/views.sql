
-- ------------------------------------------------------------
-- VIEW: Station Demand for Power BI
-- One row per station with location, demand, net imbalance,
-- rider mix, trip duration and demand ranking.
-- ------------------------------------------------------------

CREATE OR REPLACE VIEW v_station_demand AS

WITH dep AS (
    SELECT
        t.start_station_id AS station_id,
        COUNT(*) AS departures,

        COUNT(*) FILTER (
            WHERE c.is_weekend OR c.is_holiday
        ) AS weekend_holiday_departures,

        COUNT(*) FILTER (
            WHERE t.member_casual = 'casual'
        ) AS casual_departures,

        COUNT(*) FILTER (
            WHERE t.rideable_type = 'electric_bike'
        ) AS ebike_departures,

        ROUND(AVG(t.duration_sec) / 60.0, 1) AS avg_minutes

    FROM trip t
    JOIN calendar_day c
        ON c.day_date = t.start_date

    WHERE t.start_station_id IS NOT NULL
    GROUP BY t.start_station_id
),

arr AS (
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

    COALESCE(d.departures, 0)
        + COALESCE(a.arrivals, 0) AS total_activity,

    COALESCE(d.departures, 0)
        - COALESCE(a.arrivals, 0) AS net_imbalance,

    ROUND(
        100.0 * d.weekend_holiday_departures
        / NULLIF(d.departures, 0), 1
    ) AS pct_weekend_holiday,

    ROUND(
        100.0 * d.casual_departures
        / NULLIF(d.departures, 0), 1
    ) AS pct_casual,

    ROUND(
        100.0 * d.ebike_departures
        / NULLIF(d.departures, 0), 1
    ) AS pct_ebike,

    d.avg_minutes,

    RANK() OVER (
        ORDER BY
            COALESCE(d.departures, 0)
            + COALESCE(a.arrivals, 0) DESC
    ) AS demand_rank

FROM station s
LEFT JOIN dep d
    ON d.station_id = s.station_id
LEFT JOIN arr a
    ON a.station_id = s.station_id;
    
-- Check the view
SELECT *
FROM v_station_demand
ORDER BY demand_rank, station_id
LIMIT 10;
