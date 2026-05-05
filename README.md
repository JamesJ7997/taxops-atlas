# TaxOps Atlas

A complete executive analytics platform demonstrating modern data engineering practices for a tax return company. Built with Dagster orchestration, dbt transformations, Postgres medallion architecture, and Shaper dashboards — packaged in Docker for reproducibility as a portfolio project.

## What is TaxOps Atlas?

TaxOps Atlas is a production-grade data platform that transforms raw operational data into executive-ready analytics. It showcases:

- **Medallion Architecture**: Bronze (raw ingestion) → Silver (cleaned dimensions & facts) → Gold (business KPIs)
- **Orchestration**: Dagster for pipeline scheduling, dependency management, and full lineage visibility
- **Transformation**: dbt for SQL-based data modeling with 20+ models across staging, dimensions, facts, and marts
- **Visualization**: Shaper for executive dashboards on the analytics warehouse
- **Infrastructure**: Fully containerized with Docker Compose for reproducible development and deployment

## Business Domain

The platform analyzes tax return operations across a multi-region company:
- **5 geographic regions** (NorthEast, SouthEast, MidWest, WestCoast, Mountain) with hierarchical entities and offices
- **100 tax preparers** processing returns with tracked performance metrics
- **5,000 customers** with local vs. remote distribution analysis
- **50,000+ tax returns** with complexity tracking, processing times, and financial metrics

## Key Metrics Delivered

Executive dashboards provide:
- Office/region performance (volume, acceptance rates, revenue per return)
- Preparer efficiency rankings (speed, quality, revenue generated)
- Seasonal filing patterns and peak period analysis
- Geographic customer density and market penetration
- Return complexity mix (simple, complex, business) trends over time

## Data Architecture

### Bronze Layer (Python Seeds)
Synthetic data generation via Dagster Software-Defined Assets:
- `bronze_database` → `raw_regions` → `raw_entities` → `raw_offices`
- `raw_preparers`, `raw_customers` (with geographic relationships)
- `raw_returns` (50K+ records with complexity, status, and financial data)

### Silver Layer (dbt Models)
Cleaned and enriched dimensional models:
- **Staging**: `stg_customers`, `stg_preparers`, `stg_offices`, `stg_returns`
- **Dimensions**: `dim_customers`, `dim_preparers`, `dim_offices`
- **Facts**: `fct_returns` (grain: one row per return with all foreign keys and measures)

### Gold Layer (dbt Marts)
Business-level aggregations for executive consumption:
- **KPIs**: `kpi_overview`, `kpi_by_region`, `kpi_by_entity`, `kpi_by_office`
- **Performance**: `prep_performance` (preparer volume, quality, efficiency metrics)
- **Geography**: `geographic_heatmap`, `market_penetration`
- **Trends**: `daily_filing_volume`, `seasonal_patterns`, `return_type_trends`

## Infrastructure Services

| Service | Purpose | Port |
|---------|---------|------|
| `docker_dagster_postgres` | Dagster metadata (runs, schedules, logs) | 5432 |
| `docker_analytics_postgres` | Analytics warehouse for dbt + Shaper | 5433 |
| `docker_dagster_user_code` | Dagster asset runtime (Python + dbt) | — |
| `docker_dagster_webserver` | Dagster UI for orchestration | 3000 |
| `docker_dagster_daemon` | Background job scheduler | — |
| `docker_shaper` | Executive dashboards | 8080 |
| `docker_tools` | Developer CLI container | — |

### Shaper Dashboards

Shaper connects to the analytics Postgres for executive visualization. It initializes via `./shaper/init.sql`:

```sql
ATTACH IF NOT EXISTS 'postgresql://taxops_analytics:taxops_analytics@docker_analytics_postgres:5432/taxops_analytics' AS taxops_db (TYPE POSTGRES, READ_ONLY);
```

Access: `http://localhost:8080`

### Tooling Container

The optional `docker_tools` service is a separate tooling container for developer workflows. It can be used to run:

- `uv sync`
- `dbt deps`
- `dbt run`
- `dbt test`

It is not required for Dagster runtime execution, but it is useful for local dependency management and dbt project development without mixing those tools into the Dagster runtime image.

## Getting started

### Local dependency install

**Option 1: uv**

Ensure [`uv`](https://docs.astral.sh/uv/) is installed following their official documentation.

```bash
uv sync
```

Then activate the virtual environment:

| OS | Command |
| --- | --- |
| MacOS | `source .venv/bin/activate` |
| Windows | `.venv\Scripts\activate` |

**Option 2: pip**

```bash
python3 -m venv .venv
source .venv/bin/activate
pip install -e ".[dev]"
```

### Running the Docker stack

Start the full stack:

```bash
docker compose up -d
```

Then open:

- Dagster UI: `http://localhost:3000`
- Shaper UI: `http://localhost:8080`

### Working with the tooling container

Run the tooling container for CLI workflows:

```bash
docker compose run --rm docker_tools uv sync

docker compose run --rm docker_tools dbt run

docker compose run --rm docker_tools dbt test
```

### Notes

- `docker_dagster_user_code` is the runtime environment for Dagster assets.
- If Dagster assets invoke dbt, the runtime image must include dbt packages.
- `docker_tools` is optional and is for developer CLI work only.
- `docker_analytics_postgres` is the analytics warehouse used by Shaper and dbt output.

## Project Structure

```
taxops-atlas/
├── dbt/                          # dbt project
│   ├── models/
│   │   ├── staging/              # Cleaned source models
│   │   ├── marts/
│   │   │   ├── dimensions/       # dim_customers, dim_preparers, dim_offices
│   │   │   ├── facts/            # fct_returns
│   │   │   ├── kpis/             # kpi_overview, kpi_by_region, etc.
│   │   │   ├── preparer_performance/
│   │   │   ├── geography/
│   │   │   └── trends/
│   │   └── sources.yml           # Bronze layer source definitions
│   ├── profiles.yml              # Postgres connection config
│   └── dbt_project.yml           # Project configuration
├── src/taxops_atlas/
│   ├── defs/                     # Dagster definitions
│   │   ├── seed_bronze.py        # Bronze layer Python assets (8 assets)
│   │   ├── dbt_ingest/           # dbt component configuration
│   │   ├── jobs.py               # Job definitions (bronze, silver, gold, full)
│   │   ├── shaper_restart.py     # Utility asset for Shaper refresh
│   │   └── resources.py          # Resource configuration
│   └── seeds/                    # Seed data generation logic
│       ├── hierarchy/            # regions, entities, offices
│       ├── people/               # preparers, customers
│       └── returns/              # tax returns (50K records)
├── shaper/
│   └── init.sql                  # Shaper Postgres attachment
├── docker-compose.yaml           # Full stack orchestration
└── README.md                     # This file
```

## Completed Features

- [x] Bronze layer: 8 Python assets with dependency chains (schema → regions → entities → offices → preparers → customers → returns)
- [x] Silver layer: 4 staging models + 3 dimension models + 1 fact table
- [x] Gold layer: 11 mart models (KPIs, geography, trends, preparer performance)
- [x] Dagster jobs: `bronze_ingestion`, `silver_staging`, `silver_transformation`, `gold_analytics`, `full_pipeline`
- [x] Shaper integration with automated container restart capability
- [x] Docker-based development environment with 7 services

## Future Enhancements

- [ ] Partition strategy for incremental dbt processing
- [ ] dbt tests (schema, relationships, custom business logic)
- [ ] Dagster schedules (daily at 6am) and sensors
- [ ] CI/CD with GitHub Actions (dbt tests, Python tests)
- [ ] dbt snapshots for SCD Type 2 tracking
- [ ] dbt exposures linking models to Shaper dashboards

## Learn more

- [Dagster Documentation](https://docs.dagster.io/)
- [Dagster University](https://courses.dagster.io/)
- [Dagster Slack Community](https://dagster.io/slack")