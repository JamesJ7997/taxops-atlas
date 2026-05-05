import random
from faker import Faker
from taxops_atlas.db.connection import analytics_cursor
from dagster import get_dagster_logger

fake = Faker()


def seed_entities():
    logger = get_dagster_logger()
    logger.info("🧪 LIVE CODE TEST - volume mount is working!")
    # Single context manager — no split transactions
    with analytics_cursor() as cur:
        logger.info("✅ Successfully connected to Postgres")

        logger.info("🛠️ Ensuring Bronze schema exists...")
        cur.execute("CREATE SCHEMA IF NOT EXISTS bronze;")
        logger.info("✅ Bronze schema ready.")

        # 1. Get the list of region_ids from the database
        region_map = {}

        cur.execute("SELECT region_id, region_name FROM bronze.raw_regions")
        regions = cur.fetchall()
        for row in regions:
            region_map[row['region_name']] = row['region_id']
    
        # 2. Create entities (2 per region)
        entities_per_region = 2
        entity_map = []

        for r_name, r_id in region_map.items():
            for i in range(1, entities_per_region + 1):
                e_name = f"{fake.company()} {r_name} Division"
                cur.execute(
                    "INSERT INTO bronze.raw_entities(entity_name, region_id) VALUES (%s, %s) RETURNING entity_id",
                    (e_name, r_id),
                )
                entity_map.append(cur.fetchone()["entity_id"])
        logger.info(f"✅ Seeded {len(entity_map)} entities.")

        logger.info("🚀 Business hierarchy seeding completed successfully.")
