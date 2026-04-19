-- run with: duckdb / pandas read_sql
-- Business question: What's the smoothed attendance trend per series (remove seasonality noise)?
--
-- Events are quarterly so using a 4-quarter rolling window to smooth seasonal spikes
-- (Q4 is always bigger for EMEA, Q1 is dead — rolling avg irons that out).
-- LEAD() flags upcoming quarters where the projected attendance is below the rolling avg,
-- which gives the events team a heads-up before it becomes a problem in actuals.

WITH quarterly AS (
    SELECT
        event_series,
        CAST(year AS INT)                AS event_year,
        quarter,
        -- synthetic quarter key for ordering across years
        CAST(year AS INT) * 10 + quarter AS year_quarter,
        COUNT(DISTINCT event_id)         AS events,
        SUM(attendees)                   AS total_attendees
    FROM read_csv_auto('data/processed/events_clean.csv')
    GROUP BY event_series, year, quarter
),

with_rolling AS (
    SELECT
        *,
        ROUND(
            AVG(total_attendees) OVER (
                PARTITION BY event_series
                ORDER BY year_quarter
                ROWS BETWEEN 3 PRECEDING AND CURRENT ROW
            ),
        0) AS rolling_4q_avg,
        LEAD(total_attendees, 1) OVER (
            PARTITION BY event_series ORDER BY year_quarter
        )  AS next_q_attendees
    FROM quarterly
)

SELECT
    event_series,
    event_year,
    quarter,
    year_quarter,
    events,
    total_attendees,
    rolling_4q_avg,
    next_q_attendees,
    CASE
        WHEN next_q_attendees IS NOT NULL
         AND next_q_attendees < rolling_4q_avg * 0.85
        THEN 'projected_dip'
        ELSE 'on_trend'
    END AS next_q_flag
FROM with_rolling
ORDER BY event_series, year_quarter;
