-- 1- This query shows the ten busiest start stations in January 2025 by trip count --
-- together with their weekend trips and the share of casual riders, to find where bike-share demand is highest. --

SELECT s.station_name,
       COUNT(*)                                              AS trips,
       COUNT(*) FILTER (WHERE c.is_weekend)                  AS weekend_trips,
       ROUND(100.0 * COUNT(*) FILTER (WHERE t.member_casual = 'casual')
             / COUNT(*), 1)                                  AS casual_pct
FROM trip t
JOIN station      s ON s.station_id = t.start_station_id
JOIN calendar_day c ON c.day_date   = t.start_date
GROUP BY s.station_id, s.station_name
ORDER BY trips DESC
LIMIT 10;


-- 2- This query shows the ten busiest stations in January 2025 by total activity --
-- combining departures and arrivals to identify stations with the highest overall usage. --

SELECT station_id,
       station_name,
       departures,
       arrivals,
       total_activity
FROM v_station_demand
ORDER BY total_activity DESC, station_id ASC
LIMIT 10;


-- 5- This query shows the average trip duration in minutes
-- for each departure station in January 2025, identifying
-- stations associated with longer journeys.

SELECT s.station_id,
       s.station_name,
       COUNT(*) AS total_trips,
       ROUND(AVG(t.duration_sec) / 60.0, 2) AS avg_duration_min
FROM trip t
JOIN station s ON s.station_id = t.start_station_id
GROUP BY s.station_id, s.station_name
HAVING COUNT(*) >= 100
ORDER BY avg_duration_min DESC, s.station_id ASC;


-- 6- This query ranks stations by their total weekend
-- departures in January 2025 to identify where
-- weekend bike-share demand is highest.

WITH weekend_activity AS (
    SELECT s.station_id,
           s.station_name,
           COUNT(*) AS weekend_trips
    FROM trip t
    JOIN station s ON s.station_id = t.start_station_id
    JOIN calendar_day c ON c.day_date = t.start_date
    WHERE c.is_weekend = TRUE
    GROUP BY s.station_id, s.station_name
)
SELECT station_id,
       station_name,
       weekend_trips,
       DENSE_RANK() OVER (
           ORDER BY weekend_trips DESC
       ) AS weekend_rank
FROM weekend_activity
ORDER BY weekend_rank ASC, station_id ASC;

-- 8- This query shows the departure stations in January 2025 ranked by the number of distinct destinations --
-- to identify the most connected stations within the bike-share network. --

SELECT s.station_id,
       s.station_name,
       COUNT(DISTINCT t.end_station_id) AS destination_diversity
FROM trip t
JOIN station s ON s.station_id = t.start_station_id
WHERE t.start_station_id IS NOT NULL
  AND t.end_station_id IS NOT NULL
GROUP BY s.station_id, s.station_name
ORDER BY destination_diversity DESC, s.station_id ASC
LIMIT 10;


-- 9- This query identifies the ten least-used active
-- departure stations in January 2025, considering only
-- stations with at least 100 departures.

SELECT s.station_id,
       s.station_name,
       COUNT(*) AS total_departures
FROM trip t
JOIN station s ON s.station_id = t.start_station_id
GROUP BY s.station_id, s.station_name
HAVING COUNT(*) >= 100
ORDER BY total_departures ASC, s.station_id ASC
LIMIT 10;

