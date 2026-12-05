-- Automated Star Schema Reconciliation & Integrity Checks
-- Returns one audit row per check so both SQL clients and scripts/etl_pipeline.py
-- can inspect results and fail loudly if any check returns passed = FALSE.

WITH staging_metrics AS (
    SELECT
        COUNT(*) AS total_rows,
        COALESCE(ROUND(SUM(sales)::NUMERIC, 2), 0) AS total_sales,
        COALESCE(ROUND(SUM(profit)::NUMERIC, 2), 0) AS total_profit,
        COALESCE(SUM(quantity), 0) AS total_quantity
    FROM superstore_sales
),
fact_metrics AS (
    SELECT
        COUNT(*) AS total_rows,
        COALESCE(SUM(sales), 0) AS total_sales,
        COALESCE(SUM(profit), 0) AS total_profit,
        COALESCE(SUM(quantity), 0) AS total_quantity,
        COUNT(*) FILTER (WHERE customer_id IS NULL) AS missing_customers,
        COUNT(*) FILTER (WHERE location_id IS NULL) AS missing_locations,
        COUNT(*) FILTER (WHERE product_key IS NULL) AS missing_products
    FROM fact_sales
),
dim_customer_metrics AS (
    SELECT
        (SELECT COUNT(DISTINCT customer_id) FROM superstore_sales) AS expected_count,
        (SELECT COUNT(*) FROM dim_customers) AS actual_count
),
dim_location_metrics AS (
    SELECT
        (
            SELECT COUNT(*)
            FROM (
                SELECT DISTINCT country_region, city, state_province, postal_code, region
                FROM superstore_sales
            ) s
        ) AS expected_count,
        (SELECT COUNT(*) FROM dim_locations) AS actual_count
),
dim_product_metrics AS (
    SELECT
        (
            SELECT COUNT(*)
            FROM (
                SELECT DISTINCT product_id, product_name, category, sub_category
                FROM superstore_sales
            ) s
        ) AS expected_count,
        (SELECT COUNT(*) FROM dim_products) AS actual_count
)

SELECT
    'fact_row_count' AS check_name,
    s.total_rows::NUMERIC AS expected_value,
    f.total_rows::NUMERIC AS actual_value,
    ABS(s.total_rows - f.total_rows)::NUMERIC AS difference,
    0::NUMERIC AS tolerance,
    (f.total_rows = s.total_rows AND f.total_rows > 0) AS passed
FROM staging_metrics s, fact_metrics f

UNION ALL

SELECT
    'total_quantity',
    s.total_quantity::NUMERIC,
    f.total_quantity::NUMERIC,
    ABS(s.total_quantity - f.total_quantity)::NUMERIC,
    0::NUMERIC,
    (f.total_quantity = s.total_quantity AND f.total_quantity > 0)
FROM staging_metrics s, fact_metrics f

UNION ALL

SELECT
    'total_sales',
    s.total_sales,
    f.total_sales,
    ABS(s.total_sales - f.total_sales),
    1.00::NUMERIC,
    (ABS(s.total_sales - f.total_sales) <= 1.00 AND f.total_sales > 0)
FROM staging_metrics s, fact_metrics f

UNION ALL

SELECT
    'total_profit',
    s.total_profit,
    f.total_profit,
    ABS(s.total_profit - f.total_profit),
    1.00::NUMERIC,
    (ABS(s.total_profit - f.total_profit) <= 1.00 AND f.total_rows > 0)
FROM staging_metrics s, fact_metrics f

UNION ALL

SELECT
    'missing_customer_fk',
    0::NUMERIC,
    f.missing_customers::NUMERIC,
    f.missing_customers::NUMERIC,
    0::NUMERIC,
    (f.missing_customers = 0)
FROM fact_metrics f

UNION ALL

SELECT
    'missing_location_fk',
    0::NUMERIC,
    f.missing_locations::NUMERIC,
    f.missing_locations::NUMERIC,
    0::NUMERIC,
    (f.missing_locations = 0)
FROM fact_metrics f

UNION ALL

SELECT
    'missing_product_fk',
    0::NUMERIC,
    f.missing_products::NUMERIC,
    f.missing_products::NUMERIC,
    0::NUMERIC,
    (f.missing_products = 0)
FROM fact_metrics f

UNION ALL

SELECT
    'dim_customers_count',
    dc.expected_count::NUMERIC,
    dc.actual_count::NUMERIC,
    ABS(dc.expected_count - dc.actual_count)::NUMERIC,
    0::NUMERIC,
    (dc.actual_count = dc.expected_count AND dc.actual_count > 0)
FROM dim_customer_metrics dc

UNION ALL

SELECT
    'dim_locations_count',
    dl.expected_count::NUMERIC,
    dl.actual_count::NUMERIC,
    ABS(dl.expected_count - dl.actual_count)::NUMERIC,
    0::NUMERIC,
    (dl.actual_count = dl.expected_count AND dl.actual_count > 0)
FROM dim_location_metrics dl

UNION ALL

SELECT
    'dim_products_count',
    dp.expected_count::NUMERIC,
    dp.actual_count::NUMERIC,
    ABS(dp.expected_count - dp.actual_count)::NUMERIC,
    0::NUMERIC,
    (dp.actual_count = dp.expected_count AND dp.actual_count > 0)
FROM dim_product_metrics dp;
