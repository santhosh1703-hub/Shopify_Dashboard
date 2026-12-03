

-- =========================================================
-- SHOPIFY DATA ANALYTICS PROJECT
-- Database: analytics_project
-- Table: shopify_orders
-- MySQL 8.0+
-- =========================================================

CREATE DATABASE IF NOT EXISTS analytics_project;
USE analytics_project;

-- =========================================================
-- STEP 1: CREATE ORDER-LEVEL VIEW
-- One row per order
-- =========================================================

DROP VIEW IF EXISTS v_orders;

CREATE VIEW v_orders AS
SELECT
    order_id,
    DATE(order_date) AS order_day,
    DATE_FORMAT(order_date, '%Y-%m') AS order_month,
    YEAR(order_date) AS order_year,
    customer_id,
    customer_country,
    customer_city,
    traffic_source,
    device,
    financial_status,
    fulfillment_status,
    is_first_order,
    subtotal,
    discount_amount,
    shipping_fee,
    tax,
    total_price,
    refund_amount,
    refund_reason
FROM shopify_orders
WHERE is_first_line_of_order = 1
  AND financial_status <> 'voided';

-- =========================================================
-- STEP 2: CREATE ITEM-LEVEL VIEW
-- One row per order line item
-- =========================================================

DROP VIEW IF EXISTS v_items;

CREATE VIEW v_items AS
SELECT
    order_id,
    line_item_id,
    DATE(order_date) AS order_day,
    DATE_FORMAT(order_date, '%Y-%m') AS order_month,
    YEAR(order_date) AS order_year,
    customer_id,
    product_id,
    product_title,
    category,
    vendor,
    customer_country,
    traffic_source,
    device,
    quantity,
    list_price,
    unit_price,
    unit_cost,
    line_total,
    gross_profit,
    discount_code,
    discount_type,
    discount_value,
    discount_amount
FROM shopify_orders
WHERE financial_status <> 'voided';

-- =========================================================
-- QUERY 1: KPI SUMMARY
-- =========================================================

SELECT
    COUNT(DISTINCT order_id) AS total_orders,
    COUNT(DISTINCT customer_id) AS total_customers,
    ROUND(SUM(total_price), 2) AS total_revenue,
    ROUND(AVG(total_price), 2) AS average_order_value,
    ROUND(SUM(refund_amount), 2) AS total_refunds,
    ROUND(SUM(total_price - refund_amount), 2) AS net_revenue,
    ROUND(SUM(discount_amount), 2) AS total_discount
FROM v_orders;

-- =========================================================
-- QUERY 2: REPEAT CUSTOMER RATE AND GROSS MARGIN
-- =========================================================

SELECT
    COUNT(*) AS total_customers,

    SUM(CASE
        WHEN customer_orders > 1 THEN 1
        ELSE 0
    END) AS repeat_customers,

    ROUND(
        100.0 * SUM(CASE
            WHEN customer_orders > 1 THEN 1
            ELSE 0
        END) / NULLIF(COUNT(*), 0),
        2
    ) AS repeat_customer_rate,

    ROUND(
        100.0 * (
            SELECT SUM(gross_profit)
            FROM v_items
        ) / NULLIF((
            SELECT SUM(line_total)
            FROM v_items
        ), 0),
        2
    ) AS gross_margin_percentage

FROM (
    SELECT
        customer_id,
        COUNT(DISTINCT order_id) AS customer_orders
    FROM v_orders
    WHERE customer_id IS NOT NULL
    GROUP BY customer_id
) AS customer_summary;

-- =========================================================
-- QUERY 3: MONTHLY REVENUE, MOM GROWTH AND YTD REVENUE
-- =========================================================

WITH monthly_sales AS (
    SELECT
        DATE_FORMAT(order_day, '%Y-%m') AS order_month,
        SUM(total_price) AS monthly_revenue
    FROM v_orders
    GROUP BY DATE_FORMAT(order_day, '%Y-%m')
),

monthly_comparison AS (
    SELECT
        order_month,
        monthly_revenue,

        LAG(monthly_revenue) OVER (
            ORDER BY order_month
        ) AS previous_month_revenue

    FROM monthly_sales
)

SELECT
    order_month,
    ROUND(monthly_revenue, 2) AS monthly_revenue,

    ROUND(
        100.0 * (monthly_revenue - previous_month_revenue)
        / NULLIF(previous_month_revenue, 0),
        2
    ) AS mom_growth_percentage,

    ROUND(
        SUM(monthly_revenue) OVER (
            PARTITION BY LEFT(order_month, 4)
            ORDER BY order_month
        ),
        2
    ) AS ytd_revenue

FROM monthly_comparison
ORDER BY order_month;

-- =========================================================
-- QUERY 4: REVENUE BY YEAR
-- =========================================================

SELECT
    order_year,
    COUNT(DISTINCT order_id) AS total_orders,
    ROUND(SUM(total_price), 2) AS total_revenue,
    ROUND(AVG(total_price), 2) AS average_order_value
FROM v_orders
GROUP BY order_year
ORDER BY order_year;

-- =========================================================
-- QUERY 5: REVENUE BY COUNTRY
-- =========================================================

SELECT
    customer_country,
    COUNT(DISTINCT order_id) AS total_orders,
    COUNT(DISTINCT customer_id) AS total_customers,
    ROUND(SUM(total_price), 2) AS total_revenue
FROM v_orders
GROUP BY customer_country
ORDER BY total_revenue DESC;

-- =========================================================
-- QUERY 6: REVENUE BY TRAFFIC SOURCE
-- =========================================================

SELECT
    traffic_source,
    COUNT(DISTINCT order_id) AS total_orders,
    COUNT(DISTINCT customer_id) AS total_customers,
    ROUND(SUM(total_price), 2) AS total_revenue,
    ROUND(AVG(total_price), 2) AS average_order_value
FROM v_orders
GROUP BY traffic_source
ORDER BY total_revenue DESC;

-- =========================================================
-- QUERY 7: ORDERS BY DEVICE
-- =========================================================

SELECT
    device,
    COUNT(DISTINCT order_id) AS total_orders,
    ROUND(SUM(total_price), 2) AS total_revenue,
    ROUND(AVG(total_price), 2) AS average_order_value
FROM v_orders
GROUP BY device
ORDER BY total_orders DESC;

-- =========================================================
-- QUERY 8: TOP 10 PRODUCTS
-- =========================================================

SELECT
    product_id,
    product_title,
    SUM(quantity) AS units_sold,
    COUNT(DISTINCT order_id) AS total_orders,
    ROUND(SUM(line_total), 2) AS total_revenue,
    ROUND(SUM(gross_profit), 2) AS total_gross_profit
FROM v_items
GROUP BY product_id, product_title
ORDER BY total_revenue DESC
LIMIT 10;

-- =========================================================
-- QUERY 9: CATEGORY PERFORMANCE
-- =========================================================

SELECT
    category,
    SUM(quantity) AS units_sold,
    COUNT(DISTINCT order_id) AS total_orders,
    ROUND(SUM(line_total), 2) AS total_revenue,
    ROUND(SUM(gross_profit), 2) AS total_gross_profit,

    ROUND(
        100.0 * SUM(gross_profit)
        / NULLIF(SUM(line_total), 0),
        2
    ) AS gross_margin_percentage

FROM v_items
GROUP BY category
ORDER BY total_revenue DESC;

-- =========================================================
-- QUERY 10: CUSTOMER COHORT RETENTION
-- Cohort = customer's first purchase month
-- =========================================================

WITH customer_first_purchase AS (
    SELECT
        customer_id,
        MIN(order_day) AS first_order_day,
        DATE_FORMAT(MIN(order_day), '%Y-%m') AS cohort_month
    FROM v_orders
    WHERE customer_id IS NOT NULL
    GROUP BY customer_id
),
customer_activity AS (
    SELECT DISTINCT
        o.customer_id,
        f.cohort_month,
        o.order_month,

        TIMESTAMPDIFF(
            MONTH,
            STR_TO_DATE(
                CONCAT(f.cohort_month, '-01'),
                '%Y-%m-%d'
            ),
            STR_TO_DATE(
                CONCAT(o.order_month, '-01'),
                '%Y-%m-%d'
            )
        ) AS month_number

    FROM v_orders o
    JOIN customer_first_purchase f
        ON o.customer_id = f.customer_id
),
cohort_size AS (
    SELECT
        cohort_month,
        COUNT(DISTINCT customer_id) AS cohort_customers
    FROM customer_first_purchase
    GROUP BY cohort_month
),
retention_data AS (
    SELECT
        cohort_month,
        month_number,
        COUNT(DISTINCT customer_id) AS active_customers
    FROM customer_activity
    GROUP BY cohort_month, month_number
)
SELECT
    r.cohort_month,
    c.cohort_customers,
    r.month_number,
    r.active_customers,

    ROUND(
        100.0 * r.active_customers
        / NULLIF(c.cohort_customers, 0),
        2
    ) AS retention_percentage

FROM retention_data r
JOIN cohort_size c
    ON r.cohort_month = c.cohort_month
ORDER BY r.cohort_month, r.month_number;

-- ============================================================
-- QUERY 11: AVERAGE COHORT RETENTION
-- ============================================================

WITH customer_first_purchase AS (
    SELECT
        customer_id,
        DATE_FORMAT(MIN(order_day), '%Y-%m') AS cohort_month
    FROM v_orders
    WHERE customer_id IS NOT NULL
    GROUP BY customer_id
),
customer_activity AS (
    SELECT DISTINCT
        o.customer_id,
        f.cohort_month,
        o.order_month,

        TIMESTAMPDIFF(
            MONTH,
            STR_TO_DATE(
                CONCAT(f.cohort_month, '-01'),
                '%Y-%m-%d'
            ),
            STR_TO_DATE(
                CONCAT(o.order_month, '-01'),
                '%Y-%m-%d'
            )
        ) AS month_number

    FROM v_orders o
    JOIN customer_first_purchase f
        ON o.customer_id = f.customer_id
),
cohort_size AS (
    SELECT
        cohort_month,
        COUNT(*) AS cohort_customers
    FROM customer_first_purchase
    GROUP BY cohort_month
),
retention AS (
    SELECT
        a.cohort_month,
        a.month_number,
        COUNT(DISTINCT a.customer_id) AS active_customers,
        c.cohort_customers
    FROM customer_activity a
    JOIN cohort_size c
        ON a.cohort_month = c.cohort_month
    GROUP BY
        a.cohort_month,
        a.month_number,
        c.cohort_customers
)
SELECT
    month_number,
    ROUND(
        AVG(
            100.0 * active_customers
            / NULLIF(cohort_customers, 0)
        ),
        2
    ) AS average_retention_percentage
FROM retention
GROUP BY month_number
ORDER BY month_number;

-- ============================================================
-- QUERY 12: RFM CUSTOMER SEGMENTATION
-- Recency, Frequency, Monetary
-- ============================================================

WITH customer_rfm AS (
    SELECT
        customer_id,

        DATEDIFF(
            (SELECT MAX(order_day) FROM v_orders),
            MAX(order_day)
        ) AS recency_days,

        COUNT(DISTINCT order_id) AS frequency,

        SUM(total_price) AS monetary

    FROM v_orders
    WHERE customer_id IS NOT NULL
    GROUP BY customer_id
),
rfm_scores AS (
    SELECT
        customer_id,
        recency_days,
        frequency,
        monetary,

        NTILE(5) OVER (
            ORDER BY recency_days DESC
        ) AS recency_score,

        NTILE(5) OVER (
            ORDER BY frequency ASC
        ) AS frequency_score,

        NTILE(5) OVER (
            ORDER BY monetary ASC
        ) AS monetary_score

    FROM customer_rfm
)
SELECT
    customer_id,
    recency_days,
    frequency,
    ROUND(monetary, 2) AS monetary_value,
    recency_score,
    frequency_score,
    monetary_score,

    CASE
        WHEN recency_score >= 4
             AND frequency_score >= 4
             AND monetary_score >= 4
            THEN 'Champions'

        WHEN frequency_score >= 4
             AND monetary_score >= 3
            THEN 'Loyal Customers'

        WHEN recency_score >= 4
             AND frequency_score <= 2
            THEN 'New Customers'

        WHEN recency_score <= 2
             AND frequency_score >= 3
            THEN 'At Risk'

        WHEN recency_score <= 2
             AND frequency_score <= 2
            THEN 'Lost Customers'

        ELSE 'Potential Customers'
    END AS customer_segment

FROM rfm_scores
ORDER BY monetary_value DESC;

-- ============================================================
-- QUERY 13: NEW VS RETURNING CUSTOMERS
-- Classifies each order by its purchase sequence
-- ============================================================

WITH ranked_orders AS (
    SELECT
        order_id,
        customer_id,
        order_day,
        total_price,

        ROW_NUMBER() OVER (
            PARTITION BY customer_id
            ORDER BY order_day, order_id
        ) AS purchase_number

    FROM v_orders
    WHERE customer_id IS NOT NULL
)
SELECT
    CASE
        WHEN purchase_number = 1 THEN 'New Customer'
        ELSE 'Returning Customer'
    END AS customer_type,

    COUNT(DISTINCT order_id) AS total_orders,
    COUNT(DISTINCT customer_id) AS total_customers,
    ROUND(SUM(total_price), 2) AS total_revenue,
    ROUND(AVG(total_price), 2) AS average_order_value

FROM ranked_orders
GROUP BY customer_type
ORDER BY total_orders DESC;

-- ============================================================
-- QUERY 14: DISCOUNT IMPACT ANALYSIS
-- ============================================================

SELECT
    COALESCE(discount_type, 'No Discount Type')
        AS discount_type,

    COUNT(DISTINCT order_id) AS total_orders,

    ROUND(SUM(total_price), 2) AS total_revenue,

    ROUND(SUM(discount_amount), 2) AS total_discount,

    ROUND(AVG(discount_amount), 2) AS average_discount,

    ROUND(
        100.0 * SUM(discount_amount)
        / NULLIF(SUM(subtotal), 0),
        2
    ) AS discount_percentage_of_subtotal,

    ROUND(
        AVG(total_price),
        2
    ) AS average_order_value

FROM v_orders
GROUP BY discount_type
ORDER BY total_revenue DESC;

-- ============================================================
-- QUERY 15: REFUND REASON ANALYSIS
-- ============================================================

SELECT
    COALESCE(refund_reason, 'Not Specified') AS refund_reason,

    COUNT(DISTINCT order_id) AS refunded_orders,

    ROUND(SUM(refund_amount), 2) AS total_refund_amount,

    ROUND(AVG(refund_amount), 2) AS average_refund_amount

FROM v_orders
WHERE COALESCE(refund_amount, 0) > 0
GROUP BY refund_reason
ORDER BY total_refund_amount DESC;

-- ============================================================
-- QUERY 16: TOP 10 CUSTOMERS
-- ============================================================

SELECT
    customer_id,

    COUNT(DISTINCT order_id) AS total_orders,

    ROUND(SUM(total_price), 2) AS total_revenue,

    ROUND(AVG(total_price), 2) AS average_order_value,

    ROUND(SUM(refund_amount), 2) AS total_refunds,

    ROUND(
        SUM(total_price - COALESCE(refund_amount, 0)),
        2
    ) AS net_revenue,

    MAX(order_day) AS last_order_date

FROM v_orders
WHERE customer_id IS NOT NULL
GROUP BY customer_id
ORDER BY total_revenue DESC
LIMIT 10;

