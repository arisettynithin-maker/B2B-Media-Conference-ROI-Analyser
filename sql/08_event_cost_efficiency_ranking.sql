-- run with: duckdb / pandas read_sql
-- Business question: Which events are most cost-efficient (revenue per unit of estimated cost)?
--
-- Cost tiering with CASE WHEN makes the buckets readable in dashboards.
-- QUALIFY is DuckDB-specific — much cleaner than a subquery for row-level filtering
-- after window functions. Flagging events with no sponsor data is important because
-- those are probably missing data, not genuinely sponsorless events.

WITH events AS (
    SELECT
        event_id,
        event_name,
        event_series,
        region,
        year,
        attendees,
        revenue_estimate,
        estimated_cost,
        sponsor_name,
        CASE
            WHEN estimated_cost < 50_000   THEN 'micro (<50k)'
            WHEN estimated_cost < 150_000  THEN 'small (50–150k)'
            WHEN estimated_cost < 300_000  THEN 'mid (150–300k)'
            ELSE                                'large (300k+)'
        END AS cost_tier,
        ROUND(revenue_estimate / NULLIF(estimated_cost, 0), 3) AS revenue_per_cost
    FROM read_csv_auto('data/processed/events_clean.csv')
    WHERE estimated_cost > 0
      AND revenue_estimate > 0
),

ranked_events AS (
    SELECT
        *,
        RANK() OVER (PARTITION BY cost_tier ORDER BY revenue_per_cost DESC) AS rank_in_tier,
        RANK() OVER (ORDER BY revenue_per_cost DESC)                         AS overall_rank
    FROM events
)

SELECT
    overall_rank,
    event_name,
    event_series,
    region,
    year,
    cost_tier,
    attendees,
    ROUND(revenue_estimate / 1e3, 1) AS revenue_k,
    ROUND(estimated_cost   / 1e3, 1) AS cost_k,
    revenue_per_cost,
    rank_in_tier,
    -- flag events with no sponsor info — likely data gaps, not real
    CASE WHEN sponsor_name IS NULL THEN 'no_sponsor_data' ELSE 'ok' END AS data_quality_flag
FROM ranked_events
QUALIFY overall_rank <= 50   -- top 50 across the board is enough for exec review
ORDER BY overall_rank;
