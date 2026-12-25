
-- Q: overview (all orders value, delivered revenue, delivered orders, AOV)
SELECT ROUND(SUM(i.price), 2)                                                   AS all_orders_value,
       ROUND(SUM(i.price) FILTER (WHERE o.order_status = 'delivered'), 2)       AS delivered_revenue,
       COUNT(DISTINCT o.order_id) FILTER (WHERE o.order_status = 'delivered')   AS delivered_orders,
       ROUND(SUM(i.price) FILTER (WHERE o.order_status = 'delivered')
             / COUNT(DISTINCT o.order_id) FILTER (WHERE o.order_status = 'delivered'), 2) AS aov
FROM mart.fact_order_items i
JOIN mart.fact_orders o ON i.order_id = o.order_id;

-- Q1: month-wise revenue and MoM % (full months only, Jan 2017 to Aug 2018)
WITH monthly AS (
    SELECT d.year_month,
           SUM(i.price) AS revenue
    FROM mart.fact_order_items i
    JOIN mart.fact_orders o ON i.order_id = o.order_id
    JOIN mart.dim_date d    ON o.order_date = d.date
    WHERE o.order_status = 'delivered'
      AND d.year_month BETWEEN '2017-01' AND '2018-08'
    GROUP BY d.year_month
)
SELECT year_month,
       ROUND(revenue, 2) AS revenue,
       ROUND(100.0 * (revenue - LAG(revenue) OVER (ORDER BY year_month))
             / LAG(revenue) OVER (ORDER BY year_month), 2) AS mom_pct   -- first month is NULL
FROM monthly
ORDER BY year_month;

-- Q2a: top 10 categories by revenue
SELECT p.category AS product_category,
       ROUND(SUM(i.price), 2) AS revenue
FROM mart.fact_order_items i
JOIN mart.dim_product p ON p.product_id = i.product_id
JOIN mart.fact_orders o ON i.order_id = o.order_id
WHERE o.order_status = 'delivered'
GROUP BY p.category
ORDER BY revenue DESC
LIMIT 10;

-- Q2b: top 10 states by revenue (customer state)
SELECT c.state AS state,
       ROUND(SUM(i.price), 2) AS revenue
FROM mart.fact_order_items i
JOIN mart.fact_orders o  ON i.order_id = o.order_id
JOIN mart.dim_customer c ON c.customer_id = o.customer_id
WHERE o.order_status = 'delivered'
GROUP BY c.state
ORDER BY revenue DESC
LIMIT 10;

-- Q3a: overall late delivery % (100.0 first, otherwise integer division gives 0)
SELECT ROUND(100.0 * COUNT(*) FILTER (WHERE is_late)
             / COUNT(*) FILTER (WHERE delivery_days IS NOT NULL), 2) AS late_pct
FROM mart.fact_orders;

-- Q3b: state-wise late delivery % (states with 500+ delivered orders only)
SELECT c.state,
       COUNT(*) FILTER (WHERE o.delivery_days IS NOT NULL) AS delivered_orders,
       COUNT(*) FILTER (WHERE o.is_late)                   AS late_orders,
       ROUND(100.0 * COUNT(*) FILTER (WHERE o.is_late)
             / COUNT(*) FILTER (WHERE o.delivery_days IS NOT NULL), 2) AS late_pct
FROM mart.dim_customer c
JOIN mart.fact_orders o ON c.customer_id = o.customer_id
GROUP BY c.state
HAVING COUNT(*) FILTER (WHERE o.delivery_days IS NOT NULL) >= 500
ORDER BY late_pct DESC;

-- Q4a: avg review score by delivery status
SELECT CASE WHEN is_late IS TRUE  THEN 'late'
            WHEN is_late IS FALSE THEN 'on_time'
            ELSE 'not_delivered' END AS delivery_status,
       COUNT(review_score)         AS reviews,
       ROUND(AVG(review_score), 2) AS avg_review_score
FROM mart.fact_orders
GROUP BY 1
ORDER BY avg_review_score DESC;

-- Q4b: low review % (1 or 2 star) by delivery status
SELECT CASE WHEN is_late IS TRUE  THEN 'late'
            WHEN is_late IS FALSE THEN 'on_time'
            ELSE 'not_delivered' END AS delivery_status,
       COUNT(*) FILTER (WHERE review_score <= 2) AS low_reviews,
       ROUND(100.0 * COUNT(*) FILTER (WHERE review_score <= 2)
             / NULLIF(COUNT(review_score), 0), 2) AS low_review_pct   -- NULLIF avoids divide by zero
FROM mart.fact_orders
GROUP BY 1
ORDER BY low_review_pct;

-- Q5: repeat customers (customer_unique_id, delivered orders only)
WITH customer_orders AS (
    SELECT c.customer_unique_id,
           COUNT(DISTINCT o.order_id) AS orders
    FROM mart.fact_orders o
    JOIN mart.dim_customer c ON c.customer_id = o.customer_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
)
SELECT COUNT(*)                                    AS customers,
       COUNT(*) FILTER (WHERE orders >= 2)         AS repeat_customers,
       ROUND(100.0 * COUNT(*) FILTER (WHERE orders >= 2) / COUNT(*), 2) AS repeat_pct
FROM customer_orders;