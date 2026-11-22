-- Executive Performance & High-Level KPIs
-- Business Questions:
-- 1. What is the overall Total Sales, Total Profit, and overall Profit Margin %?
SELECT
	SUM(sales) AS total_sales,
	SUM(profit) AS total_profit, 
	ROUND((SUM(profit) / SUM(sales)) * 100, 2) AS profit_margin_percent
FROM fact_sales;

-- 2. What is the Average Order Value (AOV) and average discount given?
SELECT
	ROUND(SUM(sales) / COUNT(DISTINCT order_id), 2) AS avg_order_value,
	ROUND(AVG(discount) * 100, 2) AS avg_discount_given_percent
FROM fact_sales;

-- Time-Series & Growth Trends (The Seasonality Story)
-- Business Questions:
-- 3. What are the monthly sales and profit trends over time?
-- (Are there holiday sales spikes in Q4?)
SELECT
	DATE_TRUNC('month', order_date)::DATE AS order_month,
	SUM(sales) AS monthly_sales,
	SUM(profit) AS profit_trends
FROM fact_sales
GROUP BY order_month
ORDER BY order_month;

-- 4. What is the Month-over-Month (MoM) Sales Growth %?
WITH mom_sales AS (
	SELECT
		DATE_TRUNC('month', order_date)::DATE AS order_month,
		SUM(sales) AS current_sales,
		LAG(SUM(sales), 1, SUM(sales)) OVER (
			ORDER BY DATE_TRUNC('month', order_date)::DATE
		) AS previous_sales
	FROM fact_sales
	GROUP by order_month
)
SELECT
	order_month, current_sales, previous_sales,
	ROUND(((current_sales - previous_sales) / previous_sales) * 100, 2) AS mom_sales_growth_percentage
FROM mom_sales;

-- 5. What is the cumulative running total of revenue year by year?
WITH monthly_sales AS (
	SELECT
		EXTRACT(YEAR FROM order_date) AS order_year,
		EXTRACT(MONTH FROM order_date) AS order_month,
		SUM(sales) AS monthly_sales
	FROM fact_sales
	GROUP BY order_year, order_month
	ORDER BY order_year, order_month
)
SELECT 
	order_year, order_month, monthly_sales,
	SUM(monthly_sales) OVER(
		PARTITION BY order_year
		ORDER BY order_year, order_month
	) AS cumulative_running_total
FROM monthly_sales;

-- Product Profitability & The "Discount Trap" (The Root Cause Story)
-- Business Questions:
-- 6. Which product categories and sub-categories are the most profitable vs. least profitable?
SELECT
	p.category, p.sub_category,
	SUM(f.sales) AS total_sales, SUM(f.profit) AS total_profit,
	ROUND((SUM(f.profit) / SUM(f.sales)) * 100, 2) AS profit_margin_percent
FROM fact_sales f
JOIN dim_products p USING (product_key)
GROUP BY p.category, p.sub_category
ORDER BY total_profit DESC;

-- 7. The Discount Dilemma: At what discount level do orders start losing money?
-- (e.g. 0%, 1-20%, 21-50%, 50%+).
SELECT 
	CASE
		WHEN discount = 0.00 THEN '0% (No Discount)'
		WHEN discount <= 0.20 THEN '1-20% (Low)'
		WHEN discount <= 0.50 THEN '21-50% (Moderate)'
		ELSE '50%+ (High)'
	END AS discount_bracket,
	COUNT(*) AS total_line_items,
	SUM(sales) AS total_sales, SUM(profit) AS total_profit,
	ROUND((SUM(profit) / SUM(sales)) * 100, 2) AS profit_margin_percent
FROM fact_sales 
GROUP BY discount_bracket
ORDER BY profit_margin_percent DESC;

-- 8. What are the Top 5 most profitable products vs. the Top 5 biggest money-losing products?
(SELECT
	'Top 5 Profitable' AS product_category,
	p.product_name,
	SUM(f.sales) AS total_sales, SUM(f.profit) AS total_profit,
	ROUND((SUM(f.profit) / SUM(f.sales)) * 100, 2) AS profit_margin_percent
FROM fact_sales f
JOIN dim_products p USING (product_key)
GROUP BY p.product_name
ORDER BY total_profit DESC
LIMIT 5)
UNION ALL
(SELECT
	'Top 5 Loss-Making' AS product_category,
	p.product_name,
	SUM(f.sales) AS total_sales, SUM(f.profit) AS total_profit,
	ROUND((SUM(f.profit) / SUM(f.sales)) * 100, 2) AS profit_margin_percent
FROM fact_sales f
JOIN dim_products p USING (product_key)
GROUP BY p.product_name
ORDER BY total_profit ASC
LIMIT 5);

-- Regional & Customer Performance
-- Business Questions:
-- 9. Which geographic regions and states produce high sales but low (or negative) profit?
SELECT 
	l.country_region, l.state_province,
	SUM(f.sales) AS total_sales,
	SUM(f.profit) AS total_profit
FROM fact_sales f
JOIN dim_locations l USING (location_id)
GROUP BY l.country_region, l.state_province
HAVING SUM(f.profit) < 0.00
ORDER BY total_sales DESC
LIMIT 5;

-- 10. What are the Top 3 best-selling sub-categories in each region?
WITH rnk_region_sub_category AS (
	SELECT
		l.region, p.sub_category,
		SUM(f.sales) AS total_sales,
		SUM(f.profit) AS total_profit,
		DENSE_RANK() OVER (
			PARTITION BY l.region
			ORDER BY SUM(f.sales) DESC
		) AS ranking
	FROM fact_sales f
	JOIN dim_locations l USING (location_id)
	JOIN dim_products p USING (product_key)
	GROUP BY l.region, p.sub_category
)
SELECT region, sub_category, total_sales, total_profit, ranking
FROM rnk_region_sub_category
WHERE ranking <= 3
ORDER BY region, ranking;

-- 11. Who are the top 10 most valuable customers by profit generated?
SELECT c.customer_name, SUM(f.profit) AS total_profit, COUNT(DISTINCT order_id) AS total_orders
FROM fact_sales f
JOIN dim_customers c USING (customer_id)
GROUP BY c.customer_name
ORDER BY total_profit DESC
LIMIT 10;
