# 📊 Superstore Sales & Profit Performance Analytics

[![Python](https://img.shields.io/badge/Python-3.11+-3776AB?style=for-the-badge&logo=python&logoColor=white)](https://www.python.org/)
[![PostgreSQL](https://img.shields.io/badge/PostgreSQL-15+-4169E1?style=for-the-badge&logo=postgresql&logoColor=white)](https://www.postgresql.org/)
[![Power BI](https://img.shields.io/badge/Power_BI-Desktop-F2C811?style=for-the-badge&logo=powerbi&logoColor=black)](https://powerbi.microsoft.com/)
[![Pandas](https://img.shields.io/badge/Pandas-2.0+-150458?style=for-the-badge&logo=pandas&logoColor=white)](https://pandas.pydata.org/)
[![SQLAlchemy](https://img.shields.io/badge/SQLAlchemy-2.0+-D71F00?style=for-the-badge&logo=sqlalchemy&logoColor=white)](https://www.sqlalchemy.org/)

An end-to-end Data Engineering and Business Intelligence practice project using the **[Superstore Dataset on Kaggle](https://www.kaggle.com/datasets/vivek468/superstore-dataset-final)**. This project ingests raw retail transactional data, automates data cleaning and type-casting via a Python ETL pipeline, models a **Kimball Star Schema** with referential integrity in **PostgreSQL**, conducts advanced analytics with SQL Window Functions & CTEs, and surfaces executive insights in an interactive **Power BI Dashboard**.

> **Data Source:** [Superstore Dataset (Kaggle)](https://www.kaggle.com/datasets/vivek468/superstore-dataset-final) — contains 10,194 historical retail purchase records spanning sales, discounts, profit, customer demographics, and product categories across the United States.

---

## 🖥️ Executive Dashboard Preview

![Superstore Executive Dashboard](dashboard/dashboard_ss.png)

> **Interactive Dashboard File:** Available at [`dashboard/store_dashboard.pbix`](dashboard/store_dashboard.pbix).

---

## 🎯 Executive Summary & Key Business Insights

From a total dataset of **10,194 line items** across **5,111 unique orders** ($2.33M Total Revenue | $292.30K Total Profit | 12.56% Profit Margin):

1. **The "Discount Dilemma" (Root Cause Analysis):**
   * Orders with **0% to 20% discount** generate healthy profit margins (+29.56% margin at 0% discount, +11.80% margin at 20% discount).
   * **Any discount exceeding 20% immediately triggers severe financial losses:**
     * **21% – 50% discount:** <span style="color:red">**-19.07%**</span> profit margin (-$58,990 net loss).
     * **> 50% discount:** <span style="color:red">**-118.71%**</span> profit margin (-$77,030 net loss).
   * *Strategic Recommendation:* Cap automated sales representative discounting at 20% to eliminate over $136K in preventable margin leaks.

2. **Category & Sub-Category Divergence:**
   * **Technology** and **Office Supplies** are the primary profit engines.
   * **Furniture** produces massive sales volume ($750K) but razor-thin profit ($20K). Specifically, **Tables** operate at a massive net loss of **-$17,753**, heavily driven by steep discounting and bulky shipping costs.

3. **Geographic Bleeding:**
   * While the **West** ($111K profit) and **East** ($95K profit) regions thrive, specific high-volume states (**Texas**, **Pennsylvania**, **Ohio**, and **Illinois**) operate with negative net profit due to extreme regional discount promotion structures.

4. **Seasonal Trends:**
   * Sales show consistent **Q4 holiday surges** peaking in November ($350K+) and December ($330K+), contrasted with a historically slow post-holiday slump in February ($4.5K in 2023), resulting in an exponential MoM rebound into March (+1,159%).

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
└────────────┬────────────┘  - Implements structured logging & .env security
             │
             ▼  [LOAD TO STAGING] (SQLAlchemy, psycopg2)
┌─────────────────────────┐
│   PostgreSQL (Staging)  │  `superstore_sales`
└────────────┬────────────┘
             │
             ▼  [DIMENSIONAL MODELING - ELT] (sql/02_create_star_schema.sql)
┌────────────────────────────────────────────────────────┐
│               PostgreSQL: Kimball Star Schema          │
│                                                        │
│   dim_customers    dim_products    dim_locations       │
│         │               │                │             │
│         └───────►  fact_sales  ◄─────────┘             │
└────────────┬───────────────────────────────────────────┘
             │
             ▼  [VERIFICATION & RECONCILIATION] (sql/03_reconciliation_checks.sql)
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
│   ├── etl_pipeline.py              # Automated Ingestion & Staging pipeline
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

### 3. Run Ingestion Pipeline
```bash
python scripts/etl_pipeline.py
```

### 4. Build Star Schema & Run Queries
In your PostgreSQL client (pgAdmin / DBeaver / psql):
1. Execute [`sql/02_create_star_schema.sql`](sql/02_create_star_schema.sql) to build and populate dimension and fact tables.
2. Execute [`sql/03_reconciliation_checks.sql`](sql/03_reconciliation_checks.sql) to audit row counts and financial totals.
3. Explore business insights via [`sql/04_analyze_queries.sql`](sql/04_analyze_queries.sql).

### 5. Open Dashboard
Open [`dashboard/store_dashboard.pbix`](dashboard/store_dashboard.pbix) in **Power BI Desktop** to explore the interactive visual report.
