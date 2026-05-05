import random
from faker import Faker
from taxops_atlas.db.connection import analytics_cursor
from dagster import get_dagster_logger

fake = Faker()


def seed_offices():
    logger = get_dagster_logger()
    logger.info("🧪 LIVE CODE TEST - volume mount is working!")
    # Single context manager — no split transactions
    with analytics_cursor() as cur:
        logger.info("✅ Successfully connected to Postgres")

        logger.info("🛠️ Ensuring Bronze schema exists...")
        cur.execute("CREATE SCHEMA IF NOT EXISTS bronze;")
        logger.info("✅ Bronze schema ready.")

        # 1. get the list of region_ids from the database
        region_map = {}

        cur.execute("SELECT region_id, region_name FROM bronze.raw_regions")
        regions = cur.fetchall()
        for row in regions:
            region_map[row['region_name']] = row['region_id']

        # 2. get the list of entity_ids from the database
        entity_map = []
        cur.execute("SELECT region_id, entity_id, entity_name FROM bronze.raw_entities")
        entities = cur.fetchall()
        for row in entities:
            entity_map.append((row['region_id'], row['entity_id'], row['entity_name']))

        # 3. Offices (5 per entity)
        offices_per_entity = 5
        location_keywords = [
            "Center",
            "Hub",
            "Branch",
            "Office",
            "Studio",
            "Suite",
            "Division",
            "Department",
        ]

        for r_id, e_id, e_name in entity_map:
            for _ in range(offices_per_entity):
                o_name = f"{fake.company()} {random.choice(location_keywords)}"
                zip_code = fake.zipcode()
                cur.execute(
                    "INSERT INTO bronze.raw_offices(office_name, entity_id, zip_code) VALUES (%s, %s, %s)",
                    (o_name, e_id, zip_code),
                )

        logger.info(f"✅ Seeded {len(entity_map) * offices_per_entity} offices.")
        logger.info("🚀 Business hierarchy seeding completed successfully.")
