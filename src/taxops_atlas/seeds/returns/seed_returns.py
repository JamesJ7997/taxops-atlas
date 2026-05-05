import random
from datetime import datetime, timedelta
import polars as pl
from dagster import get_dagster_logger
from taxops_atlas.db.connection import get_analytics_db_config, analytics_cursor


def seed_returns():
    logger = get_dagster_logger()
    logger.info("🧪 LIVE CODE TEST - volume mount is working!")

    with analytics_cursor() as cur:
        # Ensure the Bronze schema exists
        logger.info("🛠️ Ensuring Bronze schema exists...")
        cur.execute("CREATE SCHEMA IF NOT EXISTS bronze;")

        # 1. Fetch our "Parent" IDs from the BRONZE schema
        # Note: Assumes seed_hierarchy.py and seed_people.py have already moved tables to bronze
        cur.execute("SELECT customer_id FROM bronze.raw_customers")
        customers = [row["customer_id"] for row in cur.fetchall()]

        cur.execute("SELECT office_id FROM bronze.raw_offices")
        offices = [row["office_id"] for row in cur.fetchall()]

        cur.execute("SELECT preparer_id FROM bronze.raw_preparers")
        preparers = [row["preparer_id"] for row in cur.fetchall()]

    # 2. Define the "Business Rules"
    num_returns = 50_000
    return_types = ["Simple", "Complex", "Business"]
    filing_statuses = [
        "Single",
        "Married Filing Jointly",
        "Married Filing Separately",
        "Head of Household",
    ]
    statuses = [
        "Submitted",
        "Submitted",
        "Submitted",
        "Submitted",
        "Accepted",
        "Rejected",
        "Walkout",
    ]

    agi_map = {
        "Simple": (15_000, 60_000),
        "Complex": (60_000, 250_000),
        "Business": (100_000, 2_000_000),
    }
    refund_map = {
        "Simple": (-1000, 4000),
        "Complex": (-5000, 12000),
        "Business": (-20000, 50000),
    }

    logger.info(f"Creating {num_returns} return records in memory using Polars...")

    data = []
    start_date = datetime(2024, 1, 1)

    for _ in range(num_returns):
        month = random.choices(
            range(1, 13), weights=[5, 25, 30, 25, 10, 2, 1, 1, 1, 1, 1, 1]
        )[0]
        day = random.randint(1, 28)
        created_at = start_date.replace(month=month, day=day) + timedelta(
            hours=random.randint(7, 22), minutes=random.randint(0, 59)
        )

        first_submitted = created_at + timedelta(
            days=random.choices(range(10), weights=[70, 10, 5, 5, 3, 2, 2, 1, 1, 1])[0],
            hours=random.randint(1, 3),
        )
        last_submitted = (
            first_submitted + timedelta(days=random.randint(1, 5))
            if random.random() < 0.10
            else first_submitted
        )

        r_type = random.choice(return_types)
        agi = round(random.uniform(*agi_map[r_type]), 2)
        expected_refund = round(random.uniform(*refund_map[r_type]), 2)

        data.append(
            {
                "customer_id": random.choice(customers),
                "office_id": random.choice(offices),
                "preparer_id": random.choice(preparers),
                "tax_year": 2023,
                "filing_status": random.choice(filing_statuses),
                "return_type": r_type,
                "agi": agi,
                "expected_refund": expected_refund,
                "status": random.choice(statuses),
                "created_at": created_at,
                "first_submitted_at": first_submitted,
                "last_submitted_at": last_submitted,
            }
        )

    df = pl.DataFrame(data)

    # Explicit casting to ensure SQLAlchemy handles the Postgres types correctly
    df = df.with_columns(
        [
            pl.col("customer_id").cast(pl.Int64),
            pl.col("office_id").cast(pl.Int64),
            pl.col("preparer_id").cast(pl.Int64),
            pl.col("tax_year").cast(pl.Int64),
            pl.col("status").cast(pl.String),
        ]
    )

    logger.info("🚀 Pushing data to Postgres via Polars (SQLAlchemy Engine)...")

    config = get_analytics_db_config()
    uri = f"postgresql+psycopg2://{config['user']}:{config['password']}@{config['host']}:{config['port']}/{config['dbname']}"

    df.write_database(
        table_name="bronze.raw_returns",
        connection=uri,
        engine="sqlalchemy",
        if_table_exists="append",
    )

    logger.info(
        f"✅ Successfully seeded bronze.raw_returns table with {num_returns} rows!"
    )
