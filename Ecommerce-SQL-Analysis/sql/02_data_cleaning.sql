-- E-COMMERCE CUSTOMER & SALES ANALYSIS
-- 02 - DATA CLEANING

BEGIN;

DROP TABLE IF EXISTS clean_order_items;
DROP TABLE IF EXISTS clean_payments;
DROP TABLE IF EXISTS clean_orders;
DROP TABLE IF EXISTS clean_customers;
DROP TABLE IF EXISTS clean_products;

CREATE TABLE clean_customers AS
WITH ranked AS (
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY TRIM(customer_id)
            ORDER BY
                CASE
                    WHEN LOWER(TRIM(email)) LIKE 'duplicate%@example.com'
                    THEN 1 ELSE 0
                END,
                CASE WHEN NULLIF(TRIM(email), '') IS NULL THEN 1 ELSE 0 END,
                (
                    (NULLIF(TRIM(first_name), '') IS NOT NULL)::int +
                    (NULLIF(TRIM(last_name), '') IS NOT NULL)::int +
                    (NULLIF(TRIM(email), '') IS NOT NULL)::int +
                    (NULLIF(TRIM(phone), '') IS NOT NULL)::int +
                    (NULLIF(TRIM(city), '') IS NOT NULL)::int +
                    (NULLIF(TRIM(country), '') IS NOT NULL)::int +
                    (NULLIF(TRIM(signup_date), '') IS NOT NULL)::int +
                    (NULLIF(TRIM(customer_segment), '') IS NOT NULL)::int
                ) DESC,
                LOWER(TRIM(email)),
                ctid
        ) AS row_num
    FROM raw_customers
    WHERE NULLIF(TRIM(customer_id), '') IS NOT NULL
)
SELECT
    TRIM(customer_id) AS customer_id,
    INITCAP(NULLIF(TRIM(first_name), '')) AS first_name,
    INITCAP(NULLIF(TRIM(last_name), '')) AS last_name,
    LOWER(NULLIF(TRIM(email), '')) AS email,
    NULLIF(TRIM(phone), '') AS phone,
    INITCAP(NULLIF(TRIM(city), '')) AS city,
    NULLIF(TRIM(country), '') AS country, -- preserve country abbreviations such as USA
    CASE
        WHEN pg_input_is_valid(NULLIF(TRIM(signup_date), ''), 'date')
        THEN TRIM(signup_date)::date
    END AS signup_date,
    INITCAP(NULLIF(TRIM(customer_segment), '')) AS customer_segment
FROM ranked
WHERE row_num = 1;

CREATE TABLE clean_orders AS
WITH ranked AS (
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY TRIM(order_id)
            ORDER BY
                CASE WHEN NULLIF(TRIM(customer_id), '') IS NULL THEN 1 ELSE 0 END,
                CASE
                    WHEN pg_input_is_valid(NULLIF(TRIM(order_date), ''), 'timestamp')
                    THEN 0 ELSE 1
                END,
                (
                    (NULLIF(TRIM(customer_id), '') IS NOT NULL)::int +
                    (NULLIF(TRIM(order_date), '') IS NOT NULL)::int +
                    (NULLIF(TRIM(order_status), '') IS NOT NULL)::int +
                    (NULLIF(TRIM(sales_channel), '') IS NOT NULL)::int +
                    (NULLIF(TRIM(discount_rate), '') IS NOT NULL)::int +
                    (NULLIF(TRIM(payment_method), '') IS NOT NULL)::int
                ) DESC,
                ctid
        ) AS row_num
    FROM raw_orders
    WHERE NULLIF(TRIM(order_id), '') IS NOT NULL
)
SELECT
    TRIM(order_id) AS order_id,
    NULLIF(TRIM(customer_id), '') AS customer_id,
    CASE
        WHEN pg_input_is_valid(NULLIF(TRIM(order_date), ''), 'timestamp')
        THEN TRIM(order_date)::timestamp
    END AS order_date,
    INITCAP(NULLIF(TRIM(order_status), '')) AS order_status,
    INITCAP(NULLIF(TRIM(sales_channel), '')) AS sales_channel,
    CASE
        WHEN pg_input_is_valid(NULLIF(TRIM(discount_rate), ''), 'numeric')
        THEN TRIM(discount_rate)::numeric
    END AS discount_rate,
    NULLIF(TRIM(payment_method), '') AS payment_method
FROM ranked
WHERE row_num = 1;

CREATE TABLE clean_order_items AS
WITH ranked AS (
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY
                TRIM(order_id),
                NULLIF(TRIM(product_id), ''),
                NULLIF(TRIM(quantity), ''),
                NULLIF(TRIM(unit_price), '')
            ORDER BY ctid
        ) AS row_num
    FROM raw_order_items
    WHERE NULLIF(TRIM(order_id), '') IS NOT NULL
),
typed AS (
    SELECT
        TRIM(order_id) AS order_id,
        NULLIF(TRIM(product_id), '') AS product_id,
        CASE
            WHEN pg_input_is_valid(NULLIF(TRIM(quantity), ''), 'numeric')
            THEN TRIM(quantity)::numeric
        END AS quantity,
        CASE
            WHEN pg_input_is_valid(NULLIF(TRIM(unit_price), ''), 'numeric')
            THEN TRIM(unit_price)::numeric
        END AS unit_price
    FROM ranked
    WHERE row_num = 1
)
SELECT
    order_id,
    product_id,
    quantity,
    unit_price,
    COALESCE(quantity > 0 AND unit_price > 0, FALSE) AS is_valid_sale
FROM typed;

CREATE TABLE clean_payments AS
WITH ranked AS (
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY TRIM(payment_id)
            ORDER BY
                CASE WHEN NULLIF(TRIM(order_id), '') IS NULL THEN 1 ELSE 0 END,
                CASE
                    WHEN pg_input_is_valid(NULLIF(TRIM(payment_amount), ''), 'numeric')
                    THEN 0 ELSE 1
                END,
                (
                    (NULLIF(TRIM(order_id), '') IS NOT NULL)::int +
                    (NULLIF(TRIM(payment_amount), '') IS NOT NULL)::int +
                    (NULLIF(TRIM(payment_status), '') IS NOT NULL)::int +
                    (NULLIF(TRIM(payment_date), '') IS NOT NULL)::int
                ) DESC,
                ctid
        ) AS row_num
    FROM raw_payments
    WHERE NULLIF(TRIM(payment_id), '') IS NOT NULL
)
SELECT
    TRIM(payment_id) AS payment_id,
    NULLIF(TRIM(order_id), '') AS order_id,
    CASE
        WHEN pg_input_is_valid(NULLIF(TRIM(payment_amount), ''), 'numeric')
        THEN TRIM(payment_amount)::numeric
    END AS payment_amount,
    INITCAP(NULLIF(TRIM(payment_status), '')) AS payment_status,
    CASE
        WHEN pg_input_is_valid(NULLIF(TRIM(payment_date), ''), 'date')
        THEN TRIM(payment_date)::date
    END AS payment_date
FROM ranked
WHERE row_num = 1;

CREATE TABLE clean_products AS
WITH ranked AS (
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY TRIM(product_id)
            ORDER BY
                (
                    (NULLIF(TRIM(product_name), '') IS NOT NULL)::int +
                    (NULLIF(TRIM(category), '') IS NOT NULL)::int +
                    (NULLIF(TRIM(list_price), '') IS NOT NULL)::int
                ) DESC,
                ctid
        ) AS row_num
    FROM raw_products
    WHERE NULLIF(TRIM(product_id), '') IS NOT NULL
)
SELECT
    TRIM(product_id) AS product_id,
    NULLIF(TRIM(product_name), '') AS product_name,
    INITCAP(NULLIF(TRIM(category), '')) AS category,
    CASE
        WHEN pg_input_is_valid(NULLIF(TRIM(list_price), ''), 'numeric')
        THEN TRIM(list_price)::numeric
    END AS list_price
FROM ranked
WHERE row_num = 1;

COMMIT;

SELECT
    'customers' AS table_name,
    (SELECT COUNT(*) FROM raw_customers) AS raw_rows,
    (SELECT COUNT(*) FROM clean_customers) AS clean_rows,
    (SELECT COUNT(*) FROM raw_customers) -
        (SELECT COUNT(*) FROM clean_customers) AS rows_removed
UNION ALL
SELECT 'orders',
    (SELECT COUNT(*) FROM raw_orders),
    (SELECT COUNT(*) FROM clean_orders),
    (SELECT COUNT(*) FROM raw_orders) - (SELECT COUNT(*) FROM clean_orders)
UNION ALL
SELECT 'order_items',
    (SELECT COUNT(*) FROM raw_order_items),
    (SELECT COUNT(*) FROM clean_order_items),
    (SELECT COUNT(*) FROM raw_order_items) - (SELECT COUNT(*) FROM clean_order_items)
UNION ALL
SELECT 'payments',
    (SELECT COUNT(*) FROM raw_payments),
    (SELECT COUNT(*) FROM clean_payments),
    (SELECT COUNT(*) FROM raw_payments) - (SELECT COUNT(*) FROM clean_payments)
UNION ALL
SELECT 'products',
    (SELECT COUNT(*) FROM raw_products),
    (SELECT COUNT(*) FROM clean_products),
    (SELECT COUNT(*) FROM raw_products) - (SELECT COUNT(*) FROM clean_products);

-- V2. ID uniqueness check. Total records should equal unique IDs.
SELECT 'customers' AS table_name, COUNT(*) AS total_records,
       COUNT(DISTINCT customer_id) AS unique_ids
FROM clean_customers
UNION ALL
SELECT 'orders', COUNT(*), COUNT(DISTINCT order_id) FROM clean_orders
UNION ALL
SELECT 'payments', COUNT(*), COUNT(DISTINCT payment_id) FROM clean_payments
UNION ALL
SELECT 'products', COUNT(*), COUNT(DISTINCT product_id) FROM clean_products;

SELECT
    'Order items -> Orders' AS relationship,
    COUNT(*) FILTER (WHERE i.order_id IS NULL) AS missing_ids,
    COUNT(*) FILTER (WHERE i.order_id IS NOT NULL AND o.order_id IS NULL) AS unmatched_ids
FROM clean_order_items i
LEFT JOIN clean_orders o ON i.order_id = o.order_id
UNION ALL
SELECT
    'Order items -> Products',
    COUNT(*) FILTER (WHERE i.product_id IS NULL),
    COUNT(*) FILTER (WHERE i.product_id IS NOT NULL AND p.product_id IS NULL)
FROM clean_order_items i
LEFT JOIN clean_products p ON i.product_id = p.product_id
UNION ALL
SELECT
    'Orders -> Customers',
    COUNT(*) FILTER (WHERE o.customer_id IS NULL),
    COUNT(*) FILTER (WHERE o.customer_id IS NOT NULL AND c.customer_id IS NULL)
FROM clean_orders o
LEFT JOIN clean_customers c ON o.customer_id = c.customer_id
UNION ALL
SELECT
    'Payments -> Orders',
    COUNT(*) FILTER (WHERE p.order_id IS NULL),
    COUNT(*) FILTER (WHERE p.order_id IS NOT NULL AND o.order_id IS NULL)
FROM clean_payments p
LEFT JOIN clean_orders o ON p.order_id = o.order_id;

SELECT
    'customers' AS table_name,
    COUNT(*) FILTER (WHERE email IS NULL) AS missing_email,
    COUNT(*) FILTER (WHERE phone IS NULL) AS missing_phone,
    COUNT(*) FILTER (WHERE city IS NULL) AS missing_city,
    COUNT(*) FILTER (WHERE country IS NULL) AS missing_country,
    COUNT(*) FILTER (WHERE signup_date IS NULL) AS missing_signup_date
FROM clean_customers;

SELECT
    'orders' AS table_name,
    COUNT(*) FILTER (WHERE customer_id IS NULL) AS missing_customer_id,
    COUNT(*) FILTER (WHERE order_date IS NULL) AS missing_order_date,
    COUNT(*) FILTER (WHERE discount_rate IS NULL) AS missing_discount_rate
FROM clean_orders;

SELECT
    'order_items' AS table_name,
    COUNT(*) FILTER (WHERE product_id IS NULL) AS missing_product_id,
    COUNT(*) FILTER (WHERE quantity IS NULL) AS missing_quantity,
    COUNT(*) FILTER (WHERE unit_price IS NULL) AS missing_unit_price
FROM clean_order_items;

SELECT
    'payments' AS table_name,
    COUNT(*) FILTER (WHERE order_id IS NULL) AS missing_order_id,
    COUNT(*) FILTER (WHERE payment_amount IS NULL) AS missing_payment_amount,
    COUNT(*) FILTER (WHERE payment_status IS NULL) AS missing_payment_status,
    COUNT(*) FILTER (WHERE payment_date IS NULL) AS missing_payment_date
FROM clean_payments;

SELECT
    o.order_status,
    COUNT(*) AS item_rows,
    COUNT(*) FILTER (WHERE i.is_valid_sale) AS valid_sale_rows,
    COUNT(*) FILTER (WHERE i.quantity IS NULL) AS missing_quantity_rows,
    COUNT(*) FILTER (WHERE i.unit_price IS NULL) AS missing_price_rows,
    COUNT(*) FILTER (WHERE i.quantity < 0) AS negative_quantity_rows,
    COUNT(*) FILTER (WHERE i.unit_price < 0) AS negative_price_rows,
    COUNT(*) FILTER (WHERE i.quantity = 0 OR i.unit_price = 0) AS zero_value_rows,
    ROUND(SUM(i.quantity * i.unit_price)
        FILTER (WHERE i.quantity < 0), 2) AS value_for_negative_quantities,
    ROUND(SUM(i.quantity * i.unit_price)
        FILTER (WHERE i.unit_price < 0), 2) AS value_for_negative_prices
FROM clean_orders o
JOIN clean_order_items i ON o.order_id = i.order_id
GROUP BY o.order_status
ORDER BY o.order_status;

SELECT
    o.order_id,
    o.order_status,
    o.order_date,
    p.product_name,
    i.quantity,
    i.unit_price,
    CASE
        WHEN i.quantity IS NULL THEN 'Missing quantity'
        WHEN i.unit_price IS NULL THEN 'Missing price'
        WHEN i.quantity <= 0 THEN 'Non-positive quantity'
        WHEN i.unit_price <= 0 THEN 'Non-positive price'
    END AS data_quality_issue
FROM clean_orders o
JOIN clean_order_items i ON o.order_id = i.order_id
LEFT JOIN clean_products p ON i.product_id = p.product_id
WHERE NOT i.is_valid_sale
ORDER BY o.order_status, o.order_id
LIMIT 30;

SELECT
    o.order_id,
    COUNT(i.order_id) AS total_item_rows,
    COUNT(i.order_id) FILTER (WHERE i.is_valid_sale) AS valid_sales_rows,
    COUNT(i.order_id) FILTER (WHERE i.quantity IS NULL) AS missing_quantity_rows
FROM clean_orders o
LEFT JOIN clean_order_items i ON o.order_id = i.order_id
WHERE o.order_status = 'Completed'
GROUP BY o.order_id
HAVING COUNT(i.order_id) FILTER (WHERE i.is_valid_sale) = 0
ORDER BY o.order_id;
