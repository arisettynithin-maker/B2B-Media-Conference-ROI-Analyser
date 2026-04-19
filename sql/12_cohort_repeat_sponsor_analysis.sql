-- run with: duckdb / pandas read_sql
-- Business question: Of sponsors acquired in a given year, how many are still active 1/2/3 years later?
--
-- Standard cohort retention table — acquisition year is when a sponsor first appeared,
-- then we track what % are still around in each subsequent year.
-- The pivot-style CASE WHEN columns make this easy to paste into an exec deck.
-- COUNT DISTINCT on sponsor_name because a sponsor can appear multiple times in a year.

WITH first_seen AS (
    -- acquisition year = first year a sponsor_name appears
    SELECT
        sponsor_name,
        MIN(CAST(year AS INT)) AS acquisition_year
    FROM read_csv_auto('data/processed/events_clean.csv')
    WHERE sponsor_name IS NOT NULL
    GROUP BY sponsor_name
),

all_activity AS (
    SELECT DISTINCT
        sponsor_name,
        CAST(year AS INT) AS active_year
    FROM read_csv_auto('data/processed/events_clean.csv')
    WHERE sponsor_name IS NOT NULL
),

cohort_base AS (
    -- join first_seen to all_activity to find which cohort members are active each year
    SELECT
        f.acquisition_year,
        f.sponsor_name,
        a.active_year,
        a.active_year - f.acquisition_year AS years_since_acquisition
    FROM first_seen f
    JOIN all_activity a ON f.sponsor_name = a.sponsor_name
),

cohort_summary AS (
    SELECT
        acquisition_year,
        COUNT(DISTINCT CASE WHEN years_since_acquisition = 0 THEN sponsor_name END) AS cohort_size,
        COUNT(DISTINCT CASE WHEN years_since_acquisition = 1 THEN sponsor_name END) AS active_yr1,
        COUNT(DISTINCT CASE WHEN years_since_acquisition = 2 THEN sponsor_name END) AS active_yr2,
        COUNT(DISTINCT CASE WHEN years_since_acquisition = 3 THEN sponsor_name END) AS active_yr3
    FROM cohort_base
    GROUP BY acquisition_year
)

SELECT
    acquisition_year,
    cohort_size,
    active_yr1,
    active_yr2,
    active_yr3,
    ROUND(100.0 * active_yr1 / NULLIF(cohort_size, 0), 1) AS retention_yr1_pct,
    ROUND(100.0 * active_yr2 / NULLIF(cohort_size, 0), 1) AS retention_yr2_pct,
    ROUND(100.0 * active_yr3 / NULLIF(cohort_size, 0), 1) AS retention_yr3_pct
FROM cohort_summary
WHERE acquisition_year <= (SELECT MAX(acquisition_year) - 1 FROM cohort_summary)
ORDER BY acquisition_year;
