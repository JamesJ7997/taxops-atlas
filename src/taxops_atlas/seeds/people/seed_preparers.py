import random
from faker import Faker
from taxops_atlas.db.connection import analytics_cursor
from dagster import get_dagster_logger

# Initialize Faker
faker = Faker()


def seed_preparers():
    logger = get_dagster_logger()

    with analytics_cursor() as cur:
        logger.info("✅ Successfully connected to Postgres")

        # Ensure the Bronze schema exists
        logger.info("🛠️ Ensuring Bronze schema exists...")
        cur.execute("CREATE SCHEMA IF NOT EXISTS bronze;")

        logger.info("✅ Bronze schema ready.")

        # Generate Preparers
        # We'll create 100 preparers
        num_preparers = 100
        logger.info(f"Generating {num_preparers} preparers...")

        for _ in range(num_preparers):
            first_name = faker.first_name()
            last_name = faker.last_name()
            email = faker.company_email()

            cur.execute(
                "INSERT INTO bronze.raw_preparers(first_name, last_name, email)"
                "VALUES (%s, %s, %s)",
                (first_name, last_name, email),
            )

        logger.info(f"✅ Seeded Preparers, created {num_preparers} preparers.")
        
