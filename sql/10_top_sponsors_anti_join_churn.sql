-- run with: duckdb / pandas read_sql
-- Business question: Which sponsors attended last year but haven't booked this year yet?
--
-- Anti-join is the right tool here — LEFT JOIN where the right side is NULL
-- gives us the "appeared last year, not in current year" set cleanly.
-- EXISTS / NOT EXISTS comparison included as an alternative approach for reference.
-- "Current year" and "last year" are parameterised via CTE so it's easy to adjust.

WITH params AS (
    SELECT
        MAX(CAST(year AS INT))     AS current_year,
        MAX(CAST(year AS INT)) - 1 AS last_year
    FROM read_csv_auto('data/processed/events_clean.csv')
),

last_year_sponsors AS (
    SELECT DISTINCT
        e.sponsor_name,
        e.sponsor_tier,
        SUM(e.sponsor_package_value) AS last_year_value,
        COUNT(DISTINCT e.event_id)   AS last_year_events
    FROM read_csv_auto('data/processed/events_clean.csv') e
    CROSS JOIN params p
    WHERE CAST(e.year AS INT) = p.last_year
      AND e.sponsor_name IS NOT NULL
    GROUP BY e.sponsor_name, e.sponsor_tier
),

current_year_sponsors AS (
    SELECT DISTINCT sponsor_name
    FROM read_csv_auto('data/processed/events_clean.csv') e
    CROSS JOIN params p
    WHERE CAST(e.year AS INT) = p.current_year
      AND sponsor_name IS NOT NULL
)

-- anti-join: sponsors from last year not in current year
SELECT
    l.sponsor_name,
    l.sponsor_tier,
    ROUND(l.last_year_value / 1e3, 1) AS last_year_value_k,
    l.last_year_events,
    'at_risk'                          AS churn_flag
FROM last_year_sponsors l
LEFT JOIN current_year_sponsors c ON l.sponsor_name = c.sponsor_name
WHERE c.sponsor_name IS NULL
ORDER BY l.last_year_value DESC
LIMIT 30;

-- Alternative EXISTS version (same result, different style):
-- SELECT sponsor_name, sponsor_tier, last_year_value_k
-- FROM last_year_sponsors l
-- WHERE NOT EXISTS (
--     SELECT 1 FROM current_year_sponsors c WHERE c.sponsor_name = l.sponsor_name
-- )
-- ORDER BY last_year_value DESC;
