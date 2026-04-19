-- run with: duckdb / pandas read_sql
-- Business question: Which regions generate the most revenue per attendee?
--
-- Revenue per attendee is the cleanest cross-region comparability metric —
-- total revenue is skewed by how many events a region hosts, so RPA normalises that.
-- RANK() lets the exec team see relative positioning at a glance.

WITH region_agg AS (
    SELECT
        region,
        COUNT(DISTINCT event_id)                            AS event_count,
        SUM(attendees)                                      AS total_attendees,
        ROUND(SUM(revenue_estimate), 2)                     AS total_revenue,
        ROUND(AVG(revenue_estimate), 2)                     AS avg_revenue_per_event,
        ROUND(SUM(revenue_estimate) / NULLIF(SUM(attendees), 0), 2) AS revenue_per_attendee
    FROM read_csv_auto('data/processed/events_clean.csv')
    WHERE attendees > 0
      AND region NOT IN ('Unknown', 'Other')    -- incomplete records skew the avg badly
    GROUP BY region
),

ranked AS (
    SELECT
        *,
        RANK() OVER (ORDER BY revenue_per_attendee DESC) AS rpa_rank,
        ROUND(100.0 * total_revenue / SUM(total_revenue) OVER (), 1) AS revenue_share_pct
    FROM region_agg
)

SELECT
    rpa_rank,
    region,
    event_count,
    total_attendees,
    ROUND(total_revenue / 1e6, 2)  AS total_revenue_m,
    revenue_per_attendee,
    revenue_share_pct
FROM ranked
ORDER BY rpa_rank;
