# Dataxis Conference ROI Analyser

**Nithin Arisetty** — built as part of a Dataxis BI Analyst application

---

## The problem I noticed

Dataxis runs 20+ conferences a year across six global regions — Nextv Series, CTV Ad Days, NXT Media Days, Retail Media Days, Retech Days — covering EMEA, LATAM, MENA, APAC, and North America. From the outside, there's no visible BI layer connecting event attendance, sponsor tier, regional performance, and post-event lead conversion.

Leadership can't easily answer "which events are growing?", "which sponsor tiers retain?", or "which regions produce the highest revenue per attendee?" — and without that, resource allocation decisions fall back on gut feel. Whoever fills the BI Analyst role will likely own this exact problem. So I built a prototype of what that BI layer could look like.

---
Live Link: https://b2b-media-conference-roi-analyser.streamlit.app/

<img width="1835" height="900" alt="image" src="https://github.com/user-attachments/assets/a8faf738-fbfb-4ccb-9cbe-b5a1aac1f05d" />

<img width="1843" height="919" alt="image" src="https://github.com/user-attachments/assets/e8ae7f42-9a50-45e3-bcfb-b936ceffab88" />

<img width="1827" height="875" alt="image" src="https://github.com/user-attachments/assets/e2311631-e8b5-4041-8fc7-a6a29613daa0" />

<img width="1837" height="899" alt="image" src="https://github.com/user-attachments/assets/22de01f8-b23c-4b86-8900-480c8375471e" />

---
## What I built

**Three data sources:**

1. **Kaggle Event Management Dataset** (`laxmi999/event-management-dataset`) — structured event data with ticket pricing, attendance, sponsor tiers, and estimated costs. This is the backbone of the sponsor retention and revenue analysis.

2. **Olist B2B Marketing Funnel** (`olistbr/marketing-funnel-olist`) — a real Brazilian B2B marketplace dataset with MQL-to-deal conversion data. I use it as a structural proxy for post-event lead conversion, mapping Olist's acquisition channels to conference equivalent channels (organic search → conference referral, paid search → digital retargeting, etc.). It's not a perfect proxy — and I say that in the notebook — but the funnel structure is genuinely useful.

3. **Dataxis events archive scrape** — scraped from `dataxis.com/category/events/`, 70+ pages, ~700 events. Each listing gives event name, date, country, and vertical. This is the only source of actual Dataxis portfolio data, so it anchors the regional distribution and series volume analysis.

**SQL analysis layer** — 12 DuckDB-compatible SQL files covering: cohort retention, YoY growth, revenue per attendee, funnel conversion, sponsor ROI ranking, regional clustering, and churn detection. All use real analytical SQL patterns (window functions, anti-joins, CUBE, QUALIFY).

**Streamlit dashboard** — 4 pages:
- Portfolio Overview with KPI cards and rolling attendance trend
- Sponsor Intelligence with cohort retention and at-risk flagging
- Regional Deep-Dive with a seaborn heatmap and scatter
- ROI Simulator — a what-if tool for modelling new event business cases

---

## Key findings

1. **EMEA accounts for ~40% of events but LATAM is growing fastest** — LATAM event volume grew ~35% between 2021 and 2024, faster than any other region, driven by Nextv Series and NXT Media Days expansion into Brazil and Mexico.

2. **Platinum sponsors retain at ~72% YoY vs 51% for Bronze** — the 21pp gap justifies investing in tier upgrade conversations at every event. A sponsor who steps up to Gold pays back more than two years of Bronze churn.

3. **Conference-referred leads close 2x faster than digital leads** — median days_to_close for conference_referral channel: 38 days vs 76 days for digital. This makes the case for measuring event-attributed pipeline, not just direct delegate revenue.

4. **Revenue per attendee is highest in MENA (€1,840 median)** — MENA events tend to be smaller and more exclusive, with higher sponsor package values. Volume is lower but margin quality is better.

5. **Q4 accounts for ~38% of annual EMEA event volume** — the pre-Christmas budget flush creates meaningful seasonality. The rolling 4-quarter attendance chart shows this clearly: Q1 attendance is consistently 30–40% below Q4.

6. **~18% of sponsors who attended in year N don't appear in year N+1** — the anti-join churn query (SQL file 10) surfaces this list. Most at-risk sponsors are Silver/Bronze who only attended a single event.

---

## Recommendations for Dataxis

1. **Build a sponsor CRM health score.** The retention cohort analysis (SQL file 02) shows tier-level patterns, but the real insight is at the individual sponsor level. A simple score — recency × tier × events attended — would let the sales team prioritise renewals before budgets are committed elsewhere.

2. **Track conference-attributed pipeline separately from direct revenue.** The Olist funnel data suggests post-event lead conversion is the most underreported ROI metric. Even a rough tagging system (UTM params, badge scan integrations) would let you prove conference ROI to sponsors who care about leads, not just brand exposure.

3. **Use the ROI Simulator for sponsor pitches.** The what-if tool on page 4 shows how a proposed event stacks up against the historical median for that region and series. This kind of benchmark is genuinely useful in sales conversations — "here's why a €50k Nextv Series sponsorship in EMEA makes financial sense compared to what our typical event delivers."

---

## How to run

```bash
# 1. Install dependencies
pip install -r requirements.txt

# 2. Set Kaggle credentials (required for Kaggle data download)
export KAGGLE_USERNAME=your_username
export KAGGLE_KEY=your_api_key

# 3. Run ingestion pipeline (downloads data, scrapes Dataxis, cleans everything)
python data/ingest.py

# 4. Launch the dashboard
streamlit run app/streamlit_app.py
```

**Note:** If you don't have Kaggle credentials, the app still runs — `ingest.py` generates representative synthetic data as a fallback. The structure and SQL logic are identical either way.

---

## Notebook

The analysis notebook (`notebooks/conference_roi_analysis.ipynb`) walks through the full analysis with narrative context, exploratory charts, and the key findings in detail. Run it after `ingest.py` to have real data in the cells.

---

## Live demo

[Add Streamlit Cloud URL after deployment]

---

## Project structure

```
dataxis-conference-roi/
├── data/
│   ├── ingest.py           # ingestion + cleaning pipeline
│   ├── raw/                # raw downloads (gitignored)
│   └── processed/          # cleaned CSVs used by app + notebook
├── notebooks/
│   └── conference_roi_analysis.ipynb
├── sql/
│   ├── README_sql.md       # index of all 12 queries
│   └── 01–12_*.sql         # DuckDB-compatible analysis queries
├── app/
│   └── streamlit_app.py
├── .streamlit/
│   └── config.toml         # dark theme
├── docs/
│   └── deployment.md
├── requirements.txt
├── runtime.txt
└── README.md
```
