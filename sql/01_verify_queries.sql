-- Overview
SELECT *
FROM superstore_sales
LIMIT 10;

-- Number of columns and rows
SELECT COUNT(*) AS column_counts, (SELECT COUNT(*) FROM superstore_sales) AS row_counts
FROM information_schema.columns
WHERE table_name = 'superstore_sales';

-- Rows with Null/Missing Values
SELECT COUNT(*) AS null_rows 
FROM superstore_sales
WHERE EXISTS (
    SELECT 1 
    FROM jsonb_each_text(to_jsonb(superstore_sales)) 
    WHERE value IS NULL OR value = '' OR value = ' '
);

-- Number of Duplicated Rows
SELECT COUNT(*) AS duplicated_rows_count
FROM superstore_sales
GROUP BY superstore_sales
HAVING COUNT(*) > 1;

-- Product IDs with two different product names
SELECT
	product_id,
	COUNT(DISTINCT product_name) AS distinct_name_count,
	STRING_AGG(DISTINCT product_name, ' | ') AS conflicting_names
FROM superstore_sales
GROUP BY product_id
HAVING COUNT(DISTINCT product_name) > 1;

-- CustomerIDs with two different customer names = 0
SELECT
	customer_id,
	COUNT(DISTINCT customer_name) AS distinct_name_count,
	STRING_AGG(DISTINCT customer_name, ' | ') AS conflicting_names
FROM superstore_sales
GROUP BY customer_id
HAVING COUNT(DISTINCT customer_name) > 1;