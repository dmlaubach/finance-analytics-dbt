"""Load synthetic CSVs into Snowflake RAW schema (explicit column lists)."""
import getpass
import os

import snowflake.connector

BASE = os.path.join(os.path.dirname(__file__), "..", "data", "raw")

TABLES = {
    "RAW_SECURITIES": (
        "security_id string, ticker string, security_name string, "
        "asset_class string, sector string, listing_currency string, "
        "country string, is_active boolean",
        "security_id, ticker, security_name, asset_class, sector, "
        "listing_currency, country, is_active",
    ),
    "RAW_ACCOUNTS": (
        "account_id string, account_name string, account_type string, "
        "base_currency string, inception_date date",
        "account_id, account_name, account_type, base_currency, inception_date",
    ),
    "RAW_PRICES": (
        "security_id string, price_date date, close_price number(18,4), currency string",
        "security_id, price_date, close_price, currency",
    ),
    "RAW_FX_RATES": (
        "rate_date date, from_currency string, to_currency string, rate number(18,6)",
        "rate_date, from_currency, to_currency, rate",
    ),
    "RAW_TRANSACTIONS": (
        "transaction_id string, account_id string, security_id string, "
        "trade_date date, settlement_date date, side string, "
        "quantity number(18,2), price number(18,4), currency string, "
        "commission number(18,2)",
        "transaction_id, account_id, security_id, trade_date, settlement_date, "
        "side, quantity, price, currency, commission",
    ),
}

password = getpass.getpass("Snowflake password: ")
conn = snowflake.connector.connect(
    account="km22430.eu-central-2.aws",
    user="dmlaubach@gmail.com",
    password=password,
    role="ACCOUNTADMIN",
    warehouse="COMPUTE_WH",
)
cur = conn.cursor()
cur.execute("CREATE DATABASE IF NOT EXISTS FINANCE_ANALYTICS")
cur.execute("CREATE SCHEMA IF NOT EXISTS FINANCE_ANALYTICS.RAW")
cur.execute("USE SCHEMA FINANCE_ANALYTICS.RAW")
cur.execute("CREATE OR REPLACE FILE FORMAT CSV_FMT TYPE=CSV SKIP_HEADER=1 FIELD_OPTIONALLY_ENCLOSED_BY='\"'")
cur.execute("CREATE OR REPLACE STAGE RAW_STAGE FILE_FORMAT=CSV_FMT")

for table, (columns, col_names) in TABLES.items():
    csv_file = os.path.abspath(os.path.join(BASE, table.lower() + ".csv")).replace(os.sep, "/")
    cur.execute(f"CREATE OR REPLACE TABLE {table} ({columns}, loaded_at timestamp_ntz default current_timestamp())")
    cur.execute(f"PUT 'file://{csv_file}' @RAW_STAGE AUTO_COMPRESS=TRUE OVERWRITE=TRUE")
    cur.execute(f"COPY INTO {table} ({col_names}) FROM @RAW_STAGE/{table.lower()}.csv.gz FILE_FORMAT=CSV_FMT")
    cur.execute(f"SELECT COUNT(*) FROM {table}")
    print(table, cur.fetchone()[0], "rows loaded")

cur.close()
conn.close()
print("Raw load complete.")
