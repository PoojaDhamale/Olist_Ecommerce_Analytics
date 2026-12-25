-- raw layer: csv files loaded as they are
CREATE SCHEMA IF NOT EXISTS raw;

DROP TABLE IF EXISTS raw.customers, raw.geolocation, raw.orders, raw.order_items,
                     raw.order_payments, raw.order_reviews, raw.products,
                     raw.sellers, raw.category_translation;

CREATE TABLE raw.customers (
    customer_id               TEXT,
    customer_unique_id        TEXT,
    customer_zip_code_prefix  TEXT,   -- text, so leading zeros stay
    customer_city             TEXT,
    customer_state            TEXT
);

CREATE TABLE raw.geolocation (
    geolocation_zip_code_prefix TEXT,
    geolocation_lat             DOUBLE PRECISION,
    geolocation_lng             DOUBLE PRECISION,
    geolocation_city            TEXT,
    geolocation_state           TEXT
);

CREATE TABLE raw.orders (
    order_id                       TEXT,
    customer_id                    TEXT,
    order_status                   TEXT,
    order_purchase_timestamp       TIMESTAMP,
    order_approved_at              TIMESTAMP,
    order_delivered_carrier_date   TIMESTAMP,
    order_delivered_customer_date  TIMESTAMP,
    order_estimated_delivery_date  TIMESTAMP
);

CREATE TABLE raw.order_items (
    order_id             TEXT,
    order_item_id        INTEGER,
    product_id           TEXT,
    seller_id            TEXT,
    shipping_limit_date  TIMESTAMP,
    price                NUMERIC(12,2),
    freight_value        NUMERIC(12,2)
);

CREATE TABLE raw.order_payments (
    order_id              TEXT,
    payment_sequential    INTEGER,
    payment_type          TEXT,
    payment_installments  INTEGER,
    payment_value         NUMERIC(12,2)
);

CREATE TABLE raw.order_reviews (
    review_id                TEXT,   -- repeats in the file, so no key
    order_id                 TEXT,
    review_score             INTEGER,
    review_comment_title     TEXT,
    review_comment_message   TEXT,
    review_creation_date     TIMESTAMP,
    review_answer_timestamp  TIMESTAMP
);

CREATE TABLE raw.products (
    product_id                   TEXT,
    product_category_name        TEXT,
    product_name_lenght          INTEGER,   -- 'lenght' spelling is from the source file
    product_description_lenght   INTEGER,
    product_photos_qty           INTEGER,
    product_weight_g             NUMERIC(12,2),
    product_length_cm            NUMERIC(12,2),
    product_height_cm            NUMERIC(12,2),
    product_width_cm             NUMERIC(12,2)
);

CREATE TABLE raw.sellers (
    seller_id                TEXT,
    seller_zip_code_prefix   TEXT,
    seller_city              TEXT,
    seller_state             TEXT
);

CREATE TABLE raw.category_translation (
    product_category_name          TEXT,
    product_category_name_english  TEXT
);
-- Before running: put all 9 CSV files in one folder and replace
-- C:/path/to/olist/ below with that folder's absolute path.
-- Example: C:/Users/your-name/Downloads/olist/
-- COPY reads files from the PostgreSQL server, so its account needs folder access.
COPY raw.customers FROM 'C:/path/to/olist/olist_customers_dataset.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
COPY raw.geolocation FROM 'C:/path/to/olist/olist_geolocation_dataset.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
COPY raw.orders FROM 'C:/path/to/olist/olist_orders_dataset.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
COPY raw.order_items FROM 'C:/path/to/olist/olist_order_items_dataset.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
COPY raw.order_payments FROM 'C:/path/to/olist/olist_order_payments_dataset.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
COPY raw.order_reviews FROM 'C:/path/to/olist/olist_order_reviews_dataset.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
COPY raw.products FROM 'C:/path/to/olist/olist_products_dataset.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
COPY raw.sellers FROM 'C:/path/to/olist/olist_sellers_dataset.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
COPY raw.category_translation FROM 'C:/path/to/olist/product_category_name_translation.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');


-- row counts
SELECT 'customers' AS tbl, COUNT(*) AS rows FROM raw.customers
UNION ALL SELECT 'geolocation',          COUNT(*) FROM raw.geolocation
UNION ALL SELECT 'orders',               COUNT(*) FROM raw.orders
UNION ALL SELECT 'order_items',          COUNT(*) FROM raw.order_items
UNION ALL SELECT 'order_payments',       COUNT(*) FROM raw.order_payments
UNION ALL SELECT 'order_reviews',        COUNT(*) FROM raw.order_reviews
UNION ALL SELECT 'products',             COUNT(*) FROM raw.products
UNION ALL SELECT 'sellers',              COUNT(*) FROM raw.sellers
UNION ALL SELECT 'category_translation', COUNT(*) FROM raw.category_translation
ORDER BY tbl;