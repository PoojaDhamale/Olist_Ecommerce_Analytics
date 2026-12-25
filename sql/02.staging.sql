-- staging layer: cleaned views on top of raw
CREATE SCHEMA IF NOT EXISTS staging;

DROP VIEW IF EXISTS staging.customers;
DROP VIEW IF EXISTS staging.orders;
DROP VIEW IF EXISTS staging.order_items;
DROP VIEW IF EXISTS staging.order_payments;
DROP VIEW IF EXISTS staging.order_reviews;
DROP VIEW IF EXISTS staging.products;
DROP VIEW IF EXISTS staging.sellers;

-- customers
CREATE VIEW staging.customers AS
SELECT customer_id,
       customer_unique_id,
       TRIM(customer_zip_code_prefix) AS zip_code,   -- all zips are 5 digits
       INITCAP(TRIM(customer_city))   AS city,
       UPPER(TRIM(customer_state))    AS state
FROM raw.customers;

-- orders (delivery_days and is_late only for delivered orders)
CREATE VIEW staging.orders AS
SELECT order_id,
       customer_id,
       order_status,
       order_purchase_timestamp       AS purchase_ts,
       order_approved_at              AS approved_ts,
       order_delivered_carrier_date   AS carrier_ts,
       order_delivered_customer_date  AS delivered_ts,
       order_estimated_delivery_date  AS estimated_ts,
       -- days from purchase to delivery
       CASE WHEN order_status = 'delivered' AND order_delivered_customer_date IS NOT NULL
            THEN order_delivered_customer_date::date - order_purchase_timestamp::date
       END AS delivery_days,
       -- true if delivered after the estimated date
       CASE WHEN order_status = 'delivered' AND order_delivered_customer_date IS NOT NULL
            THEN order_delivered_customer_date::date > order_estimated_delivery_date::date
       END AS is_late,
       (order_delivered_customer_date < order_purchase_timestamp) AS is_date_error   -- delivered before purchase
FROM raw.orders;

-- order_items
CREATE VIEW staging.order_items AS
SELECT order_id,
       order_item_id,
       product_id,
       seller_id,
       shipping_limit_date AS shipping_limit_ts,
       price,
       freight_value,
       (price <= 0)        AS is_invalid_price,   -- flag only, rows not deleted
       (freight_value < 0) AS is_invalid_freight
FROM raw.order_items;

-- order_payments
CREATE VIEW staging.order_payments AS
SELECT order_id,
       payment_sequential,
       payment_type,
       payment_installments,
       payment_value,
       (payment_value = 0)            AS is_zero_payment,
       (payment_type = 'not_defined') AS is_undefined_type   -- flag only
FROM raw.order_payments;

-- order_reviews (one review per order, latest one)
CREATE VIEW staging.order_reviews AS
SELECT review_id,
       order_id,
       review_score,
       review_comment_title    AS comment_title,
       review_comment_message  AS comment_message,
       review_creation_date    AS created_ts,
       review_answer_timestamp AS answered_ts,
       (review_score NOT BETWEEN 1 AND 5) AS is_invalid_score
FROM (
    -- rn = 1 is the latest review of each order
    SELECT *,
           ROW_NUMBER() OVER (PARTITION BY order_id
                              ORDER BY review_answer_timestamp DESC,
                                       review_creation_date DESC,
                                       review_id) AS rn
    FROM raw.order_reviews
) t
WHERE rn = 1;

-- products
CREATE VIEW staging.products AS
SELECT p.product_id,
       COALESCE(t.product_category_name_english, p.product_category_name, 'unknown') AS category,   -- english name, else unknown
       p.product_name_lenght        AS name_length,
       p.product_description_lenght AS description_length,
       p.product_photos_qty         AS photos_qty,
       p.product_weight_g           AS weight_g,
       p.product_length_cm          AS length_cm,
       p.product_height_cm          AS height_cm,
       p.product_width_cm           AS width_cm
FROM raw.products p
LEFT JOIN raw.category_translation t
       ON p.product_category_name = t.product_category_name;

-- sellers
CREATE VIEW staging.sellers AS
SELECT seller_id,
       TRIM(seller_zip_code_prefix) AS zip_code,
       INITCAP(TRIM(seller_city))   AS city,
       UPPER(TRIM(seller_state))    AS state
FROM raw.sellers;

-- row counts
SELECT 'customers' AS view_name, COUNT(*) AS rows FROM staging.customers
UNION ALL SELECT 'orders',         COUNT(*) FROM staging.orders
UNION ALL SELECT 'order_items',    COUNT(*) FROM staging.order_items
UNION ALL SELECT 'order_payments', COUNT(*) FROM staging.order_payments
UNION ALL SELECT 'order_reviews',  COUNT(*) FROM staging.order_reviews
UNION ALL SELECT 'products',       COUNT(*) FROM staging.products
UNION ALL SELECT 'sellers',        COUNT(*) FROM staging.sellers;