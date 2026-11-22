import os
import sys
import logging
import pandas as pd
from sqlalchemy import create_engine
from dotenv import load_dotenv

# Load the variables from the .env file
load_dotenv()

# Setup Logging
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s [%(levelname)s] %(message)s',
    handlers=[logging.StreamHandler(sys.stdout)]
)

def extract(file_path: str) -> pd.DataFrame:
    # Reads raw CSV data
    if not os.path.exists(file_path):
        raise FileNotFoundError(f'Source file not found at: {file_path}')

    logging.info(f'Extracting data from {file_path}...')
    df = pd.read_csv(file_path)
    logging.info(f'Extraction complete. Total records extracted: {len(df):,}')

    return df

def transform(df: pd.DataFrame) -> pd.DataFrame:
    # Cleans column headers and parses dates
    logging.info('Starting data transformation...')

    # Preserve raw data
    df_clean = df.copy()

    df_clean.columns = (
        df_clean.columns
        .str.strip()
        .str.lower()
        .str.replace(' ', '_')
        .str.replace('/', '_')
        .str.replace('-', '_')
    )

    # Convert date strings to datetime objects
    df_clean['order_date'] = pd.to_datetime(df_clean['order_date'])
    df_clean['ship_date'] = pd.to_datetime(df_clean['ship_date'])

    # Calculate shipping durating days
    df_clean['shipping_days'] = (df_clean['ship_date'] - df_clean['order_date']).dt.days

    logging.info(f'Transformation complete. Columns processed: {len(df_clean.columns)}')

    return df_clean

def load(df: pd.DataFrame, db_uri: str, processed_csv_path: str):
    # Saves cleaned CSV and loads data into PostgreSQL
    
    logging.info(f'Saving processed data to {processed_csv_path}...')
    os.makedirs(os.path.dirname(processed_csv_path), exist_ok=True)
    df.to_csv(processed_csv_path, index=False)

    # Load into PostgreSQL
    logging.info("Connecting to PostgreSQL and loading table 'superstore_sales'...")
    engine = create_engine(db_uri)
    df.to_sql('superstore_sales', engine, if_exists='replace', index=False)
    logging.info('Data successfully loaded into PostgreSQL!')

def main():
    # File paths
    RAW_DATA_PATH = os.path.join('data', 'raw', 'samplesuperstore.csv')
    PROCESSED_DATA_PATH = os.path.join('data', 'processed', 'samplesuperstore_cleaned.csv')

    # Database connection string
    DB_URI = os.getenv('DATABASE_URI')

    try:
        raw_df = extract(RAW_DATA_PATH)
        cleaned_df = transform(raw_df)
        load(cleaned_df, DB_URI, PROCESSED_DATA_PATH)
        logging.info('ETL Pipeline finished successfully!')
    except Exception as e:
        logging.error(f'Pipeline failed: {e}', exc_info=True)

if __name__ == "__main__":
    main()