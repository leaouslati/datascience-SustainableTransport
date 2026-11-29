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