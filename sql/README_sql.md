# SQL Analysis Layer — Dataxis Conference ROI

All queries are written in DuckDB syntax. They can be run with `duckdb` CLI or via `pandas.read_sql()` with a DuckDB connection. The `read_csv_auto()` function is DuckDB-native — it infers schema automatically, which is convenient for the processed CSVs here.

Assumed table sources:
- **events table** → `data/processed/events_clean.csv`
- **funnel table** → `data/processed/funnel_clean.csv`
- **Dataxis events** → `data/processed/dataxis_events_clean.csv`

---

| File | Business Question | SQL Concepts | Primary Table |
|------|------------------|--------------|---------------|
| `01_event_portfolio_overview.sql` | What does the full Dataxis event portfolio look like by region and series? | GROUP BY ROLLUP, COUNT DISTINCT, ORDER BY, CASE WHEN series tagging | events |
| `02_sponsor_tier_retention_cohort.sql` | Which sponsor tiers return year-over-year at the highest rate? | Multi-step CTE, self-join on sponsor×year, cohort retention, CASE WHEN buckets | events |
| `03_revenue_per_attendee_by_region.sql` | Which regions generate the most revenue per attendee? | RANK() OVER, CTE, aggregation, ROUND(), revenue share ratio | events |
| `04_yoy_attendance_growth.sql` | Is the event portfolio growing? Which series is driving growth? | LAG() OVER (PARTITION BY series ORDER BY year), NULLIF, percentage delta | events |
| `05_registration_to_attendance_funnel.sql` | Where do we lose the most people in the event funnel? | CTE pipeline, funnel step ratios, GROUP BY event_type, HAVING | events |
| `06_lead_conversion_by_event_type.sql` | Which event types produce leads that actually close? | JOIN events × funnel, conversion rate calc, CROSS JOIN for benchmark, CASE WHEN | events + funnel |
| `07_sponsor_roi_window_functions.sql` | Which sponsors deliver the highest ROI relative to their tier? | ROW_NUMBER(), DENSE_RANK(), running total SUM() OVER, NTILE(4) PARTITION BY tier | events |
| `08_event_cost_efficiency_ranking.sql` | Which events are most cost-efficient (revenue per £ of estimated cost)? | CASE WHEN cost tiering, RANK() OVER, QUALIFY (DuckDB), data quality flag | events |
| `09_regional_cluster_analysis.sql` | Are there regional clusters that co-move in attendance trends? | CUBE aggregation, GROUPING(), multi-table JOIN, rolling AVG ROWS BETWEEN | events |
| `10_top_sponsors_anti_join_churn.sql` | Which sponsors attended last year but haven't booked this year yet? | Anti-join (LEFT JOIN WHERE NULL), NOT EXISTS alternative, sponsor recency CTE | events |
| `11_rolling_avg_attendance_trend.sql` | What's the smoothed attendance trend per series? | AVG() OVER ROWS BETWEEN 3 PRECEDING AND CURRENT ROW, LEAD() for next quarter flag | events |
| `12_cohort_repeat_sponsor_analysis.sql` | Of sponsors acquired in a given year, how many are still active 1/2/3 years later? | Cohort acquisition table, COUNT DISTINCT, pivot CASE WHEN columns, retention % | events |

---

## Running a query

```bash
# install duckdb if needed
pip install duckdb

# run a single file
duckdb -c ".read sql/01_event_portfolio_overview.sql"

# or from Python
import duckdb
conn = duckdb.connect()
df = conn.execute(open("sql/03_revenue_per_attendee_by_region.sql").read()).df()
```

## Notes on syntax choices

- **QUALIFY** (file 08) is DuckDB-specific — equivalent to wrapping the whole query in a subquery and adding a WHERE clause on the window result, but much cleaner.
- **CUBE** (file 09) is standard SQL but not widely supported in all databases — works cleanly in DuckDB and BigQuery.
- **read_csv_auto()** paths are relative — run queries from the project root directory.
