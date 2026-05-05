import random
from faker import Faker
from taxops_atlas.db.connection import analytics_cursor
from dagster import get_dagster_logger

fake = Faker()


def seed_regions():
    logger = get_dagster_logger()
    logger.info("🧪 LIVE CODE TEST - volume mount is working!")
    # Single context manager — no split transactions
    with analytics_cursor() as cur:
        logger.info("✅ Successfully connected to Postgres")

        logger.info("🛠️ Ensuring Bronze schema exists...")
        cur.execute("CREATE SCHEMA IF NOT EXISTS bronze;")
        logger.info("✅ Bronze schema ready.")

        # 1. Regions
        regions = ["NorthEast", "SouthEast", "MidWest", "WestCoast", "Mountain"]
        region_map = {}

        for r_name in regions:
            cur.execute(
                "INSERT INTO bronze.raw_regions(region_name) VALUES (%s) RETURNING region_id",
                (r_name,),
            )
            region_map[r_name] = cur.fetchone()["region_id"]
        logger.info(f"✅ Seeded {len(regions)} regions.")

