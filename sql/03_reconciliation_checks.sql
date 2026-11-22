-- Check if Fact table matches Staging table exactly
SELECT 
    'staging' AS source,
    COUNT(*) AS total_rows,
    ROUND(SUM(sales)::NUMERIC, 2) AS total_sales,
    ROUND(SUM(profit)::NUMERIC, 2) AS total_profit,
    SUM(quantity) AS total_quantity
FROM superstore_sales

UNION ALL

SELECT 
    'fact_sales' AS source,
    COUNT(*) AS total_rows,
    ROUND(SUM(sales)::NUMERIC, 2) AS total_sales,
    ROUND(SUM(profit)::NUMERIC, 2) AS total_profit,
    SUM(quantity) AS total_quantity
FROM fact_sales;

-- Null foreign keys = 0
SELECT 
    COUNT(*) FILTER (WHERE customer_id IS NULL) AS missing_customers,
    COUNT(*) FILTER (WHERE location_id IS NULL) AS missing_locations,
    COUNT(*) FILTER (WHERE product_key IS NULL) AS missing_products
FROM fact_sales;

-- Distinct counts on dimensions table
SELECT 
    (SELECT COUNT(*) FROM dim_customers) AS customer_count,  -- 804
    (SELECT COUNT(*) FROM dim_locations) AS location_count,  -- 655
    (SELECT COUNT(*) FROM dim_products)  AS product_count;   -- 1,894