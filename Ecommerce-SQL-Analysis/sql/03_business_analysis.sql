-- 03 - BUSINESS ANALYSIS

CREATE OR REPLACE VIEW vw_completed_sales AS
SELECT
    o.order_id,
    o.customer_id,
    o.order_date,
    o.sales_channel,
    o.payment_method,
    COALESCE(o.discount_rate, 0) AS discount_rate,
    i.product_id,
    i.quantity,
    i.unit_price,
    i.quantity * i.unit_price AS gross_revenue,
    i.quantity * i.unit_price * (1 - COALESCE(o.discount_rate, 0)) AS net_revenue
FROM clean_orders AS o
JOIN clean_order_items AS i
    ON o.order_id = i.order_id
WHERE o.order_status = 'Completed'
  AND i.is_valid_sale = TRUE;

SELECT
    COUNT(DISTINCT order_id) AS completed_orders_with_sales,
    COUNT(DISTINCT customer_id) AS customers_with_sales,
    SUM(quantity) AS units_sold,
    ROUND(SUM(gross_revenue), 2) AS gross_revenue,
    ROUND(SUM(net_revenue), 2) AS net_revenue,
    ROUND(
        SUM(net_revenue) / NULLIF(COUNT(DISTINCT order_id), 0),
        2
    ) AS average_order_value
FROM vw_completed_sales;

SELECT
    o.order_status,
    COUNT(DISTINCT o.order_id) AS total_orders,
    ROUND(
        COUNT(DISTINCT o.order_id) * 100.0
        / NULLIF(SUM(COUNT(DISTINCT o.order_id)) OVER (), 0),
        2
    ) AS percentage_of_orders,
    COALESCE(SUM(i.quantity) FILTER (
        WHERE o.order_status = 'Completed' AND i.is_valid_sale = TRUE
    ), 0) AS recognized_units,
    ROUND(COALESCE(SUM(i.quantity * i.unit_price) FILTER (
        WHERE o.order_status = 'Completed' AND i.is_valid_sale = TRUE
    ), 0), 2) AS gross_revenue,
    ROUND(COALESCE(SUM(
        i.quantity * i.unit_price * (1 - COALESCE(o.discount_rate, 0))
    ) FILTER (
        WHERE o.order_status = 'Completed' AND i.is_valid_sale = TRUE
    ), 0), 2) AS net_revenue
FROM clean_orders AS o
LEFT JOIN clean_order_items AS i
    ON o.order_id = i.order_id
GROUP BY o.order_status
ORDER BY total_orders DESC;

WITH month_range AS (
    SELECT
        DATE_TRUNC('month', MIN(order_date))::date AS first_month,
        DATE_TRUNC('month', MAX(order_date))::date AS last_month
    FROM vw_completed_sales
    WHERE order_date IS NOT NULL
),
calendar AS (
    SELECT GENERATE_SERIES(
        first_month,
        last_month,
        INTERVAL '1 month'
    )::date AS sales_month
    FROM month_range
    WHERE first_month IS NOT NULL
),
monthly_sales AS (
    SELECT
        DATE_TRUNC('month', order_date)::date AS sales_month,
        COUNT(DISTINCT order_id) AS total_orders,
        SUM(quantity) AS total_units,
        SUM(gross_revenue) AS gross_revenue,
        SUM(net_revenue) AS net_revenue
    FROM vw_completed_sales
    WHERE order_date IS NOT NULL
    GROUP BY 1
),
monthly AS (
    SELECT
        c.sales_month,
        COALESCE(m.total_orders, 0) AS total_orders,
        COALESCE(m.total_units, 0) AS total_units,
        COALESCE(m.gross_revenue, 0) AS gross_revenue,
        COALESCE(m.net_revenue, 0) AS net_revenue
    FROM calendar AS c
    LEFT JOIN monthly_sales AS m
        ON c.sales_month = m.sales_month
),
with_previous_month AS (
    SELECT
        *,
        LAG(net_revenue) OVER (ORDER BY sales_month) AS previous_month_revenue
    FROM monthly
)
SELECT
    sales_month,
    total_orders,
    total_units,
    ROUND(gross_revenue, 2) AS gross_revenue,
    ROUND(net_revenue, 2) AS net_revenue,
    ROUND(net_revenue - previous_month_revenue, 2) AS revenue_change,
    ROUND(
        (net_revenue - previous_month_revenue) * 100.0
        / NULLIF(previous_month_revenue, 0),
        2
    ) AS growth_percentage
FROM with_previous_month
ORDER BY sales_month;

SELECT
    p.product_id,
    p.product_name,
    p.category,
    SUM(s.quantity) AS units_sold,
    COUNT(DISTINCT s.order_id) AS total_orders,
    ROUND(SUM(s.gross_revenue), 2) AS gross_revenue,
    ROUND(SUM(s.net_revenue), 2) AS net_revenue
FROM vw_completed_sales AS s
JOIN clean_products AS p
    ON s.product_id = p.product_id
GROUP BY p.product_id, p.product_name, p.category
ORDER BY net_revenue DESC
LIMIT 10;

SELECT
    p.category,
    COUNT(DISTINCT p.product_id) AS products_sold,
    SUM(s.quantity) AS units_sold,
    COUNT(DISTINCT s.order_id) AS total_orders,
    ROUND(SUM(s.gross_revenue), 2) AS gross_revenue,
    ROUND(SUM(s.net_revenue), 2) AS net_revenue,
    ROUND(
        SUM(s.net_revenue) * 100.0
        / NULLIF(SUM(SUM(s.net_revenue)) OVER (), 0),
        2
    ) AS revenue_share_pct
FROM vw_completed_sales AS s
JOIN clean_products AS p
    ON s.product_id = p.product_id
GROUP BY p.category
ORDER BY net_revenue DESC;

SELECT
    c.customer_id,
    c.first_name,
    c.last_name,
    c.country,
    c.customer_segment,
    COUNT(DISTINCT s.order_id) AS total_orders,
    SUM(s.quantity) AS total_units,
    ROUND(SUM(s.gross_revenue), 2) AS gross_revenue,
    ROUND(SUM(s.net_revenue), 2) AS net_revenue
FROM vw_completed_sales AS s
JOIN clean_customers AS c
    ON s.customer_id = c.customer_id
GROUP BY
    c.customer_id, c.first_name, c.last_name, c.country, c.customer_segment
ORDER BY net_revenue DESC
LIMIT 10;

SELECT
    COALESCE(c.customer_segment, 'Unknown') AS customer_segment,
    COUNT(DISTINCT c.customer_id) AS customers_with_sales,
    COUNT(DISTINCT s.order_id) AS total_orders,
    SUM(s.quantity) AS total_units,
    ROUND(SUM(s.gross_revenue), 2) AS gross_revenue,
    ROUND(SUM(s.net_revenue), 2) AS net_revenue,
    ROUND(
        SUM(s.net_revenue) / NULLIF(COUNT(DISTINCT c.customer_id), 0),
        2
    ) AS net_revenue_per_customer
FROM vw_completed_sales AS s
JOIN clean_customers AS c
    ON s.customer_id = c.customer_id
GROUP BY COALESCE(c.customer_segment, 'Unknown')
ORDER BY net_revenue DESC;

SELECT
    COALESCE(c.country, 'Unknown') AS country,
    COUNT(DISTINCT c.customer_id) AS customers_with_sales,
    COUNT(DISTINCT s.order_id) AS total_orders,
    SUM(s.quantity) AS total_units,
    ROUND(SUM(s.gross_revenue), 2) AS gross_revenue,
    ROUND(SUM(s.net_revenue), 2) AS net_revenue
FROM vw_completed_sales AS s
JOIN clean_customers AS c
    ON s.customer_id = c.customer_id
GROUP BY COALESCE(c.country, 'Unknown')
ORDER BY net_revenue DESC;


WITH customer_orders AS (
    SELECT
        customer_id,
        COUNT(DISTINCT order_id) AS order_count,
        SUM(gross_revenue) AS gross_revenue,
        SUM(net_revenue) AS net_revenue
    FROM vw_completed_sales
    WHERE customer_id IS NOT NULL
    GROUP BY customer_id
),
customer_types AS (
    SELECT
        CASE
            WHEN order_count = 1 THEN 'One-time customer'
            ELSE 'Repeat customer'
        END AS customer_type,
        order_count,
        gross_revenue,
        net_revenue
    FROM customer_orders
)
SELECT
    customer_type,
    COUNT(*) AS customers,
    ROUND(COUNT(*) * 100.0 / NULLIF(SUM(COUNT(*)) OVER (), 0), 2) AS pct_of_customers,
    ROUND(SUM(gross_revenue), 2) AS gross_revenue,
    ROUND(SUM(net_revenue), 2) AS net_revenue,
    ROUND(SUM(net_revenue) * 100.0 / NULLIF(SUM(SUM(net_revenue)) OVER (), 0), 2) AS pct_of_net_revenue,
    ROUND(AVG(order_count), 2) AS avg_orders_per_customer
FROM customer_types
GROUP BY customer_type
ORDER BY customer_type;

SELECT
    COUNT(*) AS customers_without_qualifying_completed_sale
FROM clean_customers AS c
WHERE c.customer_id IS NOT NULL
  AND NOT EXISTS (
      SELECT 1
      FROM vw_completed_sales AS s
      WHERE s.customer_id = c.customer_id
  );

SELECT
    COALESCE(sales_channel, 'Unknown') AS sales_channel,
    COUNT(DISTINCT order_id) AS total_orders,
    ROUND(SUM(gross_revenue), 2) AS gross_revenue,
    ROUND(SUM(net_revenue), 2) AS net_revenue,
    ROUND(
        SUM(net_revenue) / NULLIF(COUNT(DISTINCT order_id), 0),
        2
    ) AS average_order_value
FROM vw_completed_sales
GROUP BY COALESCE(sales_channel, 'Unknown')
ORDER BY net_revenue DESC;

SELECT
    CASE
        WHEN discount_rate = 0 THEN '0% (no discount)'
        WHEN discount_rate <= 0.10 THEN '1-10%'
        WHEN discount_rate <= 0.20 THEN '11-20%'
        ELSE 'Over 20%'
    END AS discount_band,
    COUNT(DISTINCT order_id) AS total_orders,
    ROUND(SUM(gross_revenue), 2) AS gross_revenue,
    ROUND(SUM(gross_revenue - net_revenue), 2) AS discount_given,
    ROUND(SUM(net_revenue), 2) AS net_revenue
FROM vw_completed_sales
GROUP BY 1
ORDER BY MIN(discount_rate);

SELECT
    COALESCE(payment_status, 'Unknown') AS payment_status,
    COUNT(*) AS payment_records,
    COUNT(DISTINCT payment_id) AS distinct_payments,
    ROUND(SUM(payment_amount), 2) AS recorded_payment_amount
FROM clean_payments
GROUP BY COALESCE(payment_status, 'Unknown')
ORDER BY recorded_payment_amount DESC NULLS LAST;

SELECT
    COALESCE(payment_method, 'Unknown') AS payment_method,
    COUNT(DISTINCT order_id) AS total_orders,
    COUNT(DISTINCT order_id) FILTER (
        WHERE order_status = 'Completed'
    ) AS completed_orders
FROM clean_orders
GROUP BY COALESCE(payment_method, 'Unknown')
ORDER BY total_orders DESC;

WITH order_value AS (
    SELECT
        order_id,
        ROUND(SUM(net_revenue), 2) AS net_sales_value
    FROM vw_completed_sales
    GROUP BY order_id
),
recorded_payments AS (
    SELECT
        order_id,
        ROUND(SUM(payment_amount), 2) AS recorded_payment_amount,
        COUNT(*) AS payment_record_count,
        STRING_AGG(DISTINCT COALESCE(payment_status, 'Unknown'), ', ' ORDER BY COALESCE(payment_status, 'Unknown')) AS payment_statuses
    FROM clean_payments
    WHERE order_id IS NOT NULL
    GROUP BY order_id
)
SELECT
    v.order_id,
    v.net_sales_value,
    p.recorded_payment_amount,
    COALESCE(p.payment_record_count, 0) AS payment_record_count,
    p.payment_statuses,
    CASE
        WHEN p.order_id IS NULL THEN 'No payment record'
        WHEN ABS(p.recorded_payment_amount - v.net_sales_value) <= 0.01 THEN 'Recorded amount matches net sales value'
        WHEN p.recorded_payment_amount < v.net_sales_value THEN 'Recorded amount below net sales value'
        ELSE 'Recorded amount above net sales value'
    END AS diagnostic_result
FROM order_value AS v
LEFT JOIN recorded_payments AS p
    ON v.order_id = p.order_id
ORDER BY v.order_id;
