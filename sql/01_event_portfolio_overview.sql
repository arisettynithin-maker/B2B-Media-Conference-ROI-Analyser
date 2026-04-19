-- run with: duckdb / pandas read_sql
-- Business question: What does the full Dataxis event portfolio look like by region and series?
--
-- Using ROLLUP so we get subtotals per region without a separate UNION query.
-- CASE WHEN for series tagging because the source data has inconsistent naming
-- (sometimes "Nextv" alone, sometimes "Nextv Series Latin America" etc.)

SELECT
    COALESCE(region, 'ALL REGIONS')        AS region,
    COALESCE(event_series, 'ALL SERIES')   AS event_series,
    COUNT(DISTINCT event_id)               AS total_events,
    COUNT(DISTINCT year)                   AS years_active,
    COUNT(DISTINCT country)                AS countries_reached,
    ROUND(AVG(attendees), 0)               AS avg_attendance,
    ROUND(SUM(revenue_estimate) / 1e6, 2)  AS total_revenue_m,
    MIN(year)                              AS first_year,
    MAX(year)                              AS last_year
FROM read_csv_auto('data/processed/events_clean.csv')
GROUP BY ROLLUP(region, event_series)
ORDER BY
    GROUPING(region),           -- grand total row goes last
    GROUPING(event_series),
    total_events DESC;
