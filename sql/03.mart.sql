-- mart layer: final tables for analysis and Power BI (star schema)
CREATE SCHEMA IF NOT EXISTS mart;

DROP TABLE IF EXISTS mart.fact_order_items;
DROP TABLE IF EXISTS mart.fact_orders;
DROP TABLE IF EXISTS mart.dim_customer;
DROP TABLE IF EXISTS mart.dim_product;
DROP TABLE IF EXISTS mart.dim_date;

-- dim_customer: one row per customer_id
CREATE TABLE mart.dim_customer AS
SELECT customer_id,
       customer_unique_id,
       city,
       state
FROM staging.customers;

-- dim_product: one row per product
CREATE TABLE mart.dim_product AS
SELECT product_id,
       category,
       weight_g
FROM staging.products;

-- dim_date: one row for every day between first and last order
CREATE TABLE mart.dim_date AS
SELECT d::date                      AS date,
       EXTRACT(YEAR FROM d)::int    AS year,
       EXTRACT(MONTH FROM d)::int   AS month_number,
       TO_CHAR(d, 'Mon')            AS month_name,
       TO_CHAR(d, 'YYYY-MM')        AS year_month,
       TO_CHAR(d, 'Dy')             AS day_name
FROM generate_series((SELECT MIN(purchase_ts)::date FROM staging.orders),
                     (SELECT MAX(purchase_ts)::date FROM staging.orders),
                     INTERVAL '1 day') AS d;

-- fact_orders: one row per order
CREATE TABLE mart.fact_orders AS
SELECT o.order_id,
       o.customer_id,
       o.purchase_ts::date AS order_date,
       o.order_status,
       o.delivery_days,
       o.is_late,
       r.review_score
FROM staging.orders o
LEFT JOIN staging.order_reviews r ON r.order_id = o.order_id;

-- fact_order_items: one row per item in an order
CREATE TABLE mart.fact_order_items AS
SELECT order_id,
       order_item_id,
       product_id,
       price,
       freight_value
FROM staging.order_items;

-- keys
ALTER TABLE mart.dim_customer      ADD PRIMARY KEY (customer_id);
ALTER TABLE mart.dim_product       ADD PRIMARY KEY (product_id);
ALTER TABLE mart.dim_date          ADD PRIMARY KEY (date);
ALTER TABLE mart.fact_orders       ADD PRIMARY KEY (order_id);
ALTER TABLE mart.fact_order_items  ADD PRIMARY KEY (order_id, order_item_id);

-- row counts
SELECT 'dim_customer' AS tbl, COUNT(*) AS rows FROM mart.dim_customer
UNION ALL SELECT 'dim_product',      COUNT(*) FROM mart.dim_product
UNION ALL SELECT 'dim_date',         COUNT(*) FROM mart.dim_date
UNION ALL SELECT 'fact_orders',      COUNT(*) FROM mart.fact_orders
UNION ALL SELECT 'fact_order_items', COUNT(*) FROM mart.fact_order_items;

