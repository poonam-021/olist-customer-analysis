-- =====================================================================
-- Olist Customer Retention & Experience Analysis
-- Phase 2: PostgreSQL table creation
-- Author: Poonam Rout
-- Database: olist_db
-- Column order matches the cleaned CSV files exported from Colab.
-- =====================================================================

-- Safe to re-run: drops tables in reverse dependency order
DROP TABLE IF EXISTS order_reviews  CASCADE;
DROP TABLE IF EXISTS order_payments CASCADE;
DROP TABLE IF EXISTS order_items    CASCADE;
DROP TABLE IF EXISTS orders         CASCADE;
DROP TABLE IF EXISTS geolocation    CASCADE;
DROP TABLE IF EXISTS products       CASCADE;
DROP TABLE IF EXISTS sellers        CASCADE;
DROP TABLE IF EXISTS customers      CASCADE;

-- ---------------------------------------------------------------------
-- 1. customers  (one row per order's customer record)
-- NOTE: customer_id is unique per ORDER; customer_unique_id is the real person.
-- ---------------------------------------------------------------------
CREATE TABLE customers (
    customer_id              VARCHAR(50) PRIMARY KEY,
    customer_unique_id       VARCHAR(50) NOT NULL,
    customer_zip_code_prefix INT,
    customer_city            VARCHAR(100),
    customer_state           CHAR(2)
);

-- ---------------------------------------------------------------------
-- 2. sellers
-- ---------------------------------------------------------------------
CREATE TABLE sellers (
    seller_id              VARCHAR(50) PRIMARY KEY,
    seller_zip_code_prefix INT,
    seller_city            VARCHAR(100),
    seller_state           CHAR(2)
);

-- ---------------------------------------------------------------------
-- 3. products  (category names already translated to English in Python)
-- ---------------------------------------------------------------------
CREATE TABLE products (
    product_id                   VARCHAR(50) PRIMARY KEY,
    product_category_name        VARCHAR(100),
    product_name_length          NUMERIC,
    product_description_length   NUMERIC,
    product_photos_qty           NUMERIC,
    product_weight_g             NUMERIC,
    product_length_cm            NUMERIC,
    product_height_cm            NUMERIC,
    product_width_cm             NUMERIC,
    product_category_name_english VARCHAR(100)
);

-- ---------------------------------------------------------------------
-- 4. geolocation  (one row per zip prefix after cleaning)
-- ---------------------------------------------------------------------
CREATE TABLE geolocation (
    zip_code_prefix INT PRIMARY KEY,
    lat             DOUBLE PRECISION,
    lng             DOUBLE PRECISION,
    city            VARCHAR(100),
    state           CHAR(2)
);

-- ---------------------------------------------------------------------
-- 5. orders
-- delivery_days, delay_days, is_late are NUMERIC because the CSV stores
-- them as decimals (e.g. 8.0) and they contain NULLs for undelivered orders.
-- is_late: 1 = late, 0 = on time, NULL = not delivered.
-- ---------------------------------------------------------------------
CREATE TABLE orders (
    order_id                      VARCHAR(50) PRIMARY KEY,
    customer_id                   VARCHAR(50) NOT NULL REFERENCES customers(customer_id),
    order_status                  VARCHAR(20),
    order_purchase_timestamp      TIMESTAMP,
    order_approved_at             TIMESTAMP,
    order_delivered_carrier_date  TIMESTAMP,
    order_delivered_customer_date TIMESTAMP,
    order_estimated_delivery_date TIMESTAMP,
    delivery_days                 NUMERIC,
    delay_days                    NUMERIC,
    is_late                       NUMERIC,
    purchase_month                VARCHAR(7),
    purchase_year                 INT
);

-- ---------------------------------------------------------------------
-- 6. order_items  (several rows per order)
-- ---------------------------------------------------------------------
CREATE TABLE order_items (
    order_id            VARCHAR(50) NOT NULL REFERENCES orders(order_id),
    order_item_id       INT         NOT NULL,
    product_id          VARCHAR(50) NOT NULL REFERENCES products(product_id),
    seller_id           VARCHAR(50) NOT NULL REFERENCES sellers(seller_id),
    shipping_limit_date TIMESTAMP,
    price               NUMERIC(10,2),
    freight_value       NUMERIC(10,2),
    item_total          NUMERIC(10,2),
    PRIMARY KEY (order_id, order_item_id)
);

-- ---------------------------------------------------------------------
-- 7. order_payments  (an order can have several payment rows)
-- ---------------------------------------------------------------------
CREATE TABLE order_payments (
    order_id             VARCHAR(50) NOT NULL REFERENCES orders(order_id),
    payment_sequential   INT         NOT NULL,
    payment_type         VARCHAR(30),
    payment_installments INT,
    payment_value        NUMERIC(10,2),
    PRIMARY KEY (order_id, payment_sequential)
);

-- ---------------------------------------------------------------------
-- 8. order_reviews  (one review per order after cleaning)
-- review_id is NOT the primary key: the same review_id can appear on
-- different orders in the raw data.
-- ---------------------------------------------------------------------
CREATE TABLE order_reviews (
    review_id               VARCHAR(50),
    order_id                VARCHAR(50) PRIMARY KEY REFERENCES orders(order_id),
    review_score            SMALLINT CHECK (review_score BETWEEN 1 AND 5),
    review_creation_date    TIMESTAMP,
    review_answer_timestamp TIMESTAMP
);

-- ---------------------------------------------------------------------
-- Indexes to speed up joins and filters
-- ---------------------------------------------------------------------
CREATE INDEX idx_customers_unique_id ON customers(customer_unique_id);
CREATE INDEX idx_orders_customer     ON orders(customer_id);
CREATE INDEX idx_orders_status       ON orders(order_status);
CREATE INDEX idx_orders_month        ON orders(purchase_month);
CREATE INDEX idx_items_product       ON order_items(product_id);
CREATE INDEX idx_items_seller        ON order_items(seller_id);
