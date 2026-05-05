import random
from faker import Faker
from taxops_atlas.db.connection import analytics_cursor
from dagster import get_dagster_logger

# Initialize Faker
faker = Faker()


def seed_customers():
    logger = get_dagster_logger()

    with analytics_cursor() as cur:
        logger.info("✅ Successfully connected to Postgres")

        # Ensure the Bronze schema exists
        logger.info("🛠️ Ensuring Bronze schema exists...")
        cur.execute("CREATE SCHEMA IF NOT EXISTS bronze;")

        logger.info("✅ Bronze schema ready.")

        # 1. Get the Zip codes from our offices to create "Local" customers
        cur.execute("SELECT DISTINCT zip_code FROM bronze.raw_offices")
        office_zips = [row["zip_code"] for row in cur.fetchall()]

        # 2. Generate Customers
        # We'll create 5,000 customers
        num_customers = 5000
        logger.info(f"Generating {num_customers} customers...")

        for _ in range(num_customers):
            first_name = faker.first_name()
            last_name = faker.last_name()
            email = faker.email()
            phone = faker.phone_number()

            # 70% chance they are local customers (from our office zips), 30% from elsewhere)
            zip = (
                random.choice(office_zips) if random.random() < 0.7 else faker.zipcode()
            )

            cur.execute(
                "INSERT INTO bronze.raw_customers(first_name, last_name, email, phone, zip_code)"
                "VALUES (%s, %s, %s, %s, %s)",
                (first_name, last_name, email, phone, zip),
            )

        logger.info(f"✅ Seeded Customers, created {num_customers} customers.")
