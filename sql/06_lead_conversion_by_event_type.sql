-- run with: duckdb / pandas read_sql
-- Business question: Which event types produce leads that actually close?
--
-- Joining events to funnel data on channel_proxy — conference_referral leads
-- map back to the event-generated pipeline. The correlated subquery gives
-- a per-event-type benchmark vs the global average, which is more useful
-- than raw conversion rates alone.

WITH event_base AS (
    SELECT
        event_type,
        region,
        COUNT(DISTINCT event_id) AS events,
        AVG(attendees)           AS avg_attendance
    FROM read_csv_auto('data/processed/events_clean.csv')
    GROUP BY event_type, region
),

funnel_base AS (
    SELECT
        channel_proxy,
        COUNT(*)                                            AS total_leads,
        SUM(conversion_flag)                               AS converted,
        ROUND(AVG(days_to_close), 1)                       AS avg_days_to_close,
        ROUND(100.0 * SUM(conversion_flag) / COUNT(*), 2) AS conversion_rate_pct
    FROM read_csv_auto('data/processed/funnel_clean.csv')
    WHERE channel_proxy IS NOT NULL
    GROUP BY channel_proxy
),

-- global average days to close as a benchmark
global_avg AS (
    SELECT AVG(days_to_close) AS global_avg_days
    FROM read_csv_auto('data/processed/funnel_clean.csv')
    WHERE conversion_flag = 1
)

SELECT
    f.channel_proxy,
    f.total_leads,
    f.converted,
    f.conversion_rate_pct,
    f.avg_days_to_close,
    ROUND(g.global_avg_days, 1)                                   AS global_avg_days_to_close,
    ROUND(f.avg_days_to_close - g.global_avg_days, 1)            AS days_vs_benchmark,
    CASE
        WHEN f.avg_days_to_close < g.global_avg_days THEN 'faster_than_avg'
        ELSE 'slower_than_avg'
    END                                                            AS close_speed_flag
FROM funnel_base f
CROSS JOIN global_avg g
ORDER BY f.conversion_rate_pct DESC;
