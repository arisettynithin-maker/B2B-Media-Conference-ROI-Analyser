-- run with: duckdb / pandas read_sql
-- Business question: Which sponsor tiers return year-over-year at the highest rate?
--
-- Classic cohort logic: find sponsors active in year N, check if they're also in year N+1.
-- The self-join on sponsor_name × year is the key move here.
-- Grouping by tier lets us compare Platinum vs Gold vs Silver retention rates directly.

WITH sponsor_years AS (
    -- one row per sponsor per year they appeared
    SELECT DISTINCT
        sponsor_name,
        sponsor_tier,
        CAST(year AS INT) AS event_year
    FROM read_csv_auto('data/processed/events_clean.csv')
    WHERE sponsor_name IS NOT NULL
),

retention_base AS (
    -- for each sponsor-year combo, check if they're in the next year too
    SELECT
        s1.sponsor_name,
        s1.sponsor_tier,
        s1.event_year                              AS cohort_year,
        s2.event_year                              AS next_year,
        CASE
            WHEN s2.sponsor_name IS NOT NULL THEN 'retained'
            ELSE 'churned'
        END                                        AS retention_status
    FROM sponsor_years s1
    LEFT JOIN sponsor_years s2
        ON  s1.sponsor_name = s2.sponsor_name
        AND s2.event_year   = s1.event_year + 1
    -- exclude the most recent year — no "next year" to compare against
    WHERE s1.event_year < (SELECT MAX(event_year) FROM sponsor_years)
),

tier_summary AS (
    SELECT
        sponsor_tier,
        cohort_year,
        COUNT(*)                                           AS total_sponsors,
        SUM(CASE WHEN retention_status = 'retained' THEN 1 ELSE 0 END) AS retained,
        SUM(CASE WHEN retention_status = 'churned'  THEN 1 ELSE 0 END) AS churned
    FROM retention_base
    GROUP BY sponsor_tier, cohort_year
)

SELECT
    sponsor_tier,
    cohort_year,
    total_sponsors,
    retained,
    churned,
    ROUND(100.0 * retained / NULLIF(total_sponsors, 0), 1) AS retention_rate_pct
FROM tier_summary
ORDER BY sponsor_tier, cohort_year;
