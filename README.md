# 📊 Superstore Sales & Profit Performance Analytics

[![Python](https://img.shields.io/badge/Python-3.11+-3776AB?style=for-the-badge&logo=python&logoColor=white)](https://www.python.org/)
[![PostgreSQL](https://img.shields.io/badge/PostgreSQL-15+-4169E1?style=for-the-badge&logo=postgresql&logoColor=white)](https://www.postgresql.org/)
[![Power BI](https://img.shields.io/badge/Power_BI-Desktop-F2C811?style=for-the-badge&logo=powerbi&logoColor=black)](https://powerbi.microsoft.com/)
[![Pandas](https://img.shields.io/badge/Pandas-2.0+-150458?style=for-the-badge&logo=pandas&logoColor=white)](https://pandas.pydata.org/)
[![SQLAlchemy](https://img.shields.io/badge/SQLAlchemy-2.0+-D71F00?style=for-the-badge&logo=sqlalchemy&logoColor=white)](https://www.sqlalchemy.org/)

An end-to-end Data Engineering and Business Intelligence practice project using the **[Superstore Dataset on Kaggle](https://www.kaggle.com/datasets/vivek468/superstore-dataset-final)**. This project ingests raw retail transactional data, automates data cleaning and type-casting via a Python ETL pipeline, models a **Kimball Star Schema** with referential integrity in **PostgreSQL**, conducts advanced analytics with SQL Window Functions & CTEs, and surfaces executive insights in an interactive **Power BI Dashboard**.

> **Data Source:** [Superstore Dataset (Kaggle)](https://www.kaggle.com/datasets/vivek468/superstore-dataset-final) — contains 10,194 historical retail purchase records spanning sales, discounts, profit, customer demographics, and product categories across the United States and Canada.

---

## 🖥️ Executive Dashboard Preview

![Superstore Executive Dashboard](dashboard/dashboard_ss.png)

> **Interactive Dashboard File:** Available at [`dashboard/store_dashboard.pbix`](dashboard/store_dashboard.pbix).

---

## 🎯 Executive Summary & Key Business Insights

Across **10,194 line items** and **5,111 orders** (2023–2026), the business generated **$2.33M** in sales, **$292.30K** in net profit (**12.56%** margin), a **$455.20** Average Order Value, and a **15.54%** average discount.

1. **The "Discount Dilemma" (Tipping Point Above 20%):**
   * Orders discounted at **0%** (+29.56% margin) and **1%–20%** (+11.86% margin) remained solidly profitable.
   * Once discounts exceeded **20%**, margins turned sharply negative: **-19.67%** in the **21%–50%** tier (`-$58.99K` net loss) and **-118.71%** above **50%** (`-$77.03K` net loss).
   * In total, discounts above 20% accounted for **-$136.02K** in cumulative net losses.

2. **Category & Sub-Category Divergence:**
   * **Technology** (**17.45%** margin, `$146.54K` profit) and **Office Supplies** (**17.22%** margin, `$126.02K` profit) drive over **93%** of company profit.
   * **Furniture** generates `$754.75K` in sales but only **$19.73K** in profit (**2.61%** margin), weighed down by **Tables** (`-$17.75K` loss) and **Bookcases** (`-$3.63K` loss). Over half of Tables orders (54.6%) carried >20% discounts, turning profitable full-price sales (+18.60% margin) into steep losses.
   * **Supplies** (`-$1.17K` loss) operated at a loss despite having no >20% discounts, signaling a baseline pricing or cost issue rather than over-discounting.

3. **Geographic & Segment Performance:**
   * **West** (14.98% margin) and **East** (13.71% margin) significantly outperform **Central** (7.92% margin), where the average discount rises to **24.10%**.
   * High-volume loss-making states—led by **Texas** (`-$25.73K`), **Ohio** (`-$16.97K`), **Pennsylvania** (`-$15.56K`), **Illinois** (`-$12.61K`), and **Florida** (`-$3.40K`)—average **~30%–39%** discounts, roughly double the company-wide rate.
   * **Consumer** drives half of total revenue (50.3% share, 11.65% margin), while **Home Office** (14.02% margin) and **Corporate** (13.17% margin) convert sales to profit more efficiently.

4. **Seasonal Revenue Concentration:**
   * **Q4** is consistently the strongest quarter every year, generating **38.3%** of total revenue and peaking in **November** and **December**.
   * **February** is consistently the slowest month; in 2023, low February sales (`$4.52K`) followed by a strong March (`$56.93K`) produced a **+1,159.62%** Month-over-Month rebound due to the small-base effect.

### 📌 Conclusion & Data-Driven Recommendations

Profitability challenges stem primarily from **excessive discounting (>20%)** and **a few underperforming sub-categories**, rather than weak sales demand. Because historical sales data alone cannot capture customer price elasticity or unit cost structures, these recommendations should be rolled out as measurable tests:

1. **Pilot a 20% Discount Cap & Approval Gate:** Require manager approval for discounts above 20%—starting in the **Central** region and top loss-making states (**Texas, Ohio, Pennsylvania, Illinois, Florida**)—and track order conversion rates alongside margin recovery.
2. **Fix Sub-Category Pricing & Promotions:** Restrict >20% discounts on **Tables** and **Bookcases** (which perform profitably without heavy promos), and audit baseline pricing/costs on **Supplies** and low-discount Table orders.
3. **Focus Growth on High-Margin Mix & Segments:** Prioritize high-margin products (**Copiers**, **Paper**, **Accessories**) and B2B retention across **Home Office** and **Corporate** accounts.
4. **Align Inventory with Q4 Seasonality:** Prepare stock and bundle offers for the Q4 surge while avoiding steep >50% clearance discounting during slow Q1 months like February.

---

## 🏗️ Architecture & Data Pipeline Flow

```
┌─────────────────────────┐
│     Raw CSV Source      │  (Sample Superstore dataset - 10,194 records)
└────────────┬────────────┘
             │
             ▼  [EXTRACT & TRANSFORM] (Python, Pandas)
┌─────────────────────────┐
│   scripts/etl_pipeline  │  - Standardizes headers to snake_case
│                         │  - Parses datetimes & engineers shipping_days
│                         │  - Validates data quality before DB writes
└────────────┬────────────┘  - Implements structured logging & .env security
             │
             ▼  [LOAD TO STAGING] (SQLAlchemy, psycopg2)
┌─────────────────────────┐
│   PostgreSQL (Staging)  │  `superstore_sales`
└────────────┬────────────┘
             │
             ▼  [DIMENSIONAL MODELING - ELT] (Transactional via Python)
┌────────────────────────────────────────────────────────┐
│   sql/02_create_star_schema.sql (Kimball Star Schema)  │
│                                                        │
│   dim_customers    dim_products    dim_locations       │
│         │               │                │             │
│         └───────►  fact_sales  ◄─────────┘             │
└────────────┬───────────────────────────────────────────┘
             │
             ▼  [VERIFICATION & RECONCILIATION] (sql/03_reconciliation_checks.sql)
             │  - Automatically audited & rolled back on failure
             │  - Validated 100% row preservation (10,194 rows)
             │  - 0 orphan foreign keys across all dimensions
             │
             ▼  [ADVANCED SQL ANALYTICS] (sql/04_analyze_queries.sql)
             │  - Window functions (LAG, DENSE_RANK, Running Totals)
             │  - Grain isolation: COUNT(DISTINCT order_id) vs COUNT(*)
             │
             ▼  [SEMANTIC MODEL & VISUALIZATION] (Power BI Desktop)
┌─────────────────────────┐
│    Power BI Dashboard   │  - Dedicated `_Measures` table (DAX)
│                         │  - Dynamic cross-filtering and interactive slicers
└─────────────────────────┘
```

---

## 🗄️ Database Design (Star Schema)

The database was re-architected from a flat 21-column CSV into an optimized **Kimball Star Schema**:

```
                       ┌─────────────────────────┐
                       │      dim_customers      │
                       ├─────────────────────────┤
                       │ PK  customer_id VARCHAR │
                       │     customer_name TEXT  │
                       │     segment VARCHAR     │
                       └────────────┬────────────┘
                                    │ 1
                                    │
┌─────────────────────────┐         │         ┌─────────────────────────┐
│      dim_products       │         │         │      dim_locations      │
├─────────────────────────┤         │         ├─────────────────────────┤
│ PK  product_key SERIAL  │         │         │ PK  location_id SERIAL  │
│     product_id VARCHAR  │         │         │     country_region TEXT │
│     product_name TEXT   │ 1       │ *     1 │     city TEXT           │
│     category VARCHAR    ├────┐    │    ┌────┤     state_province TEXT │
│     sub_category VARCHAR│    │    │    │    │     postal_code VARCHAR │
└─────────────────────────┘    ▼    ▼    ▼    │     region VARCHAR      │
                        ┌──────────────────┐  └─────────────────────────┘
                        │    fact_sales    │
                        ├──────────────────┤
                        │ PK row_id INT    │
                        │    order_id TEXT │
                        │    order_date    │
                        │    ship_date     │
                        │    ship_mode     │
                        │    shipping_days │
                        │ FK customer_id   │
                        │ FK location_id   │
                        │ FK product_key   │
                        │    sales NUMERIC │
                        │    quantity INT  │
                        │    discount NUM  │
                        │    profit NUM    │
                        └──────────────────┘
```

### 💡 Engineering Highlight: Surrogate Key Resolution
In the raw Superstore dataset, **32 `product_id`s map to multiple product names** (e.g. `FUR-BO-10002213` corresponds to two distinct bookcase models). Creating a standard natural primary key on `product_id` causes unique constraint violations. 

To maintain 3NF referential integrity and prevent data duplication, an auto-incrementing **Surrogate Key (`product_key SERIAL PRIMARY KEY`)** was implemented, ensuring clean 1:1 fact-to-dimension mappings.

---

## 📐 Core DAX Measures Used

All business metrics were decoupled from storage tables and centralized inside a dedicated `_Measures` table:

```dax
-- Total Sales Revenue
Total Sales = SUM(fact_sales[sales])

-- Net Profit
Total Profit = SUM(fact_sales[profit])

-- Return on Sales (Margin)
Profit Margin % = DIVIDE([Total Profit], [Total Sales], 0)

-- Unique Transaction Volume
Total Orders = DISTINCTCOUNT(fact_sales[order_id])

-- Average Order Value
Avg Order Value = DIVIDE([Total Sales], [Total Orders], 0)
```

---

## 📂 Repository Structure

```text
sales-dashboard/
├── .env.example                     # Environment template for DB credentials
├── requirements.txt                 # Python library dependencies
├── README.md                        # Project documentation & business summary
├── data/
│   ├── raw/
│   │   └── samplesuperstore.csv     # [Superstore Dataset from Kaggle](https://www.kaggle.com/datasets/vivek468/superstore-dataset-final)
│   └── processed/
│       └── samplesuperstore_cleaned.csv # Standardized output from ETL
├── notebooks/
│   └── 01_data_exploration.ipynb   # Initial EDA & data quality profiling
├── scripts/
│   ├── etl_pipeline.py              # End-to-end pipeline: ETL, validation, Star Schema & reconciliation
│   └── test_environment.py          # Environment & driver verification
├── sql/
│   ├── 01_verify_queries.sql        # Pre-ingestion sanity checks
│   │── 02_create_star_schema.sql    # DDL & DML for Kimball Star Schema
│   │── 03_reconciliation_checks.sql # Automated data reconciliation & audit
│   └── 04_analyze_queries.sql       # 11 Advanced analytics queries (CTEs, Window Functions)
└── dashboard/
    ├── dashboard_ss.png             # Full-resolution dashboard screenshot
    └── store_dashboard.pbix         # Interactive Power BI Desktop report
```

---

## 🚀 How to Reproduce Locally

### 1. Clone Repository & Setup Environment
```bash
git clone https://github.com/yourusername/sales-dashboard.git
cd sales-dashboard

# Create and activate virtual environment
python -m venv venv
source venv/bin/activate       # On Linux/macOS
.\venv\Scripts\activate        # On Windows

# Install dependencies
pip install -r requirements.txt
```

### 2. Configure Database Credentials
Create a `.env` file in the root directory:
```env
DATABASE_URI="postgresql+psycopg2://<user>:<password>@localhost:5432/<database_name>"
```

### 3. Run the End-to-End Pipeline (Single Command)
Running the pipeline extracts and validates the CSV, updates staging (`superstore_sales`), rebuilds the Star Schema (`sql/02_create_star_schema.sql`), and runs automated reconciliation checks (`sql/03_reconciliation_checks.sql`) inside a transaction (automatically rolling back Star Schema changes on failure):
```bash
python scripts/etl_pipeline.py
```

### 4. Explore Business Insights (Optional)
In your PostgreSQL client (pgAdmin / DBeaver / psql), run [`sql/04_analyze_queries.sql`](sql/04_analyze_queries.sql) to explore the 11 business analytics queries.

### 5. Open & Refresh Dashboard
Open [`dashboard/store_dashboard.pbix`](dashboard/store_dashboard.pbix) in **Power BI Desktop** (and click **Home ➔ Refresh** after rebuilding the database) to explore the interactive visual report.
