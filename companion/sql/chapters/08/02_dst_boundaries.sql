WITH days(local_day) AS (
    VALUES (date '2024-03-09'), (date '2024-03-10'),
           (date '2024-11-03'), (date '2024-11-04')
), bounds AS (
    SELECT local_day,
           local_day::timestamp AT TIME ZONE 'America/New_York' AS lower_bound,
           (local_day + 1)::timestamp AT TIME ZONE 'America/New_York' AS upper_bound
    FROM days
)
SELECT local_day,
       lower_bound AT TIME ZONE 'UTC' AS start_utc,
       upper_bound AT TIME ZONE 'UTC' AS end_utc,
       (EXTRACT(epoch FROM upper_bound - lower_bound) / 3600)::int AS hours
FROM bounds
ORDER BY local_day;
