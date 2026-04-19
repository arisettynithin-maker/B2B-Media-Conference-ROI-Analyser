-- run with: duckdb / pandas read_sql
-- Business question: Where do we lose the most people in the event funnel?
--
-- The three-step funnel: registered → confirmed → actually showed up.
-- HAVING filter removes one-off or tiny events (< 50 registrations) that
-- would drag down the conversion rate calculation unreasonably.

WITH funnel_steps AS (
    SELECT
        event_type,
        region,
        COUNT(DISTINCT event_id)          AS events,
        SUM(registrations)                AS total_registered,
        -- some datasets don't have a separate "confirmed" column,
        -- so using 85% of registrations as a rough confirmation proxy
        ROUND(SUM(registrations) * 0.85)  AS total_confirmed,
        SUM(attendees)                    AS total_attended
    FROM read_csv_auto('data/processed/events_clean.csv')
    WHERE registrations > 0
    GROUP BY event_type, region
    HAVING SUM(registrations) >= 50
),

with_ratios AS (
    SELECT
        event_type,
        region,
        events,
        total_registered,
        total_confirmed,
        total_attended,
        ROUND(100.0 * total_confirmed / NULLIF(total_registered, 0), 1) AS confirmation_rate_pct,
        ROUND(100.0 * total_attended  / NULLIF(total_confirmed,   0), 1) AS show_rate_pct,
        ROUND(100.0 * total_attended  / NULLIF(total_registered,  0), 1) AS overall_conversion_pct
    FROM funnel_steps
)

SELECT
    event_type,
    region,
    events,
    total_registered,
    total_confirmed,
    total_attended,
    confirmation_rate_pct,
    show_rate_pct,
    overall_conversion_pct
FROM with_ratios
ORDER BY overall_conversion_pct DESC;
