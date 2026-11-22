DROP TABLE IF EXISTS dim_customers CASCADE;
DROP TABLE IF EXISTS dim_locations CASCADE;
DROP TABLE IF EXISTS dim_products CASCADE;
DROP TABLE IF EXISTS fact_sales;

CREATE TABLE dim_customers (
	customer_id VARCHAR(30) PRIMARY KEY,
	customer_name VARCHAR(50) NOT NULL,
	segment VARCHAR(20) NOT NULL
);

CREATE TABLE dim_locations (
	location_id SERIAL PRIMARY KEY,
	country_region VARCHAR(30) NOT NULL,
	city VARCHAR(30) NOT NULL,
	state_province VARCHAR(30) NOT NULL,
	postal_code VARCHAR(30) NOT NULL,
	region VARCHAR(30) NOT NULL
);

CREATE TABLE dim_products (
	product_key SERIAL PRIMARY KEY,
	product_id VARCHAR(50) NOT NULL,
	product_name TEXT NOT NULL,
	category VARCHAR(40) NOT NULL,
	sub_category VARCHAR(40) NOT NULL
);

CREATE TABLE fact_sales (
	row_id INT PRIMARY KEY,
	order_id VARCHAR(30) NOT NULL,
	order_date DATE NOT NULL,
	ship_date DATE NOT NULL,
	ship_mode VARCHAR(30) NOT NULL,
	shipping_days INT NOT NULL,
	customer_id VARCHAR(30) REFERENCES dim_customers(customer_id),
	location_id INT REFERENCES dim_locations(location_id),
	product_key INT REFERENCES dim_products(product_key),
	sales NUMERIC(10, 2) NOT NULL,
	quantity INT NOT NULL,
	discount NUMERIC(4, 2) NOT NULL,
	profit NUMERIC(10, 2) NOT NULL
);

-- Inserting data into dim_customers
INSERT INTO dim_customers (customer_id, customer_name, segment)
SELECT DISTINCT customer_id, customer_name, segment
FROM superstore_sales
ORDER BY customer_id;

-- Inserting data into dim_locations
INSERT INTO dim_locations (country_region, city, state_province, postal_code, region)
SELECT DISTINCT country_region, city, state_province, postal_code, region
FROM superstore_sales
ORDER BY country_region, city;

-- Inserting data into dim_products
INSERT INTO dim_products (product_id, product_name, category, sub_category)
SELECT DISTINCT product_id, product_name, category, sub_category
FROM superstore_sales
ORDER BY product_id;

-- Inserting data into fact_sales
INSERT INTO fact_sales (
	row_id, order_id, order_date, ship_date, ship_mode, shipping_days,
	customer_id, location_id, product_key, sales, quantity, discount, profit
)
SELECT
	s.row_id, s.order_id, s.order_date, s.ship_date, s.ship_mode, s.shipping_days,
	c.customer_id, l.location_id, p.product_key,
	s.sales, s.quantity, s.discount, s.profit
FROM
	superstore_sales s
	JOIN dim_customers c ON s.customer_id = c.customer_id
	JOIN dim_locations l ON
		s.country_region = l.country_region AND
		s.city = l.city AND
		s.state_province = l.state_province AND
		s.postal_code = l.postal_code AND
		s.region = l.region
	JOIN dim_products p ON
		s.product_id = p.product_id AND
		s.product_name = p.product_name
ORDER BY s.row_id;