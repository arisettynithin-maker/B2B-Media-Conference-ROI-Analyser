-- run with: duckdb / pandas read_sql
-- Business question: Which sponsors deliver the highest ROI relative to their tier?
--
-- ROI score = revenue contribution relative to package cost.
-- NTILE(4) splits sponsors into quartiles within their tier — useful for
-- identifying top performers vs at-risk accounts within each tier bucket.
-- ROW_NUMBER() and DENSE_RANK() both included so you can see ties clearly.

WITH sponsor_agg AS (
    SELECT
        sponsor_name,
        sponsor_tier,
        COUNT(DISTINCT event_id)                   AS events_sponsored,
        SUM(sponsor_package_value)                 AS total_package_value,
        SUM(revenue_estimate)                      AS total_revenue_generated,
        AVG(attendees)                             AS avg_event_attendance,
        -- ROI score: revenue generated per unit of package spend
        ROUND(
            SUM(revenue_estimate) / NULLIF(SUM(sponsor_package_value), 0),
        2)                                         AS roi_score
    FROM read_csv_auto('data/processed/events_clean.csv')
    WHERE sponsor_name IS NOT NULL
      AND sponsor_package_value > 0
    GROUP BY sponsor_name, sponsor_tier
),

ranked AS (
    SELECT
        *,
        ROW_NUMBER()  OVER (PARTITION BY sponsor_tier ORDER BY roi_score DESC) AS rn_within_tier,
        DENSE_RANK()  OVER (PARTITION BY sponsor_tier ORDER BY roi_score DESC) AS rank_within_tier,
        NTILE(4)      OVER (PARTITION BY sponsor_tier ORDER BY roi_score DESC) AS quartile,
        SUM(total_package_value) OVER (
            PARTITION BY sponsor_tier
            ORDER BY roi_score DESC
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        )                                                                       AS running_revenue_total
    FROM sponsor_agg
)

SELECT
    sponsor_name,
    sponsor_tier,
    events_sponsored,
    ROUND(total_package_value / 1e3, 1)     AS package_value_k,
    ROUND(total_revenue_generated / 1e3, 1) AS revenue_generated_k,
    roi_score,
    quartile,                               -- 1 = top 25%, 4 = bottom 25%
    rank_within_tier,
    ROUND(running_revenue_total / 1e3, 1)   AS running_total_k
FROM ranked
ORDER BY sponsor_tier, rank_within_tier;
