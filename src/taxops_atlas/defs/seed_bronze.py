from dagster import asset, AssetIn, AssetExecutionContext

from taxops_atlas.seeds.database_init import init_database
import taxops_atlas.seeds.hierarchy as sh
import taxops_atlas.seeds.people  as sp
import taxops_atlas.seeds.returns as sr


@asset(
    key_prefix=["bronze"],
    group_name="bronze_seeds",
    description="Initialize bronze layer database schema and extensions",
    tags={"layer": "bronze", "type": "infrastructure"},
)
def bronze_database(context: AssetExecutionContext):
    """Initialize database schema and extensions for bronze layer."""
    context.log.info("Initializing bronze layer database schema")
    init_database()
    context.log.info("Bronze layer database schema initialization complete")


@asset(
    key_prefix=["bronze"],
    group_name="bronze_seeds",
    description="Seed regions data into bronze layer",
    tags={"layer": "bronze", "type": "regions", "domain": "geography"},
    deps=[bronze_database],
)
def raw_regions(context: AssetExecutionContext):
    """Load regions data into bronze layer, i.e. regions, entities, offices, etc."""
    context.log.info("Seeding regions data")
    sh.seed_regions()
    context.log.info("Regions data seeding complete")

@asset(
    key_prefix=["bronze"],
    group_name="bronze_seeds",
    description="Seed entities data into bronze layer",
    tags={"layer": "bronze", "type": "entities", "domain": "geography"},
    deps=[bronze_database, raw_regions],
)
def raw_entities(context: AssetExecutionContext):
    """Load entities data into bronze layer, i.e. regions, entities, offices, etc."""
    context.log.info("Seeding entities data")
    sh.seed_entities()
    context.log.info("Entities data seeding complete")

@asset(
    key_prefix=["bronze"],
    group_name="bronze_seeds",
    description="Seed offices data into bronze layer",
    tags={"layer": "bronze", "type": "offices", "domain": "geography"},
    deps=[bronze_database, raw_regions, raw_entities],
)
def raw_offices(context: AssetExecutionContext):
    """Load offices data into bronze layer, i.e. regions, entities, offices, etc."""
    context.log.info("Seeding offices data")
    sh.seed_offices()
    context.log.info("Offices data seeding complete")



@asset(
    key_prefix=["bronze"],
    group_name="bronze_seeds",
    description="Seed preparers data into bronze layer",
    tags={"layer": "bronze", "type": "preparers", "domain": "demographics"},
    deps=[bronze_database],
)
def raw_preparers(context: AssetExecutionContext):
    """Load preparers data into bronze layer, i.e. individuals, households, etc."""
    context.log.info("Seeding preparers data")
    sp.seed_preparers()
    context.log.info("Preparers data seeding complete")

@asset(
    key_prefix=["bronze"],
    group_name="bronze_seeds",
    description="Seed customers data into bronze layer",
    tags={"layer": "bronze", "type": "customers", "domain": "demographics"},
    deps=[bronze_database, raw_offices],
)
def raw_customers(context: AssetExecutionContext):
    """Load customers data into bronze layer, i.e. individuals, households, etc."""
    context.log.info("Seeding customers data")
    sp.seed_customers()
    context.log.info("Customers data seeding complete")


@asset(
    key_prefix=["bronze"],
    group_name="bronze_seeds",
    description="Seed returns data into bronze layer",
    deps=[raw_offices, raw_customers, raw_preparers],
    tags={"layer": "bronze", "type": "facts", "domain": "returns"},
)
def raw_returns(context: AssetExecutionContext):
    """Load returns data into bronze layer, i.e. tax returns, filings, etc."""
    context.log.info("Seeding returns data")
    sr.seed_returns()
    context.log.info("Returns data seeding complete")


