# Data Cleaning Log

**Project:** Olist Customer Retention & Experience Analysis | **Author:** Poonam Rout
**Tool:** Python (Pandas) in Google Colab | **Source:** Olist Brazilian E-Commerce Public Dataset (Kaggle)

## Rows and columns before and after

| Table | Rows before | Rows after | Columns before | Columns after |
|---|---|---|---|---|
| customers | 99,441 | 99,441 | 5 | 5 |
| orders | 99,441 | 99,441 | 8 | 13 |
| order_items | 112,650 | 112,650 | 7 | 8 |
| order_payments | 103,886 | 103,883 | 5 | 5 |
| order_reviews | 99,224 | 98,673 | 7 | 5 |
| products | 32,951 | 32,951 | 9 | 10 |
| sellers | 3,095 | 3,095 | 4 | 4 |
| geolocation | 1,000,163 | 19,015 | 5 | 5 |
| category translation | 71 | used for a join | 2 | n/a |

## Changes made

| Table | Issue found | Action | Rows affected |
|---|---|---|---|
| customers | Inconsistent city and state text | Stripped spaces, title-case city, upper-case state | all |
| orders | Dates stored as text | Converted five date columns to datetime | all |
| orders | Delivered orders with no delivery date | Left empty and excluded from delivery KPIs | 8 |
| orders | Non-delivered orders carrying delivery dates | Set delivery_days, delay_days and is_late to empty | 6 |
| orders | No delivery performance columns | Added delivery_days, delay_days, is_late, purchase_month, purchase_year | all |
| order_items | No total value per item | Added item_total = price + freight_value | all |
| order_payments | payment_type = not_defined | Removed rows | 3 |
| order_reviews | More than one review for the same order | Kept the latest review per order | 551 |
| order_reviews | Free-text comment columns not needed, break CSV imports | Dropped review_comment_title and review_comment_message | all |
| products | Misspelt column names (lenght) | Renamed to product_name_length and product_description_length | 2 columns |
| products | Two categories missing from the translation file | Mapped by hand (pc_gamer, portable_kitchen_food_preparers) | 13 |
| products | Products with no category | Set to "unknown" | 610 |
| geolocation | 261,831 exact duplicate rows and many rows per zip prefix | Aggregated to one row per zip prefix with average coordinates | 981,148 removed |

## Findings that were checked and left as they are

- Missing delivery dates belong almost entirely to orders that were shipped, canceled, unavailable, invoiced, processing, created or approved. They are real gaps, not errors.
- 775 orders have no items: 603 unavailable, 164 canceled, 5 created, 2 invoiced, 1 shipped.
- 4,446 orders were paid in more than one payment row (for example card plus voucher). Payments are aggregated before joining to avoid double counting.

## Validation

- Orphan rows (child rows with no parent): 0 for orders to customers, items to orders, items to products, items to sellers, payments to orders and reviews to orders.
- Primary keys unique: orders.order_id, customers.customer_id, products.product_id, sellers.seller_id, order_reviews.order_id.
- Date range: 4 Sep 2016 to 17 Oct 2018. September to December 2016 and September to October 2018 are incomplete, so trend analysis uses January 2017 to August 2018.
- Key rule: customer_id is unique per order. All customer analysis uses customer_unique_id (99,441 customer_ids but 96,096 real customers; 93,358 with a delivered order).

## Reconciliation across tools

| Measure | Python | SQL | Power BI |
|---|---|---|---|
| Delivered orders | 96,478 | 96,478 | 96,478 |
| Unique customers | 93,358 | 93,358 | 93,358 |
| Revenue (item price) | 13,221,498.11 | 13,221,498.11 | 13,221,498.11 |
| Late delivery % | 6.77 | 6.77 | 6.77 |
| Average review score | 4.16 | 4.16 | 4.16 |
| Repeat rate % | 3.00 | 3.00 | 3.00 |
