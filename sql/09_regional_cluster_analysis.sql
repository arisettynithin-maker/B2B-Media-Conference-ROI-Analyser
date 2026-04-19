-- run with: duckdb / pandas read_sql
-- Business question: Are there regional clusters that co-move in attendance trends?
--
-- CUBE gives us all combinations of region × series in one pass — much better than
-- writing out 20+ UNION queries. GROUPING() helps identify which rows are subtotals
-- vs actual data, which matters a lot when you're piping this into a chart.
-- Moving average here is a 3-year rolling to smooth out one-off spikes.

WITH annual_region_series AS (
    SELECT
        region,
        event_series,
        CAST(year AS INT) AS event_year,
        COUNT(DISTINCT event_id) AS event_count,
        SUM(attendees)           AS total_attendees
    FROM read_csv_auto('data/processed/events_clean.csv')
    WHERE region NOT IN ('Unknown', 'Other')
    GROUP BY region, event_series, year
),

with_moving_avg AS (
    SELECT
        *,
        ROUND(
            AVG(total_attendees) OVER (
                PARTITION BY region, event_series
                ORDER BY event_year
                ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
            ),
        0) AS rolling_3yr_avg_attendance
    FROM annual_region_series
),

-- cross-tab of region × series with subtotals
cube_agg AS (
    SELECT
        COALESCE(region, 'ALL')       AS region,
        COALESCE(event_series, 'ALL') AS event_series,
        event_year,
        SUM(event_count)              AS events,
        SUM(total_attendees)          AS attendees,
        GROUPING(region)              AS is_region_subtotal,
        GROUPING(event_series)        AS is_series_subtotal
    FROM with_moving_avg
    GROUP BY CUBE(region, event_series, event_year)
)

SELECT
    region,
    event_series,
    event_year,
    events,
    attendees,
    is_region_subtotal,
    is_series_subtotal
FROM cube_agg
WHERE event_year IS NOT NULL   -- grand totals across all years not useful here
ORDER BY region, event_series, event_year;
