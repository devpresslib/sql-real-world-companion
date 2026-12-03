WITH events (label, occurred_at) AS (
    VALUES ('start', TIMESTAMPTZ '2024-02-01 00:00:00+00'),
           ('just_before_end', TIMESTAMPTZ '2024-02-29 23:59:59.999999+00'),
           ('end', TIMESTAMPTZ '2024-03-01 00:00:00+00'),
           ('same_instant_as_end', TIMESTAMPTZ '2024-02-29 19:00:00-05')
)
SELECT label,
       occurred_at >= TIMESTAMPTZ '2024-02-01 00:00:00+00'
       AND occurred_at < TIMESTAMPTZ '2024-03-01 00:00:00+00' AS february_utc
FROM events
ORDER BY occurred_at, label;
