# Deployment Guide — Streamlit Cloud

## Prerequisites

- GitHub account with the repo pushed
- Streamlit Cloud account (free tier works fine)
- Kaggle API credentials (for the data download step)

## Steps

### 1. Push the repo to GitHub

```bash
git config user.name "Nithin Arisetty"
git config user.email "arisettynithin@gmail.com"
git init
git add .
git commit -m "scaffold project structure and ingest pipeline"
gh repo create dataxis-conference-roi --public --source=. --remote=origin --push
```

### 2. Deploy on Streamlit Cloud

1. Go to [share.streamlit.io](https://share.streamlit.io) and sign in with GitHub
2. Click **New app**
3. Fill in:
   - **Repository:** `arisettynithin/dataxis-conference-roi`
   - **Branch:** `main`
   - **Main file path:** `app/streamlit_app.py`
4. Click **Advanced settings** → **Secrets** and add:
   ```toml
   KAGGLE_USERNAME = "your_kaggle_username"
   KAGGLE_KEY = "your_kaggle_api_key"
   ```
5. Click **Deploy**

Streamlit Cloud will install dependencies from `requirements.txt` and boot the app.
First boot takes ~2–3 minutes. Subsequent cold starts are faster.

### 3. Trigger data ingestion (first run)

The app loads data from `data/processed/`. Since processed CSVs aren't committed to the
repo (they'd be too large and refresh from ingest anyway), you need to either:

**Option A — pre-generate and commit processed data:**
```bash
python data/ingest.py   # runs locally
git add data/processed/*.csv
git commit -m "add processed data snapshots for deployment"
git push
```

**Option B — run ingest on startup:**
Add a startup script or use Streamlit Cloud's built-in package install hook.
Not recommended for the free tier due to Kaggle download time.

**Option C (default) — fallback data:**
If `data/processed/` is empty, the app automatically generates representative
synthetic data and displays a banner. The structure and all SQL queries remain valid.

### Runtime & dependencies

- `runtime.txt` pins Python 3.11 — Streamlit Cloud respects this file directly
- `requirements.txt` uses `>=` versions so Streamlit Cloud can resolve pre-built
  wheels without compiling from source (important for packages like lxml and duckdb)
- Do **not** add `jupyter`, `ipykernel`, or `nbformat` to `requirements.txt` —
  they are not needed by the app and add significant install time

### Updating the app

```bash
git add .
git commit -m "your message"
git push
```
Streamlit Cloud auto-deploys on push to `main`. No manual trigger needed.

## Local development

```bash
pip install -r requirements.txt
python data/ingest.py          # needs KAGGLE_USERNAME + KAGGLE_KEY in env
streamlit run app/streamlit_app.py
```

App runs on `localhost:8501` by default.
