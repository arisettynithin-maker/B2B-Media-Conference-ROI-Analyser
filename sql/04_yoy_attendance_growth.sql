-- run with: duckdb / pandas read_sql
-- Business question: Is the event portfolio growing? Which series is driving growth?
--
-- LAG() is the cleanest way to do this — avoids self-joins which get unwieldy
-- when you're partitioning by series. NULLIF prevents divide-by-zero on new series
-- that have no prior year data (would otherwise show as infinite growth, which looks silly).

WITH annual AS (
    SELECT
        event_series,
        CAST(year AS INT)       AS event_year,
        COUNT(DISTINCT event_id) AS event_count,
        SUM(attendees)           AS total_attendees,
        ROUND(SUM(revenue_estimate) / 1e6, 3) AS revenue_m
    FROM read_csv_auto('data/processed/events_clean.csv')
    WHERE year >= 2019   -- pre-2019 data is thin and skews growth calcs
    GROUP BY event_series, year
),

with_lag AS (
    SELECT
        *,
        LAG(total_attendees) OVER (PARTITION BY event_series ORDER BY event_year) AS prev_year_attendees,
        LAG(event_count)     OVER (PARTITION BY event_series ORDER BY event_year) AS prev_year_events,
        LAG(revenue_m)       OVER (PARTITION BY event_series ORDER BY event_year) AS prev_year_revenue_m
    FROM annual
)

SELECT
    event_series,
    event_year,
    event_count,
    total_attendees,
    revenue_m,
    prev_year_attendees,
    ROUND(
        100.0 * (total_attendees - prev_year_attendees)
        / NULLIF(prev_year_attendees, 0),
    1) AS attendance_yoy_pct,
    ROUND(
        100.0 * (revenue_m - prev_year_revenue_m)
        / NULLIF(prev_year_revenue_m, 0),
    1) AS revenue_yoy_pct
FROM with_lag
ORDER BY event_series, event_year;
