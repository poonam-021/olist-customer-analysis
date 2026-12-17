# Olist Customer Retention & Experience Analysis

**An end-to-end Business Analyst and Data Analyst case study**

**Author:** Poonam Rout
**Tools:** Python (Google Colab) | SQL | Power BI | HTML, CSS, JavaScript
**Dataset:** Brazilian E-Commerce Public Dataset by Olist (Kaggle)
**Status:** Phase 0 complete (project brief). Next: Phase 1 (data cleaning)

> This is a self-initiated portfolio project built on public data. It is not client work.

---

## Table of Contents

1. [Project Overview](#1-project-overview)
2. [Problem Statement](#2-problem-statement)
3. [Objectives and Success Criteria](#3-objectives-and-success-criteria)
4. [Business Questions](#4-business-questions)
5. [Stakeholders](#5-stakeholders)
6. [Scope](#6-scope)
7. [Data Sources](#7-data-sources)
8. [KPI Definitions](#8-kpi-definitions)
9. [Approach and Tools](#9-approach-and-tools)
10. [Hypotheses to Test](#10-hypotheses-to-test)
11. [Assumptions, Limitations and Risks](#11-assumptions-limitations-and-risks)
12. [Deliverables](#12-deliverables)
13. [Dashboard Requirements](#13-dashboard-requirements)
14. [How Insights Will Be Written](#14-how-insights-will-be-written)
15. [Repository Structure](#15-repository-structure)
16. [Project Plan and Progress](#16-project-plan-and-progress)
17. [Resume Bullet and Interview Pitch](#17-resume-bullet-and-interview-pitch)

---

## 1. Project Overview

Olist is a Brazilian online marketplace that connects small sellers with customers. The public dataset contains about **100,000 orders (2016 to 2018)** spread across **9 linked tables**: customers, orders, order items, payments, reviews, products, sellers, geolocation and a category translation table.

This project acts as an analyst working for an online marketplace. It studies **who the customers are, why most of them do not come back, and what the business can fix to keep them.**

The work follows a real analyst workflow:

```
Business problem -> Clean data (Python) -> Store and query (SQL) -> Analyse (Python)
                 -> Dashboard (Power BI) -> Present findings (Web case study)
```

## 2. Problem Statement

### In simple words

An online marketplace spends a lot of money to get new customers. But most customers buy **only once** and never return. The business does not clearly know:

- who its most valuable customers are,
- why customers do not come back, and
- which problems (for example late delivery or poor reviews) are costing it money.

This project uses past order data to answer those three things and to suggest clear actions.

### Formal version

> The marketplace has a low repeat purchase rate and limited visibility into what drives customer satisfaction and loyalty. Using order, delivery, payment and review data from about 100,000 orders, this analysis segments customers by value, identifies the factors linked to poor customer experience and one-time buying, and recommends actions to improve retention and protect revenue.

### Why this matters

Getting a new customer usually costs more than keeping an existing one. Even a small improvement in repeat purchases or delivery performance can add meaningful revenue.

## 3. Objectives and Success Criteria

| # | Objective | How success is measured |
|---|---|---|
| 1 | Build a clean, reliable, analysis-ready dataset | Documented cleaning log, row counts reconciled, no broken keys between tables |
| 2 | Segment customers by value and behaviour | RFM segments created, with size and revenue share for each |
| 3 | Measure how delivery performance affects satisfaction | Late vs on-time review scores compared, with a statistical test |
| 4 | Understand the repeat purchase problem | Repeat rate, time between orders and cohort retention measured |
| 5 | Identify revenue at risk and where to act | Revenue linked to poorly rated or late orders, by category and state |
| 6 | Communicate findings to non-technical stakeholders | Power BI dashboard, one-page executive summary, web case study |

## 4. Business Questions

Each question is tied to a decision it supports, so every analysis has a purpose.

### Q1. Who are our most valuable customers?
- **Decision supported:** Whom to target with retention offers and loyalty programmes.
- **Method:** RFM analysis (Recency, Frequency, Monetary) in SQL and Python, grouped into segments such as Champions, Loyal, At Risk and Lost.

### Q2. How many customers come back, and how quickly do they drop off?
- **Decision supported:** How serious the retention problem is, and when to run re-engagement campaigns.
- **Method:** Repeat purchase rate and monthly cohort retention.

### Q3. Does late delivery reduce customer satisfaction?
- **Decision supported:** Whether to invest in logistics improvements.
- **Hypothesis:** Late deliveries get much lower review scores than on-time deliveries.
- **Method:** Delivery delay calculated from actual vs estimated delivery date, compared with review scores, then tested statistically.

### Q4. Which product categories and states generate the most revenue, and which have the worst experience?
- **Decision supported:** Where to focus seller quality checks and logistics fixes.
- **Method:** Revenue vs average review score and late delivery rate by category and state.

### Q5. How do payment methods and instalments relate to order value?
- **Decision supported:** Payment options and promotions.
- **Method:** Payment type, instalment count and average order value.

### Q6. How are orders and revenue changing over time?
- **Decision supported:** Planning for demand peaks and measuring growth.
- **Method:** Monthly orders, revenue, new vs returning customers, and month-over-month growth.

## 5. Stakeholders

| Stakeholder | Role | What they need | How this project helps |
|---|---|---|---|
| Head of Marketing | Customer acquisition and retention | Who to target and win back | RFM segments and cohort retention |
| Head of Operations / Logistics | Delivery and seller performance | Where delivery delays hurt most | Delivery vs satisfaction analysis by state |
| Category / Seller Manager | Product and seller quality | Which categories and sellers cause bad reviews | Category performance and review analysis |
| Senior Management | Strategy and budget | Revenue impact and priorities | Executive summary and revenue at risk |

## 6. Scope

**In scope**
- All orders in the dataset (September 2016 to October 2018)
- Customer value segmentation (RFM)
- Repeat purchase and cohort retention analysis
- Delivery performance vs review score analysis
- Category, state, payment and time-trend analysis

**Out of scope**
- Marketing spend and acquisition cost (not in the data)
- Seller profit margins and product cost
- Customer demographics such as age and gender (not in the data)
- Predictive churn modelling (possible bonus extension only)
- Review text analysis (possible bonus extension only)

## 7. Data Sources

**Source:** Kaggle, "Brazilian E-Commerce Public Dataset by Olist". Currency is Brazilian Real (BRL).

| Table | What it contains |
|---|---|
| customers | One row per order's customer record, with `customer_id`, `customer_unique_id`, city and state |
| orders | Order status and timestamps (purchase, approval, delivery, estimated delivery) |
| order_items | Products in each order, seller, price and freight value |
| order_payments | Payment type, instalments and payment value |
| order_reviews | Review score (1 to 5) and review text |
| products | Product category and size details |
| sellers | Seller city and state |
| geolocation | Zip code to latitude and longitude |
| product_category_name_translation | Portuguese to English category names |

### Important data trap

`customer_id` is **unique for every order**, so it cannot be used to count repeat customers. The real person is identified by **`customer_unique_id`**. All retention, repeat-rate and RFM analysis must use `customer_unique_id`. Using the wrong column would show a repeat rate of almost zero.

### Known data issues to handle
- Orders with status other than "delivered" (cancelled, unavailable, in transit) must be treated carefully
- Missing delivery dates for undelivered orders
- Some orders have multiple items, multiple payments or multiple reviews, which can duplicate revenue when tables are joined
- Product categories with no English translation
- Duplicate records in the geolocation table
- The last months of 2018 have incomplete data, which can distort trends

## 8. KPI Definitions

| KPI | Formula | Why it matters |
|---|---|---|
| Total Revenue | Sum of item price (and optionally freight) for delivered orders | Business size |
| Total Orders | Count of distinct order IDs | Demand |
| Average Order Value (AOV) | Revenue / number of orders | Spending per order |
| Unique Customers | Count of distinct `customer_unique_id` | True customer base |
| Repeat Purchase Rate | Customers with 2 or more orders / total unique customers x 100 | Core retention measure |
| Average Review Score | Mean of review scores (1 to 5) | Customer satisfaction |
| Delivery Delay (days) | Actual delivery date minus estimated delivery date | Delivery performance |
| Late Delivery % | Orders delivered after the estimated date / delivered orders x 100 | Logistics quality |
| Average Delivery Time | Delivered date minus purchase date, in days | Speed of fulfilment |
| Revenue at Risk | Revenue from orders with a review score of 1 or 2, or delivered late | Money exposed to churn |
| Recency | Days since a customer's last order (from a fixed reference date) | RFM component |
| Frequency | Number of orders per customer | RFM component |
| Monetary | Total spend per customer | RFM component |

**Definition rules**
- Revenue and delivery KPIs use **delivered orders only**.
- Retention and RFM use **`customer_unique_id`**.
- The RFM reference date is one day after the last order date in the data.
- Orders with several items are aggregated before joining to avoid double counting.
- If an order has several reviews, use the latest one.

## 9. Approach and Tools

| Stage | Tool | What happens | Output |
|---|---|---|---|
| 1. Clean and prepare | Python (Pandas) in Google Colab | Fix data types and dates, handle nulls, translate categories, calculate delivery metrics, validate keys | Clean CSVs and cleaning log |
| 2. Store and query | SQL (PostgreSQL or MySQL) | Create tables, load data, answer business questions with joins, CTEs and window functions | `queries.sql` |
| 3. Analyse | Python (Pandas, Seaborn, SciPy) | RFM scoring, cohort retention, hypothesis tests | Analysis notebook |
| 4. Visualise | Power BI | Connect to SQL, write DAX measures, build stakeholder-focused pages | `.pbix` file and screenshots |
| 5. Communicate | HTML, CSS, JavaScript | Case study page: Problem, Approach, Findings, Recommendations | Hosted web page |

**SQL skills this project will show:** multi-table JOINs, CTEs, `GROUP BY` with `HAVING`, window functions (`ROW_NUMBER`, `RANK`, `LAG`, `NTILE`), date functions and `CASE` logic.

## 10. Hypotheses to Test

| ID | Null hypothesis (H0) | Test |
|---|---|---|
| H1 | Late and on-time deliveries have the same average review score | t-test or Mann-Whitney U test |
| H2 | Review score is not related to delivery delay | Correlation test |
| H3 | Repeat customers and one-time customers have the same average first-order value | t-test or Mann-Whitney U test |

For each test, report the p-value, the size of the effect, and a plain-English conclusion. A result can be statistically significant but still small in practice, and it should be described that way.

## 11. Assumptions, Limitations and Risks

**Assumptions**
- `customer_unique_id` identifies one real customer.
- Orders with status "delivered" represent completed sales.
- The dataset is a sample of Olist's activity and is accurate for the period covered.

**Limitations**
- The data has no marketing cost, profit margin or customer demographics, so profitability and acquisition cost cannot be analysed.
- It covers only 2016 to 2018, and the first and last months are incomplete.
- The repeat purchase rate is very low, so segment sizes for loyal customers are small.
- Findings show association, not proof of cause. For example, late deliveries and low reviews move together, but other factors may also play a role.
- Review scores are optional and not all customers leave one.

**Risks and mitigations**

| Risk | Mitigation |
|---|---|
| Using `customer_id` instead of `customer_unique_id` | Document the rule and check it in every query and notebook |
| Revenue double counting after joins | Aggregate items, payments and reviews to order level before joining |
| Incomplete months distorting trends | Exclude or flag partial months in trend charts |
| Scope creep (churn model, text analysis) | Treat as optional extensions after the core project is done |

## 12. Deliverables

1. Project brief (this README)
2. Cleaned datasets and data cleaning log
3. SQL script with commented business queries
4. Python analysis notebook with RFM, cohort analysis and hypothesis tests
5. Power BI dashboard (`.pbix`) with screenshots
6. One-page executive summary
7. Web case study page (HTML, CSS, JavaScript)
8. Final README with findings and recommendations

## 13. Dashboard Requirements

Written before building, so the dashboard is designed around stakeholder questions.

**Page 1: Executive Overview**
- KPI cards: Revenue, Orders, Unique Customers, AOV, Repeat Purchase Rate, Average Review Score
- Monthly revenue and orders trend
- Slicers: Year, State, Product Category

**Page 2: Customer Segments (RFM)**
- Customers and revenue share by segment
- Segment profile table (average recency, frequency, spend)
- Cohort retention heatmap

**Page 3: Delivery and Satisfaction**
- Review score for on-time vs late orders
- Late delivery % by state (map or bar chart)
- Revenue at risk and a short insight box

**Page 4: Products and Payments**
- Top categories by revenue vs average review score
- Payment type and instalment distribution
- Categories with high revenue but low satisfaction highlighted

**Design rules:** consistent colours, no more than 5 to 6 visuals per page, titles that state the insight (for example, "Late deliveries cut review scores by X points"), and a short insight text box on every page.

## 14. How Insights Will Be Written

Every finding in the final report will follow this structure:

> **Insight:** What the data shows, with the number.
> **Impact:** Why it matters to the business.
> **Recommendation:** What to do about it.
> **Confidence:** High, medium or low, based on sample size.

*Example format (placeholder numbers, to be replaced with real results):* Late deliveries receive an average review score of [X] compared with [Y] for on-time orders, putting [Z]% of revenue at risk. Prioritise logistics improvements in [State A] and [State B].

## 15. Repository Structure

```
olist-customer-analysis/
├── data/
│   ├── raw/            (original Kaggle files, never edited)
│   └── cleaned/        (cleaned CSVs from Python)
├── docs/
│   ├── executive_summary.pdf
│   └── data_cleaning_log.md
├── python/
│   ├── 01_data_cleaning.ipynb
│   └── 02_analysis.ipynb
├── sql/
│   ├── create_tables.sql
│   └── business_queries.sql
├── powerbi/
│   ├── olist_dashboard.pbix
│   └── screenshots/
├── web/
│   ├── index.html
│   ├── style.css
│   └── script.js
└── README.md
```

## 16. Project Plan and Progress

| Phase | Task | Estimated time | Status |
|---|---|---|---|
| 0 | Project brief | 1 to 2 hours | Done |
| 1 | Data cleaning in Google Colab | 3 to 4 hours | To do |
| 2 | SQL setup and business queries | 4 to 5 hours | To do |
| 3 | Python analysis (RFM, cohorts, hypothesis tests) | 3 to 4 hours | To do |
| 4 | Power BI dashboard | 5 to 6 hours | To do |
| 5 | Web case study | 2 to 3 hours | To do |
| 6 | Final README, GitHub upload, resume | 1 to 2 hours | To do |

## 17. Resume Bullet and Interview Pitch

**Resume bullet**

> Led a self-initiated, end-to-end customer analytics case study on 100,000+ e-commerce orders across 9 relational tables: cleaned data in Python, wrote SQL queries using joins, CTEs and window functions, performed RFM segmentation and cohort retention analysis, tested the impact of late delivery on customer satisfaction, built a 4-page Power BI dashboard with DAX measures, and delivered retention and logistics recommendations through a web case study.

**30-second interview pitch**

> "I analysed about 100,000 orders from a Brazilian e-commerce marketplace, acting as an analyst for the business. The main problem was that most customers buy only once. I cleaned the data in Python, used SQL across nine linked tables, segmented customers with RFM, and showed that late deliveries sharply reduce review scores. I then built a Power BI dashboard and a web case study with recommendations on logistics and customer retention."

**Questions to be ready for**

| Question | What to cover |
|---|---|
| Why did you choose this dataset? | Customer retention is a real business problem, and the multi-table structure lets me show real SQL skills |
| What was the trickiest data problem? | `customer_id` vs `customer_unique_id`, and avoiding double counting after joins |
| How did you define a valuable customer? | RFM scoring, with clear segment definitions |
| What was your key insight? | State the number, the impact and the recommendation |
| What are the limitations? | No cost, margin or demographic data; association not causation; incomplete months |
| What would you do next? | Build a churn prediction model and analyse review text |

---

**Author:** Poonam Rout
