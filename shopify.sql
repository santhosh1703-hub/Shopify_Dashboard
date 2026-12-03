CREATE DATABASE IF NOT EXISTS analytics_project;
USE analytics_project;

SHOW TABLES;

SELECT 'dim_customer' AS table_name, COUNT(*) AS total_rows FROM dim_customer
UNION ALL
SELECT 'dim_product', COUNT(*) FROM dim_product
UNION ALL
SELECT 'dim_discount', COUNT(*) FROM dim_discount
UNION ALL
SELECT 'dim_date', COUNT(*) FROM dim_date
UNION ALL
SELECT 'fact_orders', COUNT(*) FROM fact_orders
UNION ALL
SELECT 'fact_order_items', COUNT(*) FROM fact_order_items
UNION ALL
SELECT 'fact_refunds', COUNT(*) FROM fact_refunds;

USE analytics_project;

SELECT
    COUNT(DISTINCT order_id) AS Total_Orders,
    ROUND(SUM(total_price), 2) AS Total_Revenue,
    ROUND(AVG(total_price), 2) AS Average_Order_Value,
    COUNT(DISTINCT customer_id) AS Total_Customers
FROM fact_orders;

USE analytics_project;

SELECT
    order_year,
    order_month,
    COUNT(DISTINCT order_id) AS total_orders,
    ROUND(SUM(total_price), 2) AS monthly_revenue
FROM fact_orders
GROUP BY
    order_year,
    order_month
ORDER BY
    order_year,
    STR_TO_DATE(CONCAT(order_month, ' 01 ', order_year), '%M %d %Y');

    USE analytics_project;

SELECT
    p.product_id,
    p.title AS product_name,
    p.category,
    SUM(oi.quantity) AS units_sold,
    ROUND(SUM(oi.line_total), 2) AS total_revenue,
    ROUND(SUM(oi.gross_profit), 2) AS total_profit
FROM fact_order_items oi
JOIN dim_product p
    ON oi.product_id = p.product_id
GROUP BY
    p.product_id,
    p.title,
    p.category
ORDER BY
    units_sold DESC
LIMIT 10;

USE analytics_project;

SELECT
    p.category,
    COUNT(DISTINCT oi.product_id) AS total_products,
    SUM(oi.quantity) AS units_sold,
    ROUND(SUM(oi.line_total), 2) AS total_revenue,
    ROUND(SUM(oi.gross_profit), 2) AS total_profit
FROM fact_order_items oi
JOIN dim_product p
    ON oi.product_id = p.product_id
GROUP BY
    p.category
ORDER BY
    total_revenue DESC;

 USE analytics_project;

-- Q16 Quarterly revenue with year-over-year growth
WITH q AS (
  SELECT d.year, d.quarter, SUM(o.total_price) AS revenue
  FROM fact_orders o
  JOIN dim_date d ON d.`date` = o.order_date
  GROUP BY d.year, d.quarter
)
SELECT year, quarter, ROUND(revenue,0) AS revenue,
  ROUND(100.0*(revenue - LAG(revenue,4) OVER (ORDER BY year, quarter))
        / LAG(revenue,4) OVER (ORDER BY year, quarter), 1) AS yoy_pct
FROM q
ORDER BY year, quarter;

-- Q17 Net revenue after refunds by month
SELECT o.order_month,
  ROUND(SUM(o.total_price),0) AS gross_revenue,
  ROUND(COALESCE(SUM(r.refunded),0),0) AS refunded,
  ROUND(SUM(o.total_price) - COALESCE(SUM(r.refunded),0),0) AS net_revenue,
  ROUND(100.0*COALESCE(SUM(r.refunded),0)/SUM(o.total_price),1) AS refund_pct
FROM fact_orders o
LEFT JOIN (SELECT order_id, SUM(refund_amount) AS refunded
           FROM fact_refunds GROUP BY order_id) r ON r.order_id = o.order_id
GROUP BY o.order_month
ORDER BY o.order_month;

-- Q18 Revenue by device and traffic source
SELECT device, traffic_source, COUNT(*) AS orders,
  ROUND(SUM(total_price),0) AS revenue, ROUND(AVG(total_price),2) AS aov
FROM fact_orders
GROUP BY device, traffic_source
ORDER BY revenue DESC;

-- Q19 Weekday vs weekend performance
SELECT d.week_day, d.is_weekend, COUNT(*) AS orders,
  ROUND(SUM(o.total_price),0) AS revenue, ROUND(AVG(o.total_price),2) AS aov
FROM fact_orders o
JOIN dim_date d ON d.`date` = o.order_date
GROUP BY d.week_day, d.is_weekend
ORDER BY revenue DESC;

-- Q20 Refund rate by shipping country
SELECT o.shipping_country, COUNT(*) AS orders,
  COUNT(DISTINCT r.order_id) AS refunded_orders,
  ROUND(100.0*COUNT(DISTINCT r.order_id)/COUNT(*),1) AS refund_rate_pct
FROM fact_orders o
LEFT JOIN fact_refunds r ON r.order_id = o.order_id
GROUP BY o.shipping_country
ORDER BY refund_rate_pct DESC;

-- Q21 Products most often bought together (top 10 pairs)
SELECT p1.title AS product_a, p2.title AS product_b, COUNT(*) AS times_together
FROM fact_order_items a
JOIN fact_order_items b ON a.order_id = b.order_id AND a.product_id < b.product_id
JOIN dim_product p1 ON p1.product_id = a.product_id
JOIN dim_product p2 ON p2.product_id = b.product_id
GROUP BY p1.title, p2.title
ORDER BY times_together DESC
LIMIT 10;

-- Q22 Customer acquisition source: customers, revenue and average spend
SELECT c.acquisition_source, COUNT(DISTINCT c.customer_id) AS customers,
  ROUND(SUM(o.total_price),0) AS revenue,
  ROUND(SUM(o.total_price)/COUNT(DISTINCT c.customer_id),2) AS revenue_per_customer
FROM dim_customer c
JOIN fact_orders o ON o.customer_id = c.customer_id
GROUP BY c.acquisition_source
ORDER BY revenue DESC;

-- Q23 Marketing opt-in vs not
SELECT c.accepts_marketing, COUNT(DISTINCT c.customer_id) AS customers,
  COUNT(*) AS orders, ROUND(AVG(o.total_price),2) AS aov,
  ROUND(COUNT(*)/COUNT(DISTINCT c.customer_id),2) AS orders_per_customer
FROM dim_customer c
JOIN fact_orders o ON o.customer_id = c.customer_id
GROUP BY c.accepts_marketing;

-- Q24 Average days between first and second order
WITH r AS (
  SELECT customer_id, order_date,
         ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY created_at, order_id) AS rn
  FROM fact_orders
)
SELECT COUNT(*) AS customers_with_2plus_orders,
       ROUND(AVG(DATEDIFF(b.order_date, a.order_date)),1) AS avg_days_to_second_order
FROM r a
JOIN r b ON a.customer_id = b.customer_id AND a.rn = 1 AND b.rn = 2;

-- Q25 Customer lifetime value buckets
SELECT CASE WHEN spend < 100 THEN '1. Under 100'
            WHEN spend < 300 THEN '2. 100-299'
            WHEN spend < 700 THEN '3. 300-699'
            ELSE '4. 700+' END AS spend_bucket,
  COUNT(*) AS customers, ROUND(SUM(spend),0) AS revenue,
  ROUND(AVG(orders),2) AS avg_orders
FROM vw_clv_base
GROUP BY spend_bucket
ORDER BY spend_bucket;

-- Q26 Best product in each category
SELECT category, title, units, revenue, margin_pct
FROM (
  SELECT category, title, units, revenue, margin_pct,
         ROW_NUMBER() OVER (PARTITION BY category ORDER BY revenue DESC) AS rn
  FROM vw_top_products
) t
WHERE rn = 1
ORDER BY revenue DESC;

-- Q27 At-risk customers: 2+ orders, but none in the last 90 days of the data
SELECT c.customer_id, c.full_name, c.country, v.orders, v.spend, v.last_order,
       DATEDIFF('2025-12-31', v.last_order) AS days_inactive
FROM vw_clv_base v
JOIN dim_customer c ON c.customer_id = v.customer_id
WHERE v.orders >= 2
  AND v.last_order < DATE_SUB('2025-12-31', INTERVAL 90 DAY)
ORDER BY v.spend DESC
LIMIT 20;

-- Q28 Shipping and tax by country
SELECT shipping_country, COUNT(*) AS orders,
  ROUND(SUM(shipping_fee),0) AS shipping_collected,
  ROUND(SUM(tax),0) AS tax_collected,
  ROUND(AVG(shipping_fee),2) AS avg_shipping
FROM fact_orders
GROUP BY shipping_country
ORDER BY orders DESC;

-- Q29 Order status breakdown
SELECT financial_status, fulfillment_status, COUNT(*) AS orders,
  ROUND(SUM(total_price),0) AS revenue,
  ROUND(100.0*COUNT(*)/(SELECT COUNT(*) FROM fact_orders),1) AS pct_of_orders
FROM fact_orders
GROUP BY financial_status, fulfillment_status
ORDER BY orders DESC;

-- Q30 Low-margin, high-volume products (candidates for a price review)
SELECT title, category, units, revenue, margin_pct
FROM vw_top_products
WHERE margin_pct < (SELECT AVG(margin_pct) FROM vw_top_products)
  AND units > (SELECT AVG(units) FROM vw_top_products)
ORDER BY revenue DESC;

-- Q31 AOV: new vs returning orders, and discounted vs full price
SELECT CASE WHEN is_first_order = 1 THEN 'New' ELSE 'Returning' END AS order_type,
       CASE WHEN discount_code IS NULL THEN 'No discount' ELSE 'Discounted' END AS discount_use,
       COUNT(*) AS orders, ROUND(AVG(total_price),2) AS aov
FROM fact_orders
GROUP BY order_type, discount_use
ORDER BY order_type, discount_use;
