-- Fill calendar_day for January 2025 (holidays: New Year's Day, Martin Luther King Jr. Day).
INSERT INTO calendar_day (day_date, day_name, is_weekend, is_holiday, holiday_name)
SELECT d::date,
       trim(to_char(d, 'Day')),
       EXTRACT(ISODOW FROM d) IN (6, 7),
       d::date IN ('2025-01-01', '2025-01-20'),
       CASE d::date
            WHEN '2025-01-01' THEN 'New Year''s Day'
            WHEN '2025-01-20' THEN 'Martin Luther King Jr. Day'
       END
FROM generate_series('2025-01-01'::date, '2025-01-31'::date, '1 day') AS d;

