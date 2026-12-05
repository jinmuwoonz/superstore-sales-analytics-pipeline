import logging
import os
import sys
from pathlib import Path

import pandas as pd
from dotenv import load_dotenv
from sqlalchemy import create_engine
from sqlalchemy.engine import Connection, Engine

load_dotenv()

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s [%(levelname)s] %(message)s",
    handlers=[logging.StreamHandler(sys.stdout)],
)

PROJECT_ROOT = Path(__file__).resolve().parent.parent
RAW_DATA_PATH = PROJECT_ROOT / "data" / "raw" / "samplesuperstore.csv"
PROCESSED_DATA_PATH = PROJECT_ROOT / "data" / "processed" / "samplesuperstore_cleaned.csv"
STAR_SCHEMA_SQL_PATH = PROJECT_ROOT / "sql" / "02_create_star_schema.sql"
RECONCILIATION_SQL_PATH = PROJECT_ROOT / "sql" / "03_reconciliation_checks.sql"

REQUIRED_COLUMNS = [
    "row_id",
    "order_id",
    "order_date",
    "ship_date",
    "ship_mode",
    "customer_id",
    "customer_name",
    "segment",
    "country_region",
    "city",
    "state_province",
    "postal_code",
    "region",
    "product_id",
    "category",
    "sub_category",
    "product_name",
    "sales",
    "quantity",
    "discount",
    "profit",
    "shipping_days",
]


def extract(file_path: Path | str) -> pd.DataFrame:
    """Read raw CSV data from disk."""
    path = Path(file_path)
    if not path.exists():
        raise FileNotFoundError(f"Source file not found at: {path}")

    logging.info(f"Extracting data from {path}...")
    df = pd.read_csv(path)
    logging.info(f"Extraction complete. Total records extracted: {len(df):,}")
    return df


def transform(df: pd.DataFrame) -> pd.DataFrame:
    """Standardize column headers, parse dates, and compute shipping duration."""
    logging.info("Starting data transformation...")
    df_clean = df.copy()

    df_clean.columns = (
        df_clean.columns
        .str.strip()
        .str.lower()
        .str.replace(" ", "_")
        .str.replace("/", "_")
        .str.replace("-", "_")
    )

    df_clean["order_date"] = pd.to_datetime(df_clean["order_date"])
    df_clean["ship_date"] = pd.to_datetime(df_clean["ship_date"])
    df_clean["shipping_days"] = (df_clean["ship_date"] - df_clean["order_date"]).dt.days

    logging.info(f"Transformation complete. Columns processed: {len(df_clean.columns)}")
    return df_clean


def validate(df: pd.DataFrame) -> None:
    """Validate cleaned data against schema and business quality rules before loading."""
    logging.info("Running data quality validation...")

    missing_columns = [col for col in REQUIRED_COLUMNS if col not in df.columns]
    if missing_columns:
        raise ValueError(f"Missing required column(s): {', '.join(missing_columns)}")

    if df.empty:
        raise ValueError("Data validation failed: dataset contains 0 rows.")

    errors: list[str] = []

    for col in REQUIRED_COLUMNS:
        null_count = int(df[col].isna().sum())
        if null_count > 0:
            errors.append(f"Column '{col}' contains {null_count} null value(s).")

        if not pd.api.types.is_numeric_dtype(df[col]) and not pd.api.types.is_datetime64_any_dtype(df[col]):
            blank_count = int(df[col].dropna().astype(str).str.strip().eq("").sum())
            if blank_count > 0:
                errors.append(f"Column '{col}' contains {blank_count} blank string value(s).")

    dup_row_ids = int(df["row_id"].dropna().duplicated().sum())
    if dup_row_ids > 0:
        errors.append(f"Column 'row_id' contains {dup_row_ids} duplicate value(s).")

    invalid_dates = int((df["ship_date"] < df["order_date"]).sum())
    if invalid_dates > 0:
        errors.append(f"Found {invalid_dates} row(s) where ship_date < order_date.")

    invalid_quantities = int((df["quantity"].notna() & (df["quantity"] <= 0)).sum())
    if invalid_quantities > 0:
        errors.append(f"Found {invalid_quantities} row(s) with quantity <= 0.")

    invalid_discounts = int((df["discount"].notna() & ~df["discount"].between(0, 1)).sum())
    if invalid_discounts > 0:
        errors.append(f"Found {invalid_discounts} row(s) with discount outside [0, 1].")

    if errors:
        for err in errors:
            logging.error(f"Validation error: {err}")
        raise ValueError(f"Data validation failed with {len(errors)} error(s): " + " | ".join(errors))

    logging.info("Data validation passed (all quality checks succeeded).")


def load(df: pd.DataFrame, engine: Engine, processed_csv_path: Path | str) -> None:
    """Save the validated CSV and replace the PostgreSQL staging table."""
    csv_path = Path(processed_csv_path)
    logging.info(f"Saving processed data to {csv_path}...")
    csv_path.parent.mkdir(parents=True, exist_ok=True)
    df.to_csv(csv_path, index=False)

    logging.info("Loading staging table 'superstore_sales' into PostgreSQL...")
    df.to_sql("superstore_sales", engine, if_exists="replace", index=False)
    logging.info("Staging table 'superstore_sales' loaded successfully.")


def _read_sql(sql_path: Path | str) -> str:
    path = Path(sql_path)
    if not path.exists():
        raise FileNotFoundError(f"SQL file not found at: {path}")
    return path.read_text(encoding="utf-8")


def build_star_schema(conn: Connection, star_schema_sql_path: Path | str) -> None:
    """Execute the Star Schema DDL and DML SQL script within an active transaction."""
    logging.info(f"Building Star Schema from {star_schema_sql_path}...")
    sql_text = _read_sql(star_schema_sql_path)
    conn.exec_driver_sql(sql_text)
    logging.info("Star Schema tables built and populated.")


def reconcile(conn: Connection, reconciliation_sql_path: Path | str) -> None:
    """Run SQL reconciliation checks and raise if any check fails."""
    logging.info(f"Running reconciliation checks from {reconciliation_sql_path}...")
    sql_text = _read_sql(reconciliation_sql_path)
    rows = conn.exec_driver_sql(sql_text).mappings().all()

    if not rows:
        raise RuntimeError("Reconciliation query returned no rows.")

    failed_checks: list[str] = []
    for row in rows:
        passed = bool(row["passed"])
        status = "PASS" if passed else "FAIL"
        logging.info(
            f"[{status}] {row['check_name']}: "
            f"expected={row['expected_value']}, actual={row['actual_value']}, "
            f"diff={row['difference']} (tolerance={row['tolerance']})"
        )
        if not passed:
            failed_checks.append(row["check_name"])

    if failed_checks:
        raise ValueError(
            "Reconciliation failed for check(s): "
            + ", ".join(failed_checks)
            + ". Rolling back Star Schema transaction."
        )

    logging.info(f"All {len(rows)} reconciliation checks passed.")


def run_pipeline(
    raw_data_path: Path | str = RAW_DATA_PATH,
    processed_csv_path: Path | str = PROCESSED_DATA_PATH,
    star_schema_sql_path: Path | str = STAR_SCHEMA_SQL_PATH,
    reconciliation_sql_path: Path | str = RECONCILIATION_SQL_PATH,
    db_uri: str | None = None,
) -> None:
    """Run the full ETL + Star Schema build + reconciliation pipeline."""
    resolved_uri = db_uri or os.getenv("DATABASE_URI")
    if not resolved_uri:
        raise ValueError("DATABASE_URI is not set. Configure it in .env or environment variables.")

    raw_df = extract(raw_data_path)
    cleaned_df = transform(raw_df)
    validate(cleaned_df)

    engine = create_engine(resolved_uri)
    try:
        load(cleaned_df, engine, processed_csv_path)
        with engine.begin() as conn:
            build_star_schema(conn, star_schema_sql_path)
            reconcile(conn, reconciliation_sql_path)
    finally:
        engine.dispose()

    logging.info("Full pipeline completed successfully!")


def main() -> None:
    try:
        run_pipeline()
    except Exception as exc:
        logging.error(f"Pipeline failed: {exc}", exc_info=True)
        sys.exit(1)


if __name__ == "__main__":
    main()
