from dagster import define_asset_job, AssetSelection
from dagster_dbt import build_dbt_asset_selection

# Job: Bronze Layer ingestion (Python seeds)
bronze_ingestion_job = define_asset_job(
    name="bronze_ingestion",
    selection=AssetSelection.groups("bronze_seeds"),
    description="Initialie bronze layer: database schema, hierarchy, people, and returns",
)

# Job: Silver Layer transformation (dbt staging + dimensions)
silver_staging_job = define_asset_job(
    name="silver_staging",
    selection=AssetSelection.key_prefixes("staging"),
    description="Transform bronze data into silver layer: staging tables",
)


# Job: Silver Layer transformation (dbt staging + dimensions)
silver_transformation_job = define_asset_job(
    name="silver_transformation",
    selection=AssetSelection.key_prefixes("silver"),
    description="Transform bronze data into silver layer: staging and dimension tables",
)

# Job: Gold Layer analytics (dbt KPIs and marts)
gold_analytics_job = define_asset_job(
    name="gold_analytics",
    selection=AssetSelection.key_prefixes("gold") | AssetSelection.assets("utilities/shaper_restart"),
    description="Transform silver data into gold layer: KPIs, geography, trends, and preparer performance",
)

# Job: Full pipeline (all layers)
full_pipeline_job = define_asset_job(
    name="full_pipeline",
    selection=(
        AssetSelection.groups("bronze_seeds") |
        AssetSelection.key_prefixes("staging", "silver", "gold")
    ),
    description="Run full ETL pipeline: bronze ingestion, silver transformation, and gold analytics",
)
