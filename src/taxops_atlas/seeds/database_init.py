import os
import psycopg2
from dotenv import load_dotenv
import traceback
from taxops_atlas.db.connection import analytics_cursor
from dagster import get_dagster_logger

# Load variables from .env file
load_dotenv()


def init_database():

    try:
        with analytics_cursor() as cur:
            get_dagster_logger().info("✅ Successfully connected to Postgres")

            # SQL to create the raw tables
            # We use "IF NOT EXISTS" so we can run this script multiple times without errors
            queries = [
                """
                DROP SCHEMA IF EXISTS bronze CASCADE;
                """,
                """
                CREATE SCHEMA IF NOT EXISTS bronze;
                """,
                """
                CREATE TABLE IF NOT EXISTS bronze.raw_regions (
                    region_id SERIAL PRIMARY KEY,
                    region_name TEXT NOT NULL UNIQUE,
                    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
                );
                """,
                """
                CREATE TABLE IF NOT EXISTS bronze.raw_entities (
                    entity_id SERIAL PRIMARY KEY,
                    entity_name TEXT NOT NULL,
                    region_id INTEGER REFERENCES bronze.raw_regions(region_id),
                    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
                );
                """,
                """
                CREATE TABLE IF NOT EXISTS bronze.raw_offices(
                    office_id SERIAL PRIMARY KEY,
                    office_name TEXT NOT NULL,
                    entity_id INTEGER REFERENCES bronze.raw_entities(entity_id),
                    zip_code TEXT NOT NULL,
                    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
                );
                """,
                """
                CREATE TABLE IF NOT EXISTS bronze.raw_customers(
                    customer_id SERIAL PRIMARY KEY,
                    first_name TEXT,
                    last_name TEXT,
                    email TEXT,
                    phone TEXT,
                    zip_code TEXT,
                    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
                );
                """,
                """
                CREATE TABLE IF NOT EXISTS bronze.raw_preparers(
                    preparer_id SERIAL PRIMARY KEY,
                    first_name TEXT,
                    last_name TEXT,
                    email TEXT,
                    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
                );
                """,
                """
                DROP TABLE IF EXISTS bronze.raw_returns;
                """,
                """
                CREATE TABLE IF NOT EXISTS bronze.raw_returns(
                    return_id SERIAL PRIMARY KEY,
                    office_id INTEGER REFERENCES bronze.raw_offices(office_id),
                    customer_id INTEGER REFERENCES bronze.raw_customers(customer_id),
                    tax_year INTEGER NOT NULL,
                    filing_status TEXT, -- e.g., 'Single', 'Married Filing Jointly', etc.
                    return_type TEXT, -- e.g., 'Simple', 'Complex', 'Business', etc.
                    status TEXT, -- e.g., 'Draft', 'Submitted', 'Accepted', 'Rejected', 'Walkout'
                    agi NUMERIC(15, 2), 
                    expected_refund NUMERIC(8, 2),
                    preparer_id INTEGER REFERENCES bronze.raw_preparers(preparer_id),
                    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                    first_submitted_at TIMESTAMP, -- When the return was submitted (can be null if not submitted yet)
                    last_submitted_at TIMESTAMP  -- When the return was submitted (can be null if not submitted yet)
                )
                """,
            ]

            for query in queries:
                cur.execute(query)
                # if the query contains "CREATE TABLE", print the name of the table we just created/verified
                if "CREATE TABLE" in query:
                    table_name = query.split("CREATE TABLE IF NOT EXISTS ")[1].split(
                        " ("
                    )[0]
                    get_dagster_logger().info(f"Created/Verified table: {table_name}")

        get_dagster_logger().info("\n🚀 Bronze Layer schema initialized successfully!")

    except Exception as e:
        get_dagster_logger().error(f"❌ Error initializing database: {e}")
        get_dagster_logger().error(traceback.print_exc())


if __name__ == "__main__":
    init_database()
