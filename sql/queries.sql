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

-- 3- This query identifies the ten stations with the largest absolute difference --
-- between departures and arrivals in January 2025, highlighting locations that may --
-- require bike redistribution or additional bike-sharing infrastructure. --

WITH departures AS (
    SELECT start_station_id AS station_id,
           COUNT(*) AS departures
    FROM trip
    WHERE start_station_id IS NOT NULL
    GROUP BY start_station_id
),
arrivals AS (
    SELECT end_station_id AS station_id,
           COUNT(*) AS arrivals
    FROM trip
    WHERE end_station_id IS NOT NULL
    GROUP BY end_station_id
),
station_balance AS (
    SELECT s.station_id,
           s.station_name,
           COALESCE(d.departures, 0) AS departures,
           COALESCE(a.arrivals, 0) AS arrivals,
           COALESCE(d.departures, 0) -
           COALESCE(a.arrivals, 0) AS net_imbalance
    FROM station s
    LEFT JOIN departures d ON s.station_id = d.station_id
    LEFT JOIN arrivals a ON s.station_id = a.station_id
)
SELECT RANK() OVER (
           ORDER BY ABS(net_imbalance) DESC
       ) AS station_rank,
       station_id,
       station_name,
       departures,
       arrivals,
       net_imbalance,
       ABS(net_imbalance) AS absolute_imbalance
FROM station_balance
ORDER BY absolute_imbalance DESC, station_id
LIMIT 10;

-- 4- This query identifies the ten most frequently used routes between different --
-- bike stations in January 2025, showing the departure and destination stations --
-- together with their total number of trips. --

SELECT s1.station_id AS start_station_id,
       s1.station_name AS start_station,
       s2.station_id AS end_station_id,
       s2.station_name AS end_station,
       COUNT(*) AS total_trips
FROM trip t
JOIN station s1 ON t.start_station_id = s1.station_id
JOIN station s2 ON t.end_station_id = s2.station_id
WHERE t.start_station_id <> t.end_station_id
GROUP BY s1.station_id,
         s1.station_name,
         s2.station_id,
         s2.station_name
ORDER BY total_trips DESC,
         start_station_id,
         end_station_id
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


-- 7- This query identifies the ten stations with the highest percentage of casual --
-- riders in January 2025, considering only stations with at least 100 departures, --
-- highlighting locations with higher usage among non-member riders. --

SELECT s.station_id,
       s.station_name,
       COUNT(*) AS total_departures,
       COUNT(*) FILTER (
           WHERE t.member_casual = 'casual'
       ) AS casual_departures,
       COUNT(*) FILTER (
           WHERE t.member_casual = 'member'
       ) AS member_departures,
       ROUND(
           100.0 * COUNT(*) FILTER (
               WHERE t.member_casual = 'casual'
           ) / COUNT(*),
           2
       ) AS casual_percentage
FROM trip t
JOIN station s ON s.station_id = t.start_station_id
GROUP BY s.station_id, s.station_name
HAVING COUNT(*) >= 100
ORDER BY casual_percentage DESC,
         s.station_id
LIMIT 10;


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

