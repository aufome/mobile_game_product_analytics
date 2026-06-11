# Mobile Game Product Analytics

This repository contains an end-to-end analytical workflow for a free-to-play mobile puzzle game. The project bridges the gap between raw data, deep product insights, and data engineering architecture, explicitly tying data analysis back to actionable Product Management and Monetization strategies.

## Project Structure

The repository is organized into two main sections:
1. **Analytical Notebooks (`/notebooks`)**: Deep-dive product and monetization analysis performed in Python (pandas, matplotlib, seaborn).
2. **Production Pipeline Mockup (`/pipeline`)**: An architectural demonstration of how this static analysis translates into a production-grade automated ELT pipeline on Google Cloud Platform (GCP) using Airflow and BigQuery.

---

## 1. Analytical Notebooks

The core analysis is divided into cleanly structured Jupyter Notebooks located in the `notebooks/` folder. All code is modular, robust, and heavily focused on business implications.

- **`00_data_exploration.ipynb`**: Handles raw data ingestion, exploratory data analysis (EDA), and data cleaning (deduplication, date parsing) to create finalized datasets.
- **`01_product_analysis.ipynb`**: Explores the product side of the game.
  - Calculates D1/D3/D7 retention cohorts across countries, contextualized by cohort sizes and statistical significance.
  - Re-evaluates funnel drop-offs using **absolute volume** rather than percentages to locate the true business "churn wall".
  - Investigates win rates and session times to eliminate raw "level difficulty" as the main churn driver.
  - Analyzes **Payer vs. Non-Payer Progression**, demonstrating that paying users progress significantly deeper into the game.
  - Contains an advanced **Ad Fatigue Analysis** that explicitly filters out early-game biases (Honeymoon Phase/Survivorship Bias) to prove that early churn is *not* caused by high interstitial ad density, pointing the product team toward economy balancing instead.
- **`02_monetization_analysis.ipynb`**: Evaluates unit economics and revenue splits.
  - Highlights the game's heavily Ad-driven nature and the implications for User Acquisition scaling.
  - Computes ARPDAU, Payer Rate, and ARPPU, explicitly breaking down ad revenue by ad-type (Rewarded vs. Interstitial).
  - Provides strict data-supported product recommendations separated into *Retention, Monetization, and Analytics*.

---

## 2. Production GCP Pipeline

To demonstrate scalable data engineering workflows, the analysis is mapped out for production deployment.

### Architecture
```mermaid
graph TD
    A[Raw CSV Events] -->|1. Extract| B(Google Cloud Storage)
    B -->|2. Airflow Extraction| C(Staging Layer - BigQuery)
    C -->|3. Airflow & dbt| D(Data Marts - BigQuery)
    D -->|4. LookML| E[Looker Dashboards]
```

### The Pipeline Code
Core recurring metrics (Retention, ARPDAU) are calculated using ELT (Extract, Load, Transform) processes inside the data warehouse.

1. **Airflow Orchestration (`pipeline/dags/mobile_game_etl.py`)**: A mock Airflow DAG orchestrating the daily extraction of events from GCS into a Data Warehouse, triggering SQL transformations.
2. **Data Warehouse Transformations (`pipeline/sql/`)**: The Python analysis logic translated into **Standard SQL**. 
   - `calculate_retention.sql`: Groups user sessions into cohorts and calculates country-level D1/D3/D7 retention summaries.
   - `calculate_arpdau.sql`: Joins session arrays with purchase and ad impression tables to calculate aggregated daily ARPDAU.

### Looker Dashboards & Self-Serve Analytics
By moving the transformation logic into BigQuery Data Marts, Product Managers can leverage a Looker interface to build dashboards dynamically. This enables self-serve data segmentation (e.g., filtering ARPDAU by platform or country) without requiring custom SQL queries for every request, effectively preventing the "Dashboard-Level Analytics" bottleneck.