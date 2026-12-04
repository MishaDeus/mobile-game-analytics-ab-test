# Mobile Game Analytics: A/B Test \& Retention Analysis

## Project Overview

This project explores player behavior, engagement, retention, monetization, and the impact of a gameplay difficulty change in a synthetic casual mobile game.

The main goal was to evaluate whether making a specific game level easier could improve player retention.

The project covers the full analytics workflow:

* Synthetic data generation with Python
* Data storage and analysis in PostgreSQL
* SQL-based KPI calculations and A/B test evaluation
* Interactive dashboard development in Power BI
* Interpretation of experimental results and business recommendations

## Business Problem

A casual mobile game team wants to improve player retention by reducing frustration during gameplay.

The hypothesis is that making a difficult level easier will help more players progress through the game and encourage them to return.

The experiment focuses on **Level 5**.

## A/B Test Design

Users were randomly assigned to one of two experimental groups:

|Parameter|Group A (Control)|Group B (Treatment)|
|-|-|-|
|Level 5 pass probability|40%|90%|
|Gameplay difficulty|Higher|Lower|

The experiment evaluates the impact of the difficulty change on:

* Level 5 completion
* Number of attempts required to complete Level 5
* Day 1 retention (D1)
* Day 7 retention (D7)

## Tools \& Technologies

* **Python 3.10+** — synthetic data generation and preprocessing
* **PostgreSQL** — data storage, SQL transformations, and analytical views
* **Power BI** — interactive dashboards and data visualization
* **SQL** — funnel, retention, monetization, LTV, and statistical analysis
* **Git \& GitHub** — version control and project documentation

Install the required Python packages:

```bash
pip install -r requirements.txt
```

## Dataset

The project uses synthetic data generated with Python.

|File|Description|
|-|-|
|`users.csv`|User profiles, registration timestamps, countries, acquisition channels, and payer types|
|`events.csv`|Gameplay events, sessions, level attempts, and purchases|
|`user_experiments.csv`|A/B test group assignments|

The dataset contains approximately 10,000 users registered between January and December 2025.

**Note:** All data is synthetic. Probabilities, user behavior patterns, and monetization assumptions are illustrative and should not be interpreted as real industry benchmarks.

## Analysis \& Dashboard

The Power BI report consists of five pages.

### 1\. Overview

Provides a high-level summary of the game's key performance indicators.

![Overview Dashboard](screenshots/overview.png)

### 2\. Activity Analysis

Explores player activity and engagement over time, including daily active users and session metrics.

![Activity Dashboard](screenshots/activity.png)

### 3\. A/B Test Analysis

Compares the control and treatment groups in terms of gameplay performance and retention.

![A/B Test Dashboard](screenshots/ab\_test.png)

### 4\. Monetization \& Funnel

Examines the player conversion funnel, purchases, revenue, and cohort-based lifetime value (LTV).

![Monetization and Funnel Dashboard](screenshots/monetization\_funnel.png)

### 5\. A/B Test Results

Summarizes the experiment outcomes, statistical significance, and confidence intervals.

![A/B Test Results Dashboard](screenshots/ab\_test\_results.png)

## Key Findings

### Gameplay Impact

The difficulty adjustment had a substantial impact on Level 5 performance:

|Metric|Group A|Group B|
|-|-:|-:|
|Level 5 pass rate per attempt|40.48%|89.88%|
|Average attempts per user|2.42|1.11|
|Users completing Level 5|4,798|5,070|

Treatment group users completed Level 5 with substantially fewer attempts.

### Retention Impact

|Metric|Group A|Group B|Difference (B − A)|
|-|-:|-:|-:|
|D1 Retention|73.85%|75.01%|+1.16 pp|
|D7 Retention|32.46%|32.80%|+0.34 pp|

Although the treatment group showed slightly higher observed retention, the differences were not statistically significant.

### Statistical Results

The statistical analysis did not provide sufficient evidence of a retention improvement:

|Metric|p-value|
|-|-:|
|D1 Retention|0.18|
|D7 Retention|0.72|

The 95% confidence intervals for the retention differences included zero:

* **D1:** \[-0.55 pp, 2.88 pp]
* **D7:** \[-1.52 pp, 2.20 pp]

### Conclusion

The experiment successfully changed gameplay performance: players in the treatment group completed Level 5 more easily and required fewer attempts.

However, the experiment did not demonstrate a statistically significant improvement in D1 or D7 retention.

The results suggest that reducing difficulty at a single game level may improve progression without necessarily producing a measurable retention uplift.

Further experiments could investigate other gameplay mechanics, difficulty balancing, and longer-term engagement.

## Limitations

* The dataset is synthetic and does not represent actual player behavior.
* Experiment outcomes depend on illustrative assumptions built into the data generator.
* The analysis focuses on a single gameplay intervention.
* Statistical conclusions apply only to the generated dataset and should not be generalized to real-world mobile games.
* LTV calculations include only fully observed time horizons.

## Repository Structure

```text
mobile-game-analytics-ab-test/
│
├── README.md
├── data (generated locally via Python scripts)/
│   ├── users.csv
│   ├── events.csv
│   └── user_experiments.csv
├── python/
│   ├── generate_users.py
│   ├── generate_events.py
│   └── generate_experiments.py
├── sql/
│   ├── 01_create_tables.sql
│   ├── 02_import_data.sql
│   ├── 03_create_user_metrics.sql
│   ├── 04_create_daily_metrics.sql
│   ├── 05_create_funnel.sql
│   ├── 06_create_ltv.sql
│   └── 07_ab_test_analysis.sql
├── powerbi/
│   └── mobile_game_analytics.pbix
└── screenshots/
    ├── overview.png
    ├── activity.png
    ├── ab_test.png
    ├── monetization_funnel.png
    └── ab_test_results.png
```

## How to Reproduce the Analysis

1. Generate the synthetic dataset using the Python scripts in the `python/` directory:
   first `generate_users.py`, then `generate_events.py`.
2. Create a PostgreSQL database and execute `01_create_tables.sql`.
3. Import the generated CSV files into PostgreSQL using `02_import_data.sql`.
4. Execute the analytical SQL scripts (`03`–`07`) in numerical order to create the required views.
5. Open `mobile_game_analytics.pbix` in Power BI Desktop and connect it to the PostgreSQL database.
6. Refresh the data to explore the dashboards.

## Author

Created as a portfolio project demonstrating practical skills in data analytics, SQL, Python, A/B testing, and Power BI. By Dudich Mikhail.

