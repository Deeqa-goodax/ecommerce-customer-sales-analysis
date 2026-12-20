
-- E-COMMERCE CUSTOMER & SALES ANALYSIS
-- 01 - DATA QUALITY CHECKS

CREATE TABLE IF NOT EXISTS raw_customers (
    customer_id TEXT, first_name TEXT, last_name TEXT, email TEXT,
    phone TEXT, city TEXT, country TEXT, signup_date TEXT, customer_segment TEXT
);

CREATE TABLE IF NOT EXISTS raw_orders (
    order_id TEXT, customer_id TEXT, order_date TEXT, order_status TEXT,
    sales_channel TEXT, discount_rate TEXT, payment_method TEXT
);

CREATE TABLE IF NOT EXISTS raw_order_items (
    order_id TEXT, product_id TEXT, quantity TEXT, unit_price TEXT
);

CREATE TABLE IF NOT EXISTS raw_payments (
    payment_id TEXT, order_id TEXT, payment_amount TEXT,
    payment_status TEXT, payment_date TEXT
);

CREATE TABLE IF NOT EXISTS raw_products (
    product_id TEXT, product_name TEXT, category TEXT, list_price TEXT
);

-- 1. Initial overview and table structure
SELECT 'raw_customers' AS table_name, COUNT(*) AS total_records FROM raw_customers
UNION ALL SELECT 'raw_orders',      COUNT(*) FROM raw_orders
UNION ALL SELECT 'raw_order_items', COUNT(*) FROM raw_order_items
UNION ALL SELECT 'raw_payments',    COUNT(*) FROM raw_payments
UNION ALL SELECT 'raw_products',    COUNT(*) FROM raw_products;

SELECT * FROM raw_customers   LIMIT 5;
SELECT * FROM raw_orders      LIMIT 5;
SELECT * FROM raw_products    LIMIT 5;
SELECT * FROM raw_order_items LIMIT 5;
SELECT * FROM raw_payments    LIMIT 5;

SELECT table_name, column_name, data_type
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name IN ('raw_customers', 'raw_orders', 'raw_products',
                     'raw_order_items', 'raw_payments')
ORDER BY table_name, ordinal_position;

-- 2. Customer data-quality checks
SELECT
    COUNT(*) AS total_records,
    COUNT(*) FILTER (WHERE customer_id      IS NULL OR TRIM(customer_id)      = '') AS missing_customer_id,
    COUNT(*) FILTER (WHERE first_name       IS NULL OR TRIM(first_name)       = '') AS missing_first_name,
    COUNT(*) FILTER (WHERE last_name        IS NULL OR TRIM(last_name)        = '') AS missing_last_name,
    COUNT(*) FILTER (WHERE email            IS NULL OR TRIM(email)            = '') AS missing_email,
    COUNT(*) FILTER (WHERE phone            IS NULL OR TRIM(phone)            = '') AS missing_phone,
    COUNT(*) FILTER (WHERE city             IS NULL OR TRIM(city)             = '') AS missing_city,
    COUNT(*) FILTER (WHERE country          IS NULL OR TRIM(country)          = '') AS missing_country,
    COUNT(*) FILTER (WHERE signup_date      IS NULL OR TRIM(signup_date)      = '') AS missing_signup_date,
    COUNT(*) FILTER (WHERE customer_segment IS NULL OR TRIM(customer_segment) = '') AS missing_customer_segment
FROM raw_customers;

SELECT customer_id, COUNT(*) AS record_count
FROM raw_customers
WHERE NULLIF(TRIM(customer_id), '') IS NOT NULL
GROUP BY customer_id
HAVING COUNT(*) > 1
ORDER BY record_count DESC, customer_id;

SELECT *
FROM raw_customers
WHERE NULLIF(TRIM(customer_id), '') IS NOT NULL
  AND customer_id IN (
      SELECT customer_id FROM raw_customers
      WHERE NULLIF(TRIM(customer_id), '') IS NOT NULL
      GROUP BY customer_id HAVING COUNT(*) > 1
  )
ORDER BY customer_id;

SELECT
    customer_id,
    COUNT(*) AS total_records,
    COUNT(DISTINCT ROW(first_name, last_name, email, phone,
                       city, country, signup_date, customer_segment)) AS distinct_versions
FROM raw_customers
WHERE NULLIF(TRIM(customer_id), '') IS NOT NULL
GROUP BY customer_id
HAVING COUNT(*) > 1
ORDER BY distinct_versions DESC, customer_id;

SELECT
    customer_id,
    COUNT(DISTINCT first_name)       AS different_first_names,
    COUNT(DISTINCT last_name)        AS different_last_names,
    COUNT(DISTINCT email)            AS different_emails,
    COUNT(DISTINCT phone)            AS different_phones,
    COUNT(DISTINCT city)             AS different_cities,
    COUNT(DISTINCT country)          AS different_countries,
    COUNT(DISTINCT signup_date)      AS different_signup_dates,
    COUNT(DISTINCT customer_segment) AS different_segments
FROM raw_customers
WHERE NULLIF(TRIM(customer_id), '') IS NOT NULL
GROUP BY customer_id
HAVING COUNT(*) > 1
   AND COUNT(DISTINCT ROW(first_name, last_name, email, phone,
                          city, country, signup_date, customer_segment)) > 1
ORDER BY customer_id;

SELECT customer_id, email
FROM raw_customers
WHERE email IS NULL
   OR TRIM(email) = ''
   OR TRIM(email) NOT LIKE '%_@_%._%'
   OR email <> TRIM(email)
ORDER BY customer_id;

SELECT customer_id, phone
FROM raw_customers
WHERE phone IS NOT NULL
  AND TRIM(phone) <> ''
  AND (phone <> TRIM(phone) OR TRIM(phone) !~ '^[+0-9() .-]+$')
ORDER BY customer_id;

SELECT customer_id, signup_date
FROM raw_customers
WHERE signup_date IS NOT NULL
  AND TRIM(signup_date) <> ''
  AND (TRIM(signup_date) !~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$'
       OR NOT pg_input_is_valid(TRIM(signup_date), 'date'))
ORDER BY customer_id;
SELECT customer_segment, COUNT(*) AS total_customers
FROM raw_customers GROUP BY customer_segment ORDER BY total_customers DESC;

SELECT country, COUNT(*) AS total_customers
FROM raw_customers GROUP BY country ORDER BY total_customers DESC;

-- 3. Order data-quality checks
SELECT
    COUNT(*) AS total_records,
    COUNT(*) FILTER (WHERE order_id       IS NULL OR TRIM(order_id)       = '') AS missing_order_id,
    COUNT(*) FILTER (WHERE customer_id    IS NULL OR TRIM(customer_id)    = '') AS missing_customer_id,
    COUNT(*) FILTER (WHERE order_date     IS NULL OR TRIM(order_date)     = '') AS missing_order_date,
    COUNT(*) FILTER (WHERE order_status   IS NULL OR TRIM(order_status)   = '') AS missing_order_status,
    COUNT(*) FILTER (WHERE sales_channel  IS NULL OR TRIM(sales_channel)  = '') AS missing_sales_channel,
    COUNT(*) FILTER (WHERE discount_rate  IS NULL OR TRIM(discount_rate)  = '') AS missing_discount_rate,
    COUNT(*) FILTER (WHERE payment_method IS NULL OR TRIM(payment_method) = '') AS missing_payment_method
FROM raw_orders;

SELECT order_id, COUNT(*) AS record_count
FROM raw_orders
WHERE NULLIF(TRIM(order_id), '') IS NOT NULL
GROUP BY order_id
HAVING COUNT(*) > 1
ORDER BY record_count DESC, order_id;

SELECT *
FROM raw_orders
WHERE NULLIF(TRIM(order_id), '') IS NOT NULL
  AND order_id IN (
      SELECT order_id FROM raw_orders
      WHERE NULLIF(TRIM(order_id), '') IS NOT NULL
      GROUP BY order_id HAVING COUNT(*) > 1
  )
ORDER BY order_id;

SELECT
    order_id,
    COUNT(*) AS total_records,
    COUNT(DISTINCT ROW(customer_id, order_date, order_status,
                       sales_channel, discount_rate, payment_method)) AS distinct_versions
FROM raw_orders
WHERE NULLIF(TRIM(order_id), '') IS NOT NULL
GROUP BY order_id
HAVING COUNT(*) > 1
ORDER BY order_id;

SELECT *
FROM raw_orders
WHERE customer_id IS NULL OR TRIM(customer_id) = ''
ORDER BY order_id;

SELECT o.order_id, o.customer_id
FROM raw_orders o
WHERE o.customer_id IS NOT NULL
  AND TRIM(o.customer_id) <> ''
  AND NOT EXISTS (
      SELECT 1 FROM raw_customers c WHERE TRIM(c.customer_id) = TRIM(o.customer_id)
  )
ORDER BY o.order_id;

SELECT order_id, order_date
FROM raw_orders
WHERE order_date IS NOT NULL
  AND TRIM(order_date) <> ''
  AND NOT pg_input_is_valid(TRIM(order_date), 'timestamp')
ORDER BY order_id;

SELECT order_id, discount_rate
FROM raw_orders
WHERE discount_rate IS NOT NULL
  AND TRIM(discount_rate) <> ''
  AND CASE
          WHEN NOT pg_input_is_valid(TRIM(discount_rate), 'numeric') THEN TRUE
          ELSE TRIM(discount_rate)::numeric < 0 OR TRIM(discount_rate)::numeric > 1
      END
ORDER BY order_id;

SELECT order_status, COUNT(*) AS total_orders
FROM raw_orders GROUP BY order_status ORDER BY total_orders DESC;

SELECT sales_channel, COUNT(*) AS total_orders
FROM raw_orders GROUP BY sales_channel ORDER BY total_orders DESC;

SELECT payment_method, COUNT(*) AS total_orders
FROM raw_orders GROUP BY payment_method ORDER BY total_orders DESC;

-- 4. Order-item data-quality checks
SELECT
    COUNT(*) AS total_records,
    COUNT(*) FILTER (WHERE order_id   IS NULL OR TRIM(order_id)   = '') AS missing_order_id,
    COUNT(*) FILTER (WHERE product_id IS NULL OR TRIM(product_id) = '') AS missing_product_id,
    COUNT(*) FILTER (WHERE quantity   IS NULL OR TRIM(quantity)   = '') AS missing_quantity,
    COUNT(*) FILTER (WHERE unit_price IS NULL OR TRIM(unit_price) = '') AS missing_unit_price
FROM raw_order_items;

SELECT order_id, product_id, quantity, unit_price
FROM raw_order_items
WHERE quantity IS NULL OR TRIM(quantity) = ''
ORDER BY order_id;

SELECT order_id, product_id, quantity, unit_price, COUNT(*) AS duplicate_count
FROM raw_order_items
GROUP BY order_id, product_id, quantity, unit_price
HAVING COUNT(*) > 1
ORDER BY order_id;

SELECT
    COUNT(*)                       AS duplicated_combinations,
    SUM(duplicate_count)           AS total_rows_in_duplicates,
    SUM(duplicate_count - 1)       AS extra_duplicate_rows
FROM (
    SELECT COUNT(*) AS duplicate_count
    FROM raw_order_items
    GROUP BY order_id, product_id, quantity, unit_price
    HAVING COUNT(*) > 1
) AS duplicates;

SELECT order_id, product_id, quantity, unit_price
FROM raw_order_items
WHERE CASE
          WHEN NULLIF(TRIM(quantity), '') IS NULL THEN FALSE            -- missing: see 4.2
          WHEN NOT pg_input_is_valid(TRIM(quantity), 'numeric') THEN TRUE
          ELSE TRIM(quantity)::numeric <= 0
      END
   OR CASE
          WHEN NULLIF(TRIM(unit_price), '') IS NULL THEN TRUE
          WHEN NOT pg_input_is_valid(TRIM(unit_price), 'numeric') THEN TRUE
          ELSE TRIM(unit_price)::numeric <= 0
      END
ORDER BY order_id;

SELECT
    COUNT(*) FILTER (WHERE pg_input_is_valid(TRIM(quantity), 'numeric')
                       AND TRIM(quantity)::numeric < 0)   AS negative_quantities,
    COUNT(*) FILTER (WHERE pg_input_is_valid(TRIM(unit_price), 'numeric')
                       AND TRIM(unit_price)::numeric < 0) AS negative_unit_prices,
    COUNT(*) FILTER (WHERE pg_input_is_valid(TRIM(quantity), 'numeric')
                       AND TRIM(quantity)::numeric < 0
                       AND pg_input_is_valid(TRIM(unit_price), 'numeric')
                       AND TRIM(unit_price)::numeric < 0) AS both_negative,
    COUNT(*) FILTER (WHERE quantity IS NULL OR TRIM(quantity) = '') AS missing_quantities
FROM raw_order_items;

SELECT 'order_items -> orders' AS relationship, COUNT(*) AS invalid_references
FROM raw_order_items i
WHERE NULLIF(TRIM(i.order_id), '') IS NOT NULL
  AND NOT EXISTS (SELECT 1 FROM raw_orders o WHERE TRIM(o.order_id) = TRIM(i.order_id))
UNION ALL
SELECT 'order_items -> products', COUNT(*)
FROM raw_order_items i
WHERE NULLIF(TRIM(i.product_id), '') IS NOT NULL
  AND NOT EXISTS (SELECT 1 FROM raw_products p WHERE TRIM(p.product_id) = TRIM(i.product_id));

-- 5. Payment data-quality checks
SELECT
    COUNT(*) AS total_records,
    COUNT(*) FILTER (WHERE payment_id     IS NULL OR TRIM(payment_id)     = '') AS missing_payment_id,
    COUNT(*) FILTER (WHERE order_id       IS NULL OR TRIM(order_id)       = '') AS missing_order_id,
    COUNT(*) FILTER (WHERE payment_amount IS NULL OR TRIM(payment_amount) = '') AS missing_payment_amount,
    COUNT(*) FILTER (WHERE payment_status IS NULL OR TRIM(payment_status) = '') AS missing_payment_status,
    COUNT(*) FILTER (WHERE payment_date   IS NULL OR TRIM(payment_date)   = '') AS missing_payment_date
FROM raw_payments;

SELECT payment_id, COUNT(*) AS duplicate_count
FROM raw_payments
WHERE NULLIF(TRIM(payment_id), '') IS NOT NULL
GROUP BY payment_id
HAVING COUNT(*) > 1
ORDER BY payment_id;

SELECT payment_id, order_id, payment_amount, payment_status, payment_date
FROM raw_payments
WHERE NULLIF(TRIM(payment_id), '') IS NOT NULL
  AND payment_id IN (
      SELECT payment_id FROM raw_payments
      WHERE NULLIF(TRIM(payment_id), '') IS NOT NULL
      GROUP BY payment_id HAVING COUNT(*) > 1
  )
ORDER BY payment_id;

SELECT payment_id, order_id, payment_amount, payment_status
FROM raw_payments
WHERE NULLIF(TRIM(payment_amount), '') IS NOT NULL
  AND CASE
          WHEN NOT pg_input_is_valid(TRIM(payment_amount), 'numeric') THEN TRUE
          ELSE TRIM(payment_amount)::numeric <= 0
      END
ORDER BY payment_id;

SELECT payment_status, COUNT(*) AS number_of_payments
FROM raw_payments GROUP BY payment_status ORDER BY number_of_payments DESC;

SELECT payment_id, payment_date
FROM raw_payments
WHERE payment_date IS NOT NULL
  AND TRIM(payment_date) <> ''
  AND (TRIM(payment_date) !~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$'
       OR NOT pg_input_is_valid(TRIM(payment_date), 'date'))
ORDER BY payment_id;
SELECT p.payment_id, p.order_id
FROM raw_payments p
WHERE NULLIF(TRIM(p.order_id), '') IS NOT NULL
  AND NOT EXISTS (SELECT 1 FROM raw_orders o WHERE TRIM(o.order_id) = TRIM(p.order_id))
ORDER BY p.payment_id;

-- 6. Product data-quality checks
SELECT
    COUNT(*) AS total_records,
    COUNT(*) FILTER (WHERE product_id   IS NULL OR TRIM(product_id)   = '') AS missing_product_id,
    COUNT(*) FILTER (WHERE product_name IS NULL OR TRIM(product_name) = '') AS missing_product_name,
    COUNT(*) FILTER (WHERE category     IS NULL OR TRIM(category)     = '') AS missing_category,
    COUNT(*) FILTER (WHERE list_price   IS NULL OR TRIM(list_price)   = '') AS missing_list_price
FROM raw_products;

SELECT product_id, COUNT(*) AS duplicate_count
FROM raw_products
WHERE NULLIF(TRIM(product_id), '') IS NOT NULL
GROUP BY product_id
HAVING COUNT(*) > 1
ORDER BY product_id;

SELECT product_id, product_name, list_price
FROM raw_products
WHERE NULLIF(TRIM(list_price), '') IS NOT NULL
  AND CASE
          WHEN NOT pg_input_is_valid(TRIM(list_price), 'numeric') THEN TRUE
          ELSE TRIM(list_price)::numeric <= 0
      END
ORDER BY product_id;

SELECT category, COUNT(*) AS number_of_products
FROM raw_products GROUP BY category ORDER BY number_of_products DESC;

-- 7. Cross-table checks
SELECT 'orders without items' AS check_name, COUNT(*) AS total
FROM raw_orders o
WHERE NOT EXISTS (SELECT 1 FROM raw_order_items i WHERE TRIM(i.order_id) = TRIM(o.order_id))
UNION ALL
SELECT 'orders without payments', COUNT(*)
FROM raw_orders o
WHERE NOT EXISTS (SELECT 1 FROM raw_payments p WHERE TRIM(p.order_id) = TRIM(o.order_id));


-- End of Section 01: Data Quality Checks.
-- Next: review and run 02_data_cleaning.sql.
