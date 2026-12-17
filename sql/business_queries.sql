-- =====================================================================
-- Olist Customer Retention & Experience Analysis
-- Phase 2B: Business queries (PostgreSQL)
-- Author: Poonam Rout
--
-- HOW TO RUN: select ONE query at a time (highlight it) and press F5.
-- Running the whole file at once only shows the last result.
--
-- RULES USED IN EVERY QUERY
--  * Revenue = SUM(item price) for DELIVERED orders only (freight excluded)
--  * Customers are identified by customer_unique_id, NEVER customer_id
--  * Items are aggregated to order level BEFORE joining, to avoid
--    double counting revenue
-- =====================================================================


-- =====================================================================
-- 0. FOUNDATION VIEW: one row per delivered order
-- Reused by every query below and by Power BI.
-- =====================================================================
CREATE OR REPLACE VIEW vw_order_summary AS
SELECT
    o.order_id,
    c.customer_unique_id,
    c.customer_state,
    o.order_purchase_timestamp,
    o.purchase_month,
    o.purchase_year,
    oi.items_revenue,
    oi.freight,
    oi.item_count,
    r.review_score,
    o.delivery_days,
    o.delay_days,
    o.is_late
FROM orders o
JOIN customers c
    ON c.customer_id = o.customer_id
JOIN (
        SELECT order_id,
               SUM(price)         AS items_revenue,
               SUM(freight_value) AS freight,
               COUNT(*)           AS item_count
        FROM order_items
        GROUP BY order_id
     ) oi
    ON oi.order_id = o.order_id
LEFT JOIN order_reviews r
    ON r.order_id = o.order_id
WHERE o.order_status = 'delivered';


-- ---------------------------------------------------------------------
-- 0a. Sanity check: the view should contain every delivered order
-- Expected: both numbers equal 96,478
-- ---------------------------------------------------------------------
SELECT
    (SELECT COUNT(*) FROM orders WHERE order_status = 'delivered') AS delivered_in_orders,
    (SELECT COUNT(*) FROM vw_order_summary)                        AS rows_in_view;


-- =====================================================================
-- 1. HEADLINE KPIs
-- Business question: how big is the business and how healthy is it?
-- =====================================================================
SELECT
    COUNT(*)                                   AS delivered_orders,
    COUNT(DISTINCT customer_unique_id)         AS unique_customers,
    ROUND(SUM(items_revenue), 2)               AS total_revenue,
    ROUND(AVG(items_revenue), 2)               AS avg_order_value,
    ROUND(AVG(review_score), 2)                AS avg_review_score,
    ROUND(100.0 * AVG(is_late), 2)             AS late_delivery_pct,
    ROUND(AVG(delivery_days), 1)               AS avg_delivery_days
FROM vw_order_summary;


-- =====================================================================
-- 2. REPEAT PURCHASE RATE  (the core business problem)
-- Business question: how many customers ever come back?
-- Expected: about 93,358 customers and a rate close to 3.0%
-- =====================================================================
WITH customer_orders AS (
    SELECT customer_unique_id, COUNT(*) AS orders_placed
    FROM vw_order_summary
    GROUP BY customer_unique_id
)
SELECT
    COUNT(*)                                          AS total_customers,
    COUNT(*) FILTER (WHERE orders_placed = 1)         AS one_time_customers,
    COUNT(*) FILTER (WHERE orders_placed >= 2)        AS repeat_customers,
    ROUND(100.0 * COUNT(*) FILTER (WHERE orders_placed >= 2) / COUNT(*), 2) AS repeat_rate_pct
FROM customer_orders;


-- ---------------------------------------------------------------------
-- 2a. How long do repeat customers take to come back?  (uses LAG)
-- ---------------------------------------------------------------------
WITH ordered AS (
    SELECT
        customer_unique_id,
        order_purchase_timestamp,
        LAG(order_purchase_timestamp) OVER (
            PARTITION BY customer_unique_id
            ORDER BY order_purchase_timestamp
        ) AS previous_order
    FROM vw_order_summary
)
SELECT
    COUNT(*)                                                                         AS repeat_orders,
    ROUND(AVG(EXTRACT(EPOCH FROM (order_purchase_timestamp - previous_order)) / 86400)::numeric, 1) AS avg_days_between_orders,
    ROUND((PERCENTILE_CONT(0.5) WITHIN GROUP (
        ORDER BY EXTRACT(EPOCH FROM (order_purchase_timestamp - previous_order)) / 86400
    ))::numeric, 1)                                                                  AS median_days_between_orders
FROM ordered
WHERE previous_order IS NOT NULL;


-- =====================================================================
-- 3. MONTHLY TREND with month-over-month growth (LAG) and running total
-- Business question: is the business growing?
-- NOTE: the first months (2016) and last months (late 2018) are
-- incomplete in this dataset, so they are excluded. Adjust the BETWEEN
-- range after checking your own monthly counts.
-- =====================================================================
WITH monthly AS (
    SELECT
        purchase_month,
        COUNT(*)           AS orders,
        SUM(items_revenue) AS revenue
    FROM vw_order_summary
    WHERE purchase_month BETWEEN '2017-01' AND '2018-08'
    GROUP BY purchase_month
)
SELECT
    purchase_month,
    orders,
    ROUND(revenue, 2) AS revenue,
    ROUND(100.0 * (revenue - LAG(revenue) OVER (ORDER BY purchase_month))
          / NULLIF(LAG(revenue) OVER (ORDER BY purchase_month), 0), 2) AS mom_growth_pct,
    ROUND(SUM(revenue) OVER (ORDER BY purchase_month), 2)            AS running_revenue
FROM monthly
ORDER BY purchase_month;


-- =====================================================================
-- 4. RFM SEGMENTATION
-- Business question: who are the most valuable customers?
--
-- R = Recency   (days since last order, reference date = last order + 1)
-- F = Frequency (number of delivered orders)
-- M = Monetary  (total item revenue)
-- Scores are 1 to 5. Because ~97% of customers have only 1 order,
-- frequency is scored by rule (1 order = 1, 2 orders = 3, 3+ = 5)
-- instead of NTILE, which would split identical values arbitrarily.
-- Saved as a view so Power BI can use it directly.
-- NTILE needs a tie-breaker (customer_unique_id): many customers share the
-- same recency day, and without it PostgreSQL may split them differently on
-- each run, so segment counts could shift by a few customers.
-- =====================================================================
CREATE OR REPLACE VIEW vw_customer_rfm AS
WITH ref AS (
    SELECT MAX(order_purchase_timestamp)::date + 1 AS ref_date
    FROM vw_order_summary
),
cust AS (
    SELECT
        customer_unique_id,
        MAX(order_purchase_timestamp)::date AS last_order_date,
        COUNT(*)                            AS frequency,
        SUM(items_revenue)                  AS monetary
    FROM vw_order_summary
    GROUP BY customer_unique_id
),
scored AS (
    SELECT
        c.customer_unique_id,
        (r.ref_date - c.last_order_date)                       AS recency_days,
        c.frequency,
        c.monetary,
        NTILE(5) OVER (ORDER BY (r.ref_date - c.last_order_date) DESC, c.customer_unique_id) AS r_score,
        CASE WHEN c.frequency = 1 THEN 1
             WHEN c.frequency = 2 THEN 3
             ELSE 5 END                                        AS f_score,
        NTILE(5) OVER (ORDER BY c.monetary, c.customer_unique_id) AS m_score
    FROM cust c
    CROSS JOIN ref r
)
SELECT
    *,
    CASE
        WHEN f_score >= 3 AND r_score >= 4 THEN 'Champions'
        WHEN f_score >= 3 AND r_score >= 2 THEN 'Loyal Repeat'
        WHEN f_score >= 3                  THEN 'At Risk Repeat'
        WHEN r_score >= 4 AND m_score >= 4 THEN 'Recent Big Spenders'
        WHEN r_score >= 4                  THEN 'Recent One-time'
        WHEN r_score <= 2 AND m_score >= 4 THEN 'Lapsed Big Spenders'
        WHEN r_score <= 2                  THEN 'Lost One-time'
        ELSE 'Mid-term One-time'
    END AS segment
FROM scored;


-- ---------------------------------------------------------------------
-- 4a. Segment summary: size and revenue share of each segment
-- ---------------------------------------------------------------------
SELECT
    segment,
    COUNT(*)                                                  AS customers,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2)        AS pct_of_customers,
    ROUND(SUM(monetary), 2)                                   AS revenue,
    ROUND(100.0 * SUM(monetary) / SUM(SUM(monetary)) OVER (), 2) AS pct_of_revenue,
    ROUND(AVG(recency_days), 0)                               AS avg_recency_days,
    ROUND(AVG(monetary), 2)                                   AS avg_spend
FROM vw_customer_rfm
GROUP BY segment
ORDER BY revenue DESC;


-- =====================================================================
-- 5. COHORT RETENTION
-- Business question: of customers who first bought in month X, how many
-- bought again in month X+1, X+2, ... ?
-- Month 0 is always 100% (the first purchase month).
-- =====================================================================
WITH first_order AS (
    SELECT
        customer_unique_id,
        DATE_TRUNC('month', MIN(order_purchase_timestamp)) AS cohort_month
    FROM vw_order_summary
    GROUP BY customer_unique_id
),
activity AS (
    SELECT DISTINCT
        customer_unique_id,
        DATE_TRUNC('month', order_purchase_timestamp) AS active_month
    FROM vw_order_summary
),
cohort AS (
    SELECT
        f.cohort_month,
        (EXTRACT(YEAR FROM AGE(a.active_month, f.cohort_month)) * 12
         + EXTRACT(MONTH FROM AGE(a.active_month, f.cohort_month)))::int AS month_number,
        COUNT(DISTINCT a.customer_unique_id) AS customers
    FROM first_order f
    JOIN activity a ON a.customer_unique_id = f.customer_unique_id
    GROUP BY f.cohort_month, month_number
)
SELECT
    cohort_month::date AS cohort_month,
    month_number,
    customers,
    ROUND(100.0 * customers /
          FIRST_VALUE(customers) OVER (PARTITION BY cohort_month ORDER BY month_number), 2) AS retention_pct
FROM cohort
WHERE cohort_month >= DATE '2017-01-01'
ORDER BY cohort_month, month_number;


-- =====================================================================
-- 6. DELIVERY PERFORMANCE vs CUSTOMER SATISFACTION
-- Business question: does late delivery hurt reviews?
-- =====================================================================

-- 6a. Late vs on-time
SELECT
    CASE WHEN is_late = 1 THEN 'Late' ELSE 'On time' END AS delivery_status,
    COUNT(*)                                             AS orders,
    ROUND(AVG(review_score), 2)                          AS avg_review_score,
    ROUND(100.0 * COUNT(*) FILTER (WHERE review_score <= 2) / COUNT(review_score), 2) AS pct_low_reviews
FROM vw_order_summary
WHERE review_score IS NOT NULL
  AND is_late IS NOT NULL
GROUP BY 1
ORDER BY 1 DESC;


-- 6b. By how late? (delay buckets)
SELECT
    CASE
        WHEN delay_days <= -7 THEN '1. Early by 7+ days'
        WHEN delay_days <= 0  THEN '2. Early by 0-6 days (on time)'
        WHEN delay_days <= 3  THEN '3. Late 1-3 days'
        WHEN delay_days <= 7  THEN '4. Late 4-7 days'
        ELSE                       '5. Late 8+ days'
    END AS delay_bucket,
    COUNT(*)                    AS orders,
    ROUND(AVG(review_score), 2) AS avg_review_score
FROM vw_order_summary
WHERE review_score IS NOT NULL
  AND delay_days IS NOT NULL
GROUP BY 1
ORDER BY 1;


-- 6c. Revenue at risk: late deliveries OR 1-2 star reviews
SELECT
    ROUND(SUM(items_revenue), 2) AS total_revenue,
    ROUND(SUM(items_revenue) FILTER (WHERE is_late = 1 OR review_score <= 2), 2) AS revenue_at_risk,
    ROUND(100.0 * SUM(items_revenue) FILTER (WHERE is_late = 1 OR review_score <= 2)
          / SUM(items_revenue), 2) AS pct_revenue_at_risk
FROM vw_order_summary;


-- =====================================================================
-- 7. PRODUCT CATEGORY PERFORMANCE  (uses RANK)
-- Business question: which categories earn the most, and which have
-- poor customer experience?
-- =====================================================================
SELECT
    p.product_category_name_english                        AS category,
    ROUND(SUM(oi.price), 2)                                AS revenue,
    COUNT(DISTINCT oi.order_id)                            AS orders,
    ROUND(AVG(s.review_score), 2)                          AS avg_review_score,
    ROUND(100.0 * AVG(s.is_late), 2)                       AS late_delivery_pct,
    RANK() OVER (ORDER BY SUM(oi.price) DESC)              AS revenue_rank
FROM order_items oi
JOIN vw_order_summary s ON s.order_id   = oi.order_id
JOIN products p         ON p.product_id = oi.product_id
GROUP BY p.product_category_name_english
ORDER BY revenue DESC
LIMIT 15;


-- =====================================================================
-- 8. STATE PERFORMANCE
-- Business question: where does delivery hurt the most?
-- =====================================================================
SELECT
    customer_state,
    COUNT(*)                          AS orders,
    ROUND(SUM(items_revenue), 2)      AS revenue,
    ROUND(AVG(delivery_days), 1)      AS avg_delivery_days,
    ROUND(100.0 * AVG(is_late), 2)    AS late_delivery_pct,
    ROUND(AVG(review_score), 2)       AS avg_review_score
FROM vw_order_summary
GROUP BY customer_state
HAVING COUNT(*) >= 300
ORDER BY late_delivery_pct DESC;


-- =====================================================================
-- 9. PAYMENT BEHAVIOUR
-- Business question: how do customers pay?
-- (An order paid with two methods is counted once under each method.)
-- =====================================================================
SELECT
    payment_type,
    COUNT(DISTINCT order_id)                                   AS orders,
    ROUND(100.0 * COUNT(DISTINCT order_id)
          / (SELECT COUNT(DISTINCT order_id) FROM order_payments), 2) AS share_of_orders_pct,
    ROUND(AVG(payment_value), 2)                               AS avg_payment_value,
    ROUND(AVG(payment_installments), 2)                        AS avg_installments
FROM order_payments
GROUP BY payment_type
ORDER BY orders DESC;


-- =====================================================================
-- 10. DO REPEAT CUSTOMERS SPEND MORE ON THEIR FIRST ORDER?
-- Feeds hypothesis H3 in the project brief.
-- =====================================================================
WITH ranked AS (
    SELECT
        customer_unique_id,
        items_revenue,
        ROW_NUMBER() OVER (PARTITION BY customer_unique_id ORDER BY order_purchase_timestamp) AS order_number,
        COUNT(*)     OVER (PARTITION BY customer_unique_id)                                   AS total_orders
    FROM vw_order_summary
)
SELECT
    CASE WHEN total_orders >= 2 THEN 'Repeat customer' ELSE 'One-time customer' END AS customer_type,
    COUNT(*)                                                                     AS customers,
    ROUND(AVG(items_revenue), 2)                                                 AS avg_first_order_value,
    ROUND((PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY items_revenue))::numeric, 2) AS median_first_order_value
FROM ranked
WHERE order_number = 1
GROUP BY 1;


-- =====================================================================
-- 11. WHERE ARE THE LATE ORDERS?  (rate vs volume)
-- Business question: which states should logistics fix first?
-- A state with a high late % but few orders may matter less than a
-- mid-rate state with many orders.
-- =====================================================================
SELECT
    customer_state,
    COUNT(*)                                        AS delivered_orders,
    COUNT(*) FILTER (WHERE is_late = 1)             AS late_orders,
    ROUND(100.0 * AVG(is_late), 2)                  AS late_pct,
    ROUND(100.0 * COUNT(*) FILTER (WHERE is_late = 1)
          / SUM(COUNT(*) FILTER (WHERE is_late = 1)) OVER (), 2) AS share_of_all_late_orders_pct
FROM vw_order_summary
GROUP BY customer_state
ORDER BY late_orders DESC
LIMIT 10;


-- =====================================================================
-- 12. DOES A BAD FIRST EXPERIENCE REDUCE REPEAT PURCHASE?
-- Business question: is late delivery only a review problem, or does it
-- also cost us returning customers?
-- Note: customers who first ordered late in the data window have had
-- less time to return, so treat the result as indicative, not proof.
-- =====================================================================

-- 12a. By first-order delivery status
WITH first_orders AS (
    SELECT
        customer_unique_id,
        is_late,
        review_score,
        ROW_NUMBER() OVER (PARTITION BY customer_unique_id ORDER BY order_purchase_timestamp) AS order_number,
        COUNT(*)     OVER (PARTITION BY customer_unique_id)                                   AS total_orders
    FROM vw_order_summary
)
SELECT
    CASE WHEN is_late = 1 THEN 'Late first order' ELSE 'On-time first order' END AS first_order_delivery,
    COUNT(*)                                                    AS customers,
    COUNT(*) FILTER (WHERE total_orders >= 2)                   AS repeat_customers,
    ROUND(100.0 * COUNT(*) FILTER (WHERE total_orders >= 2) / COUNT(*), 2) AS repeat_rate_pct
FROM first_orders
WHERE order_number = 1
  AND is_late IS NOT NULL
GROUP BY 1
ORDER BY 1;


-- 12b. By first-order review score
WITH first_orders AS (
    SELECT
        customer_unique_id,
        review_score,
        ROW_NUMBER() OVER (PARTITION BY customer_unique_id ORDER BY order_purchase_timestamp) AS order_number,
        COUNT(*)     OVER (PARTITION BY customer_unique_id)                                   AS total_orders
    FROM vw_order_summary
)
SELECT
    review_score                                                AS first_order_review_score,
    COUNT(*)                                                    AS customers,
    COUNT(*) FILTER (WHERE total_orders >= 2)                   AS repeat_customers,
    ROUND(100.0 * COUNT(*) FILTER (WHERE total_orders >= 2) / COUNT(*), 2) AS repeat_rate_pct
FROM first_orders
WHERE order_number = 1
  AND review_score IS NOT NULL
GROUP BY review_score
ORDER BY review_score;


-- =====================================================================
-- 13. DOES SELLER LOCATION EXPLAIN SLOW DELIVERY?
-- Business question: is lateness a distance problem?
-- Uses the seller of the first item in each order (one row per order).
-- =====================================================================
SELECT
    CASE WHEN s.seller_state = v.customer_state THEN 'Seller in same state'
         ELSE 'Seller in different state' END AS seller_location,
    COUNT(*)                          AS orders,
    ROUND(AVG(v.delivery_days), 1)    AS avg_delivery_days,
    ROUND(100.0 * AVG(v.is_late), 2)  AS late_pct,
    ROUND(AVG(v.review_score), 2)     AS avg_review_score
FROM vw_order_summary v
JOIN order_items oi ON oi.order_id = v.order_id AND oi.order_item_id = 1
JOIN sellers s      ON s.seller_id = oi.seller_id
GROUP BY 1
ORDER BY 1;


-- =====================================================================
-- 14. WHICH FIRST PURCHASES LEAD TO REPEAT CUSTOMERS?
-- Business question: since delivery and reviews barely change repeat
-- rate (Section 12), do some categories bring back more customers?
-- Uses the first item of each customer's first order. Categories with
-- fewer than 500 first-time customers are excluded (too small to trust).
-- =====================================================================
WITH first_orders AS (
    SELECT
        customer_unique_id,
        order_id,
        ROW_NUMBER() OVER (PARTITION BY customer_unique_id ORDER BY order_purchase_timestamp) AS order_number,
        COUNT(*)     OVER (PARTITION BY customer_unique_id)                                   AS total_orders
    FROM vw_order_summary
)
SELECT
    p.product_category_name_english                              AS first_order_category,
    COUNT(*)                                                     AS customers,
    COUNT(*) FILTER (WHERE f.total_orders >= 2)                  AS repeat_customers,
    ROUND(100.0 * COUNT(*) FILTER (WHERE f.total_orders >= 2) / COUNT(*), 2) AS repeat_rate_pct
FROM first_orders f
JOIN order_items oi ON oi.order_id = f.order_id AND oi.order_item_id = 1
JOIN products p     ON p.product_id = oi.product_id
WHERE f.order_number = 1
GROUP BY p.product_category_name_english
HAVING COUNT(*) >= 500
ORDER BY repeat_rate_pct DESC;


-- =====================================================================
-- 15. VIEW FOR POWER BI PAGE 4: first purchase category and repeat flag
-- One row per customer: the category of the first item in their first
-- order, and whether they ever ordered again (1 = yes).
-- =====================================================================
CREATE OR REPLACE VIEW vw_first_order_category AS
WITH first_orders AS (
    SELECT
        customer_unique_id,
        order_id,
        ROW_NUMBER() OVER (PARTITION BY customer_unique_id ORDER BY order_purchase_timestamp, order_id) AS order_number,
        COUNT(*)     OVER (PARTITION BY customer_unique_id) AS total_orders
    FROM vw_order_summary
)
SELECT
    f.customer_unique_id,
    p.product_category_name_english AS first_order_category,
    (f.total_orders >= 2)::int      AS is_repeat
FROM first_orders f
JOIN order_items oi ON oi.order_id = f.order_id AND oi.order_item_id = 1
JOIN products p     ON p.product_id = oi.product_id
WHERE f.order_number = 1;
