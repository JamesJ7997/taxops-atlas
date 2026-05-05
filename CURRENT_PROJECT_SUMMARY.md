## Project Summary: TaxOps Atlas Executive Analytics Platform

### Architecture
A complete data platform with medallion architecture (Bronze → Silver → Gold) in a multi-container Docker setup:

| Service | Purpose | Port |
|---------|---------|------|
| `docker_dagster_postgres` | Dagster metadata (runs, schedules, logs) | 5432 |
| `docker_analytics_postgres` | Analytics warehouse for medallion data | 5433 |
| `docker_dagster_user_code` | Dagster asset runtime (Python seeds + dbt) | 4000 |
| `docker_dagster_webserver` | Dagster orchestration UI | 3000 |
| `docker_dagster_daemon` | Background scheduler and run queue | — |
| `taxops_shaper` | Executive dashboards | 8080 |
| `taxops_tools` | Developer CLI container (uv, dbt CLI) | — |

---

### Code Structure
```
/home/wolfj/projects/taxops-atlas/
├── dbt/                          # dbt project (20+ models)
│   ├── models/
│   │   ├── staging/              # stg_customers, stg_preparers, stg_offices, stg_returns
│   │   ├── marts/
│   │   │   ├── dimensions/       # dim_customers, dim_preparers, dim_offices
│   │   │   ├── facts/            # fct_returns
│   │   │   ├── kpis/             # kpi_overview, kpi_by_region, kpi_by_entity, kpi_by_office
│   │   │   ├── preparer_performance/
│   │   │   ├── geography/
│   │   │   └── trends/
│   │   └── sources.yml           # Bronze layer source definitions
│   ├── profiles.yml              # Postgres connection config
│   └── dbt_project.yml           # dbt project configuration
├── src/taxops_atlas/
│   ├── definitions.py            # Dagster entry point (load_from_defs_folder)
│   ├── defs/
│   │   ├── seed_bronze.py        # 8 Python assets (bronze layer)
│   │   ├── dbt_ingest/           # dbt component configuration (defs.yaml)
│   │   ├── jobs.py               # Job definitions (bronze, silver, gold, full_pipeline)
│   │   ├── shaper_restart.py     # Utility asset for Shaper container refresh
│   │   └── resources.py          # Resource configuration
│   ├── seeds/
│   │   ├── hierarchy/            # seed_regions, seed_entities, seed_offices
│   │   ├── people/               # seed_preparers, seed_customers
│   │   └── returns/              # seed_returns (50K records)
│   └── db/
│       └── connection.py         # analytics_cursor() context manager
├── shaper/
│   └── init.sql                  # Shaper Postgres attachment
├── dagster.yaml                  # Dagster instance config
├── docker-compose.yaml
├── Dockerfile_user_code
└── README.md                     # Comprehensive project documentation
```

---

### Medallion Architecture

**Bronze Layer** (Python Assets):
- `bronze_database` → `raw_regions` → `raw_entities` → `raw_offices`
- `raw_preparers`, `raw_customers` (depends on offices)
- `raw_returns` (50K+ records, depends on people + offices)

**Silver Layer** (dbt Models):
- Staging: cleaned and typed bronze data
- Dimensions: `dim_customers`, `dim_preparers`, `dim_offices`
- Facts: `fct_returns` (grain: one row per return)

**Gold Layer** (dbt Marts):
- KPIs: aggregated metrics by region, entity, office, company-wide
- Preparer Performance: volume, quality, efficiency rankings
- Geography: customer density, market penetration
- Trends: daily filing volume, seasonal patterns, return type mix

### How Runs Work
The `DockerRunLauncher` spins up a **fresh container** from `docker_dagster_user_code_image` for each run. This is why:
- **Code changes** (`.py` files) → picked up live via volume mount, no rebuild needed
- **New pip packages** → require a rebuild
- **dbt model changes** → requires `dbt compile` to regenerate manifest.json

---

### Database Connection
`analytics_cursor()` in `connection.py` connects to `docker_analytics_postgres` with:
- **Host:** `docker_analytics_postgres`
- **Port:** `5432` (internal)
- **DB:** `taxops_analytics`
- **User/Password:** `taxops_analytics`
- Uses `RealDictCursor` by default — always access rows by **column name**, not index (e.g. `row["region_id"]`, not `row[0]`)
- Auto-commits on context exit, auto-rollbacks on exception, always re-raises exceptions

---

### Key Config: `dagster.yaml`
Located at `/home/wolfj/projects/taxops-atlas/dagster.yaml` and mounted into both the daemon and webserver containers. The critical `container_kwargs` section mounts live source into run containers:
```yaml
container_kwargs:
  volumes:
    - /home/wolfj/projects/taxops-atlas/src:/opt/dagster/project/src
  auto_remove: true
```

---

### Workflow Rules
| Scenario | Action |
|---|---|
| Edit a `.py` file | Just re-run the job, no restart needed |
| Add a pip package | Add to `Dockerfile_user_code`, then `docker compose down && docker compose build docker_dagster_user_code && docker compose up -d` |
| Edit `dagster.yaml` | `docker cp` into daemon + webserver, then `docker compose restart docker_dagster_daemon docker_dagster_webserver` |
| Full reset | `docker compose down && docker compose up -d` |

---

### Dagster Jobs
| Job | Assets | Purpose |
|-----|--------|---------|
| `bronze_ingestion` | `bronze_seeds/*` | Run all Python seed assets |
| `silver_staging` | `staging/*` | Run dbt staging models |
| `silver_transformation` | `silver/*` | Run dbt dimension and fact models |
| `gold_analytics` | `gold/*` + `shaper_restart` | Run dbt marts and refresh Shaper |
| `full_pipeline` | All layers | Complete ETL from bronze to gold |

### Current Status
✅ **Completed**:
- Bronze layer: 8 Python assets with proper dependency chains
- Silver layer: 4 staging + 3 dimension + 1 fact table (dbt)
- Gold layer: 11 mart models for KPIs, geography, trends, preparer performance (dbt)
- Dagster jobs for orchestrating layer-by-layer or full pipeline
- Shaper integration with automated restart after gold layer runs
- Docker-based development environment with 7 services

🔄 **In Progress / Next**:
- Partition strategy for incremental processing
- dbt tests (schema, relationships, custom business logic)
- Dagster schedules (daily at 6am) and sensors
- CI/CD with GitHub Actions
- dbt snapshots for SCD Type 2 tracking