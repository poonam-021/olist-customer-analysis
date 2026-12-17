# Olist Customer Retention & Experience Analysis

**An end-to-end Business Analyst and Data Analyst case study** | Author: Poonam Rout

**Tools:** Python (Pandas, SciPy, Seaborn) | PostgreSQL | SQL | Power BI (DAX) | HTML, CSS, JavaScript

**Live case study:** https://github.com/poonam-021/olist-customer-analysis

> Self-initiated portfolio project on public data. It is not client work.

---

## Overview

About 97% of customers on the Olist marketplace buy only once. This project cleans nine linked tables (about 100,000 orders, 2016 to 2018), stores them in PostgreSQL, analyses them with SQL and Python, and presents the results in a four-page Power BI dashboard and a web case study.

The aim is to answer three business questions:

1. Who are the most valuable customers?
2. Why do customers not come back?
3. Which problems (such as late delivery) cost the business money, and what should be done about them?

## Key findings

| # | Finding | Evidence | Recommendation |
|---|---|---|---|
| 1 | **97% of customers buy only once** | 90,557 of 93,358 customers ordered once; repeat rate is 3.00% | Track repeat rate as the headline KPI |
| 2 | **Revenue sits with one-time big spenders** | Two big-spender segments hold about 58% of revenue; all repeat segments together about 5.5% | Test a win-back offer on the roughly 13,800 lapsed big spenders (about R$3.8M of past revenue) |
| 3 | **Late delivery wrecks reviews** | Late orders average 2.27 stars vs 4.29 on time; 62.4% vs 9.3% get a 1 or 2 star review | Fix deliveries that are 4 or more days late first |
| 4 | **Lateness is about distance** | 90.6% of sellers are in five states; cross-state orders take 14.7 days vs 7.5 and are late 8.05% vs 4.50% of the time; Rio de Janeiro has 22.9% of all late orders | Add sellers or regional fulfilment for Rio de Janeiro and Bahia |
| 5 | **Unhappy customers still return** | Repeat rate 2.53% after a late first order vs 3.03% (p = 0.024, small effect); by first review score 2.7% to 3.1% (p = 0.09, not significant) | Treat logistics and retention as separate levers |
| 6 | **What people buy first matters most** | Repeat rate ranges from 1.66% (electronics) to 8.88% (home appliances) | Target cross-sell by first-purchase category; test reorder reminders for beauty (a hypothesis) |

Headline numbers: 96,478 delivered orders, R$13.22M item revenue, average order R$137.04, average review 4.16, late deliveries 6.77%. About 17.6% of revenue (R$2.33M) comes from orders that were late or rated 1 or 2 stars. This is exposure, not lost revenue.

## Dashboard preview

| | |
|---|---|
| ![Executive overview](powerbi/screenshots/dashboard-1-overview.png) | ![Customer segments](powerbi/screenshots/dashboard-2-segments.png) |
| ![Delivery and satisfaction](powerbi/screenshots/dashboard-3-delivery.png) | ![Products and payments](powerbi/screenshots/dashboard-4-products.png) |

## Workflow

```
Kaggle CSVs -> Python cleaning (Colab) -> PostgreSQL -> SQL analysis -> Python statistics -> Power BI -> Web case study
```

1. **Clean (Python):** fixed dates and text, removed duplicates, built delivery features, validated keys. See `docs/data_cleaning_log.md`.
2. **Store (PostgreSQL):** eight tables with primary and foreign keys, plus views used by Power BI.
3. **Analyse (SQL):** joins, CTEs and window functions (LAG, RANK, NTILE, ROW_NUMBER) for RFM segments, cohort retention, delivery, category and payment analysis.
4. **Test (Python):** five hypothesis tests, each reported with an effect size. See `docs/hypothesis_test_results.md`.
5. **Visualise (Power BI):** four pages connected to PostgreSQL; DAX measures are in `powerbi/measures.dax`.
6. **Communicate (HTML, CSS, JavaScript):** a one-page case study with a state comparison tool and dark mode.

All key numbers were reconciled across Python, SQL and Power BI and match exactly.

## Repository structure

```
olist-customer-analysis/
├── data/
│   ├── raw/              original Kaggle files (not uploaded)
│   └── cleaned/          cleaned CSVs from the Python step
├── docs/
│   ├── project_brief.md
│   ├── data_cleaning_log.md
│   └── hypothesis_test_results.md
├── python/
│   ├── 01_data_cleaning.ipynb
│   ├── 02_analysis.ipynb
│   └── outputs/          charts and result tables from the analysis
├── sql/
│   ├── create_tables.sql
│   └── business_queries.sql
├── powerbi/
│   ├── olist_dashboard.pbix
│   ├── measures.dax
│   └── screenshots/
├── web/
│   ├── index.html
│   ├── style.css
│   ├── script.js
│   └── images/
└── README.md
```

## How to reproduce

1. **Get the data.** Download "Brazilian E-Commerce Public Dataset by Olist" from Kaggle (nine CSV files).
2. **Clean.** In Google Colab, run `python/01_data_cleaning.ipynb` and upload the Kaggle zip when asked. It produces `olist_cleaned.zip` (eight cleaned CSVs and a log).
3. **Create the database.** In PostgreSQL, create a database called `olist_db`, then run `sql/create_tables.sql`.
4. **Load the data.** Import the cleaned CSVs in this order, with header on: customers, sellers, products, geolocation, orders, order_items, order_payments, order_reviews.
5. **Run the analysis.** Run the queries in `sql/business_queries.sql` one section at a time. Sections 0, 4 and 15 create views that Power BI uses.
6. **Statistics and charts.** Run `python/02_analysis.ipynb` in Colab and upload `olist_cleaned.zip`.
7. **Dashboard.** Open `powerbi/olist_dashboard.pbix`, then use **Transform data > Data source settings** to point it at your own PostgreSQL server and database.

Expected row counts after loading: customers 99,441; sellers 3,095; products 32,951; geolocation 19,015; orders 99,441; order_items 112,650; order_payments 103,883; order_reviews 98,673.

## Key data decisions

- **`customer_unique_id`, not `customer_id`.** `customer_id` is new for every order, so it cannot count repeat customers. There are 99,441 customer_ids but only 96,096 real customers.
- **No double counting.** Items, payments and reviews are combined to one row per order before joining.
- **One review per order.** The latest review is kept (551 rows removed).
- **Incomplete months excluded.** Trend charts use January 2017 to August 2018, because September to December 2016 and September to October 2018 have very few orders.
- **Deterministic RFM.** NTILE uses `customer_unique_id` as a tie-breaker, so segment counts are identical on every run.

## Hypothesis tests (summary)

| Test | Result | Meaning |
|---|---|---|
| Late vs on-time review scores | p < 0.001, rank-biserial -0.64 | Large effect |
| Delay vs review score | rho = -0.18 | Weak overall: the damage starts once the promised date passes |
| First-order value, repeat vs one-time | p < 0.001, rank-biserial -0.04 | Significant but negligible |
| Late first order vs repeat purchase | p = 0.024, -0.5 points | Small effect, weak evidence |
| First review score vs repeat purchase | p = 0.090 | Not significant |

## Limitations

- No marketing spend, margins or customer demographics, so profitability and acquisition cost cannot be analysed.
- About two years of data, with incomplete first and last months.
- Results show association, not proven cause.
- "Late" counts whole days, so a delivery under 24 hours late counts as on time.
- Category review averages in SQL are per item row; the dashboard averages per order.
- Recency in the RFM view is measured from 17 October 2018, but the data is complete only to August 2018. Segment rankings are unaffected, but absolute day counts are overstated by about 1.5 months.

## Data source

Olist Brazilian E-Commerce Public Dataset, published on Kaggle. The raw data is not included in this repository; please download it from Kaggle and follow the Kaggle licence terms.

## Contact

Poonam Rout | [LinkedIn](https://www.linkedin.com/in/poonam-rout-0a743831a/) | poonamrout7786@gmail.com
