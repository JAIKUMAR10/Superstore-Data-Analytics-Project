-- Check count of total rows
SELECT count(*) FROM superstore_cleaned;

-- Check 10 rows
SELECT *
FROM superstore_cleaned
LIMIT 10;

-- Check missing postal codes
SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT order_id) AS distinct_orders,
    COUNT(*) FILTER (WHERE postal_code IS NULL) AS missing_postal_codes
FROM superstore_cleaned;

-- verify data integrity

SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT row_id) AS distinct_row_ids,
    COUNT(*) - COUNT(DISTINCT row_id) AS duplicate_row_ids
FROM superstore_cleaned;

-- Check for missing shipping dates
SELECT COUNT(*) AS missing_ship_dates
FROM superstore_cleaned
WHERE ship_date IS NULL;

-- Identify the repeated Row IDs

SELECT
    row_id,
    COUNT(*) AS occurrences,
    COUNT(DISTINCT order_id) AS distinct_orders
FROM superstore_cleaned
GROUP BY row_id
HAVING COUNT(*) > 1
ORDER BY row_id;

SELECT *
FROM superstore_cleaned
WHERE row_id IN (20, 1044, 8852)
ORDER BY row_id;

-- Check whether they are exact duplicates

SELECT
    row_id,
    COUNT(*) AS occurrences,
    COUNT(DISTINCT (to_jsonb(s) - 'row_id')) AS distinct_versions
FROM superstore_cleaned s
WHERE row_id IN (20, 1044, 8852)
GROUP BY row_id
ORDER BY row_id; 

/*-- Delete one copy for id 20
DELETE FROM superstore_cleaned
WHERE ctid IN (
    SELECT ctid
    FROM superstore_cleaned
    WHERE row_id = 20
    ORDER BY ctid
    OFFSET 1
    LIMIT 1
);*/ 

-- Check if deletion happened 
SELECT
    row_id,
    COUNT(*) AS occurrences
FROM superstore_cleaned
WHERE row_id = 20
GROUP BY row_id;

/*-- Part 1 — Sales performance by category
Business question: Which product categories generate the most revenue and profit?

Run:*/ 
SELECT
    category,
    COUNT(*) AS total_records,
    COUNT(DISTINCT order_id) AS total_orders,
    SUM(sales_price * quantity) AS total_sales,
    SUM(profit * quantity) AS total_profit,
    AVG(discount) AS avg_discount
FROM superstore_cleaned
GROUP BY category
ORDER BY total_sales DESC;

--Part 2 — Profit margin by category
SELECT
    category,
    sub_category,
    ROUND(SUM(sales_price * quantity)::NUMERIC, 2)
        AS total_sales,
    ROUND(SUM(profit * quantity)::NUMERIC, 2)
        AS total_profit,
    ROUND(
        (
            SUM(profit * quantity) * 100.0 /
            NULLIF(SUM(sales_price * quantity), 0)
        )::NUMERIC,
        2
    ) AS profit_margin
FROM superstore_cleaned
GROUP BY category, sub_category
ORDER BY category, profit_margin ASC;

--  Part 3: Discount impact

SELECT
    category,
    sub_category,
    ROUND(AVG(discount)::NUMERIC, 3) AS average_discount,
    ROUND(SUM(sales_price * quantity)::NUMERIC, 2) AS total_sales,
    ROUND(SUM(profit * quantity)::NUMERIC, 2) AS total_profit,
    ROUND(
        (
            SUM(profit * quantity) * 100.0 /
            NULLIF(SUM(sales_price * quantity), 0)
        )::NUMERIC,
        2
    ) AS profit_margin
FROM superstore_cleaned
WHERE category = 'Furniture'
GROUP BY category, sub_category
ORDER BY average_discount DESC;

/* 
Part 4 — Let's test the discount hypothesis
Instead of comparing only average discounts, let's examine profitability across discount levels.
 */

 SELECT
    sub_category,
    discount,
    COUNT(*) AS total_records,
    ROUND(
        SUM(sales_price * quantity)::NUMERIC,
        2
    ) AS total_sales,
    ROUND(
        SUM(profit * quantity)::NUMERIC,
        2
    ) AS total_profit,
    ROUND(
        (
            SUM(profit * quantity) * 100.0 /
            NULLIF(SUM(sales_price * quantity), 0)
        )::NUMERIC,
        2
    ) AS profit_margin
FROM superstore_cleaned
WHERE category = 'Furniture'
GROUP BY sub_category, discount
ORDER BY sub_category, discount;

/* Part 5: Next investigation: identify the worst-performing products 
*/

SELECT
    sub_category,
    product_name,
    COUNT(*) AS total_records,
    ROUND(
        SUM(sales_price * quantity)::NUMERIC,
        2
    ) AS total_sales,
    ROUND(
        SUM(profit * quantity)::NUMERIC,
        2
    ) AS total_profit,
    ROUND(
        (
            SUM(profit * quantity) * 100.0 /
            NULLIF(SUM(sales_price * quantity), 0)
        )::NUMERIC,
        2
    ) AS profit_margin
FROM superstore_cleaned
WHERE category = 'Furniture'
GROUP BY sub_category, product_name
HAVING SUM(profit * quantity) < 0
ORDER BY total_profit ASC
LIMIT 10;

/*
Part 6 — Monthly sales and profit trends
Business question: Are sales and profits growing, declining, or seasonal?
*/

SELECT
    DATE_TRUNC('month', order_date)::DATE AS sales_month,

    COUNT(*) AS total_records,

    COUNT(DISTINCT order_id) AS total_orders,

    ROUND(
        SUM(sales_price * quantity)::NUMERIC,
        2
    ) AS total_sales,

    ROUND(
        SUM(profit * quantity)::NUMERIC,
        2
    ) AS total_profit

FROM superstore_cleaned

GROUP BY DATE_TRUNC('month', order_date)

ORDER BY sales_month;

/* Part 7 — Customer segmentation by purchasing behaviour
Business question: Which customer segments generate the most revenue and profit?
*/

SELECT
    segment,
    COUNT(DISTINCT customer_id) AS total_customers,
    COUNT(DISTINCT order_id) AS total_orders,
    ROUND(SUM(sales_price * quantity)::NUMERIC, 2) AS total_sales,
    ROUND(SUM(profit * quantity)::NUMERIC, 2) AS total_profit,
    ROUND(
        (
            SUM(profit * quantity) * 100.0 /
            NULLIF(SUM(sales_price * quantity), 0)
        )::NUMERIC,
        2
    ) AS profit_margin
FROM superstore_cleaned
GROUP BY segment
ORDER BY total_sales DESC;

/*Part 8 — Regional performance
Business question: Which regions and states generate the highest sales and profits? */

SELECT
    region,
    state,

    COUNT(DISTINCT order_id) AS total_orders,

    COUNT(DISTINCT customer_id) AS total_customers,

    ROUND(
        SUM(sales_price * quantity)::NUMERIC, 2
    ) AS total_sales,

    ROUND(
        SUM(profit * quantity)::NUMERIC, 2
    ) AS total_profit,

    ROUND(
        (
            SUM(profit * quantity) * 100.0 /
            NULLIF(SUM(sales_price * quantity), 0)
        )::NUMERIC, 2
    ) AS profit_margin

FROM superstore_cleaned

GROUP BY region, state

ORDER BY total_sales DESC;

/* Part-8 Continued: Investigate Texas as there seems to be loss */

SELECT
    sub_category,
    COUNT(*) AS total_records,
    ROUND(SUM(sales_price * quantity)::NUMERIC, 2)
        AS total_sales,
    ROUND(SUM(profit * quantity)::NUMERIC, 2)
        AS total_profit,
    ROUND(
        (
            SUM(profit * quantity) * 100.0 /
            NULLIF(SUM(sales_price * quantity), 0)
        )::NUMERIC,
        2
    ) AS profit_margin
FROM superstore_cleaned
WHERE state = 'Texas'
GROUP BY sub_category
ORDER BY total_profit ASC;

/* Part-8: Texas investigation continues */
SELECT
    sub_category,
    discount,
    COUNT(*) AS total_records,

    ROUND(
        SUM(sales_price * quantity)::NUMERIC, 2
    ) AS total_sales,

    ROUND(
        SUM(profit * quantity)::NUMERIC, 2
    ) AS total_profit,

    ROUND(
        (
            SUM(profit * quantity) * 100.0 /
            NULLIF(SUM(sales_price * quantity), 0)
        )::NUMERIC, 2
    ) AS profit_margin

FROM superstore_cleaned
WHERE state = 'Texas'
GROUP BY sub_category, discount
ORDER BY sub_category, discount;

/* Part 9 — Customer-Level Performance Analysis */
/* Task 9.1 — Customer profitability */

SELECT
    customer_id,
    customer_name_masked,
    COUNT(DISTINCT order_id) AS total_orders,
    ROUND(SUM(sales_price * quantity)::NUMERIC, 2) AS total_sales,
    ROUND(SUM(profit * quantity)::NUMERIC, 2) AS total_profit,
    ROUND(
        (
            SUM(profit * quantity) * 100.0 /
            NULLIF(SUM(sales_price * quantity), 0)
        )::NUMERIC,
        2
    ) AS profit_margin
FROM superstore_cleaned
GROUP BY customer_id, customer_name_masked
ORDER BY total_sales DESC
LIMIT 10;

/* Task 9.2: Top 10 customers by profits */
SELECT
    customer_id,
    customer_name_masked,
    COUNT(DISTINCT order_id) AS total_orders,
    ROUND(SUM(sales_price * quantity)::NUMERIC, 2) AS total_sales,
    ROUND(SUM(profit * quantity)::NUMERIC, 2) AS total_profit,
    ROUND(
        (
            SUM(profit * quantity) * 100.0 /
            NULLIF(SUM(sales_price * quantity), 0)
        )::NUMERIC,
        2
    ) AS profit_margin
FROM superstore_cleaned
GROUP BY customer_id, customer_name_masked
ORDER BY total_profit DESC
LIMIT 10;